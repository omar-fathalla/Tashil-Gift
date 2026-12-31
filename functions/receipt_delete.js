"use strict";
/**
 * TAG-233: an admin deletes a receipt. The receipt goes and its gifts go back
 * to the branch stock in one transaction.
 *
 * The page used to read the campaign, add the gift and write the whole
 * allocatedPrizes list back, so a gift handed out in between lost its
 * deduction. Here a claim (or a fold of stock_used) that lands in between
 * makes the transaction start over from the new numbers, and a receipt that
 * is already gone returns nothing a second time.
 */
const { HttpsError } = require("firebase-functions/v2/https");
const { FieldValue } = require("firebase-admin/firestore");
const {
  resolvePrizeIndexForDecrement, normalizePrizeText, claimStarted, recordShards,
} = require("./security_functions")._testing;
const { readUsed, takeUsedOff, clearUsed } = require("./stock_used");

/** Same roles as isAdmin() in firestore.rules, which guards the delete itself. */
const ADMIN_ROLES = new Set(["super_admin", "admin"]);
const STOCK_ROW_MISSING = "stock_row_missing";
const NO_GIFT = new Set(["", "null", "لم يفز", "لا توجد هدية"]);

const s = (v) => (v === undefined || v === null ? "" : String(v)).trim();
const num = (v) => Number(v) || 0;

function assertAdmin(auth, message = "مسح الفواتير متاح للأدمن بس.") {
  const token = (auth && auth.token) || {};
  const provider = token.firebase && token.firebase.sign_in_provider;
  if (!auth || !auth.uid) throw new HttpsError("unauthenticated", "Sign-in is required.");
  if (provider === "anonymous" || !ADMIN_ROLES.has(token.role)) {
    throw new HttpsError("permission-denied", message);
  }
}

/**
 * The gifts that were taken off the stock for this receipt. A list on a
 * receipt nobody played (an old recheck wrote those) took nothing.
 */
function givenGifts(receipt) {
  if (!claimStarted(receipt) && receipt.claimed_at == null && s(receipt.claim_status) !== "handed_over") return [];
  const listed = (Array.isArray(receipt.claimed_gifts) ? receipt.claimed_gifts : [])
    .filter((g) => g && typeof g === "object")
    .map((g) => {
      const count = Math.floor(Number(g.quantity ?? g.count ?? 1));
      const hasValue = g.unitValue !== undefined && g.unitValue !== null && Number.isFinite(Number(g.unitValue));
      return {
        giftId: s(g.giftId || g.gift_id),
        name: s(g.giftName || g.gift_name || g.name),
        count: count > 0 ? count : 1,
        unitValue: hasValue ? Number(g.unitValue) : undefined,
        isVoucher: g.isVoucher === true || num(g.unitValue) > 0,
      };
    })
    .filter((g) => g.giftId || g.name);
  if (listed.length) return listed;
  // Receipts from before claimed_gifts: names only.
  const won = (Array.isArray(receipt.prizes_won) ? receipt.prizes_won : []).map(s).filter((n) => !NO_GIFT.has(n));
  const names = won.length ? won : [s(receipt.prize_won)].filter((n) => !NO_GIFT.has(n));
  return names.map((name) => ({ giftId: "", name, count: 1 }));
}

/** The row really is this gift, not one whose name only contains it. */
function sameGift(row, gift) {
  const rowId = s(row.giftId);
  if (!gift.giftId || !rowId || rowId === gift.giftId) return true;
  if (normalizePrizeText(row.name) === normalizePrizeText(gift.name)) return true;
  return gift.isVoucher === true && gift.unitValue > 0 && gift.unitValue === num(row.unitValue);
}

/** Index of the stock row a claim of this receipt takes the gift from, or -1. */
function rowOfGift(rows, gift, receipt) {
  for (const prizeIdentifier of [gift.giftId, gift.name]) {
    if (!prizeIdentifier) continue;
    try {
      const { index } = resolvePrizeIndexForDecrement(rows, {
        prizeIdentifier, branchId: s(receipt.branch_id || receipt.branchId),
        unitValue: gift.unitValue, isVoucher: gift.isVoucher,
      }, receipt);
      if (index !== -1 && sameGift(rows[index], gift)) return index;
    } catch (e) {
      // The branch is not known and several branches hold the gift.
      if (!(e instanceof HttpsError)) throw e;
    }
  }
  return -1;
}

/** Which campaign each gift came from: the receipt's own, or the shared company pool. */
function returnsByEvent(receipt, eventId) {
  const sources = (Array.isArray(receipt.claim_stock_sources) ? receipt.claim_stock_sources : [])
    .map((x) => ({ id: s(x && x.prizeIdentifier), eventId: s(x && x.stockEventId), left: num(x && x.count) }))
    .filter((x) => x.id && x.eventId && !x.eventId.includes("/"));
  const out = new Map();
  const add = (id, gift, count) => {
    if (!id || count <= 0) return;
    if (!out.has(id)) out.set(id, []);
    out.get(id).push(Object.assign({}, gift, { count }));
  };
  for (const gift of givenGifts(receipt)) {
    let count = gift.count;
    for (const src of sources) {
      if (src.id !== gift.giftId && src.id !== gift.name) continue;
      const n = Math.min(count, src.left);
      src.left -= n;
      count -= n;
      add(src.eventId, gift, n);
    }
    add(eventId, gift, count);
  }
  return out;
}

/**
 * [stored] with the gifts back on it. The room left on a row is measured on
 * what it really has (the stored number minus the claims still waiting in
 * stock_used): the count of this very receipt may still be waiting.
 */
function putBack(stored, pending, gifts, receipt) {
  const rows = takeUsedOff(stored, pending).rows;
  const moves = [];
  const missing = [];
  for (const gift of gifts) {
    const i = rowOfGift(rows, gift, receipt);
    if (i === -1) {
      missing.push(gift);
      continue;
    }
    const allocated = num(rows[i].allocatedQuantity);
    const before = num(rows[i].remainingQuantity);
    const full = allocated > 0 ? allocated : before + gift.count;
    const after = Math.max(before, Math.min(before + gift.count, full));
    rows[i] = Object.assign({}, rows[i], { remainingQuantity: after });
    moves.push({ row: rows[i], before, after, allocated });
  }
  return { rows, moves, missing };
}

async function deleteReceipt(db, { receiptId, withoutReturn = false, performedBy = "" }) {
  const receiptRef = db.collection("receipts_transactions").doc(receiptId);
  const result = await db.runTransaction(async (tx) => {
    const snap = await tx.get(receiptRef);
    if (!snap.exists) return { deleted: false, returned: [], missing: [] };
    const receipt = snap.data() || {};
    const returns = returnsByEvent(receipt, s(receipt.event_id || receipt.eventId || receipt.campaignId));
    const plans = [];
    const missing = [];
    for (const [eventId, gifts] of returns) {
      const ref = db.collection("events").doc(eventId);
      const event = await tx.get(ref);
      const data = (event.exists && event.data()) || {};
      const stored = Array.isArray(data.allocatedPrizes) ? data.allocatedPrizes : [];
      // A deleted campaign, or one that never tracked stock, has nothing to return to.
      if (!stored.length) continue;
      const pending = await readUsed(db, tx, eventId);
      const plan = putBack(stored, pending, gifts, receipt);
      missing.push(...plan.missing);
      plans.push(Object.assign(plan, { eventId, ref, pending, companySlug: s(data.companySlug).toLowerCase() }));
    }
    if (missing.length && !withoutReturn) {
      const names = [...new Set(missing.map((g) => g.name || g.giftId))].slice(0, 10);
      throw new HttpsError("failed-precondition",
        `الفاتورة ما اتمسحتش: مفيش صف رصيد لـ (${names.join("، ")}) في فرع الفاتورة نرجّع عليه الهدية.`,
        { reason: STOCK_ROW_MISSING, gifts: names });
    }

    for (const plan of plans) {
      const changed = plan.moves.filter((m) => m.after > m.before);
      if (!changed.length) continue;
      tx.update(plan.ref, { allocatedPrizes: plan.rows });
      clearUsed(tx, plan.eventId, plan.pending);
      for (const { row, before, after, allocated } of changed) {
        tx.set(db.collection("gift_stock_movements").doc(), {
          companySlug: plan.companySlug, eventId: plan.eventId,
          giftId: s(row.giftId), giftName: s(row.name), movementType: "receipt_delete_return",
          quantityChange: after - before, previousTotal: allocated, newTotal: allocated,
          previousAvailable: before, newAvailable: after,
          reference: `مسح فاتورة ${s(receipt.receipt_number)}`.trim().slice(0, 500),
          notes: `رجوع الهدية لرصيد ${s(row.branchName) || "كل الفروع"}`.slice(0, 1000),
          performedBy, timestamp: FieldValue.serverTimestamp(),
        });
      }
    }
    tx.delete(receiptRef);
    return {
      deleted: true,
      returned: plans.flatMap((p) => p.moves.map((m) => ({
        eventId: p.eventId, giftId: s(m.row.giftId), giftName: s(m.row.name), branchId: s(m.row.branchId),
        count: m.after - m.before, remainingQuantity: m.after,
      }))),
      missing: missing.map((g) => g.name || g.giftId),
      counters: [...returns].flatMap(([eventId, gifts]) => gifts.map((g) => ({
        eventId, prizeIdentifier: g.giftId || g.name, count: -g.count,
        branchId: s(receipt.branch_id || receipt.branchId), gameType: s(receipt.game_type),
      }))),
    };
  }, { maxAttempts: 10 });

  // Only the call that removed the receipt takes it off the play counters.
  const { counters = [], ...answer } = result;
  await Promise.all(counters.map((c) => recordShards(db, c.eventId, c).catch((err) => {
    console.error("deleteReceipt: counter not reverted", err);
  })));
  return Object.assign({ ok: true }, answer);
}

async function deleteReceiptHandler(db, request) {
  assertAdmin(request.auth);
  const data = request.data || {};
  const receiptId = typeof data.receiptId === "string" ? data.receiptId.trim() : "";
  if (!receiptId || receiptId.length > 300 || receiptId.includes("/")) {
    throw new HttpsError("invalid-argument", "receiptId is required.");
  }
  const result = await deleteReceipt(db, {
    receiptId, withoutReturn: data.withoutReturn === true,
    performedBy: s(request.auth.token.email).slice(0, 200) || request.auth.uid,
  });
  console.log(JSON.stringify({
    severity: "INFO", fn: "deleteReceipt", receiptId, uid: request.auth.uid,
    deleted: result.deleted, returned: result.returned, missing: result.missing,
  }));
  return result;
}

module.exports = { assertAdmin, deleteReceiptHandler, deleteReceipt, STOCK_ROW_MISSING };
