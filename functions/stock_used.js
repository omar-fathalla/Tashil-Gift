"use strict";
/**
 * TAG-218: gifts handed out but not yet taken off events.allocatedPrizes.
 *
 * Every claim used to rewrite allocatedPrizes on the one campaign doc, so
 * claims of all branches waited on each other. With the queue on, a claim
 * writes only its own branch's doc:
 *
 *   events/{eventId}/stock_used/{bucket}
 *     { eventId, bucket, used: { [rowKey]: { n, giftId, name, branchId,
 *       branchName } }, units, sinceMs, updatedAt }
 *
 * What a stock row really has left = its remainingQuantity on the campaign
 * minus `n` here. foldStockUsed moves the counts of all branches onto the
 * campaign in one transaction and empties these docs, a few seconds after a
 * claim. Every read of both places happens inside a transaction, so a count
 * is never seen twice or missed. The number shown on the campaign is
 * therefore never below the real one.
 *
 * A campaign without stock_used docs has nothing pending, so no data
 * migration is needed. Server only (firestore.rules deny it to clients).
 */
const crypto = require("crypto");
const { FieldValue } = require("firebase-admin/firestore");

const SUBCOLLECTION = "stock_used";
/**
 * How long a claim waits before its count is moved onto the campaign. The
 * functions emulator runs events one after the other, so there the wait would
 * hold up every other trigger.
 */
const FOLD_DELAY_MS = process.env.FUNCTIONS_EMULATOR === "true" ? 50 : 5000;
/** Counts older than this mean the fold is not running: the claim folds itself. */
const STALE_MS = 2 * 60 * 1000;

const s = (v) => (v === undefined || v === null ? "" : String(v)).trim();
const num = (v) => Number(v) || 0;

const normBranch = (v) => s(v).toLowerCase()
  .replace(/[\u064B-\u065F\u0670\u0640]/g, "").replace(/[أإآ]/g, "ا").replace(/ة/g, "ه").replace(/ى/g, "ي")
  .replace(/\s*\([^)]*\)|\s*\[[^\]]*\]/g, " ").replace(/^\s*فرع\s+/, "").replace(/\s+/g, " ").trim();

/** Doc id of the branch a stock row belongs to. */
function bucketOf(row) {
  const id = s(row && row.branchId);
  if (id) return /^[A-Za-z0-9_-]{1,200}$/.test(id) ? `b_${id}` : `h_${hash(`id:${id}`)}`;
  const name = normBranch(row && row.branchName);
  return name ? `h_${hash(`name:${name}`)}` : "general";
}

const hash = (text) => crypto.createHash("sha256").update(text).digest("hex").slice(0, 32);
const giftOf = (row) => s(row && (row.giftId || row.name)).toLowerCase();

/** Per row: its bucket, and a key unique inside it (old data may hold two rows of one gift). */
function rowSlots(rows) {
  const seen = new Map();
  return (rows || []).map((row) => {
    const bucket = bucketOf(row);
    const base = `${bucket}|${giftOf(row)}`;
    const nth = seen.get(base) || 0;
    seen.set(base, nth + 1);
    return { bucket, key: `g:${giftOf(row)}#${nth}` };
  });
}

const usedCollection = (db, eventId) => db.collection(`events/${eventId}/${SUBCOLLECTION}`);

const usedOf = (snap) => (snap && snap.exists && (snap.data() || {}).used) || {};
const unitsOf = (used) => Object.values(used).reduce((sum, u) => sum + num(u && u.n), 0);

/** Row of a counted entry whose own key is gone (the row got its branch id since). */
function findMovedRow(rows, entry) {
  const gift = giftOf(entry);
  const hits = [];
  rows.forEach((p, i) => {
    if (!p || giftOf(p) !== gift) return;
    const a = s(p.branchId).toLowerCase(), b = s(entry.branchId).toLowerCase();
    if (a && b ? a === b : normBranch(p.branchName) === normBranch(entry.branchName)) hits.push(i);
  });
  return hits.length === 1 ? hits[0] : -1;
}

/**
 * [rows] with the counts of these stock_used snapshots taken off. Rows that
 * lose nothing are returned as they are. `unmatched` = counts whose row was
 * removed from the campaign.
 */
function takeUsedOff(rows, snaps) {
  const out = (rows || []).slice();
  const at = new Map();
  rowSlots(out).forEach(({ bucket, key }, i) => at.set(`${bucket}|${key}`, i));
  const unmatched = [];
  for (const snap of snaps || []) {
    for (const [key, entry] of Object.entries(usedOf(snap))) {
      const n = num(entry && entry.n);
      if (n <= 0) continue;
      let i = at.has(`${snap.id}|${key}`) ? at.get(`${snap.id}|${key}`) : -1;
      if (i === -1) i = findMovedRow(out, entry);
      if (i === -1) {
        unmatched.push(entry);
        continue;
      }
      out[i] = Object.assign({}, out[i], { remainingQuantity: Math.max(0, num(out[i].remainingQuantity) - n) });
    }
  }
  return { rows: out, unmatched };
}

function emptyDoc(eventId, bucket) {
  return { eventId, bucket, used: {}, units: 0, sinceMs: 0, updatedAt: FieldValue.serverTimestamp() };
}

/** The branch docs of a campaign that hold a count. Read inside [tx], before its writes. */
async function readUsed(db, tx, eventId) {
  const snap = await tx.get(usedCollection(db, eventId).where("units", ">", 0));
  return snap.docs;
}

function clearUsed(tx, eventId, snaps) {
  for (const snap of snaps) tx.set(snap.ref, emptyDoc(eventId, snap.id));
}

/** Moves every pending count of the campaign onto its allocatedPrizes. Returns the units moved. */
async function foldStockUsed(db, eventId) {
  // Outside the transaction first: most calls find an earlier one did the work.
  const pending = await usedCollection(db, eventId).where("units", ">", 0).get();
  if (pending.empty) return 0;
  const eventRef = db.collection("events").doc(eventId);
  const result = await db.runTransaction(async (tx) => {
    const event = await tx.get(eventRef);
    const snaps = await readUsed(db, tx, eventId);
    if (!event.exists || snaps.length === 0) return { units: 0, unmatched: [] };
    const { rows, unmatched } = takeUsedOff((event.data() || {}).allocatedPrizes, snaps);
    tx.update(eventRef, { allocatedPrizes: rows });
    clearUsed(tx, eventId, snaps);
    return { units: snaps.reduce((sum, x) => sum + unitsOf(usedOf(x)), 0), unmatched };
  }, { maxAttempts: 10 });
  if (result.unmatched.length) {
    console.warn(JSON.stringify({
      severity: "WARNING", fn: "foldStockUsed", event: "stock_used_unmatched", eventId, rows: result.unmatched,
    }));
  }
  return result.units;
}

const folding = new Map();
/** After a claim: wait, then fold. Claims of the same campaign share one wait per instance. */
function foldSoon(db, eventId, delayMs = FOLD_DELAY_MS) {
  if (!folding.has(eventId)) {
    folding.set(eventId, new Promise((resolve) => setTimeout(resolve, delayMs)).then(() => {
      // A claim that lands from here on starts the next wait.
      folding.delete(eventId);
      return foldStockUsed(db, eventId);
    }));
  }
  return folding.get(eventId);
}

/** True when this write of a stock_used doc added a count (not a fold emptying it). */
function addedUnits(before, after) {
  return num(after && after.units) > num(before && before.units);
}

const switches = new WeakMap();
/** system_settings/claims.branchStockQueue, read at most every 30 s. Off when it cannot be read. */
async function stockQueueOn(db) {
  const hit = switches.get(db);
  if (hit && Date.now() - hit.at < 30000) return hit.on;
  let on = false;
  try {
    const snap = await db.collection("system_settings").doc("claims").get();
    on = snap.exists && (snap.data() || {}).branchStockQueue === true;
  } catch (_) {
    on = false;
  }
  switches.set(db, { on, at: Date.now() });
  return on;
}

/**
 * The stock a claim sees and draws from, inside its transaction.
 *
 * The rows returned by [rowsOf] are copies whose remainingQuantity already has
 * the pending counts off. Only the branches the claim really looks at are
 * read: [resolve] runs the row selection, notes which branches it looked at,
 * reads the ones it did not have yet and runs it again. So the selection code
 * stays the one it was, and a claim never depends on another branch's doc.
 */
class ClaimStock {
  constructor(db, tx, { queue, nowMs }) {
    this.db = db;
    this.tx = tx;
    this.queue = queue;
    this.nowMs = nowMs;
    this.loaded = new Map(); // `${eventId}|${bucket}` -> snapshot
    this.looked = new Map();
    this.events = new Map();
  }

  rowsOf(eventId, ref, rows) {
    const slots = rowSlots(rows);
    const drawn = new Array(slots.length).fill(0);
    const left = (i) => {
      const { bucket, key } = slots[i];
      const id = `${eventId}|${bucket}`;
      this.looked.set(id, { eventId, bucket });
      const base = num(rows[i] && rows[i].remainingQuantity);
      const used = num((usedOf(this.loaded.get(id))[key] || {}).n);
      return (used > 0 ? Math.max(0, base - used) : base) - drawn[i];
    };
    const view = rows.map((row, i) => Object.defineProperty(Object.assign({}, row), "remainingQuantity", {
      enumerable: true,
      get: () => left(i),
      set: (value) => { drawn[i] += left(i) - value; },
    }));
    this.events.set(eventId, { ref, rows, slots, drawn });
    return view;
  }

  /** Runs select() until every branch it looked at has been read. */
  async resolve(select) {
    for (;;) {
      this.looked.clear();
      this.events.clear();
      let result;
      let error = null;
      try {
        result = await select();
      } catch (e) {
        error = e;
      }
      const missing = [...this.looked].filter(([id]) => !this.loaded.has(id));
      if (missing.length === 0) {
        if (error) throw error;
        return result;
      }
      await Promise.all(missing.map(async ([id, { eventId, bucket }]) => {
        this.loaded.set(id, await this.tx.get(usedCollection(this.db, eventId).doc(bucket)));
      }));
    }
  }

  /** Writes what was drawn. Call after every read of the transaction. */
  write() {
    for (const [eventId, { ref, rows, slots, drawn }] of this.events) {
      if (!drawn.some((n) => n > 0)) continue;
      const snaps = [...new Set(slots.map((x) => x.bucket))]
        .map((bucket) => this.loaded.get(`${eventId}|${bucket}`)).filter(Boolean);
      const buckets = new Set(slots.filter((_, i) => drawn[i] > 0).map((x) => x.bucket));
      const stale = snaps.some((x) => {
        const since = x.exists ? num((x.data() || {}).sinceMs) : 0;
        return since > 0 && this.nowMs - since > STALE_MS;
      });
      if (this.queue && !stale) {
        for (const bucket of buckets) this._addUsed(eventId, bucket, rows, slots, drawn);
        continue;
      }
      // Straight onto the campaign, as before TAG-218, together with what
      // the branches this claim read still had pending.
      const pending = snaps.filter((x) => unitsOf(usedOf(x)) > 0);
      const next = takeUsedOff(rows, pending).rows.map((row, i) => (drawn[i] > 0
        ? Object.assign({}, row, { remainingQuantity: num(row.remainingQuantity) - drawn[i] })
        : Object.assign({}, row)));
      this.tx.update(ref, { allocatedPrizes: next });
      clearUsed(this.tx, eventId, pending);
    }
  }

  _addUsed(eventId, bucket, rows, slots, drawn) {
    const snap = this.loaded.get(`${eventId}|${bucket}`);
    const used = Object.assign({}, usedOf(snap));
    slots.forEach((slot, i) => {
      if (slot.bucket !== bucket || !(drawn[i] > 0)) return;
      const row = rows[i] || {};
      used[slot.key] = {
        n: num((used[slot.key] || {}).n) + drawn[i],
        giftId: s(row.giftId), name: s(row.name), branchId: s(row.branchId), branchName: s(row.branchName),
      };
    });
    this.tx.set(usedCollection(this.db, eventId).doc(bucket), {
      eventId, bucket, used, units: unitsOf(used),
      sinceMs: (snap.exists && num((snap.data() || {}).sinceMs)) || this.nowMs,
      updatedAt: FieldValue.serverTimestamp(),
    });
  }
}

module.exports = {
  SUBCOLLECTION, FOLD_DELAY_MS, STALE_MS, ClaimStock, normBranch, bucketOf, rowSlots, takeUsedOff,
  readUsed, clearUsed, foldStockUsed, foldSoon, addedUnits, stockQueueOn, usedCollection,
  _test: {
    forgetSwitch: (db) => switches.delete(db),
    /** For this process only: test files share one emulator, so none may write the real switch. */
    fixSwitch: (db, on) => switches.set(db, { on, at: Infinity }),
  },
};
