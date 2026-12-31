/**
 * TAG-323: marketingView, everything a branch marketing user sees: the
 * campaigns of their own branch, whatever the company or the agency, with the
 * branch's receipts, gifts and stock. Read only.
 *
 * The user has no access to Firestore or Storage at all, so this file is the
 * whole permission. Every call reads portal_people/{uid} again: a stopped
 * account, a changed branch or a new password works from the next call.
 *
 * One branch may have more than one doc in `branches`. A campaign, a receipt
 * and a stock row are matched with all the ids of the branch, and by whole
 * name only when they carry no id. A receipt that belongs to no known branch
 * is shown to nobody here; it stays on the company's pages.
 *
 * Never in an answer: a receipt photo, a customer's name, a whole phone number.
 */
const { HttpsError } = require("firebase-functions/v2/https");
const { Timestamp } = require("firebase-admin/firestore");
const { softRateLimit, clientKey, RateLimitError } = require("./rate_limit");
const { PEOPLE, isMarketing, isManager, credVersion } = require("./portal_people");
const { cleanId, branchGroups, groupOf, branchView, readBranches, readChains } = require("./rep_access");
const { isCampaignRunning } = require("./public_company_slugs");
const { isCampaignEnded, cairoDayKey, toMillis } = require("./campaign_eligibility");
const { RECEIPT_FIELDS, readBranchReceipts, projectReceipt, dateOf } = require("./list_branch_receipts");
const { readBranchSpend, cairoDayRange, giftsOf } = require("./branch_gift_spend");
const { readUsed, takeUsedOff } = require("./stock_used");
const { sameName } = require("./daily_summary");

const DAY_MS = 24 * 3600 * 1000;
/** How long a campaign stays in the list after its last day. */
const ENDED_DAYS = 30;
const PAGE = 50;
const MAX_PAGE = 100;
/** The receipt on the edge of a page is sent twice, so a page needs room to move on. */
const MIN_PAGE = 10;
const MAX_ITEMS = 80;
/** Branches change rarely and every call needs them all. */
const BRANCHES_MS = process.env.FUNCTIONS_EMULATOR === "true" ? 0 : 5 * 60 * 1000;

const EVENT_FIELDS = [
  "isActive", "isPromoterActive", "companySlug", "targetCompany", "eventName", "agencyName", "startDate", "endDate",
  "retailChainId", "branchIds", "branchNames", "isAllBranches",
];

const s = (v) => (v === undefined || v === null ? "" : String(v)).trim();
const lower = (v) => s(v).toLowerCase();
const list = (v) => (Array.isArray(v) ? v : []);
const iso = (v) => {
  const ms = toMillis(v);
  return ms == null ? null : new Date(ms).toISOString();
};
const denied = (reason) => new HttpsError("permission-denied", "Not allowed.", { reason });

// -------------------------------------------------------------- the caller

/**
 * The person behind this session, as stored now, read together with the call
 * counters (one round trip, like branchGiftSpend). Any doubt is a refusal.
 */
async function readMarketing(db, { auth, rawRequest }) {
  const token = (auth && auth.token) || {};
  if (!auth || !auth.uid) throw new HttpsError("unauthenticated", "Sign-in is required.");
  const provider = token.firebase && token.firebase.sign_in_provider;
  if (provider === "anonymous" || token.role !== "marketing" || token.personId !== auth.uid) throw denied("not_marketing");
  const limit = softRateLimit({ db, scope: "marketingView", key: clientKey({ uid: auth.uid, rawRequest }) });
  const [snap, ...counters] = await db.getAll(db.collection(PEOPLE).doc(auth.uid), ...limit.refs);
  try {
    limit.check(counters);
  } catch (err) {
    if (!(err instanceof RateLimitError)) throw err;
    throw new HttpsError("resource-exhausted", "Too many requests.", { reason: "throttled", retryAfterSec: err.retryAfterSec });
  }
  const person = snap.exists ? snap.data() || {} : null;
  if (!isMarketing(person) || person.status !== "approved" || credVersion(person) !== token.credVersion) {
    throw denied("session_ended");
  }
  const counted = limit.add().catch((err) => console.error("marketing_view_count_failed", err.code));
  return { person, counted };
}

const branchCache = new WeakMap();
/** The kept copy serves only while it knows one of [wantedIds]; a branch it has not seen is read again. */
async function readDirectory(db, wantedIds, { all = false } = {}) {
  const hit = branchCache.get(db);
  if (hit && Date.now() - hit.at < BRANCHES_MS && wantedIds[all ? "every" : "some"]((id) => groupOf(hit.groups, id))) return hit;
  const [branches, chains] = await Promise.all([readBranches(db), readChains(db)]);
  const byId = new Map(branches.map((b) => [b.id, s(b.data.branchName)]));
  const groups = branchGroups(branches).map((g) => ({
    ...g, chainId: lower(g.chosen.data.retailChainId), names: [...new Set(g.ids.map((id) => byId.get(id)).filter(Boolean))],
  }));
  const fresh = { chains, groups, at: Date.now() };
  branchCache.set(db, fresh);
  return fresh;
}

// ---------------------------------------------- the branch inside a campaign

/** The campaign lists its branches: then only those, whatever chain it names. */
const listsBranches = (ev) => ev.isAllBranches !== true && [...list(ev.branchIds), ...list(ev.branchNames)].some((x) => s(x));
const chainsOf = (ev) => s(ev.retailChainId).split(/[,،]/).map(lower).filter(Boolean);

/**
 * Whether the campaign runs in the branch of [group]. A listed id decides; a
 * listed name counts only when its own id is missing or no longer a branch.
 */
function runsIn(ev, group, { groups }) {
  const chains = chainsOf(ev);
  const inChain = !chains.length || chains.includes(group.chainId);
  if (!listsBranches(ev)) return inChain;
  const mine = new Set(group.ids.map(lower));
  const ids = list(ev.branchIds).map(s);
  if (ids.some((id) => mine.has(lower(id)))) return true;
  const names = list(ev.branchNames).map(s);
  const paired = ids.length === names.length;
  if (!inChain || (!paired && ids.some(Boolean))) return false;
  const own = new Set(group.names.map(lower));
  return names.some((name, i) => own.has(lower(name)) && !(paired && ids[i] && groupOf(groups, ids[i])));
}

/**
 * The branch as { ids, names } for this campaign's receipts. A name that
 * another branch of the same campaign has too says nothing, so it is left out.
 */
function branchIn(ev, group, directory) {
  const names = new Set(group.names);
  const ids = list(ev.branchIds).map(s);
  const written = list(ev.branchNames).map(s);
  if (ids.length === written.length) ids.forEach((id, i) => { if (group.ids.includes(id) && written[i]) names.add(written[i]); });
  for (const other of directory.groups) {
    if (other === group) continue;
    const shared = other.names.filter((n) => names.has(n));
    if (shared.length && runsIn(ev, other, directory)) shared.forEach((n) => names.delete(n));
  }
  return { ids: new Set(group.ids), names };
}

/** For a receipt found by its name: it is the branch's unless its id says another one. */
const isOf = (d, branch) => {
  const id = s(d.branch_id);
  return id ? branch.ids.has(id) : branch.names.has(s(d.branch_detected));
};

// --------------------------------------------------------------- campaigns

/** running | stopped (before its last day is over) | ended. */
function stateOf(ev, now) {
  if (isCampaignEnded(ev, now)) return "ended";
  return ev.isActive === true && isCampaignRunning(ev) ? "running" : "stopped";
}

const oldest = (now) => now - ENDED_DAYS * DAY_MS;
/** What the list shows; the same campaigns open their receipts and gifts. */
const isShown = (ev, now) => ev.isActive === true
  || (ev.isActive === false && (toMillis(ev.endDate) ?? 0) >= oldest(now));

async function readShownEvents(db, now) {
  const col = db.collection("events");
  const [active, over] = await Promise.all([
    col.where("isActive", "==", true).select(...EVENT_FIELDS).get(),
    col.where("isActive", "==", false).where("endDate", ">=", Timestamp.fromMillis(oldest(now))).select(...EVENT_FIELDS).get(),
  ]);
  const events = new Map([...active.docs, ...over.docs].map((d) => [d.id, d.data() || {}]));
  return [...events].map(([id, data]) => ({ id, data }));
}

/**
 * The branch's stock in one campaign with the waiting counts taken off, or
 * null when the campaign tracks none. [shared]: one stock for every branch.
 */
async function readBalance(db, campaignId, ev, group, directory) {
  const ref = db.collection("events").doc(campaignId);
  const rows = await db.runTransaction(async (tx) => {
    const [[event], used] = await Promise.all([
      tx.getAll(ref, { fieldMask: ["allocatedPrizes"] }), readUsed(db, tx, campaignId),
    ]);
    return takeUsedOff(list((event.data() || {}).allocatedPrizes), used).rows;
  }, { readOnly: true });
  const all = rows.filter((r) => r && typeof r === "object");
  if (!all.length) return null;
  const general = (r) => !s(r.branchId) && !s(r.branchName);
  const shared = all.every(general);
  const { ids, names } = branchIn(ev, group, directory);
  const mine = shared ? all : all.filter((r) => !general(r)
    && (s(r.branchId) ? ids.has(s(r.branchId)) : [...names].some((n) => sameName(n, r.branchName))));
  return {
    shared,
    gifts: mine.map((r) => ({
      giftId: s(r.giftId),
      name: s(r.name),
      isVoucher: lower(r.giftType) === "voucher",
      unitValue: Number(r.unitValue) || 0,
      allocated: Math.max(0, Number(r.allocatedQuantity) || 0),
      left: Math.max(0, Number(r.remainingQuantity) || 0),
    })),
  };
}

const ORDER = { running: 0, stopped: 1, ended: 2 };

async function campaigns(db, { group, directory, now }) {
  const mine = (await readShownEvents(db, now)).filter((e) => runsIn(e.data, group, directory));
  const out = await Promise.all(mine.map(async ({ id, data: ev }) => ({
    id,
    name: s(ev.eventName),
    companySlug: lower(ev.companySlug),
    companyName: s(ev.targetCompany) || lower(ev.companySlug),
    agencyName: s(ev.agencyName),
    state: stateOf(ev, now),
    startDate: iso(ev.startDate),
    endDate: iso(ev.endDate),
    balance: await readBalance(db, id, ev, group, directory),
  })));
  out.sort((a, b) => ORDER[a.state] - ORDER[b.state] || s(b.endDate).localeCompare(s(a.endDate)) || a.name.localeCompare(b.name, "ar"));
  return { branch: branchView(group, directory.groups, directory.chains), campaigns: out };
}

/** One campaign that the list shows for this branch; anything else is the same refusal. */
async function openCampaign(db, data, { group, directory, now }) {
  const id = cleanId(data.campaignId);
  if (!id) throw new HttpsError("invalid-argument", "campaignId is required.");
  const [snap] = await db.getAll(db.collection("events").doc(id), { fieldMask: EVENT_FIELDS });
  const ev = snap.exists ? snap.data() || {} : null;
  if (!ev || !isShown(ev, now) || !runsIn(ev, group, directory)) throw denied("not_in_branch");
  return { id, data: ev };
}

// ---------------------------------------------------------------- receipts

/** Told with every list, so a missing receipt is not taken for a lost one. */
const UNKNOWN_BRANCH_NOTE = "unknown_branch_receipts_not_shown";

async function receipts(db, ctx) {
  const { data, group, directory, now } = ctx;
  const limit = Math.min(MAX_PAGE, Math.max(MIN_PAGE, Math.floor(Number(data.limit)) || PAGE));
  const before = dateOf(data.before);
  if (data.before && !before) throw new HttpsError("invalid-argument", "before is not a date.");
  // TAG-394: the first moment of the day the app shows. Older apps do not send it.
  const since = dateOf(data.since);
  if (data.since && !since) throw new HttpsError("invalid-argument", "since is not a date.");
  const events = data.campaignId
    ? [await openCampaign(db, data, ctx)]
    : (await readShownEvents(db, now)).filter((e) => runsIn(e.data, group, directory));

  const found = new Map();
  // A query that has more was read down to its last receipt only: below the
  // newest of those points the page would have holes.
  let floor = 0;
  await Promise.all(events.map(async ({ id: campaignId, data: ev }) => {
    const branch = branchIn(ev, group, directory);
    const { lists, complete } = await readBranchReceipts({ db, campaignId, branch, limit, before, since });
    if (!complete) throw new HttpsError("unavailable", "Receipts could not be read in order.");
    for (const docs of lists) {
      if (docs.length > limit) floor = Math.max(floor, toMillis(docs[docs.length - 1].get("timestamp")) ?? 0);
      for (const doc of docs) {
        const d = doc.data() || {};
        if (isOf(d, branch)) found.set(doc.id, d);
      }
    }
  }));
  const at = (d) => toMillis(d.timestamp) ?? 0;
  const ready = [...found].filter(([, d]) => at(d) >= floor).sort((a, b) => at(b[1]) - at(a[1]) || (a[0] < b[0] ? 1 : -1));
  const page = ready.slice(0, limit);
  const hasMore = ready.length > limit || floor > 0;
  const next = ready.length > limit ? at(page[page.length - 1][1]) : floor;
  return {
    receipts: page.map(([id, d]) => shown(id, d)),
    hasMore,
    // Send it back as `before`. The receipt on the edge comes again: match by id.
    ...(hasMore ? { nextBefore: new Date(next).toISOString() } : {}),
    note: UNKNOWN_BRANCH_NOTE,
  };
}

function shown(id, d) {
  const { same_session: _, ...out } = projectReceipt(id, d, null);
  return out;
}

const number = (v) => (v === null || v === undefined || !Number.isFinite(Number(v)) ? null : Number(v));

async function receipt(db, ctx) {
  const id = cleanId(ctx.data.receiptId);
  if (!id) throw new HttpsError("invalid-argument", "receiptId is required.");
  const fields = [...RECEIPT_FIELDS, "receipt_time", "extracted_products", "claimed_gifts", "prizes_won"];
  const [snap] = await db.getAll(db.collection("receipts_transactions").doc(id), { fieldMask: fields });
  const d = snap.exists ? snap.data() || {} : null;
  if (!d || !cleanId(d.campaignId)) throw denied("not_in_branch");
  const { data: ev } = await openCampaign(db, { campaignId: d.campaignId }, ctx);
  if (!isOf(d, branchIn(ev, ctx.group, ctx.directory))) throw denied("not_in_branch");
  return {
    receipt: {
      ...shown(id, d),
      receipt_time: s(d.receipt_time) || null,
      items: list(d.extracted_products).slice(0, MAX_ITEMS).filter((p) => p && typeof p === "object").map((p) => ({
        name: s(p.name).slice(0, 200),
        barcode: s(p.barcode).slice(0, 40),
        quantity: number(p.quantity),
        price: number(p.price),
        isTargetCompany: p.isTargetCompany === true,
      })),
      gifts: d.status === "accepted" || d.is_valid === true ? giftsOf(d) : [],
    },
  };
}

// ------------------------------------------------------------------- gifts

async function spend(db, ctx) {
  const { data, group, directory, now } = ctx;
  if (data.period !== "today" && data.period !== "all") throw new HttpsError("invalid-argument", "period is today or all.");
  const { id: campaignId, data: ev } = await openCampaign(db, data, ctx);
  const key = String(cairoDayKey(now));
  const day = `${key.slice(0, 4)}-${key.slice(4, 6)}-${key.slice(6)}`;
  const counter = await readBranchSpend({
    db, campaignId, branch: branchIn(ev, group, directory), range: data.period === "today" ? cairoDayRange(day) : null,
  });
  return { ...counter.result(), ...(data.period === "today" ? { day } : {}), note: UNKNOWN_BRANCH_NOTE };
}

const ACTIONS = { campaigns, receipts, receipt, spend };

async function marketingViewHandler(db, request, { now = Date.now() } = {}) {
  if (!request.app) throw new HttpsError("failed-precondition", "App Check token is required.");
  const { person, counted } = await readMarketing(db, request);
  try {
    return await answer(db, person, request, now);
  } finally {
    await counted;
  }
}

/** Branches each once under the id that is asked with. A deleted one is left out. */
function branchesOf(ids, { groups, chains }) {
  const seen = new Set();
  const out = [];
  for (const id of ids) {
    const group = groupOf(groups, id);
    if (!group || seen.has(group)) continue;
    seen.add(group);
    out.push({ ...branchView(group, groups, chains), id });
  }
  return out;
}

/**
 * The branches of the home branch's chain, home first (TAG-367). Of a home
 * without a chain, or one that is gone, only itself.
 */
function chainBranches(own, directory) {
  const home = groupOf(directory.groups, own[0]);
  if (!home || !home.chainId) return branchesOf(own, directory);
  const mates = directory.groups.filter((g) => g !== home && g.chainId === home.chainId).map((g) => g.chosen.id);
  const [first, ...rest] = branchesOf([own[0], ...mates], directory);
  return [first, ...rest.sort((a, b) => a.name.localeCompare(b.name, "ar"))];
}

async function answer(db, person, request, now) {
  const data = request.data || {};
  const action = Object.prototype.hasOwnProperty.call(ACTIONS, data.action) ? ACTIONS[data.action] : null;
  if (!action) throw new HttpsError("invalid-argument", "Unknown action.");
  const own = list(person.branchIds).map(cleanId).filter(Boolean);
  const manager = isManager(person);
  // The app learns the person's branches from the answer, so its first call
  // names none and gets the first of them.
  const first = data.action === "campaigns" && data.branchId == null;
  const branchId = first ? own[0] : cleanId(data.branchId);
  if (!own.length || !branchId || !(manager || own.includes(branchId))) throw denied("not_your_branch");
  // A manager's branches come from the home branch, so the cache must know it too.
  const directory = await readDirectory(db, manager ? [own[0], branchId] : first ? own : [branchId], { all: manager });
  const branches = manager ? chainBranches(own, directory) : branchesOf(own, directory);
  const group = groupOf(directory.groups, first && branches.length ? branches[0].id : branchId);
  if (!group || (manager && !branches.some((b) => group.ids.includes(b.id)))) throw denied("not_your_branch");
  const result = await action(db, { data, group, directory, now });
  return data.action === "campaigns" ? { ...result, branches, manager } : result;
}

module.exports = { marketingViewHandler, runsIn, branchIn, stateOf, ENDED_DAYS };
