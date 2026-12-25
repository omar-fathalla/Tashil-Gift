"use strict";

/**
 * TAG-165: one paper receipt, two numbers.
 *
 * Fathalla prints `trans/pos/store/ddmmyy` (18/13/250/211226) under the
 * barcode and `Trans:18` next to it. The scan sometimes returns only the
 * short one, so the same paper became two documents and was paid twice.
 *
 * A receipt number is one of:
 *   full     trans/pos/store/ddmmyy - names one receipt on its own;
 *   partial  trans/pos/store        - the same number with the day cut off;
 *   short    digits only            - the trans, with no till, store or day.
 *
 * Different forms are linked only for the same campaign, branch and day, and
 * never when both name a till and the tills differ. With no certain branch
 * or day there is no link: a real customer is never refused on a guess.
 *
 * Known limits of the lookup by document id (siblingDocIds). They matter only
 * for a receipt with no claim lock: accepted and not played yet, or claimed
 * before the locks existed. The lock itself uses the parsed number, so it
 * covers every form below.
 *   - tills above MAX_POS, zero-padded parts (18/01/250), an 8-digit date or
 *     "-" separators are not looked up;
 *   - a short number does not look up `partial` ones (a partial does look up
 *     the short and the full);
 *   - a branch id that does not end with the store code has no store, so a
 *     short number there finds only the lock.
 */
const { HttpsError } = require("firebase-functions/v2/https");
const { campaignWindow, receiptDayCandidates, westernDigits } = require("./campaign_eligibility");
const {
  componentReceiptNumbers, storedComponents, deterministicDocId, isRedeemed,
} = require("./receipt_duplicate_check");

const LOCKS = "receipt_claim_locks";
const DUPLICATE_RECEIPT = "duplicate_receipt";
const DUPLICATE_RECEIPT_MESSAGE = "الفاتورة دي اتصرفت قبل كده برقم تاني لنفس البون، ومفيش هدية تانية عليها.";
/** Tills looked up by id when only the trans is known. */
const MAX_POS = 60;
/** Most receipt documents one lookup reads, whatever the upload holds. */
const MAX_SIBLING_READS = 300;
const MAX_LINES = 80;

const trimZeros = (s) => s.replace(/^0+(?=\d)/, "");

/** {kind, trans, pos?, store?, day?} or null when the number has another shape. */
function parseReceiptNumber(raw) {
  const s = westernDigits(raw).replace(/\s+/g, "");
  if (/^\d{1,6}$/.test(s)) return { kind: "short", trans: trimZeros(s) };
  const part = /^(\d{1,6})[/\\-](\d{1,3})[/\\-](\d{1,6})$/.exec(s);
  if (part) return { kind: "partial", trans: trimZeros(part[1]), pos: trimZeros(part[2]), store: trimZeros(part[3]) };
  const m = /^(\d{1,6})[/\\-](\d{1,3})[/\\-](\d{1,6})[/\\-](\d{2})(\d{2})(\d{2}|20\d{2})$/.exec(s);
  if (!m) return null;
  const year = m[6].length === 2 ? `20${m[6]}` : m[6];
  // Day first, as printed; an impossible day is not this format.
  const days = receiptDayCandidates(`${year}/${m[5]}/${m[4]}`);
  if (days.length !== 1) return null;
  return { kind: "full", trans: trimZeros(m[1]), pos: trimZeros(m[2]), store: trimZeros(m[3]), day: days[0] };
}

/** Branch ids named by the campaign: its own list and its stock rows. */
function campaignBranchIds(event) {
  const rows = Array.isArray(event && event.allocatedPrizes) ? event.allocatedPrizes : [];
  const all = (Array.isArray(event && event.branchIds) ? event.branchIds : [])
    .concat(rows.map((p) => p && p.branchId));
  return [...new Set(all.map((id) => String(id || "").trim()).filter(Boolean))];
}

/** The campaign branch id that ends with the printed store code, or "". */
function branchIdOfStore(event, store) {
  const ids = campaignBranchIds(event).filter((id) => storeOfBranchId(id) === store);
  return ids.length === 1 ? ids[0] : "";
}

/** False only when the campaign lists its branches by id and this is not one of them. */
function campaignMayUseBranch(event, branch) {
  const ids = campaignBranchIds(event);
  return (event && event.isAllBranches === true) || !ids.length || ids.includes(branch);
}

/** `fathalla_250` -> `250`; "" when the id does not end with a store code. */
function storeOfBranchId(branchId) {
  const m = /(?:^|_)(\d{1,6})$/.exec(String(branchId || "").trim());
  return m ? trimZeros(m[1]) : "";
}

/**
 * The one purchase day of a printed date, or "". 05/12/26 can be read two
 * ways: only days inside the campaign count, and day-first (Egypt) wins.
 */
function dayOfPrintedDate(raw, event) {
  const days = receiptDayCandidates(raw);
  const w = campaignWindow(event);
  const inside = (list) => list.filter((d) =>
    (w.firstKey == null || d >= w.firstKey) && (w.lastKey == null || d <= w.lastKey))[0] || "";
  if (inside(days) || w.firstKey == null) return inside(days);
  // A year misread before the campaign: the claim accepts the campaign's year
  // (purchaseDateVerdict), so the same day is used here.
  const year = Math.floor(w.firstKey / 10000);
  return inside(days.filter((d) => d < w.firstKey).map((d) => year * 10000 + (d % 10000)));
}

/**
 * Identity of every physical number in an upload. `branchId` and
 * `receiptDate` are the receipt's own; what the number itself says wins.
 */
function receiptIdentities({ event, campaignId, numbers, branchId, receiptDate }) {
  const out = [];
  for (const n of numbers) {
    const p = parseReceiptNumber(n);
    if (!p) continue;
    const branch = (p.store && branchIdOfStore(event, p.store)) || String(branchId || "").trim();
    const day = p.day || dayOfPrintedDate(receiptDate, event);
    if (!branch || !day) continue;
    const clean = (v) => String(v).trim().replace(/[/\\?%*:|"<>\s.]/g, "-");
    const lockId = `${clean(campaignId)}_${clean(branch)}_${day}_${p.trans}`;
    out.push({ ...p, branch, day, lockId });
  }
  return out;
}

/** Identities of a stored receipt document. */
function identitiesOfDoc(event, campaignId, d) {
  return receiptIdentities({
    event, campaignId, numbers: storedComponents(d), branchId: d && d.branch_id, receiptDate: d && d.receipt_date,
  });
}

/** Whether two identities under the same lock can be the same paper. */
function linked(a, b) {
  if (a.lockId !== b.lockId) return false;
  if (a.pos && b.pos) return a.pos === b.pos;
  // Two short numbers: the exact-number checks own that case.
  return !!(a.pos || b.pos);
}

function linesOf(d) {
  return (Array.isArray(d && d.extracted_products) ? d.extracted_products : []).slice(0, MAX_LINES)
    .map((l) => ({
      barcode: String((l && l.barcode) || "").trim(),
      net: Math.round((Number(l && l.price) || 0) * (Number(l && l.quantity) || 1) * 100),
    }))
    .filter((l) => l.barcode || l.net > 0);
}

/**
 * True only when the two reads cannot be one paper: a different company
 * total AND fewer than half of the lines in common (same barcode or same
 * amount). A short number does not say which till printed it, so trans 18 of
 * till 1 and trans 18 of till 13 meet here. Missing data is never "different".
 */
function clearlyDifferent(a, b) {
  const total = (d) => {
    const v = d && (d.target_company_total != null ? d.target_company_total : d.total_value);
    const n = v == null || v === "" ? NaN : Number(v);
    return Number.isFinite(n) && n > 0 ? n : null;
  };
  const ta = total(a);
  const tb = total(b);
  if (ta == null || tb == null || Math.abs(ta - tb) <= 1) return false;
  const la = linesOf(a);
  const lb = linesOf(b);
  if (!la.length || !lb.length) return false;
  const [few, many] = la.length <= lb.length ? [la, lb] : [lb, la];
  const left = many.slice();
  let shared = 0;
  for (const l of few) {
    const i = left.findIndex((m) => (l.barcode && l.barcode === m.barcode) || (l.net > 0 && l.net === m.net));
    if (i === -1) continue;
    left.splice(i, 1);
    shared++;
  }
  return shared * 2 < few.length;
}

/** Document ids where the other forms of this number would be stored, lowest till first. */
function siblingDocIds(campaignId, id) {
  const store = id.store || storeOfBranchId(id.branch);
  const two = (n) => String(n).padStart(2, "0");
  const date = two(id.day % 100) + two(Math.floor(id.day / 100) % 100) + two(Math.floor(id.day / 10000) % 100);
  const full = (pos) => `${id.trans}/${pos}/${store}/${date}`;
  let numbers = [];
  if (id.pos) numbers = [id.trans, ...(store ? [full(id.pos), `${id.trans}/${id.pos}/${store}`] : [])];
  else if (store) numbers = Array.from({ length: MAX_POS }, (_, i) => full(i + 1));
  return numbers.map((n) => deterministicDocId(campaignId, n));
}

/** At most `max` ids, taken in turn from each list so no number is starved. */
function takeInTurn(lists, max) {
  const out = new Set();
  const longest = Math.max(0, ...lists.map((l) => l.length));
  for (let i = 0; i < longest; i++) {
    for (const list of lists) {
      if (out.size >= max) return out;
      if (i < list.length) out.add(list[i]);
    }
  }
  return out;
}

/**
 * Other stored receipts that are the same paper as this one, first match
 * first. `getAll(refs)` reads documents (plain or inside a transaction).
 * Looks at the claim lock and at the documents themselves: the lock exists
 * only after a claim, the documents also cover a receipt accepted but not
 * played yet and receipts claimed before the locks existed. Two reads round
 * trips, at most `maxReads` receipts plus the ones named by the locks.
 */
async function findSamePaper({
  db, getAll, event, campaignId, receiptId, receipt, identities, accept, maxReads = MAX_SIBLING_READS,
}) {
  if (!identities.length) return { locks: [], hit: null };
  const receipts = db.collection("receipts_transactions");
  const lockIds = [...new Set(identities.map((i) => i.lockId))];
  const lockSnaps = await getAll(lockIds.map((id) => db.collection(LOCKS).doc(id)));
  const locks = lockSnaps.map((s, i) => ({
    id: lockIds[i], receipts: (s.exists && (s.data() || {}).receipts) || {},
  }));
  const ids = new Set(locks.flatMap((lock) => Object.keys(lock.receipts)));
  takeInTurn(identities.map((i) => siblingDocIds(campaignId, i)), maxReads).forEach((id) => ids.add(id));
  ids.delete(receiptId);
  if (!ids.size) return { locks, hit: null };
  const snaps = await getAll([...ids].map((id) => receipts.doc(id)));
  for (const snap of snaps) {
    if (!snap.exists) continue;
    const d = snap.data() || {};
    if (String(d.campaignId || d.event_id || "") !== campaignId || !accept(d)) continue;
    const others = identitiesOfDoc(event, campaignId, d);
    const pairs = identities.flatMap((a) => others.filter((b) => linked(a, b)).map((b) => [a, b]));
    if (!pairs.length) continue;
    // Same till on both numbers is certain; a missing till is not.
    const certain = pairs.some(([a, b]) => a.pos && b.pos);
    if (!certain && clearlyDifferent(receipt, d)) continue;
    return { locks, hit: { id: snap.id, data: d, certain } };
  }
  return { locks, hit: null };
}

/**
 * Claim-side guard, called inside the claim transaction before any write.
 * Returns the lock writes to make with the claim. A receipt that already
 * started its own claim keeps its remaining rounds. Staff are recorded but
 * not refused, like the already-claimed check.
 */
async function guardClaim({ db, tx, event, eventId, receiptId, receipt, staff, claimed }) {
  const identities = identitiesOfDoc(event, eventId, receipt);
  if (!identities.length) return [];
  const { locks, hit } = await findSamePaper({
    db, event, campaignId: eventId, receiptId, receipt, identities, accept: claimed,
    getAll: (refs) => (tx.getAll ? tx.getAll(...refs) : Promise.all(refs.map((r) => tx.get(r)))),
  });
  if (hit && !staff) {
    throw new HttpsError("failed-precondition", DUPLICATE_RECEIPT_MESSAGE, { reason: DUPLICATE_RECEIPT, certain: hit.certain });
  }
  return locks.map((lock) => {
    const own = identities.find((i) => i.lockId === lock.id);
    return {
      ref: db.collection(LOCKS).doc(lock.id),
      data: {
        campaignId: eventId, branch: own.branch, day: own.day, trans: own.trans,
        receipts: { ...lock.receipts, [receiptId]: { kind: own.kind, ...(own.pos ? { pos: own.pos } : {}) } },
      },
    };
  });
}

/** Check-side lookup (no transaction): an accepted or claimed twin, or null. */
async function findAcceptedTwin({
  db, event, campaignId, receiptNumber, branchId, receiptDate, lines, total, maxReads,
}) {
  const identities = receiptIdentities({
    event, campaignId, numbers: componentReceiptNumbers(receiptNumber), branchId, receiptDate,
  }).filter((i) => campaignMayUseBranch(event, i.branch));
  const { hit } = await findSamePaper({
    db, event, campaignId, receiptId: deterministicDocId(campaignId, receiptNumber),
    receipt: { extracted_products: lines, target_company_total: total },
    identities, accept: isRedeemed, maxReads, getAll: (refs) => db.getAll(...refs),
  });
  return hit;
}

module.exports = {
  LOCKS, DUPLICATE_RECEIPT, DUPLICATE_RECEIPT_MESSAGE,
  parseReceiptNumber, receiptIdentities, clearlyDifferent,
  guardClaim, findAcceptedTwin,
};
