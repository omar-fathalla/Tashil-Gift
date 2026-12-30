"use strict";
/**
 * TAG-277: a small copy of a running campaign for the rep app.
 *
 * events/{id} carries the stock rows of every branch (about 115 KB on a big
 * campaign) and a rep needs those of one. The server keeps next to it:
 *
 *   events/{id}/rep_view/base            the campaign without allocatedPrizes, plus
 *     repView: { schemaVersion, tracksStock, strictBranchStock, anyStockLeft,
 *                giftUnits, gifts, stockBranches, sourceUpdatedAt }
 *   events/{id}/rep_view/{bucketOf(branch)}   strict campaign: one per branch
 *     { schemaVersion, branchId, branchName, rows }
 *   events/{id}/rep_view/general         one stock for all branches: its rows
 *
 * `gifts` is every gift of every branch once and `stockBranches` every branch
 * that has a row, both without balances. `giftUnits` is how many gifts the
 * campaign has been given in all its branches, for the offer terms (TAG-365;
 * a doc from before it has none). The rows already have the counts that
 * wait in stock_used taken off, so a page must not subtract them again.
 *
 * It is a copy to show, never a source: a claim does not read it, and nothing
 * here writes the campaign. Every run reads the campaign again after it holds
 * the copies it may write, so triggers may come late, twice or out of order.
 *
 * Off until system_settings/claims.repBranchView is true
 * (scripts/rep_view.js). Without the docs the app reads the whole campaign.
 */
const { isDeepStrictEqual } = require("util");
const { bucketOf, readUsed, takeUsedOff, repViewOn } = require("./stock_used");
const { sameName } = require("./daily_summary");
const { branchesForEvent } = require("./public_company_slugs");

const SUBCOLLECTION = "rep_view";
const BASE = "base";
const GENERAL = "general";
/** Raise it when an older app would misread the docs: it then reads the campaign. */
const SCHEMA = 1;
/** Written with every stock change, or not a rep's business. */
const LEFT_OUT = new Set([
  "allocatedPrizes", "stockRev", "updatedAt", "updatedBy", "agencyName",
  "hasCustomAgencyCredentials", "customAgencyUsername", "customAgencyPassword", "customAgencyCredentialVersion",
]);

const s = (v) => (v === undefined || v === null ? "" : String(v)).trim();
const list = (v) => (Array.isArray(v) ? v : []);
const left = (row) => Math.max(0, Number(row.remainingQuantity) || 0);
const isGeneral = (row) => !s(row.branchId) && !s(row.branchName);
/** EventModel reads both lists without blanks and repeats. */
const names = (v) => [...new Set(list(v).map(s).filter(Boolean))];

/** CompanyGiftsService.isSameBranch: two ids decide, else the whole name. */
function sameBranch(row, branch) {
  const a = s(row.branchId).toLowerCase(), b = s(branch.id).toLowerCase();
  return a && b ? a === b : sameName(row.branchName, branch.name);
}

function campaignBranches(event) {
  const ids = names(event.branchIds);
  return names(event.branchNames).map((name, i) => ({ id: ids[i] || "", name }));
}

/** The campaign names no branch of its own, or runs in all of them. */
const wholeChain = (event) => (event.isAllBranches ?? true) === true || !names(event.branchNames).length;

function distinct(items, keyOf) {
  const seen = new Set();
  return items.filter((item) => {
    const key = keyOf(item);
    return !seen.has(key) && seen.add(key);
  });
}

/**
 * The docs of one campaign (pure): Map of doc id -> data. [rows] = its stock
 * rows with the waiting counts off; [chain] = the branches ({id, name}) a
 * campaign of a whole chain runs in.
 */
function buildRepView(event, rows, { chain = [], sourceUpdatedAt = null } = {}) {
  const all = list(rows).filter((r) => r && typeof r === "object");
  const strict = all.some((r) => !isGeneral(r));
  const base = {};
  for (const [key, value] of Object.entries(event)) if (!LEFT_OUT.has(key)) base[key] = value;
  const gift = (r) => {
    const out = {};
    for (const k of ["giftId", "name", "giftType", "unitValue", "imageUrl"]) if (r[k] !== undefined && r[k] !== null) out[k] = r[k];
    return out;
  };
  const own = campaignBranches(event);
  const whole = wholeChain(event);
  // A branch taken out of the campaign keeps its rows (TAG-210): not counted.
  const counts = (r) => (isGeneral(r) ? !strict : whole || own.some((b) => sameBranch(r, b)));
  base.repView = {
    schemaVersion: SCHEMA,
    tracksStock: all.length > 0,
    strictBranchStock: strict,
    anyStockLeft: all.some((r) => !(strict && isGeneral(r)) && left(r) > 0),
    giftUnits: all.filter(counts).reduce((n, r) => n + Math.max(0, Number(r.allocatedQuantity) || 0), 0),
    gifts: distinct(all.map(gift), (g) => JSON.stringify([s(g.giftId), s(g.name), s(g.giftType), Number(g.unitValue) || 0])),
    stockBranches: distinct(
      all.filter((r) => !isGeneral(r)).map((r) => ({ id: s(r.branchId), name: s(r.branchName) })),
      (b) => JSON.stringify([b.id.toLowerCase(), b.name])),
    sourceUpdatedAt,
  };
  const docs = new Map([[BASE, base]]);
  if (!all.length) return docs;
  if (!strict) return docs.set(GENERAL, { schemaVersion: SCHEMA, branchId: "", branchName: "", rows: all });

  const branches = [...own];
  if (whole) {
    branches.push(...chain, ...base.repView.stockBranches);
  }
  for (const branch of branches) {
    const id = bucketOf({ branchId: branch.id, branchName: branch.name });
    if (id === GENERAL || docs.has(id)) continue;
    docs.set(id, {
      schemaVersion: SCHEMA, branchId: s(branch.id), branchName: s(branch.name),
      rows: all.filter((r) => !isGeneral(r) && sameBranch(r, branch)),
    });
  }
  return docs;
}

const view = (db, eventId) => db.collection("events").doc(eventId).collection(SUBCOLLECTION);

const CHAIN_CACHE_MS = 10 * 60 * 1000;
const branchCache = new WeakMap();
/** Every branch doc; asked for by strict campaigns of a whole chain only. */
async function allBranches(db) {
  const hit = branchCache.get(db);
  if (hit && Date.now() - hit.at < CHAIN_CACHE_MS) return hit.branches;
  const snap = await db.collection("branches")
    .select("retailChainId", "branchName", "branchCode", "city", "createdAt", "receiptSignature").get();
  const branches = snap.docs.map((d) => ({ id: d.id, data: d.data() || {} }));
  branchCache.set(db, { branches, at: Date.now() });
  return branches;
}

/** The campaign and its waiting counts at one moment, without holding either. */
async function readSource(db, eventId) {
  const [event, used] = await db.runTransaction(async (tx) => [
    await tx.get(db.collection("events").doc(eventId)),
    await readUsed(db, tx, eventId),
  ], { readOnly: true });
  if (!event.exists) return null;
  const data = event.data() || {};
  const rows = takeUsedOff(list(data.allocatedPrizes), used).rows;
  let chain = [];
  if (wholeChain(data) && rows.some((r) => r && !isGeneral(r))) {
    chain = branchesForEvent(await allBranches(db), {
      retailChainId: data.retailChainId, branchIds: list(data.branchIds), branchNames: list(data.branchNames),
    }).map((b) => ({ id: b.id, name: s(b.data.branchName) }));
  }
  return buildRepView(data, rows, { chain, sourceUpdatedAt: event.updateTime });
}

/** The time of the source is a note, not a change. */
function sameDoc(a, b) {
  const plain = (d) => (d && d.repView ? { ...d, repView: { ...d.repView, sourceUpdatedAt: null } } : d);
  return isDeepStrictEqual(plain(a), plain(b));
}

/**
 * Brings the docs of a campaign up to date and writes only those that changed.
 * With [bucket] (one branch's count changed) only that branch and the base are
 * looked at. Returns how many docs were written or removed.
 */
async function syncRepView(db, eventId, { bucket = null, dryRun = false } = {}) {
  const col = view(db, eventId);
  const result = await db.runTransaction(async (tx) => {
    const stored = new Map();
    const held = bucket ? await tx.getAll(col.doc(BASE), col.doc(bucket)) : (await tx.get(col)).docs;
    for (const d of held) if (d.exists) stored.set(d.id, d.data());
    if (bucket && stored.size < 2) return null; // Not built yet, or the row has no id: look at all.
    // Read after the docs above are held: whoever writes them next reads later.
    const wanted = (await readSource(db, eventId)) || new Map();
    let changed = 0;
    for (const [id, data] of wanted) {
      if (bucket && !stored.has(id)) continue;
      if (stored.has(id) && sameDoc(stored.get(id), data)) continue;
      changed++;
      if (!dryRun) tx.set(col.doc(id), data);
    }
    for (const id of stored.keys()) {
      if (wanted.has(id)) continue;
      changed++;
      if (!dryRun) tx.delete(col.doc(id));
    }
    return changed;
  }, { maxAttempts: 10 });
  return result === null ? syncRepView(db, eventId, { dryRun }) : result;
}

const queues = new Map();
/** syncRepView, where calls that wait behind a running one share the next run. */
function syncSoon(db, eventId, bucket = null) {
  const key = `${eventId}|${bucket || ""}`;
  const q = queues.get(key) || { running: null, next: null };
  queues.set(key, q);
  if (q.next) return q.next;
  const start = () => {
    q.next = null;
    q.running = syncRepView(db, eventId, { bucket }).finally(() => {
      q.running = null;
      if (!q.next) queues.delete(key);
    });
    return q.running;
  };
  if (!q.running) return start();
  q.next = q.running.then(start, start);
  return q.next;
}

/** For the triggers: never throws, so nothing else of the trigger is lost. */
async function keepRepView(db, eventId, bucket = null) {
  for (let attempt = 1; ; attempt++) {
    try {
      if (await repViewOn(db)) await syncSoon(db, eventId, bucket);
      return;
    } catch (e) {
      if (attempt >= 4) {
        console.error("rep view not updated", eventId, e);
        return;
      }
      await new Promise((r) => setTimeout(r, 300 * 2 ** attempt));
    }
  }
}

/**
 * Every ten minutes: what a lost trigger or a branch added to a chain left
 * behind on the running campaigns. Returns how many had to be corrected.
 */
async function sweepRepViews(db) {
  if (!(await repViewOn(db))) return 0;
  let corrected = 0;
  for (const { id } of (await db.collection("events").where("isActive", "==", true).select().get()).docs) {
    try {
      if (await syncSoon(db, id)) corrected++;
    } catch (e) {
      console.error("rep view not swept", id, e);
    }
  }
  return corrected;
}

/** A write of the campaign; claims and balances write it too. */
const onEventWritten = (db, eventId, before, after) =>
  (before || after ? keepRepView(db, eventId) : undefined);

/** A write of stock_used/{bucket}. Counts are emptied together with a campaign write. */
const onStockUsedWritten = (db, { eventId, bucket }, after) =>
  (after && Number(after.units) > 0 ? keepRepView(db, eventId, bucket) : undefined);

async function removeRepView(db, eventId) {
  const docs = (await view(db, eventId).select().get()).docs;
  for (let i = 0; i < docs.length; i += 400) {
    const batch = db.batch();
    docs.slice(i, i + 400).forEach((d) => batch.delete(d.ref));
    await batch.commit();
  }
  return docs.length;
}

module.exports = {
  SUBCOLLECTION, BASE, GENERAL, SCHEMA, buildRepView, syncRepView, removeRepView, sweepRepViews, onEventWritten, onStockUsedWritten,
};
