/**
 * TAG-270: the rep app's sign-in (chain, branch, branch code) and the super
 * admin's branch codes page.
 *
 *  repSignInDirectory  chains and branches that have a working code: names and
 *                      ids only (anonymous sessions may not list `branches`).
 *  repAccess           `activate` (branch + code) links the phone's anonymous
 *                      uid to the branch; `status` says if it still is.
 *  setRepBranchCode    super_admin only: status / create / createMissing /
 *                      disable / setDefaultChain.
 *
 * A code names the phone and lets us switch it off. It gives no extra access
 * and never decides a receipt's branch, acceptance, stock or gift.
 *
 * The uid never changes (receipts belong to it): no custom token, no
 * signOut, no revokeRefreshTokens, no user deletion.
 *
 * Collections (no client access at all, not even staff):
 *  rep_branch_access/{branchId}  codeHmac, codeVersion, sessionEpoch,
 *                                status active | disabled | replaced
 *  rep_device_links/{uid}        branchId, sessionEpoch, lastSeenAt, expireAt (TTL)
 *  rep_app_config/sign_in        defaultChainId
 *
 * The raw code is returned once by create/createMissing. It is never stored
 * and never logged.
 */
const crypto = require("node:crypto");
const net = require("node:net");
const logger = require("firebase-functions/logger");
const { HttpsError } = require("firebase-functions/v2/https");
const { consumeRateLimit, clientKey, RateLimitError } = require("./rate_limit");
const throttle = require("./login_throttle");
const {
  isCampaignRunning, toEnglishDigits, branchKey, preferBranch, branchesForEvent,
} = require("./public_company_slugs");

const ACCESS = "rep_branch_access";
const LINKS = "rep_device_links";
const CONFIG = "rep_app_config";
const CONFIG_ID = "sign_in";

const MINUTE = 60 * 1000;
const DAY = 24 * 60 * MINUTE;
const LINK_TTL_MS = 180 * DAY;
const PHONES_WINDOW_MS = 30 * DAY;

const UID_MAX = 5;
const UID_WINDOW_MS = 15 * MINUTE;
const IP_MAX = 20;
const IP_WINDOW_MS = 10 * MINUTE;
const IP_DAY_MAX = 300;
const BRANCH_WARN_EVERY = 20; // wrong codes on one branch in an hour, log only
const BRANCH_WARN_WINDOW_MS = 60 * MINUTE;

const CODE_LENGTH = 8;
const CREATE_PARALLEL = 5;

const s = (v) => (v == null ? "" : String(v).trim());
const lower = (v) => s(v).toLowerCase();
const byName = (a, b) => a.localeCompare(b, "ar");

function cleanId(v) {
  const id = typeof v === "string" ? v.trim() : "";
  return id && id.length <= 256 && !id.includes("/") && id !== "." && id !== ".." ? id : "";
}

// ------------------------------------------------------------------ the code

function newCode() {
  return String(crypto.randomInt(0, 10 ** CODE_LENGTH)).padStart(CODE_LENGTH, "0");
}

/** The 8 digits typed, in any digit style and with spaces or dashes; else "". */
function normalizeCode(raw) {
  if (typeof raw !== "string" || raw.length > 64) return "";
  const digits = toEnglishDigits(raw).replace(/[\s\-\u200e\u200f\u202a-\u202e\u2066-\u2069]/g, "");
  return /^\d{8}$/.test(digits) ? digits : "";
}

const formatCode = (code) => `${code.slice(0, 4)} ${code.slice(4)}`;

function codeHmac(secret, branchId, code) {
  if (!secret) throw new HttpsError("internal", "Sign-in is not configured.");
  return crypto.createHmac("sha256", secret).update(`${branchId}|${code}`).digest("hex");
}

function sameHmac(a, b) {
  const x = Buffer.from(s(a), "hex");
  const y = Buffer.from(s(b), "hex");
  return x.length === 32 && y.length === 32 && crypto.timingSafeEqual(x, y);
}

// ------------------------------------------------------------- branch groups

/**
 * Docs that are one branch for the codes. Same key as dedupeBranches, except
 * that branchCode DEF means "no store code": two different DEF branches of a
 * chain each get their own code.
 */
function codeGroupKey(d) {
  return lower(d.branchCode) === "def" ? branchKey({ ...d, branchCode: "" }) : branchKey(d);
}

/** [{key, chosen, ids}] from [{id, data}]; always computed from current data. */
function branchGroups(branches) {
  const groups = new Map();
  for (const b of branches) {
    const key = codeGroupKey(b.data);
    const g = groups.get(key);
    if (!g) {
      groups.set(key, { key, chosen: b, ids: [b.id] });
    } else {
      g.ids.push(b.id);
      if (preferBranch(g.chosen.data, b.data)) g.chosen = b;
    }
  }
  return [...groups.values()];
}

const groupOf = (groups, branchId) => groups.find((g) => g.ids.includes(branchId)) || null;

async function readQuery(query, fields) {
  const snap = await query.select(...fields).get();
  return snap.docs.map((d) => ({ id: d.id, data: d.data() || {} }));
}

const readAll = (db, collection, fields) => readQuery(db.collection(collection), fields);

const readBranches = (db) => readAll(db, "branches",
  ["retailChainId", "branchName", "branchCode", "city", "createdAt", "receiptSignature"]);
const readChains = (db) => readAll(db, "retail_chains", ["name", "nameEn"]);
/** Open campaigns only: `status` runs on every app open, old campaigns pile up. */
const readEvents = (db) => readQuery(db.collection("events").where("isActive", "==", true), [
  "isActive", "isPromoterActive", "companySlug", "targetCompany", "eventName",
  "retailChainId", "branchIds", "branchNames",
]);

async function readAccess(db) {
  const list = await readAll(db, ACCESS, ["status", "sessionEpoch"]);
  return new Map(list.map((a) => [a.id, a.data]));
}

/** Names of [groups] (one chain); two branches with one name get their city. */
function branchLabels(groups) {
  const count = new Map();
  for (const g of groups) {
    const n = s(g.chosen.data.branchName);
    count.set(n, (count.get(n) || 0) + 1);
  }
  return new Map(groups.map((g) => {
    const name = s(g.chosen.data.branchName);
    const city = s(g.chosen.data.city);
    return [g.key, count.get(name) > 1 && city ? `${name} (${city})` : name];
  }));
}

function groupState(group, access) {
  const states = group.ids.map((id) => access.get(id)).filter(Boolean).map((a) => a.status);
  if (states.includes("active")) return "active";
  return states.includes("disabled") ? "disabled" : "none";
}

/**
 * Companies with a campaign running in the branch of [group].
 *
 * Running = isCampaignRunning plus an explicit isActive: the rules and the rep
 * link both ask for `isActive == true`, so a campaign without the field opens
 * nowhere. In the campaign = a doc of branchesForEvent has the branch's own
 * dedupeBranches key (so every DEF branch sees its chain's campaign).
 */
function companiesFor(group, branches, events) {
  const mine = branchKey(group.chosen.data);
  const companies = new Map();
  for (const ev of [...events].sort((a, b) => (a.id < b.id ? -1 : 1))) {
    const d = ev.data;
    const slug = lower(d.companySlug);
    if (!slug || d.isActive !== true || !isCampaignRunning(d)) continue;
    const inCampaign = branchesForEvent(branches, {
      retailChainId: d.retailChainId,
      branchIds: Array.isArray(d.branchIds) ? d.branchIds : [],
      branchNames: Array.isArray(d.branchNames) ? d.branchNames : [],
    }).some((b) => branchKey(b.data) === mine);
    if (!inCampaign) continue;
    const c = companies.get(slug) || { slug, name: "", campaignIds: [] };
    c.name = c.name || s(d.targetCompany);
    c.campaignIds.push(ev.id);
    companies.set(slug, c);
  }
  return [...companies.values()]
    .map((c) => ({ ...c, name: c.name || c.slug }))
    .sort((a, b) => byName(a.name, b.name));
}

function branchView(group, groups, chains) {
  const chainId = lower(group.chosen.data.retailChainId);
  const siblings = groups.filter((g) => lower(g.chosen.data.retailChainId) === chainId);
  const chain = chains.find((c) => lower(c.id) === chainId);
  return {
    id: group.chosen.id,
    name: branchLabels(siblings).get(group.key),
    chainId: chain ? chain.id : s(group.chosen.data.retailChainId),
    chainName: chain ? s(chain.data.nameEn) || s(chain.data.name) : "",
  };
}

// ------------------------------------------------------------------- callers

/** A rep's phone: App Check and an anonymous session, nothing else. */
function assertRep(request) {
  if (!request.app) throw new HttpsError("failed-precondition", "App Check token is required.");
  const auth = request.auth;
  if (!auth || !auth.uid) throw new HttpsError("unauthenticated", "Sign-in is required.");
  const provider = auth.token && auth.token.firebase && auth.token.firebase.sign_in_provider;
  if (provider !== "anonymous") throw new HttpsError("permission-denied", "Reps only.");
  return auth.uid;
}

function assertSuperAdmin(request) {
  const auth = request.auth;
  const token = (auth && auth.token) || {};
  const provider = token.firebase && token.firebase.sign_in_provider;
  if (!auth || !auth.uid || provider === "anonymous" || token.role !== "super_admin") {
    throw new HttpsError("permission-denied", "أكواد الفروع للسوبر أدمن فقط.");
  }
  return auth.uid;
}

async function limitCalls(db, scope, request) {
  try {
    await consumeRateLimit({
      db, scope, key: clientKey({ uid: request.auth.uid, rawRequest: request.rawRequest }),
    });
  } catch (err) {
    if (err instanceof RateLimitError) {
      throw new HttpsError("resource-exhausted", "Too many requests.", {
        reason: "throttled", retryAfterSec: err.retryAfterSec,
      });
    }
    throw new HttpsError("unavailable", "Rate limit check unavailable.");
  }
}

// ------------------------------------------------------------- code attempts

/** IPv4 as is; an IPv6 address counts with its whole /64 (one household or phone). */
function ipBucket(raw) {
  const ip = s(raw).toLowerCase().replace(/^\[|\]$/g, "").split("%")[0];
  if (net.isIPv4(ip)) return ip;
  if (!net.isIPv6(ip)) return "unknown";
  const v4 = /^(.*:)(\d+)\.(\d+)\.(\d+)\.(\d+)$/.exec(ip);
  let addr = ip;
  if (v4) {
    const [a, b, c, d] = v4.slice(2).map(Number);
    addr = `${v4[1]}${((a << 8) | b).toString(16)}:${((c << 8) | d).toString(16)}`;
  }
  const [head, tail] = addr.split("::");
  const left = head ? head.split(":") : [];
  const right = tail ? tail.split(":") : [];
  const groups = tail === undefined
    ? left
    : [...left, ...Array(8 - left.length - right.length).fill("0"), ...right];
  const n = groups.map((g) => parseInt(g, 16));
  if (n.slice(0, 5).every((x) => x === 0) && n[5] === 0xffff) {
    return `${n[6] >> 8}.${n[6] & 255}.${n[7] >> 8}.${n[7] & 255}`; // ::ffff:1.2.3.4
  }
  return `${n.slice(0, 4).map((x) => x.toString(16)).join(":")}::/64`;
}

/**
 * Counts the attempt in one transaction BEFORE the code is compared, so
 * parallel guesses never get more comparisons than the limits. Own namespaces
 * in loginThrottle: the portals' limits on the same IP are not touched.
 */
async function reserveAttempt(db, { uid, ip, now }) {
  const col = db.collection(throttle.COLLECTION);
  const refs = {
    uid: col.doc(throttle.throttleKey("rep_uid", uid)),
    ip: col.doc(throttle.throttleKey("rep_ip", ip)),
  };
  const until = await db.runTransaction(async (tx) => {
    const [u, i] = (await Promise.all([tx.get(refs.uid), tx.get(refs.ip)]))
      .map((snap) => throttle.liveData(snap, now));
    const w = throttle.windowOf(u.windowStart, u.count, UID_WINDOW_MS, now);
    const ten = throttle.windowOf(i.windowStart, i.count, IP_WINDOW_MS, now);
    const day = throttle.windowOf(i.dayStart, i.dayCount, DAY, now);
    const blocked = [
      w.count >= UID_MAX ? w.start + UID_WINDOW_MS : 0,
      ten.count >= IP_MAX ? ten.start + IP_WINDOW_MS : 0,
      day.count >= IP_DAY_MAX ? day.start + DAY : 0,
    ];
    if (blocked.some(Boolean)) return Math.max(...blocked);
    tx.set(refs.uid, {
      kind: "rep_uid", count: w.count + 1, windowStart: new Date(w.start),
      expireAt: new Date(w.start + UID_WINDOW_MS),
    });
    tx.set(refs.ip, {
      kind: "rep_ip", count: ten.count + 1, windowStart: new Date(ten.start),
      dayCount: day.count + 1, dayStart: new Date(day.start),
      expireAt: new Date(Math.max(ten.start + IP_WINDOW_MS, day.start + DAY)),
    });
    return 0;
  });
  if (until) {
    throw new HttpsError("resource-exhausted", "Too many attempts.", {
      reason: "throttled", retryAfterSec: Math.max(1, Math.ceil((until - now) / 1000)),
    });
  }
  return refs;
}

/** A right code gives its own attempt back; the wrong ones stay counted. */
async function refundAttempt(db, refs, now) {
  await db.runTransaction(async (tx) => {
    const [u, i] = (await Promise.all([tx.get(refs.uid), tx.get(refs.ip)]))
      .map((snap) => throttle.liveData(snap, now));
    const less = (n) => Math.max(0, (Number(n) || 0) - 1);
    if (u.count) tx.set(refs.uid, { ...u, count: less(u.count) });
    if (i.dayCount) tx.set(refs.ip, { ...i, count: less(i.count), dayCount: less(i.dayCount) });
  });
}

/** Many wrong codes on one branch: a log line for us, never a lock. */
async function countWrongCode(db, branchId, now) {
  const ref = db.collection(throttle.COLLECTION).doc(throttle.throttleKey("rep_branch", branchId));
  const count = await db.runTransaction(async (tx) => {
    const d = throttle.liveData(await tx.get(ref), now);
    const w = throttle.windowOf(d.windowStart, d.count, BRANCH_WARN_WINDOW_MS, now);
    tx.set(ref, {
      kind: "rep_branch", count: w.count + 1, windowStart: new Date(w.start),
      expireAt: new Date(w.start + BRANCH_WARN_WINDOW_MS),
    });
    return w.count + 1;
  });
  if (count % BRANCH_WARN_EVERY === 0) {
    logger.warn("many wrong branch codes", { event: "rep_code_guessing", branchId, count });
  }
}

const wrongCode = () => new HttpsError("permission-denied", "Wrong branch or code.", { reason: "wrong_code" });

// ------------------------------------------------------------------ handlers

async function repSignInDirectoryHandler(db, request) {
  assertRep(request);
  await limitCalls(db, "repDirectory", request);
  const [chains, branches, access, config] = await Promise.all([
    readChains(db), readBranches(db), readAccess(db), db.collection(CONFIG).doc(CONFIG_ID).get(),
  ]);
  const groups = branchGroups(branches);
  const out = [];
  for (const chain of chains) {
    const mine = groups.filter((g) => lower(g.chosen.data.retailChainId) === lower(chain.id));
    const labels = branchLabels(mine);
    const list = mine
      .filter((g) => groupState(g, access) === "active")
      .map((g) => ({ id: g.chosen.id, name: labels.get(g.key) }))
      .sort((a, b) => byName(a.name, b.name));
    if (!list.length) continue;
    out.push({
      chainId: chain.id,
      nameEn: s(chain.data.nameEn) || s(chain.data.name),
      branches: list,
    });
  }
  out.sort((a, b) => byName(a.nameEn, b.nameEn));
  const wanted = s((config.data() || {}).defaultChainId);
  return {
    chains: out,
    defaultChainId: out.some((c) => c.chainId === wanted) ? wanted : null,
  };
}

async function signedIn(db, group, groups, branches) {
  const [chains, events] = await Promise.all([readChains(db), readEvents(db)]);
  return {
    state: "active",
    branch: branchView(group, groups, chains),
    companies: companiesFor(group, branches, events),
  };
}

const linkTimes = (now) => ({
  lastSeenAt: new Date(now), expireAt: new Date(now + LINK_TTL_MS),
});

async function activate(db, request, uid, { secret, now }) {
  const data = request.data || {};
  const refs = await reserveAttempt(db, {
    uid, ip: ipBucket(throttle.loginClientIp(request.rawRequest)), now,
  });
  const branchId = cleanId(data.branchId);
  const code = normalizeCode(data.code);
  const branches = await readBranches(db);
  const groups = branchGroups(branches);
  const group = branchId ? groupOf(groups, branchId) : null;
  let linked = false;
  if (group && code) {
    const accessRefs = group.ids.map((id) => db.collection(ACCESS).doc(id));
    // Same transaction as the link: a code switched off meanwhile lets nobody in.
    linked = await db.runTransaction(async (tx) => {
      const docs = await Promise.all(accessRefs.map((r) => tx.get(r)));
      const hit = docs.find((d) => d.exists && d.data().status === "active"
        && sameHmac(d.data().codeHmac, codeHmac(secret, d.id, code)));
      if (!hit) return false;
      tx.set(db.collection(LINKS).doc(uid), {
        branchId: hit.id,
        sessionEpoch: Number(hit.data().sessionEpoch) || 0,
        ...linkTimes(now),
      });
      return true;
    });
  }
  if (!linked) {
    if (group) {
      await countWrongCode(db, group.chosen.id, now)
        .catch((e) => logger.warn("rep code counter failed", { code: e && e.code }));
    }
    throw wrongCode();
  }
  const [result] = await Promise.all([
    signedIn(db, group, groups, branches),
    refundAttempt(db, refs, now)
      .catch((e) => logger.warn("rep attempt refund failed", { code: e && e.code })),
  ]);
  return result;
}

async function status(db, request, uid, { now }) {
  await limitCalls(db, "repStatus", request);
  const linkRef = db.collection(LINKS).doc(uid);
  const link = await linkRef.get();
  // TTL deletes late: an expired link counts as gone.
  const d = throttle.liveData(link, now);
  const branchId = cleanId(d.branchId);
  if (!branchId) return { state: "none" };
  const [access, branches] = await Promise.all([
    db.collection(ACCESS).doc(branchId).get(), readBranches(db),
  ]);
  const a = access.data() || {};
  const groups = branchGroups(branches);
  const group = groupOf(groups, branchId); // null: the branch doc was deleted
  if (!group || !access.exists || a.status === "disabled"
    || (Number(a.sessionEpoch) || 0) !== (Number(d.sessionEpoch) || 0)) {
    return { state: "revoked" };
  }
  const [result] = await Promise.all([
    signedIn(db, group, groups, branches),
    linkRef.update(linkTimes(now)),
  ]);
  return result;
}

async function repAccessHandler(db, request, { secret, now = Date.now() } = {}) {
  const uid = assertRep(request);
  switch ((request.data || {}).action) {
    case "activate": return activate(db, request, uid, { secret, now });
    case "status": return status(db, request, uid, { now });
    default: throw new HttpsError("invalid-argument", "Unknown action.");
  }
}

// ---------------------------------------------------------------- admin page

async function adminStatus(db, data, now) {
  const [chains, branches, access, config] = await Promise.all([
    readChains(db), readBranches(db), readAccess(db), db.collection(CONFIG).doc(CONFIG_ID).get(),
  ]);
  const groups = branchGroups(branches);
  const ofChain = (id) => groups.filter((g) => lower(g.chosen.data.retailChainId) === lower(id));
  const saved = s((config.data() || {}).defaultChainId);
  const defaultChainId = chains.some((c) => c.id === saved) ? saved : null;
  const list = chains.map((c) => {
    const mine = ofChain(c.id);
    return {
      id: c.id,
      name: s(c.data.name),
      nameEn: s(c.data.nameEn),
      branches: mine.length,
      active: mine.filter((g) => groupState(g, access) === "active").length,
    };
  }).sort((a, b) => Number(b.id === defaultChainId) - Number(a.id === defaultChainId)
    || byName(a.nameEn || a.name, b.nameEn || b.name));
  const chainId = cleanId(data.chainId) || (list[0] ? list[0].id : "");
  const mine = ofChain(chainId);
  const labels = branchLabels(mine);
  const since = new Date(now - PHONES_WINDOW_MS);
  const rows = await Promise.all(mine.map(async (g) => {
    const counts = await Promise.all(g.ids.filter((id) => access.has(id)).map(async (id) =>
      (await db.collection(LINKS).where("branchId", "==", id).where("lastSeenAt", ">", since)
        .count().get()).data().count));
    return {
      id: g.chosen.id,
      name: labels.get(g.key),
      state: groupState(g, access),
      phones: counts.reduce((a, b) => a + b, 0),
      activeCodes: g.ids.filter((id) => (access.get(id) || {}).status === "active").length,
    };
  }));
  rows.sort((a, b) => byName(a.name, b.name));
  return { defaultChainId, chains: list, chainId, rows };
}

/**
 * Writes a new code on the group's chosen doc and retires every other code of
 * the group, in one transaction. Null when [onlyMissing] and the group already
 * has a working or switched-off code.
 */
async function writeCode(db, group, { secret, by, now, signOutAll, onlyMissing }) {
  const code = newCode();
  const chosenId = group.chosen.id;
  const refs = group.ids.map((id) => db.collection(ACCESS).doc(id));
  const hmac = codeHmac(secret, chosenId, code);
  const done = await db.runTransaction(async (tx) => {
    const [branch, ...docs] = await Promise.all(
      [db.collection("branches").doc(chosenId), ...refs].map((r) => tx.get(r)));
    if (!branch.exists) throw new HttpsError("not-found", "الفرع مش موجود. حدّث الصفحة.");
    if (onlyMissing && docs.some((d) => d.exists && d.data().status !== "replaced")) return false;
    docs.forEach((doc, i) => {
      const d = doc.data() || {};
      const mine = group.ids[i] === chosenId;
      if (!doc.exists && !mine) return;
      tx.set(refs[i], {
        codeHmac: mine ? hmac : s(d.codeHmac),
        codeVersion: (Number(d.codeVersion) || 0) + (mine ? 1 : 0),
        sessionEpoch: (Number(d.sessionEpoch) || 0) + (signOutAll && doc.exists ? 1 : 0),
        status: mine ? "active" : "replaced",
        updatedAt: new Date(now),
        updatedBy: by,
      });
    });
    return true;
  });
  return done ? code : null;
}

async function findGroup(db, rawId) {
  const branchId = cleanId(rawId);
  const branches = branchId ? await readBranches(db) : [];
  const groups = branchGroups(branches);
  const group = branchId ? groupOf(groups, branchId) : null;
  if (!group) throw new HttpsError("not-found", "الفرع مش موجود. حدّث الصفحة.");
  return group;
}

async function createMissing(db, data, { secret, by, now }) {
  const chainId = cleanId(data.chainId);
  if (!chainId) throw new HttpsError("invalid-argument", "chainId is required.");
  const [branches, access] = await Promise.all([readBranches(db), readAccess(db)]);
  const mine = branchGroups(branches).filter((g) => lower(g.chosen.data.retailChainId) === lower(chainId));
  const labels = branchLabels(mine);
  const todo = mine.filter((g) => groupState(g, access) === "none");
  const codes = [];
  let failed = 0;
  // A code is shown once: one branch failing must not lose the others' codes.
  const worker = async () => {
    for (let g = todo.shift(); g; g = todo.shift()) {
      try {
        const code = await writeCode(db, g, { secret, by, now, onlyMissing: true });
        if (code) codes.push({ branchId: g.chosen.id, name: labels.get(g.key), code: formatCode(code) });
      } catch (e) {
        failed++;
        logger.error("rep branch code not created", { branchId: g.chosen.id, code: e && e.code });
      }
    }
  };
  await Promise.all(Array.from({ length: CREATE_PARALLEL }, worker));
  codes.sort((a, b) => byName(a.name, b.name));
  return { codes, failed };
}

async function disable(db, data, { by, now }) {
  const group = await findGroup(db, data.branchId);
  const refs = group.ids.map((id) => db.collection(ACCESS).doc(id));
  await db.runTransaction(async (tx) => {
    const docs = await Promise.all(refs.map((r) => tx.get(r)));
    docs.forEach((doc, i) => {
      if (!doc.exists) return;
      tx.update(refs[i], {
        status: "disabled",
        sessionEpoch: (Number(doc.data().sessionEpoch) || 0) + 1,
        updatedAt: new Date(now),
        updatedBy: by,
      });
    });
  });
  return { ok: true };
}

async function setDefaultChain(db, data, { by, now }) {
  const chainId = cleanId(data.chainId);
  await db.runTransaction(async (tx) => {
    const chain = chainId ? await tx.get(db.collection("retail_chains").doc(chainId)) : null;
    if (!chain || !chain.exists) throw new HttpsError("not-found", "السلسلة مش موجودة. حدّث الصفحة.");
    tx.set(db.collection(CONFIG).doc(CONFIG_ID), {
      defaultChainId: chainId, updatedAt: new Date(now), updatedBy: by,
    });
  });
  return { defaultChainId: chainId };
}

async function setRepBranchCodeHandler(db, request, { secret, now = Date.now() } = {}) {
  const by = assertSuperAdmin(request);
  await limitCalls(db, "repCodesAdmin", request);
  const data = request.data || {};
  const ctx = { secret, by, now };
  let result;
  switch (data.action) {
    case "status": return adminStatus(db, data, now);
    case "create": {
      const group = await findGroup(db, data.branchId);
      const code = await writeCode(db, group, { ...ctx, signOutAll: data.signOutAll === true });
      result = { branchId: group.chosen.id, name: s(group.chosen.data.branchName), code: formatCode(code) };
      break;
    }
    case "createMissing": result = await createMissing(db, data, ctx); break;
    case "disable": result = await disable(db, data, ctx); break;
    case "setDefaultChain": result = await setDefaultChain(db, data, ctx); break;
    default: throw new HttpsError("invalid-argument", "Unknown action.");
  }
  // Who did what, never the code itself.
  logger.info("rep branch codes", {
    event: "rep_branch_code", action: data.action, by,
    branchId: cleanId(data.branchId) || null, chainId: cleanId(data.chainId) || null,
    signOutAll: data.signOutAll === true,
  });
  return result;
}

module.exports = {
  ACCESS, LINKS, CONFIG, CONFIG_ID, UID_MAX, IP_MAX, IP_DAY_MAX,
  cleanId, normalizeCode, ipBucket, branchGroups, groupOf, branchLabels, branchView, codeGroupKey, companiesFor,
  readBranches, readChains,
  repSignInDirectoryHandler, repAccessHandler, setRepBranchCodeHandler,
};
