"use strict";
/**
 * updateBranchAllocations callable: server-side write path for the branch
 * balances screen (company portal and admin). Company users (role partner)
 * cannot write events / gift_stock_movements / company_gifts under
 * firestore.rules, so this function validates and writes them with the Admin SDK.
 *
 * actions:
 *  - "bulk":       { companySlug, notes?, performedBy?, events:[{eventId, edits:[{giftId, name, branchId,
 *                    branchName, giftType, unitValue, from, to}], branchNames?}] }
 *                  TAG-216: only the cells the user changed, `from` = the allocation the user saw. The server
 *                  computes the rest from the balance stored at save time and logs the movements itself.
 *                  Pages opened before TAG-216 send allocatedPrizes (every row) and movements instead.
 *  - "settlement": { companySlug, eventId, allocatedPrizes, settlement:{...}, movement:{...} }
 */
const { HttpsError } = require("firebase-functions/v2/https");
const { FieldValue, Timestamp } = require("firebase-admin/firestore");
const { consumeRateLimit, clientKey, RateLimitError } = require("./rate_limit");
const { assertActivePerson } = require("./portal_people");
const { normBranch, readUsed, takeUsedOff, clearUsed, usedCollection } = require("./stock_used");

const MAX_QTY = 10000000;
const MAX_PRIZES = 1000;
const MAX_EVENTS = 50;
const MAX_MOVEMENTS = 2000;
const MAX_EDITS = 1000;
const BULK_TYPES = new Set(["branch_allocation_increase", "branch_allocation_decrease"]);

const s = (v) => (v === undefined || v === null ? "" : String(v)).trim();

function bad(msg) { return new HttpsError("invalid-argument", msg); }

function str(v, max, field) {
  if (v === undefined || v === null) return "";
  if (typeof v !== "string" || v.length > max) throw bad(`${field} is invalid.`);
  return v;
}

function int(v, field, { min = -MAX_QTY, max = MAX_QTY } = {}) {
  if (typeof v !== "number" || !Number.isInteger(v) || v < min || v > max) throw bad(`${field} must be an integer.`);
  return v;
}

function num(v, field) {
  if (v === undefined || v === null) return 0;
  if (typeof v !== "number" || !Number.isFinite(v) || v < 0 || v > 1e9) throw bad(`${field} is invalid.`);
  return v;
}

/** Same shape as AllocatedPrize.toMap() on the client. */
function cleanPrize(p, i) {
  if (!p || typeof p !== "object" || Array.isArray(p)) throw bad(`allocatedPrizes[${i}] is invalid.`);
  const allocated = int(p.allocatedQuantity, "allocatedQuantity", { min: 0 });
  const remaining = int(p.remainingQuantity, "remainingQuantity", { min: 0 });
  if (remaining > allocated) throw bad("remainingQuantity cannot exceed allocatedQuantity.");
  const out = {
    giftId: str(p.giftId, 200, "giftId"),
    name: str(p.name, 300, "name"),
    allocatedQuantity: allocated,
    remainingQuantity: remaining,
    giftType: str(p.giftType, 60, "giftType"),
    unitValue: num(p.unitValue, "unitValue"),
  };
  const branchId = str(p.branchId, 200, "branchId");
  const branchName = str(p.branchName, 300, "branchName");
  const imageUrl = str(p.imageUrl, 2000, "imageUrl");
  if (branchId) out.branchId = branchId;
  if (branchName) out.branchName = branchName;
  if (imageUrl) out.imageUrl = imageUrl;
  return out;
}

function cleanPrizes(list) {
  if (!Array.isArray(list) || list.length > MAX_PRIZES) throw bad("allocatedPrizes is invalid.");
  return list.map(cleanPrize);
}

/** TAG-216: one cell the user changed. */
function cleanEdit(e, i) {
  if (!e || typeof e !== "object" || Array.isArray(e)) throw bad(`edits[${i}] is invalid.`);
  const to = int(e.to, "to", { min: 0 });
  const row = cleanPrize(Object.assign({}, e, { allocatedQuantity: to, remainingQuantity: to }), i);
  if (!s(row.giftId) && !s(row.name)) throw bad(`edits[${i}] has no gift.`);
  return { row, from: int(e.from, "from", { min: 0 }), to };
}

function cleanEdits(list) {
  if (!Array.isArray(list) || list.length > MAX_EDITS) throw bad("edits is invalid.");
  return list.map(cleanEdit);
}

/** TAG-156: a row's branch is its id; rows saved without one use the name. */
const branchKeyOf = (p) => (s(p.branchId) ? `id:${s(p.branchId).toLowerCase()}` : `name:${normBranch(p.branchName)}`);
const prizeKey = (p) => `${branchKeyOf(p)}|${s(p.giftId || p.name).toLowerCase()}`;

/**
 * TAG-156: same branch name. Equal after stripping the city in brackets and
 * "فرع"; never a part of the name («سموحة» is not «سموحة ميني»).
 */
function branchMatches(a, b) {
  const x = normBranch(a), y = normBranch(b);
  return !!x && x === y;
}

/** A receipt bucket ({branch, branchId}) is the branch of row [p]: ids when both have one, else names. */
function bucketIsRow(bucket, p) {
  const a = s(bucket.branchId), b = s(p.branchId);
  if (a && b) return a.toLowerCase() === b.toLowerCase();
  return branchMatches(bucket.branch, p.branchName);
}

/** Receipt bucket key: the receipt's branch id when it has one, else its branch name. */
function receiptBucket(d) {
  const id = s(d.branch_id || d.branchId);
  const br = s(d.canonical_branch || d.branch_detected || d.branchName || d.branch);
  if (!id && !br) return null;
  return { key: id ? `id:${id.toLowerCase()}` : `name:${normBranch(br)}`, branch: br, branchId: id };
}

/**
 * Handed-out counts per receipt branch, built like the balances screen's
 * "صرف" column: claimed_gifts, else linkedGifts + prizes_won + prize_won.
 * Returns [{branch, gifts: Map<lowerKey, qty>}].
 */
function buildHandedOut(txDocs, cutoffMs) {
  const byBranch = new Map();
  for (const d of txDocs) {
    if (cutoffMs) {
      const t = d.timestamp && typeof d.timestamp.toMillis === "function" ? d.timestamp.toMillis()
        : (typeof d.timestamp === "string" ? Date.parse(d.timestamp) : NaN);
      if (Number.isFinite(t) && t <= cutoffMs) continue;
    }
    const rb = receiptBucket(d);
    if (!rb) continue;
    if (!byBranch.has(rb.key)) byBranch.set(rb.key, { branch: rb.branch, branchId: rb.branchId, gifts: new Map() });
    const m = byBranch.get(rb.key).gifts;
    const add = (k, q) => { k = s(k).toLowerCase(); if (k) m.set(k, (m.get(k) || 0) + q); };
    const cg = Array.isArray(d.claimed_gifts) ? d.claimed_gifts : [];
    if (cg.length) {
      for (const g of cg) {
        if (!g || typeof g !== "object") continue;
        const q = Math.trunc(Number(g.quantity ?? g.count ?? 1)) || 0;
        add(g.giftId || g.gift_id, q); add(g.giftName || g.name, q);
      }
    } else {
      const lg = Array.isArray(d.linkedGifts) ? d.linkedGifts : (Array.isArray(d.linked_gifts) ? d.linked_gifts : []);
      for (const g of lg) {
        if (!g || typeof g !== "object") continue;
        const q = Math.trunc(Number(g.quantity ?? 1)) || 0;
        add(g.giftId || g.gift_id, q); add(g.giftName || g.name, q);
      }
      for (const pw of Array.isArray(d.prizes_won) ? d.prizes_won : []) add(pw, 1);
      const one = s(d.prize_won || d.prizeName);
      if (one && one !== "null" && one !== "لم يفز") add(one, 1);
    }
  }
  return [...byBranch.values()];
}

/** Handed-out quantity of one branch prize, same lookup as the screen. */
function handedOutFor(handed, p) {
  const id = s(p.giftId).toLowerCase(), name = s(p.name).toLowerCase();
  let total = 0;
  for (const b of handed) {
    if (!bucketIsRow(b, p)) continue;
    const g = b.gifts;
    if (id && g.has(id)) total += g.get(id);
    else if (name && g.has(name)) total += g.get(name);
    else if (name) for (const [k, v] of g) if (k.includes(name) || name.includes(k)) total += v;
  }
  return total;
}

const isGeneral = (p) => !s(p.branchId) && !s(p.branchName);
const allocatedOf = (p) => Number(p && p.allocatedQuantity) || 0;
const remainingOf = (p) => Number(p && p.remainingQuantity) || 0;

function sameGift(a, b) {
  const x = s(a.giftId).toLowerCase(), y = s(b.giftId).toLowerCase();
  if (x && y) return x === y;
  return !!s(a.name) && s(a.name).toLowerCase() === s(b.name).toLowerCase();
}

/** Index of the stored row [p] stands for, or -1. A row saved without a branch id is found by name. */
function indexOfRow(rows, p, taken = new Set()) {
  const free = (o, i) => o && !taken.has(i);
  const exact = rows.findIndex((o, i) => free(o, i) && prizeKey(o) === prizeKey(p));
  if (exact !== -1) return exact;
  return rows.findIndex((o, i) => free(o, i) && sameGift(o, p) &&
    (isGeneral(p) ? isGeneral(o) : !isGeneral(o) && bucketIsRow({ branch: o.branchName, branchId: o.branchId }, p)));
}

/** TAG-216: a new allocation moves what the row has left right now by the same amount. */
function reallocate(stored, to) {
  return {
    allocatedQuantity: to,
    remainingQuantity: Math.min(Math.max(remainingOf(stored) + to - allocatedOf(stored), 0), to),
  };
}

/**
 * TAG-216: the rows of a page that sends the whole list, put on the stock
 * stored now. Only the allocations are taken from the page: what is left
 * always comes from the stored row, so a gift given since the page read the
 * campaign stays off. A branch row the page does not know yet is kept.
 */
function mergeSentRows(stored, sent) {
  const current = Array.isArray(stored) ? stored : [];
  const taken = new Set();
  const out = sent.map((p) => {
    const i = indexOfRow(current, p, taken);
    if (i === -1) return Object.assign({}, p);
    taken.add(i);
    const o = current[i];
    if (allocatedOf(o) === p.allocatedQuantity) return Object.assign({}, o);
    return Object.assign({}, o, p, reallocate(o, p.allocatedQuantity));
  });
  current.forEach((o, i) => {
    if (o && !taken.has(i) && !isGeneral(o)) out.push(Object.assign({}, o));
  });
  return out;
}

/** TAG-216: [edits] put on the stock stored now. Refused when a cell is no longer what the user saw. */
function applyEdits(stored, edits) {
  let rows = (Array.isArray(stored) ? stored : []).map((p) => Object.assign({}, p));
  const changed = [];
  for (const { row, from, to } of edits) {
    const i = indexOfRow(rows, row);
    const now = i === -1 ? 0 : allocatedOf(rows[i]);
    if (now === to) continue; // Saved already (an answer that got lost), or nothing to add.
    if (now !== from) {
      throw new HttpsError("failed-precondition",
        `رصيد (${row.name}) في فرع (${row.branchName || "كل الفروع"}) اتغيّر من ${from} لـ ${now} من مكان تاني بعد ما كتبت الرقم. ` +
        "ما اتحفظش أي تعديل. راجع الرقم واحفظ تاني.", { reason: "balance_changed" });
    }
    const before = i === -1 ? null : rows[i];
    const after = Object.assign({}, before || row, reallocate(before, to));
    if (!s(after.branchId) && row.branchId) after.branchId = row.branchId;
    if (i === -1) rows.push(after);
    else rows[i] = after;
    changed.push({ before, after });
  }
  // The shared row of a gift ends when the gift gets branch stock.
  const branchGifts = changed.map((c) => c.after).filter((p) => !isGeneral(p));
  rows = rows.filter((p) => !isGeneral(p) || !branchGifts.some((g) => sameGift(g, p)));
  return { rows, changed };
}

/** The stock log of what applyEdits changed, with the numbers really written. */
function movementsOf(changed, { slug, eventName, notes, performedBy, person = null }) {
  return changed.map(({ before, after }) => {
    const delta = after.allocatedQuantity - allocatedOf(before);
    const branch = s(after.branchName) || "كل الفروع";
    const totals = `(المخصص: ${after.allocatedQuantity}، المتبقي: ${after.remainingQuantity})`;
    return cleanMovement({
      giftId: s(after.giftId),
      giftName: s(after.name),
      movementType: delta > 0 ? "branch_allocation_increase" : "branch_allocation_decrease",
      quantityChange: delta,
      previousTotal: allocatedOf(before),
      newTotal: after.allocatedQuantity,
      previousAvailable: remainingOf(before),
      newAvailable: after.remainingQuantity,
      reference: `تعديل حصة ${branch} في ${s(eventName)}`.slice(0, 500),
      notes: notes || (delta > 0 ? `تزويد إضافي (+ ${delta}) لـ ${branch} ${totals}` : `تخفيض حصة (${delta}) لـ ${branch} ${totals}`),
      performedBy,
    }, slug, BULK_TYPES, performedBy, person);
  });
}

/**
 * Only rows the caller actually changed are validated. A changed row is
 * rejected only when its new allocation is below the quantity really handed
 * out (receipts, as on the screen), or when it would erase handed-out stock
 * (allocated - remaining below what is provably handed out). Untouched rows
 * with old inconsistent data are returned as warnings instead of blocking.
 * `handed` null = no receipt data: fall back to the stored consumed amount.
 * `earlier` = the rows as they were before the receipts were read (TAG-216):
 * gifts given since then are not in `handed` and are added to it.
 */
function assertConsumedKept(oldPrizes, newPrizes, handed = null, earlier = null) {
  const old = new Map();
  for (const p of oldPrizes || []) {
    if (!p || !s(p.branchName)) continue;
    if (!old.has(prizeKey(p))) old.set(prizeKey(p), p);
  }
  const warnings = [];
  for (const p of newPrizes) {
    if (!s(p.branchName)) continue;
    const o = old.get(prizeKey(p));
    const oAlloc = o ? Number(o.allocatedQuantity) || 0 : 0;
    const oRem = o ? Number(o.remainingQuantity) || 0 : 0;
    const stored = Math.max(oAlloc - oRem, 0);
    let real = handed ? handedOutFor(handed, p) : stored;
    const unchanged = o && oAlloc === p.allocatedQuantity && oRem === p.remainingQuantity;
    if (unchanged) {
      if (p.allocatedQuantity < real) warnings.push({ branchName: p.branchName, name: p.name, allocated: p.allocatedQuantity, handedOut: real });
      continue;
    }
    if (handed && earlier && p.allocatedQuantity < stored) {
      const e = earlier[indexOfRow(earlier, p)];
      real += Math.max(stored - Math.max(allocatedOf(e) - remainingOf(e), 0), 0);
    }
    if (p.allocatedQuantity < real) {
      throw new HttpsError("failed-precondition",
        `لا يمكن تعيين رصيد فرع (${p.branchName}) لصنف (${p.name}) أقل من المنصرف (${real} قطعة)`);
    }
    if (p.allocatedQuantity - p.remainingQuantity < Math.min(stored, real)) {
      throw new HttpsError("failed-precondition",
        `لا يمكن زيادة المتبقي لفرع (${p.branchName}) لصنف (${p.name}) بما يمحو المنصرف (${Math.min(stored, real)} قطعة)`);
    }
  }
  return warnings;
}

/**
 * Units really handed out per receipt branch, from claimed_gifts only (a
 * receipt that was scanned but never claimed does not count). Used to cap a
 * new or changed row's remainingQuantity so a fresh stock row never starts
 * full while earlier hand-outs of the same period are still on record.
 * Returns [{branch, gifts: Map<lowerKey, qty>}] like buildHandedOut.
 */
function buildClaimed(txDocs, cutoffMs) {
  const byBranch = new Map();
  for (const d of txDocs) {
    if (cutoffMs) {
      const t = d.timestamp && typeof d.timestamp.toMillis === "function" ? d.timestamp.toMillis()
        : (typeof d.timestamp === "string" ? Date.parse(d.timestamp) : NaN);
      if (Number.isFinite(t) && t <= cutoffMs) continue;
    }
    const cg = Array.isArray(d.claimed_gifts) ? d.claimed_gifts : [];
    if (!cg.length) continue;
    const rb = receiptBucket(d);
    if (!rb) continue;
    if (!byBranch.has(rb.key)) byBranch.set(rb.key, { branch: rb.branch, branchId: rb.branchId, ids: new Map(), names: new Map() });
    const b = byBranch.get(rb.key);
    for (const g of cg) {
      if (!g || typeof g !== "object") continue;
      const q = Math.trunc(Number(g.quantity ?? g.count ?? 1)) || 0;
      const id = s(g.giftId || g.gift_id).toLowerCase();
      const name = s(g.giftName || g.name).toLowerCase();
      // An entry with a giftId counts under that id only; legacy entries
      // without one count under their exact name. Nothing is counted twice.
      if (id) b.ids.set(id, (b.ids.get(id) || 0) + q);
      else if (name) b.names.set(name, (b.names.get(name) || 0) + q);
    }
  }
  return [...byBranch.values()];
}

/** Units of one stock row handed out (exact giftId, else exact name for legacy entries). */
function claimedFor(claimed, p) {
  if (!claimed) return 0;
  const id = s(p.giftId).toLowerCase(), name = s(p.name).toLowerCase();
  let total = 0;
  for (const b of claimed) {
    if ((!s(p.branchName) && !s(p.branchId)) || !bucketIsRow(b, p)) continue;
    if (id) total += b.ids.get(id) || 0;
    if (name) total += b.names.get(name) || 0;
  }
  return total;
}

/**
 * A new row, or a row whose allocation changed, may never keep more than
 * allocated - handed out. Without this the balances screen created a fresh
 * row with remaining = allocated even when that branch had already handed
 * out gifts of the gift in the current period (Edku, Dec 2026: Smouha 403
 * handed out, counter 998 of 1000). Untouched rows are left as they are.
 * Mutates [newPrizes]; returns the adjusted rows.
 */
function capRemainingToClaimed(oldPrizes, newPrizes, claimed) {
  if (!claimed) return [];
  const old = new Map();
  for (const p of oldPrizes || []) {
    if (!p || !s(p.branchName)) continue;
    if (!old.has(prizeKey(p))) old.set(prizeKey(p), p);
  }
  const adjusted = [];
  for (const p of newPrizes) {
    if (!s(p.branchName)) continue;
    const o = old.get(prizeKey(p));
    const unchanged = o && (Number(o.allocatedQuantity) || 0) === p.allocatedQuantity &&
      (Number(o.remainingQuantity) || 0) === p.remainingQuantity;
    if (unchanged) continue;
    const cap = Math.max(p.allocatedQuantity - claimedFor(claimed, p), 0);
    if (p.remainingQuantity > cap) {
      adjusted.push({ branchName: p.branchName, name: p.name, from: p.remainingQuantity, to: cap });
      p.remainingQuantity = cap;
    }
  }
  return adjusted;
}

/**
 * TAG-156: each branch stands alone. A new or changed row is refused when
 *  - its branch name is another branch of the campaign (by the campaign's
 *    branchNames / branchIds), which is how سموحة ميني's stock was written
 *    on سموحة's row, or
 *  - the list holds two rows of the same gift for the same branch.
 * Untouched rows are not checked, so old data never blocks a save.
 */
function assertBranchRowsDistinct(oldPrizes, newPrizes, branchNames, branchIds) {
  const names = Array.isArray(branchNames) ? branchNames : [];
  const ids = Array.isArray(branchIds) ? branchIds : [];
  const idOfName = new Map();
  names.forEach((n, i) => {
    const k = normBranch(n);
    const id = s(ids[i]);
    if (!k || !id) return;
    // A name listed twice with two ids is not a reliable reference.
    idOfName.set(k, idOfName.has(k) && idOfName.get(k) !== id ? null : id);
  });
  const old = new Map();
  for (const p of oldPrizes || []) {
    if (!p) continue;
    if (!old.has(prizeKey(p))) old.set(prizeKey(p), []);
    old.get(prizeKey(p)).push(p);
  }
  const isChanged = (p) => !(old.get(prizeKey(p)) || []).some((o) => s(o.branchName) === s(p.branchName) &&
    (Number(o.allocatedQuantity) || 0) === p.allocatedQuantity &&
    (Number(o.remainingQuantity) || 0) === p.remainingQuantity);
  const byKey = new Map();
  for (const p of newPrizes) {
    if (!s(p.branchName) && !s(p.branchId)) continue;
    const key = prizeKey(p);
    if (!byKey.has(key)) byKey.set(key, []);
    byKey.get(key).push(p);
  }
  for (const rows of byKey.values()) {
    if (rows.length > 1 && rows.some(isChanged)) {
      throw new HttpsError("failed-precondition",
        `فيه صفين رصيد لنفس الهدية (${rows[0].name}) في نفس الفرع (${rows[0].branchName}). حدّث الصفحة واحفظ تاني.`);
    }
  }
  for (const p of newPrizes) {
    if (!s(p.branchId) || !s(p.branchName) || !isChanged(p)) continue;
    const named = idOfName.get(normBranch(p.branchName));
    if (named && named.toLowerCase() !== s(p.branchId).toLowerCase()) {
      throw new HttpsError("failed-precondition",
        `صف رصيد (${p.name}) مكتوب باسم فرع (${p.branchName}) وهو تبع فرع تاني. حدّث الصفحة واحفظ تاني.`);
    }
  }
}

/**
 * TAG-215: the only receipt fields buildHandedOut / buildClaimed read. Whole
 * receipts can hold the photo itself (up to 1 MB each); reading all of them
 * for a big campaign ran the function out of memory and no balance was saved.
 */
const RECEIPT_FIELDS = [
  "timestamp", "branch_id", "branchId", "canonical_branch", "branch_detected", "branchName", "branch",
  "claimed_gifts", "linkedGifts", "linked_gifts", "prizes_won", "prize_won", "prizeName",
];

async function loadReceiptsAndCutoff(db, eventId) {
  const [a, b, st, st2] = await Promise.all([
    db.collection("receipts_transactions").where("campaignId", "==", eventId).select(...RECEIPT_FIELDS).get(),
    db.collection("receipts_transactions").where("event_id", "==", eventId).select(...RECEIPT_FIELDS).get(),
    db.collection("campaign_stock_settlements").where("eventId", "==", eventId).get(),
    db.collection("campaign_stock_settlements").where("campaignId", "==", eventId).get(),
  ]);
  const seen = new Set(); const docs = [];
  for (const d of [...a.docs, ...b.docs]) if (!seen.has(d.id)) { seen.add(d.id); docs.push(d.data()); }
  let cutoff = 0;
  for (const d of [...st.docs, ...st2.docs]) {
    const t = d.get("settledAt"); const ms = t && typeof t.toMillis === "function" ? t.toMillis() : 0;
    if (ms > cutoff) cutoff = ms;
  }
  return { docs, cutoff };
}

async function loadHandedOut(db, eventId) {
  const { docs, cutoff } = await loadReceiptsAndCutoff(db, eventId);
  return buildHandedOut(docs, cutoff);
}

/** Claimed units since the last settlement (see buildClaimed). */
async function loadClaimed(db, eventId) {
  const { docs, cutoff } = await loadReceiptsAndCutoff(db, eventId);
  return buildClaimed(docs, cutoff);
}

/** Both views from one read of the receipts. */
async function loadHandedAndClaimed(db, eventId) {
  const { docs, cutoff } = await loadReceiptsAndCutoff(db, eventId);
  return { handed: buildHandedOut(docs, cutoff), claimed: buildClaimed(docs, cutoff) };
}

/** [person] (TAG-322): the name comes from the account, whatever the app sent. */
function cleanMovement(m, slug, types, performedBy, person = null) {
  if (!m || typeof m !== "object") throw bad("movement is invalid.");
  const type = str(m.movementType, 60, "movementType");
  if (!types.has(type)) throw bad("movementType is not allowed.");
  return {
    companySlug: slug,
    giftId: str(m.giftId, 200, "giftId"),
    giftName: str(m.giftName, 300, "giftName"),
    movementType: type,
    quantityChange: int(m.quantityChange, "quantityChange"),
    previousTotal: int(m.previousTotal, "previousTotal"),
    newTotal: int(m.newTotal, "newTotal"),
    previousAvailable: int(m.previousAvailable, "previousAvailable"),
    newAvailable: int(m.newAvailable, "newAvailable"),
    reference: str(m.reference, 500, "reference"),
    notes: str(m.notes, 1000, "notes"),
    performedBy: person ? person.name : str(m.performedBy, 200, "performedBy") || performedBy,
    ...(person ? { performedByUid: person.uid } : {}),
    timestamp: Timestamp.now(),
  };
}

/** TAG-135: a campaign user's token carries lockedEventId; "" for everyone else. */
function lockedEventOf(request) {
  const t = (request.auth && request.auth.token) || {};
  return s(t.role) === "partner" ? s(t.lockedEventId) : "";
}

function assertLockedEvent(locked, eventId) {
  if (locked && eventId !== locked) {
    throw new HttpsError("permission-denied", "الجلسة دي مقفولة على حملة واحدة.");
  }
}

/** Gift keys (giftId and name, lower case) of the given allocatedPrizes lists. */
function giftKeysOf(...lists) {
  const keys = new Set();
  for (const list of lists) {
    for (const p of Array.isArray(list) ? list : []) {
      if (!p || typeof p !== "object") continue;
      const id = s(p.giftId).toLowerCase();
      const name = s(p.name).toLowerCase();
      if (id) keys.add(id);
      if (name) keys.add(name);
    }
  }
  return keys;
}

/** Caller must be staff, or a partner with ops access to this company. */
function authorize(request, slug) {
  if (!request.auth) throw new HttpsError("unauthenticated", "Sign-in required.");
  const t = request.auth.token || {};
  const provider = t.firebase && t.firebase.sign_in_provider;
  if (provider === "anonymous") throw new HttpsError("permission-denied", "Not allowed.");
  const role = s(t.role);
  if (role === "admin" || role === "super_admin") return;
  if (role === "partner" && s(t.companySlug).toLowerCase() === slug && s(t.partnerAccess) === "ops") return;
  throw new HttpsError("permission-denied", "ليس لديك صلاحية تعديل أرصدة هذه الشركة.");
}

/** Same as CompanyGiftsService.syncCompanyGiftsAvailableQuantities on the client. */
async function syncAvailable(db, slug) {
  const [giftsSnap, eventsSnap] = await Promise.all([
    db.collection("company_gifts").where("companySlug", "==", slug).get(),
    db.collection("events").where("companySlug", "==", slug).where("isActive", "==", true).get(),
  ]);
  if (giftsSnap.empty) return;
  const used = new Map();
  for (const ev of eventsSnap.docs) {
    for (const p of ev.get("allocatedPrizes") || []) {
      if (!p || typeof p !== "object") continue;
      const q = Math.trunc(Number(p.allocatedQuantity) || 0);
      const id = typeof p.giftId === "string" ? p.giftId : "";
      const name = s(p.name);
      if (id) used.set(id, (used.get(id) || 0) + q);
      if (name) used.set(name, (used.get(name) || 0) + q);
    }
  }
  const batch = db.batch();
  for (const g of giftsSnap.docs) {
    const total = Math.trunc(Number(g.get("totalQuantity")) || 0);
    const others = used.get(g.id) ?? used.get(s(g.get("giftName"))) ?? 0;
    batch.update(g.ref, { availableQuantity: Math.min(Math.max(total - others, 0), total) });
  }
  await batch.commit();
}

/**
 * TAG-210: a campaign with its own branch list gets branches from the campaign
 * editor only. The balances screen sends the names of every stock row, which
 * put a removed branch back (by name, with no id) on the next balance save.
 */
function hasOwnBranchList(event) {
  return event.get("isAllBranches") !== true && (event.get("branchNames") || []).some((n) => s(n));
}

/** The stock rows as they are now, outside a transaction (see assertConsumedKept). */
async function readRows(db, eventId) {
  // The campaign first: a fold in between then only makes the check stricter.
  const event = await db.collection("events").doc(eventId).get();
  const pending = await usedCollection(db, eventId).where("units", ">", 0).get();
  return takeUsedOff(event.exists ? event.get("allocatedPrizes") : [], pending.docs).rows;
}

async function bulk(db, data, slug, performedBy, locked = "", person = null) {
  const events = data.events;
  if (!Array.isArray(events) || events.length === 0 || events.length > MAX_EVENTS) throw bad("events is invalid.");
  const movements = Array.isArray(data.movements) ? data.movements : [];
  if (movements.length > MAX_MOVEMENTS) throw bad("too many movements.");
  const sentMoves = movements.map((m) => cleanMovement(m, slug, BULK_TYPES, performedBy, person));
  const notes = str(data.notes, 1000, "notes").trim();
  const editor = str(data.performedBy, 200, "performedBy").trim() || performedBy;
  const items = events.map((e, i) => {
    const eventId = str(e && e.eventId, 128, `events[${i}].eventId`);
    if (!eventId || eventId.includes("/")) throw bad("eventId is invalid.");
    const edits = e.edits === undefined ? null : cleanEdits(e.edits);
    const prizes = edits ? null : cleanPrizes(e.allocatedPrizes);
    let branchNames = null;
    if (e.branchNames !== undefined && e.branchNames !== null) {
      if (!Array.isArray(e.branchNames) || e.branchNames.length > 1000) throw bad("branchNames is invalid.");
      branchNames = e.branchNames.map((b) => str(b, 300, "branchNames"));
    }
    assertLockedEvent(locked, eventId);
    return { eventId, edits, prizes, branchNames };
  });

  const earlier = await Promise.all(items.map((it) => readRows(db, it.eventId)));
  const loaded = await Promise.all(items.map((it) => loadHandedAndClaimed(db, it.eventId)));
  let result;
  await db.runTransaction(async (tx) => {
    const warnings = [];
    const adjusted = [];
    const moves = sentMoves.slice();
    const refs = items.map((it) => db.collection("events").doc(it.eventId));
    const snaps = await Promise.all(refs.map((r) => tx.get(r)));
    // TAG-218: gifts handed out that are not on the campaign yet.
    const pending = await Promise.all(items.map((it) => readUsed(db, tx, it.eventId)));
    const nextRows = snaps.map((snap, i) => {
      if (!snap.exists) throw new HttpsError("not-found", "الحملة غير موجودة.");
      if (s(snap.get("companySlug")).toLowerCase() !== slug) {
        throw new HttpsError("permission-denied", "الحملة لا تتبع هذه الشركة.");
      }
      const { edits, prizes } = items[i];
      const current = takeUsedOff(snap.get("allocatedPrizes"), pending[i]).rows;
      const { rows, changed } = edits ? applyEdits(current, edits) : { rows: mergeSentRows(current, prizes), changed: [] };
      if (rows.length > MAX_PRIZES) throw bad("allocatedPrizes is invalid.");
      assertBranchRowsDistinct(current, rows, snap.get("branchNames"), snap.get("branchIds"));
      warnings.push(...assertConsumedKept(current, rows, loaded[i].handed, earlier[i]));
      adjusted.push(...capRemainingToClaimed(current, rows, loaded[i].claimed));
      moves.push(...movementsOf(changed, { slug, eventName: snap.get("eventName"), notes, performedBy: editor, person }));
      return rows;
    });
    if (locked) {
      // TAG-135 review a3f11a77 note 1: a campaign user logs stock movements
      // only for gifts of its own campaign, tagged with that campaign.
      const keys = giftKeysOf(snaps[0].get("allocatedPrizes"), nextRows[0]);
      for (const m of moves) {
        if (!keys.has((m.giftId || m.giftName).toLowerCase())) {
          throw new HttpsError("permission-denied", "الحركة لهدية مش في الحملة دي.");
        }
        m.eventId = locked;
      }
    }
    items.forEach((it, i) => {
      // TAG-38: a stock re-allocation; an open campaign edit must not overwrite it.
      const patch = { allocatedPrizes: nextRows[i], stockRev: FieldValue.increment(1) };
      if (it.branchNames && it.branchNames.length && !hasOwnBranchList(snaps[i])) patch.branchNames = it.branchNames;
      tx.update(refs[i], patch);
      clearUsed(tx, it.eventId, pending[i]);
    });
    for (const m of moves) tx.set(db.collection("gift_stock_movements").doc(), m);
    result = {
      movements: moves.length, warnings: warnings.slice(0, 100), adjustedRemaining: adjusted.slice(0, 100),
    };
  });
  await syncAvailable(db, slug).catch(() => {});
  return { ok: true, updatedEvents: items.length, ...result };
}

async function settlement(db, data, slug, performedBy, locked = "", person = null) {
  const eventId = str(data.eventId, 128, "eventId");
  if (!eventId || eventId.includes("/")) throw bad("eventId is invalid.");
  assertLockedEvent(locked, eventId);
  const prizes = cleanPrizes(data.allocatedPrizes);
  const st = data.settlement || {};
  const snapshots = st.branchSnapshots;
  if (!snapshots || typeof snapshots !== "object" || Array.isArray(snapshots)) throw bad("branchSnapshots is invalid.");
  if (JSON.stringify(snapshots).length > 500000) throw bad("branchSnapshots is too large.");
  const eventRef = db.collection("events").doc(eventId);
  const settlementRef = db.collection("campaign_stock_settlements").doc();
  const movement = cleanMovement({ ...(data.movement || {}), reference: settlementRef.id },
    slug, new Set(["settlement_cycle"]), performedBy, person);
  if (locked) {
    // The client logs the settlement under the campaign id; a campaign user
    // may not log it under anything else.
    movement.giftId = eventId;
    movement.eventId = eventId;
  }

  await db.runTransaction(async (tx) => {
    const snap = await tx.get(eventRef);
    if (!snap.exists) throw new HttpsError("not-found", "الفعالية غير موجودة في قاعدة البيانات");
    if (s(snap.get("companySlug")).toLowerCase() !== slug) {
      throw new HttpsError("permission-denied", "الحملة لا تتبع هذه الشركة.");
    }
    // TAG-218: what was handed out before the settlement belongs to the old wave.
    const pending = await readUsed(db, tx, eventId);
    tx.set(settlementRef, {
      campaignId: eventId,
      campaignName: str(st.campaignName, 300, "campaignName") || s(snap.get("eventName")),
      companySlug: slug,
      cycleTitle: str(st.cycleTitle, 300, "cycleTitle").trim() || "تسوية دورة الويك إند",
      settledAt: FieldValue.serverTimestamp(),
      settledBy: person ? person.name : str(st.settledBy, 200, "settledBy") || performedBy,
      ...(person ? { settledByUid: person.uid } : {}),
      totalAllocatedBefore: int(st.totalAllocatedBefore, "totalAllocatedBefore", { min: 0 }),
      totalClaimed: int(st.totalClaimed, "totalClaimed", { min: 0 }),
      totalReturned: int(st.totalReturned, "totalReturned", { min: 0 }),
      newAllocatedStock: int(st.newAllocatedStock, "newAllocatedStock", { min: 0 }),
      branchSnapshots: snapshots,
    });
    tx.update(eventRef, {
      allocatedPrizes: prizes,
      stockRev: FieldValue.increment(1),
      lastSettlementId: settlementRef.id,
      lastSettledAt: FieldValue.serverTimestamp(),
    });
    clearUsed(tx, eventId, pending);
    tx.set(db.collection("gift_stock_movements").doc(), movement);
  });
  return { ok: true, settlementId: settlementRef.id };
}

async function updateBranchAllocationsHandler(db, request) {
  const data = request.data || {};
  const slug = s(data.companySlug).toLowerCase();
  if (!slug || slug.length > 128 || slug.includes("/")) throw bad("companySlug is required.");
  authorize(request, slug);
  try {
    await consumeRateLimit({ db, scope: "branchAlloc", key: clientKey({ uid: request.auth.uid, rawRequest: request.rawRequest }) });
  } catch (e) {
    if (e instanceof RateLimitError) throw new HttpsError("resource-exhausted", e.message);
    throw e;
  }
  const person = await assertActivePerson(db, request.auth, slug);
  const performedBy = s(request.auth.token.email) || "مشرف شركة الدعاية / العمليات";
  const action = s(data.action);
  const locked = lockedEventOf(request);
  if (action === "bulk") return bulk(db, data, slug, performedBy, locked, person);
  if (action === "settlement") return settlement(db, data, slug, performedBy, locked, person);
  throw bad("action is invalid.");
}

module.exports = {
  updateBranchAllocationsHandler,
  normBranch,
  loadClaimed,
  claimedFor,
  syncAvailable,
  _test: { cleanPrize, assertConsumedKept, authorize, buildHandedOut, buildClaimed, claimedFor, capRemainingToClaimed, assertBranchRowsDistinct, branchMatches, lockedEventOf, giftKeysOf, bulk, settlement, applyEdits, mergeSentRows },
};
