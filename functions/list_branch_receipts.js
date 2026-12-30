const { HttpsError } = require("firebase-functions/v2/https");
const { consumeRateLimit, clientKey, RateLimitError } = require("./rate_limit");
const { withCampaignContent, CampaignContentUnavailable } = require("./campaign_content");
const { hydrateEventProductSets, ProductSetUnavailable } = require("./product_set");
const { countedItems } = require("./campaign_eligibility");

/**
 * listBranchReceipts (callable, Admin SDK): a field rep's branch history for
 * one campaign, independent of the anonymous uid (which changes with a new
 * device, private tab or cleared storage). Firestore rules are unchanged:
 * anonymous clients still only read their own docs; this returns a minimal,
 * non-personal projection (no images, no customer name, masked phone).
 *
 * Access: App Check + signed-in caller, campaign must be active and open to
 * promoters, and the branch must be one of the campaign's branches.
 *
 * TAG-382: with [receiptId] it returns only the campaign's items on that one
 * receipt, {items: [{name, barcode, quantity, price, total}]}, or items: null
 * when none were saved with it.
 */
const MAX_RESULTS = 300;
/** Unordered reads, only while an index is missing. */
const FALLBACK_LIMIT = 500;
/** Every status a receipt is saved with (the WhatsApp webhook adds the last). */
const RECEIPT_STATUSES = ["accepted", "rejected", "pending_review"];
/** TAG-215: what projectReceipt reads; never the photo saved in some receipts. */
const RECEIPT_FIELDS = [
  "campaignId", "companySlug", "receipt_number", "receipt_date", "timestamp", "branch_detected", "branch_id",
  "store_chain_detected", "status", "is_valid", "claim_status", "game_played", "target_company_total",
  "total_value", "matched_reward_value", "prize_won", "rejection_reason", "unfulfilled_conditions",
  "customerPhone", "submittedByUid",
];

function str(v, max) {
  if (v == null) return null;
  const s = String(v).trim();
  return s && s !== "null" ? s.slice(0, max) : null;
}

function toIso(v) {
  if (!v) return null;
  if (typeof v.toDate === "function") return v.toDate().toISOString();
  if (v instanceof Date) return v.toISOString();
  return null;
}

function num(v) {
  const n = Number(v);
  return Number.isFinite(n) ? n : null;
}

function maskPhone(v) {
  const s = String(v == null ? "" : v).replace(/\D/g, "");
  if (s.length < 4) return null;
  return `${"*".repeat(Math.max(0, s.length - 3))}${s.slice(-3)}`;
}

function normBranch(s) {
  return String(s == null ? "" : s).trim().toLowerCase();
}

/** Resolves {branchId, branchName} against the event's own branch list. */
function resolveEventBranch(ev, branchName, branchId) {
  const names = Array.isArray(ev.branchNames) ? ev.branchNames.map((b) => String(b || "").trim()) : [];
  const ids = Array.isArray(ev.branchIds) ? ev.branchIds.map((b) => String(b || "").trim()) : [];
  let idx = -1;
  if (branchName) idx = names.findIndex((n) => normBranch(n) === normBranch(branchName));
  if (idx < 0 && branchId) idx = ids.findIndex((i) => normBranch(i) === normBranch(branchId));
  const allBranches = ev.isAllBranches === true || (names.length === 0 && ids.length === 0);
  if (idx < 0 && !allBranches) return null;
  const name = idx >= 0 && names[idx] ? names[idx] : (branchName || null);
  const id = (idx >= 0 && names.length === ids.length && ids[idx]) ? ids[idx] : (branchId || null);
  if (!name && !id) return null;
  return { branchName: name, branchId: id };
}

function projectReceipt(id, d, callerUid) {
  const unfulfilled = Array.isArray(d.unfulfilled_conditions)
    ? d.unfulfilled_conditions.slice(0, 5).map((c) => str(c, 200)).filter(Boolean) : [];
  return {
    id,
    campaignId: str(d.campaignId, 128),
    companySlug: str(d.companySlug, 128),
    receipt_number: str(d.receipt_number, 80),
    receipt_date: str(d.receipt_date, 40),
    timestamp: toIso(d.timestamp),
    branch_detected: str(d.branch_detected, 160),
    branch_id: str(d.branch_id, 128),
    store_chain_detected: str(d.store_chain_detected, 160),
    status: str(d.status, 32),
    is_valid: d.is_valid === true ? true : (d.is_valid === false ? false : null),
    claim_status: str(d.claim_status, 32),
    game_played: d.game_played === true,
    target_company_total: num(d.target_company_total),
    total_value: num(d.total_value),
    matched_reward_value: str(d.matched_reward_value, 160),
    prize_won: str(d.prize_won, 160),
    rejection_reason: str(d.rejection_reason, 300),
    unfulfilled_conditions: unfulfilled,
    customer_phone_masked: maskPhone(d.customerPhone),
    same_session: !!callerUid && d.submittedByUid === callerUid,
  };
}

/** A company portal reads its own company's campaigns; a campaign user only their campaign. */
function assertPartnerCampaign(token, campaignId, ev) {
  const slug = str(ev.companySlug, 128);
  const locked = str(token.lockedEventId, 128);
  if (slug && normBranch(token.companySlug) === normBranch(slug) && (!locked || locked === campaignId)) return;
  throw new HttpsError("permission-denied", "Campaign belongs to another company.");
}

/** A page cursor: an ISO date, or null. */
function dateOf(v) {
  if (typeof v !== "string" || v.length > 40) return null;
  const d = new Date(v);
  return Number.isNaN(d.getTime()) ? null : d;
}

/** Firestore's FAILED_PRECONDITION: the query has no index (yet). */
function isMissingIndex(e) {
  return !!e && (e.code === 9 || e.code === "failed-precondition");
}

/**
 * The newest receipts of one campaign in one branch. The caller's right to the
 * branch is checked before this. [branch] = { ids: Set, names: Set }: every id
 * and every name is asked for. Each query brings its newest [limit] + 1.
 * Returns the queries' docs and whether each came in order (no missing index).
 */
async function readBranchReceipts({ db, campaignId, branch, limit, before = null, since = null, fields = RECEIPT_FIELDS }) {
  const newest = (query) => {
    let q = query;
    if (since) q = q.where("timestamp", ">=", since);
    // The page's cursor has lost the microseconds: that receipt is sent again.
    if (before) q = q.where("timestamp", "<", new Date(before.getTime() + 1));
    return q.orderBy("timestamp", "desc").limit(limit + 1).select(...fields).get();
  };
  const base = db.collection("receipts_transactions").where("campaignId", "==", campaignId);
  const queries = [];
  for (const id of branch.ids) {
    const q = base.where("branch_id", "==", id);
    queries.push([q, q]);
  }
  for (const name of branch.names) {
    // Every stored receipt has one of these statuses, and the index is
    // (campaignId, branch_detected, status, timestamp).
    const q = base.where("branch_detected", "==", name);
    queries.push([q.where("status", "in", RECEIPT_STATUSES), q]);
  }
  let complete = true;
  const lists = await Promise.all(queries.map(async ([ordered, plain]) => {
    try {
      return (await newest(ordered)).docs;
    } catch (e) {
      if (!isMissingIndex(e)) throw e;
      console.error("listBranchReceipts: index missing, unordered read", e.message);
      complete = false;
      return (await plain.limit(FALLBACK_LIMIT).select(...fields).get()).docs;
    }
  }));
  return { lists, complete };
}

/** TAG-382: what one receipt's items need, and nothing about the customer. */
const ITEM_FIELDS = ["campaignId", "branch_id", "branch_detected", "extracted_products"];
const MAX_ITEMS = 200;

/** A receipt document id, or null. */
function receiptIdOf(v) {
  const id = typeof v === "string" ? v.trim() : "";
  return id && id.length <= 400 && !id.includes("/") && !/^(\.{1,2}|__.*__)$/.test(id) ? id : null;
}

/**
 * TAG-382: the campaign's items on one receipt of [branch] (the caller's right
 * to the branch is checked before this). A receipt the branch's list would not
 * show is answered as if it did not exist.
 */
async function receiptItems({ db, campaignId, ev, branch, snap }) {
  const d = snap.exists ? snap.data() || {} : {};
  const inBranch = (!!branch.branchId && d.branch_id === branch.branchId)
    || (!!branch.branchName && d.branch_detected === branch.branchName);
  if (d.campaignId !== campaignId || !inBranch) throw new HttpsError("not-found", "Receipt not found.");
  if (!Array.isArray(d.extracted_products)) return { items: null };
  let event;
  try {
    const full = await withCampaignContent(db, campaignId, ev, { prompt: false });
    event = await hydrateEventProductSets(db, campaignId, full, d.extracted_products);
  } catch (e) {
    if (!(e instanceof CampaignContentUnavailable || e instanceof ProductSetUnavailable)) throw e;
    console.error("listBranchReceipts: campaign products unavailable", e.message);
    throw new HttpsError("unavailable", "Campaign products could not be read.");
  }
  return {
    items: countedItems({ event, receipt: d }).slice(0, MAX_ITEMS)
      .map((i) => ({ ...i, name: i.name.slice(0, 200), barcode: i.barcode.slice(0, 40) })),
  };
}

const setOf = (v) => new Set(v ? [v] : []);

async function listBranchReceiptsHandler(db, request) {
  if (!request.app) {
    throw new HttpsError("failed-precondition", "App Check token is required.");
  }
  if (!request.auth || !request.auth.uid) {
    throw new HttpsError("unauthenticated", "Sign-in is required.");
  }
  const data = request.data || {};
  const campaignId = typeof data.campaignId === "string" ? data.campaignId.trim() : "";
  const branchName = typeof data.branchName === "string" ? data.branchName.trim() : "";
  const branchId = typeof data.branchId === "string" ? data.branchId.trim() : "";
  if (!campaignId || campaignId.length > 128 || branchName.length > 200 || branchId.length > 128
      || (!branchName && !branchId)) {
    throw new HttpsError("invalid-argument", "campaignId and branch are required.");
  }

  const oneReceipt = data.receiptId !== undefined && data.receiptId !== null;
  const receiptId = oneReceipt ? receiptIdOf(data.receiptId) : null;
  if (oneReceipt && !receiptId) throw new HttpsError("invalid-argument", "receiptId is not valid.");

  const withinLimit = consumeRateLimit({
    db,
    scope: oneReceipt ? "branchReceiptItems" : "branchReceipts",
    key: clientKey({ uid: request.auth.uid, rawRequest: request.rawRequest }),
  }).catch((err) => {
    if (err instanceof RateLimitError) throw new HttpsError("resource-exhausted", err.message);
    throw new HttpsError("unavailable", "Rate limit check unavailable.");
  });
  const eventRef = db.collection("events").doc(campaignId);
  let evSnap;
  let receiptSnap = null;
  if (oneReceipt) {
    // Someone is waiting on an open card, and Firestore is far from here: the
    // reads go together, and nothing is answered before the checks below.
    [, evSnap, [receiptSnap]] = await Promise.all([
      withinLimit,
      eventRef.get(),
      db.getAll(db.collection("receipts_transactions").doc(receiptId), { fieldMask: ITEM_FIELDS }),
    ]);
  } else {
    await withinLimit;
    evSnap = await eventRef.get();
  }
  if (!evSnap.exists) throw new HttpsError("not-found", "Campaign not found.");
  const ev = evSnap.data() || {};
  const token = request.auth.token || {};
  if (token.role === "partner") assertPartnerCampaign(token, campaignId, ev);
  const promoterOpen = ev.isActive === true && ev.isPromoterActive !== false;
  if (!promoterOpen) throw new HttpsError("permission-denied", "Campaign is not open to reps.");

  const branch = resolveEventBranch(ev, branchName, branchId);
  if (!branch) throw new HttpsError("permission-denied", "Branch is not part of this campaign.");

  if (oneReceipt) return receiptItems({ db, campaignId, ev, branch, snap: receiptSnap });

  // TAG-219: newest first before the limit; without the order a busy branch
  // lost its newest receipts. A page is [before] (older ones, for «المزيد»)
  // or [since] (the refresh); older app versions send neither.
  const limit = Math.min(MAX_RESULTS, Math.max(1, Math.floor(Number(data.limit)) || MAX_RESULTS));
  const before = dateOf(data.before);
  const since = dateOf(data.since);
  const { lists, complete } = await readBranchReceipts({
    db, campaignId, limit, before, since, branch: { ids: setOf(branch.branchId), names: setOf(branch.branchName) },
  });
  const byId = new Map();
  for (const docs of lists) {
    for (const doc of docs) {
      if (!byId.has(doc.id)) byId.set(doc.id, projectReceipt(doc.id, doc.data() || {}, request.auth.uid));
    }
  }
  const sorted = [...byId.values()]
    .sort((a, b) => String(b.timestamp || "").localeCompare(String(a.timestamp || "")));
  const receipts = sorted.slice(0, complete ? limit : MAX_RESULTS);
  return {
    branchName: branch.branchName,
    branchId: branch.branchId,
    receipts,
    // Left out after an unordered read: the page then keeps this list as it is.
    ...(complete ? { hasMore: sorted.length > limit } : {}),
    otherSessionCount: receipts.filter((r) => !r.same_session).length,
  };
}

module.exports = {
  RECEIPT_FIELDS, listBranchReceiptsHandler, readBranchReceipts, assertPartnerCampaign, resolveEventBranch,
  projectReceipt, maskPhone, dateOf, setOf,
};
