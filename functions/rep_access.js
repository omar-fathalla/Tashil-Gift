/**
 * TAG-270: the rep app's sign-in (chain, branch, code) and the super admin's
 * codes page. TAG-317: every company has its own code in each branch, so the
 * code names the company too and the rep sees that company only.
 *
 *  repSignInDirectory  chains and branches that have a working code: names and
 *                      ids only (anonymous sessions may not list `branches`).
 *  repAccess           `activate` (branch + code) links the phone's anonymous
 *                      uid to the code; `status` says if it still is.
 *  setRepBranchCode    super_admin only: status / create / createMissing /
 *                      show / disable / disableAll / setDefaultChain.
 *
 * A code names the phone and lets us switch it off. It gives no extra access
 * and never decides a receipt's branch, acceptance, stock or gift.
 *
 * The uid never changes (receipts belong to it): no custom token, no
 * signOut, no revokeRefreshTokens, no user deletion.
 *
 * Collections (no client access at all, not even staff):
 *  rep_branch_access/{branchId}__{companySlug}
 *                          branchId, companySlug, codeHmac, codeSealed,
 *                          codeVersion, sessionEpoch, status active | disabled | replaced.
 *                          A doc without companySlug (before TAG-317) is nobody's.
 *  rep_device_links/{uid}  accessId, branchId, companySlug, sessionEpoch,
 *                          lastSeenAt, expireAt (TTL)
 *  rep_code_views/{id}     TAG-379: who saw a code again, and when (no code)
 *  rep_app_config/sign_in  defaultChainId
 *
 * The raw code is returned by create/createMissing, and by show (TAG-379) from
 * codeSealed: AES-256-GCM under a key derived from REP_CODE_SECRET, which is
 * not in Firestore. It is never stored in the clear and never logged.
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
const VIEWS = "rep_code_views";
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
const WRITE_PARALLEL = 5;
const IN_MAX = 30; // values in one Firestore `in` filter

const s = (v) => (v == null ? "" : String(v).trim());
const lower = (v) => s(v).toLowerCase();
const byName = (a, b) => a.localeCompare(b, "ar");

function cleanId(v) {
  const id = typeof v === "string" ? v.trim() : "";
  return id && id.length <= 256 && !id.includes("/") && id !== "." && id !== ".." ? id : "";
}

const cleanSlug = (v) => cleanId(lower(v));
const accessIdOf = (branchId, slug) => `${branchId}__${slug}`;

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

function codeHmac(secret, branchId, slug, code) {
  if (!secret) throw new HttpsError("internal", "Sign-in is not configured.");
  return crypto.createHmac("sha256", secret).update(`${branchId}|${slug}|${code}`).digest("hex");
}

const sealKey = (secret) =>
  Buffer.from(crypto.hkdfSync("sha256", secret, "", "tashil-rep-code-seal-v1", 32));
/** The doc and version a sealed code belongs to: it opens nowhere else. */
const sealAad = (d) => Buffer.from(`${d.branchId}|${d.companySlug}|${Number(d.codeVersion) || 0}`);

/** [code] of the access doc [d], encrypted: "iv.tag.text" in base64url. */
function sealCode(secret, d, code) {
  const iv = crypto.randomBytes(12);
  const cipher = crypto.createCipheriv("aes-256-gcm", sealKey(secret), iv).setAAD(sealAad(d));
  const text = Buffer.concat([cipher.update(code, "utf8"), cipher.final()]);
  return [iv, cipher.getAuthTag(), text].map((b) => b.toString("base64url")).join(".");
}

/** The code sealed in the access doc [d]; "" when there is none or it does not open. */
function openCode(secret, d) {
  const [iv, tag, text] = s(d.codeSealed).split(".").map((p) => Buffer.from(p, "base64url"));
  if (!iv || iv.length !== 12 || !tag || tag.length !== 16 || !text) return "";
  try {
    const box = crypto.createDecipheriv("aes-256-gcm", sealKey(secret), iv, { authTagLength: 16 })
      .setAAD(sealAad(d)).setAuthTag(tag);
    return normalizeCode(Buffer.concat([box.update(text), box.final()]).toString("utf8"));
  } catch {
    return ""; // the secret was changed
  }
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

const readCompanies = (db) => readAll(db, "companies", ["name"]);

/** A code doc of before TAG-317 has no company: it counts as missing. */
const ofCompany = (a) => !!s(a.data.branchId) && !!s(a.data.companySlug);

/** Every code doc: [{id, data}]. */
async function readAccess(db) {
  const list = await readAll(db, ACCESS, ["branchId", "companySlug", "status", "sessionEpoch", "codeSealed"]);
  return list.filter(ofCompany);
}

/** The code docs of [group] inside [tx], of every company: [{id, ref, data}]. */
async function readGroupAccess(tx, db, group) {
  const parts = [];
  for (let i = 0; i < group.ids.length; i += IN_MAX) parts.push(group.ids.slice(i, i + IN_MAX));
  const snaps = await Promise.all(parts.map((ids) =>
    tx.get(db.collection(ACCESS).where("branchId", "in", ids))));
  return snaps.flatMap((snap) => snap.docs)
    .map((d) => ({ id: d.id, ref: d.ref, data: d.data() || {} }))
    .filter(ofCompany);
}

/** Names of [groups] (one chain), each once: two with one name get their city, then their code. */
function branchLabels(groups) {
  const count = new Map();
  for (const g of groups) {
    const n = s(g.chosen.data.branchName);
    count.set(n, (count.get(n) || 0) + 1);
  }
  const labels = groups.map((g) => {
    const name = s(g.chosen.data.branchName);
    const city = s(g.chosen.data.city);
    return count.get(name) > 1 && city ? `${name} (${city})` : name;
  });
  const seen = new Map();
  for (const l of labels) seen.set(l, (seen.get(l) || 0) + 1);
  return new Map(groups.map((g, i) => [
    g.key, seen.get(labels[i]) > 1 ? `${labels[i]} - ${s(g.chosen.data.branchCode) || g.chosen.id}` : labels[i],
  ]));
}

/** The code docs of [group]; of one company only when [slug] is given. */
const accessOf = (group, access, slug) => access.filter((a) =>
  group.ids.includes(a.data.branchId) && (!slug || a.data.companySlug === slug));

/** The state of the codes in [docs] (one branch, one company). */
function codeState(docs) {
  const states = docs.map((a) => a.data.status);
  if (states.includes("active")) return "active";
  return states.includes("disabled") ? "disabled" : "none";
}

/**
 * The running campaigns and the branches (dedupeBranches keys) of each.
 *
 * Running = isCampaignRunning plus an explicit isActive: the rules and the rep
 * link both ask for `isActive == true`, so a campaign without the field opens
 * nowhere. In the campaign = a doc of branchesForEvent has the branch's own
 * dedupeBranches key (so every DEF branch sees its chain's campaign).
 */
function runningCampaigns(branches, events) {
  return [...events].sort((a, b) => (a.id < b.id ? -1 : 1))
    .map(({ id, data: d }) => ({ id, d, slug: lower(d.companySlug) }))
    .filter(({ d, slug }) => slug && d.isActive === true && isCampaignRunning(d))
    .map(({ id, d, slug }) => ({
      id,
      slug,
      name: s(d.targetCompany),
      title: s(d.eventName),
      keys: new Set(branchesForEvent(branches, {
        retailChainId: d.retailChainId,
        branchIds: Array.isArray(d.branchIds) ? d.branchIds : [],
        branchNames: Array.isArray(d.branchNames) ? d.branchNames : [],
      }).map((b) => branchKey(b.data))),
    }));
}

const runsIn = (campaign, group) => campaign.keys.has(branchKey(group.chosen.data));

/** slug -> name of every company: the registered ones and the running ones. */
function companyNames(companies, campaigns) {
  const names = new Map();
  for (const c of companies) names.set(lower(c.id), s(c.data.name));
  for (const c of campaigns) if (!names.get(c.slug)) names.set(c.slug, c.name);
  for (const [slug, name] of names) if (!name) names.set(slug, slug);
  return names;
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
      .filter((g) => codeState(accessOf(g, access)) === "active")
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

/** [slug]: the company of the code. `companies` is empty while none of its
 * campaigns runs in the branch; the phone stays signed in. */
async function signedIn(db, { group, groups, branches, slug }) {
  const [chains, events, companies] = await Promise.all([
    readChains(db), readEvents(db), readCompanies(db),
  ]);
  const campaigns = runningCampaigns(branches, events);
  const company = { slug, name: companyNames(companies, campaigns).get(slug) || slug };
  const campaignIds = campaigns.filter((c) => c.slug === slug && runsIn(c, group)).map((c) => c.id);
  return {
    state: "active",
    branch: branchView(group, groups, chains),
    company,
    companies: campaignIds.length ? [{ ...company, campaignIds }] : [],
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
  let slug = "";
  if (group && code) {
    // Same transaction as the link: a code switched off meanwhile lets nobody in.
    slug = await db.runTransaction(async (tx) => {
      const hit = (await readGroupAccess(tx, db, group)).find((a) => a.data.status === "active"
        && sameHmac(a.data.codeHmac, codeHmac(secret, a.data.branchId, a.data.companySlug, code)));
      if (!hit) return "";
      tx.set(db.collection(LINKS).doc(uid), {
        accessId: hit.id,
        branchId: hit.data.branchId,
        companySlug: hit.data.companySlug,
        sessionEpoch: Number(hit.data.sessionEpoch) || 0,
        ...linkTimes(now),
      });
      // A code of before TAG-379: from now on the super admin can see it.
      if (!hit.data.codeSealed) tx.update(hit.ref, { codeSealed: sealCode(secret, hit.data, code) });
      return hit.data.companySlug;
    });
  }
  if (!slug) {
    if (group) {
      await countWrongCode(db, group.chosen.id, now)
        .catch((e) => logger.warn("rep code counter failed", { code: e && e.code }));
    }
    throw wrongCode();
  }
  const [result] = await Promise.all([
    signedIn(db, { group, groups, branches, slug }),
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
  if (!cleanId(d.branchId)) return { state: "none" };
  // Signed in with a branch code of before TAG-317.
  if (!cleanId(d.accessId)) return { state: "revoked" };
  const [access, branches] = await Promise.all([
    db.collection(ACCESS).doc(d.accessId).get(), readBranches(db),
  ]);
  const a = access.data() || {};
  const slug = s(a.companySlug);
  const groups = branchGroups(branches);
  const group = groupOf(groups, s(a.branchId)); // null: the branch doc was deleted
  if (!group || !slug || a.status === "disabled"
    || (Number(a.sessionEpoch) || 0) !== (Number(d.sessionEpoch) || 0)) {
    return { state: "revoked" };
  }
  const [result] = await Promise.all([
    signedIn(db, { group, groups, branches, slug }),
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
  const [chains, branches, access, config, events, registered] = await Promise.all([
    readChains(db), readBranches(db), readAccess(db), db.collection(CONFIG).doc(CONFIG_ID).get(),
    readEvents(db), readCompanies(db),
  ]);
  const campaigns = runningCampaigns(branches, events);
  const names = companyNames(registered, campaigns);
  // A company deleted since: its codes can still be stopped here.
  for (const a of access) if (!names.has(a.data.companySlug)) names.set(a.data.companySlug, a.data.companySlug);
  const companies = [...names]
    .map(([slug, name]) => ({ slug, name, running: campaigns.some((c) => c.slug === slug) }))
    .sort((a, b) => Number(b.running) - Number(a.running) || byName(a.name, b.name));
  const asked = cleanSlug(data.companySlug);
  const companySlug = names.has(asked) ? asked : companies.length ? companies[0].slug : "";
  const mineOnly = campaigns.filter((c) => c.slug === companySlug);
  const stateOf = (g) => codeState(accessOf(g, access, companySlug));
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
      active: mine.filter((g) => stateOf(g) === "active").length,
    };
  }).sort((a, b) => Number(b.id === defaultChainId) - Number(a.id === defaultChainId)
    || byName(a.nameEn || a.name, b.nameEn || b.name));
  const chainId = cleanId(data.chainId) || (list[0] ? list[0].id : "");
  const mine = ofChain(chainId);
  const labels = branchLabels(mine);
  const since = new Date(now - PHONES_WINDOW_MS);
  const rows = await Promise.all(mine.map(async (g) => {
    const docs = accessOf(g, access, companySlug);
    const counts = await Promise.all(docs.map(async ({ id }) =>
      (await db.collection(LINKS).where("accessId", "==", id).where("lastSeenAt", ">", since)
        .count().get()).data().count));
    return {
      id: g.chosen.id,
      name: labels.get(g.key),
      state: codeState(docs),
      running: mineOnly.some((c) => runsIn(c, g)),
      phones: counts.reduce((a, b) => a + b, 0),
      activeCodes: docs.filter((a) => a.data.status === "active").length,
      canShow: docs.some((a) => a.data.status === "active" && !!a.data.codeSealed),
    };
  }));
  rows.sort((a, b) => byName(a.name, b.name));
  // Names only: the page shows what the codes are for before making them.
  const running = mineOnly.filter((c) => c.title && mine.some((g) => runsIn(c, g))).map((c) => c.title);
  return { defaultChainId, chains: list, chainId, companies, companySlug, campaigns: running, rows };
}

/** The company the page works on; its codes only are touched. */
async function findCompany(db, rawSlug) {
  const slug = cleanSlug(rawSlug);
  const [registered, events] = slug
    ? await Promise.all([readCompanies(db), readEvents(db)]) : [[], []];
  const known = registered.some((c) => lower(c.id) === slug)
    || events.some((e) => lower(e.data.companySlug) === slug);
  if (!known) throw new HttpsError("not-found", "اختار الشركة الأول. حدّث الصفحة.");
  return { slug, events };
}

/**
 * Writes a new code of company [slug] on the group's chosen doc and retires
 * that company's other codes in the group, in one transaction. Null when
 * [onlyMissing] and it already has a working or switched-off code there.
 *
 * The code alone tells the company at sign-in, so it is never one that
 * another company uses in the same branch.
 */
async function writeCode(db, group, slug, { secret, by, now, signOutAll, onlyMissing, makeCode }) {
  const chosenId = group.chosen.id;
  const mineId = accessIdOf(chosenId, slug);
  return db.runTransaction(async (tx) => {
    const [branch, all] = await Promise.all([
      tx.get(db.collection("branches").doc(chosenId)), readGroupAccess(tx, db, group),
    ]);
    if (!branch.exists) throw new HttpsError("not-found", "الفرع مش موجود. حدّث الصفحة.");
    const docs = all.filter((a) => a.data.companySlug === slug);
    if (onlyMissing && docs.some((a) => a.data.status !== "replaced")) return null;
    const others = all.filter((a) => a.data.companySlug !== slug && a.data.status === "active");
    let code = makeCode();
    while (others.some(({ data: d }) =>
      sameHmac(d.codeHmac, codeHmac(secret, d.branchId, d.companySlug, code)))) code = makeCode();
    const stamp = { updatedAt: new Date(now), updatedBy: by };
    const epoch = (d) => (Number(d.sessionEpoch) || 0) + (signOutAll ? 1 : 0);
    for (const a of docs) {
      if (a.id === mineId) continue;
      tx.update(a.ref, { status: "replaced", codeSealed: null, sessionEpoch: epoch(a.data), ...stamp });
    }
    const mine = docs.find((a) => a.id === mineId);
    const id = {
      branchId: chosenId,
      companySlug: slug,
      codeVersion: (mine ? Number(mine.data.codeVersion) || 0 : 0) + 1,
    };
    tx.set(db.collection(ACCESS).doc(mineId), {
      ...id,
      codeHmac: codeHmac(secret, chosenId, slug, code),
      codeSealed: sealCode(secret, id, code),
      sessionEpoch: mine ? epoch(mine.data) : 0,
      status: "active",
      ...stamp,
    });
    return code;
  });
}

async function findGroup(db, rawId) {
  const branchId = cleanId(rawId);
  const branches = branchId ? await readBranches(db) : [];
  const groups = branchGroups(branches);
  const group = branchId ? groupOf(groups, branchId) : null;
  if (!group) throw new HttpsError("not-found", "الفرع مش موجود. حدّث الصفحة.");
  return group;
}

/** A code for every branch of the chain where the company runs a campaign and has none. */
async function createMissing(db, data, ctx) {
  const chainId = cleanId(data.chainId);
  if (!chainId) throw new HttpsError("invalid-argument", "chainId is required.");
  const { slug, events } = await findCompany(db, data.companySlug);
  const [branches, access] = await Promise.all([readBranches(db), readAccess(db)]);
  const campaigns = runningCampaigns(branches, events).filter((c) => c.slug === slug);
  const mine = branchGroups(branches).filter((g) => lower(g.chosen.data.retailChainId) === lower(chainId));
  const labels = branchLabels(mine);
  const todo = mine.filter((g) => codeState(accessOf(g, access, slug)) === "none"
    && campaigns.some((c) => runsIn(c, g)));
  const codes = [];
  let failed = 0;
  // A code is shown once: one branch failing must not lose the others' codes.
  const worker = async () => {
    for (let g = todo.shift(); g; g = todo.shift()) {
      try {
        const code = await writeCode(db, g, slug, { ...ctx, onlyMissing: true });
        if (code) codes.push({ branchId: g.chosen.id, name: labels.get(g.key), code: formatCode(code) });
      } catch (e) {
        failed++;
        logger.error("rep branch code not created", { branchId: g.chosen.id, code: e && e.code });
      }
    }
  };
  await Promise.all(Array.from({ length: WRITE_PARALLEL }, worker));
  codes.sort((a, b) => byName(a.name, b.name));
  return { codes, failed };
}

/** TAG-379: the working code again. Who asked is written in the same
 * transaction, so no code leaves without its record. */
async function show(db, data, { secret, by, now }) {
  const slug = cleanSlug(data.companySlug);
  if (!slug) throw new HttpsError("invalid-argument", "companySlug is required.");
  const group = await findGroup(db, data.branchId);
  const code = await db.runTransaction(async (tx) => {
    const docs = (await readGroupAccess(tx, db, group))
      .filter((a) => a.data.companySlug === slug && a.data.status === "active")
      .sort((a, b) => Number(b.data.branchId === group.chosen.id) - Number(a.data.branchId === group.chosen.id));
    for (const a of docs) {
      const opened = openCode(secret, a.data);
      if (!opened) continue;
      tx.set(db.collection(VIEWS).doc(), {
        by, at: new Date(now), branchId: a.data.branchId, companySlug: slug,
        codeVersion: Number(a.data.codeVersion) || 0,
      });
      return opened;
    }
    return "";
  });
  if (!code) throw new HttpsError("not-found", "الكود ده مش محفوظ. هيظهر بعد أول دخول بيه، أو اعمل كود جديد.");
  return { branchId: group.chosen.id, name: s(group.chosen.data.branchName), code: formatCode(code) };
}

/** Stops the codes of [slug] in [group] and signs their phones out; false when
 * [onlyActive] and none works any more. */
function stopGroup(db, group, slug, { by, now, onlyActive = false }) {
  return db.runTransaction(async (tx) => {
    const docs = (await readGroupAccess(tx, db, group)).filter((a) => a.data.companySlug === slug);
    if (onlyActive && codeState(docs) !== "active") return false;
    for (const a of docs) {
      tx.update(a.ref, {
        status: "disabled",
        codeSealed: null,
        sessionEpoch: (Number(a.data.sessionEpoch) || 0) + 1,
        updatedAt: new Date(now),
        updatedBy: by,
      });
    }
    return true;
  });
}

async function disable(db, data, ctx) {
  const slug = cleanSlug(data.companySlug);
  if (!slug) throw new HttpsError("invalid-argument", "companySlug is required.");
  await stopGroup(db, await findGroup(db, data.branchId), slug, ctx);
  return { ok: true };
}

/** TAG-380: every working code of one company in one chain. */
async function disableAll(db, data, ctx) {
  const slug = cleanSlug(data.companySlug);
  const chainId = cleanId(data.chainId);
  if (!slug || !chainId) throw new HttpsError("invalid-argument", "chainId and companySlug are required.");
  const [branches, access] = await Promise.all([readBranches(db), readAccess(db)]);
  const todo = branchGroups(branches).filter((g) => lower(g.chosen.data.retailChainId) === lower(chainId)
    && codeState(accessOf(g, access, slug)) === "active");
  let stopped = 0;
  let failed = 0;
  const worker = async () => {
    for (let g = todo.shift(); g; g = todo.shift()) {
      try {
        if (await stopGroup(db, g, slug, { ...ctx, onlyActive: true })) stopped++;
      } catch (e) {
        failed++;
        logger.error("rep branch code not stopped", { branchId: g.chosen.id, code: e && e.code });
      }
    }
  };
  await Promise.all(Array.from({ length: WRITE_PARALLEL }, worker));
  return { stopped, failed };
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

async function setRepBranchCodeHandler(db, request, { secret, now = Date.now(), makeCode = newCode } = {}) {
  const by = assertSuperAdmin(request);
  await limitCalls(db, "repCodesAdmin", request);
  const data = request.data || {};
  const ctx = { secret, by, now, makeCode };
  let result;
  switch (data.action) {
    case "status": return adminStatus(db, data, now);
    case "create": {
      const { slug } = await findCompany(db, data.companySlug);
      const group = await findGroup(db, data.branchId);
      const code = await writeCode(db, group, slug, { ...ctx, signOutAll: data.signOutAll === true });
      result = { branchId: group.chosen.id, name: s(group.chosen.data.branchName), code: formatCode(code) };
      break;
    }
    case "createMissing": result = await createMissing(db, data, ctx); break;
    case "show": result = await show(db, data, ctx); break;
    case "disable": result = await disable(db, data, ctx); break;
    case "disableAll": result = await disableAll(db, data, ctx); break;
    case "setDefaultChain": result = await setDefaultChain(db, data, ctx); break;
    default: throw new HttpsError("invalid-argument", "Unknown action.");
  }
  // Who did what, never the code itself.
  logger.info("rep branch codes", {
    event: "rep_branch_code", action: data.action, by,
    branchId: cleanId(data.branchId) || null, chainId: cleanId(data.chainId) || null,
    companySlug: cleanSlug(data.companySlug) || null,
    signOutAll: data.signOutAll === true,
    ...(data.action === "disableAll" ? result : {}),
  });
  return result;
}

module.exports = {
  ACCESS, LINKS, VIEWS, CONFIG, CONFIG_ID, UID_MAX, IP_MAX, IP_DAY_MAX,
  cleanId, normalizeCode, ipBucket, branchGroups, groupOf, branchLabels, branchView, codeGroupKey,
  readBranches, readChains,
  repSignInDirectoryHandler, repAccessHandler, setRepBranchCodeHandler,
};
