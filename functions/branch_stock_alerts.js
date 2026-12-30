/**
 * TAG-152: low branch gift-stock alerts for the admin.
 *
 * On every campaign write, the gift units left per branch are computed from
 * events.allocatedPrizes (same strict rule as the claim: once a campaign has
 * any branch row, general rows back no branch). When a branch drops below
 * the threshold an alert doc is opened (or updated) in
 * branch_stock_alerts/{eventId}__{branchKey}; when stock is refilled above
 * it, or the campaign stops, the alert is resolved. Admins read the open
 * alerts on the dashboard. Only these triggers write the collection.
 *
 * TAG-266: with branchStockLive on, a claim does not write the campaign, so
 * onStockUsedWritten calls applyBranchStockAlerts too, with the rows after the
 * waiting counts were taken off. An alert can then be open while the campaign
 * doc never showed the branch below the threshold; `check` finds those.
 *
 * Threshold: events.lowBranchStockThreshold (per campaign), else
 * system_settings/stock_alerts.lowBranchStockThreshold, else 10.
 */
const { addedUnits, foldSoon, stockAfterCount, stockLiveOn } = require("./stock_used");

const DEFAULT_LOW_STOCK_THRESHOLD = 10;
const ALL_BRANCHES_KEY = "__all__";

function isGeneralRow(p) {
  return !String((p && p.branchId) || "").trim() && !String((p && p.branchName) || "").trim();
}

function safeKey(raw) {
  return String(raw || "").trim().replace(/[\/\s#\[\]*?.]+/g, "_").slice(0, 120) || "_";
}

/** Map branchKey -> { branchId, branchName, remaining, allocated }. */
function branchStockTotals(prizes) {
  const rows = Array.isArray(prizes) ? prizes.filter(Boolean) : [];
  const strict = rows.some((p) => !isGeneralRow(p));
  const out = new Map();
  for (const p of rows) {
    const general = isGeneralRow(p);
    if (strict && general) continue;
    const branchId = String(p.branchId || "").trim();
    const branchName = String(p.branchName || "").trim();
    const key = general ? ALL_BRANCHES_KEY : (branchId || branchName.toLowerCase());
    const cur = out.get(key) || { branchId, branchName: general ? "كل الفروع" : branchName, remaining: 0, allocated: 0 };
    cur.remaining += Math.max(0, Number(p.remainingQuantity || 0));
    cur.allocated += Math.max(0, Number(p.allocatedQuantity || 0));
    if (!cur.branchName && branchName) cur.branchName = branchName;
    out.set(key, cur);
  }
  return out;
}

function validThreshold(v) {
  const n = Number(v);
  return Number.isFinite(n) && n >= 0 && n <= 100000 ? Math.floor(n) : null;
}

function thresholdFor(event, settings) {
  const own = validThreshold(event && event.lowBranchStockThreshold);
  if (own !== null) return own;
  const global = validThreshold(settings && settings.lowBranchStockThreshold);
  return global !== null ? global : DEFAULT_LOW_STOCK_THRESHOLD;
}

/** Nothing alert-related changed: skip the trigger (claims write often). */
function stockUnchanged(before, after) {
  if (!before || !after) return false;
  return JSON.stringify(before.allocatedPrizes || []) === JSON.stringify(after.allocatedPrizes || []) &&
    (before.isActive !== false) === (after.isActive !== false) &&
    before.lowBranchStockThreshold === after.lowBranchStockThreshold;
}

/**
 * Alert docs to open/update and to resolve for one campaign write.
 * An alert is (re)written only when the branch's units changed while below
 * the threshold, so a quiet campaign causes no writes.
 */
function planBranchStockAlerts(eventId, before, after, threshold) {
  const open = [];
  const resolve = [];
  // Not below the threshold in either copy, but an alert may be open (TAG-266).
  const check = [];
  const live = !!after && after.isActive !== false;
  const prev = branchStockTotals(before && before.allocatedPrizes);
  const next = live ? branchStockTotals(after.allocatedPrizes) : new Map();
  for (const [key, cur] of next) {
    if (cur.allocated <= 0) continue; // branch never had stock: nothing to warn about
    const old = prev.get(key);
    if (cur.remaining < threshold) {
      if (!old || old.remaining !== cur.remaining || !(old.remaining < threshold) ||
          (before && before.lowBranchStockThreshold !== after.lowBranchStockThreshold)) {
        open.push({ docId: `${safeKey(eventId)}__${safeKey(key)}`, key, ...cur });
      }
    } else if (old && old.remaining < threshold) {
      resolve.push({ docId: `${safeKey(eventId)}__${safeKey(key)}`, key });
    } else if (old && (cur.remaining > old.remaining || cur.allocated > old.allocated ||
        before.lowBranchStockThreshold !== after.lowBranchStockThreshold)) {
      check.push({ docId: `${safeKey(eventId)}__${safeKey(key)}`, key });
    }
  }
  for (const [key, old] of prev) {
    if (next.has(key)) continue;
    if (old.allocated > 0 && old.remaining < threshold) {
      resolve.push({ docId: `${safeKey(eventId)}__${safeKey(key)}`, key });
    } else if (old.allocated > 0) {
      check.push({ docId: `${safeKey(eventId)}__${safeKey(key)}`, key });
    }
  }
  return { open, resolve, check };
}

let settingsCache = null;
let settingsAt = 0;
async function loadAlertSettings(db) {
  const now = Date.now();
  if (settingsCache && now - settingsAt < 60000) return settingsCache;
  try {
    const snap = await db.collection("system_settings").doc("stock_alerts").get();
    settingsCache = snap.exists ? (snap.data() || {}) : {};
  } catch (_) {
    settingsCache = settingsCache || {};
  }
  settingsAt = now;
  return settingsCache;
}

async function applyBranchStockAlerts(db, admin, eventId, before, after) {
  if (stockUnchanged(before, after)) return { open: 0, resolve: 0 };
  const settings = await loadAlertSettings(db);
  const threshold = thresholdFor(after || before, settings);
  const plan = planBranchStockAlerts(eventId, before, after, threshold);
  const col = db.collection("branch_stock_alerts");
  if (plan.check.length) {
    const snaps = await db.getAll(...plan.check.map((a) => col.doc(a.docId)));
    snaps.forEach((snap, i) => {
      if (snap.exists && (snap.data() || {}).status === "open") plan.resolve.push(plan.check[i]);
    });
  }
  if (!plan.open.length && !plan.resolve.length) return { open: 0, resolve: 0 };
  const batch = db.batch();
  const ts = admin.firestore.FieldValue.serverTimestamp();
  const ev = after || before || {};
  for (const a of plan.open) {
    batch.set(col.doc(a.docId), {
      eventId,
      eventName: String(ev.eventName || "").slice(0, 200),
      companySlug: String(ev.companySlug || "").slice(0, 120),
      branchKey: a.key,
      branchId: a.branchId,
      branchName: a.branchName,
      remaining: a.remaining,
      allocated: a.allocated,
      threshold,
      status: "open",
      updatedAt: ts,
    }, { merge: true });
  }
  for (const r of plan.resolve) {
    batch.set(col.doc(r.docId), { status: "resolved", resolvedAt: ts, updatedAt: ts }, { merge: true });
  }
  await batch.commit();
  return { open: plan.open.length, resolve: plan.resolve.length };
}

/**
 * One write of events/{eventId}/stock_used/{bucket} (trigger onStockUsedWritten).
 * Moves the counts onto the campaign a few seconds later; with branchStockLive
 * on only when a gift of the branch ran out, and it works out the alerts here.
 */
async function handleStockUsedWritten(db, admin, { eventId, bucket }, before, after, fold = foldSoon) {
  if (!addedUnits(before, after)) return;
  if (await stockLiveOn(db)) {
    let stock;
    try {
      stock = await stockAfterCount(db, eventId, bucket, before, after);
    } catch (e) {
      // The sweep moves the counts; only this alert check is missed.
      console.error("stock after a claim could not be read", e);
      return;
    }
    if (!stock) return;
    try {
      await applyBranchStockAlerts(db, admin, eventId,
        Object.assign({}, stock.event, { allocatedPrizes: stock.before }),
        Object.assign({}, stock.event, { allocatedPrizes: stock.rows }));
    } catch (e) {
      console.error("branch stock alert failed", e);
    }
    if (!stock.ranOut) return;
  }
  for (let attempt = 1; ; attempt++) {
    try {
      await fold(db, eventId);
      return;
    } catch (e) {
      if (attempt >= 4) throw e;
    }
  }
}

module.exports = {
  handleStockUsedWritten,
  DEFAULT_LOW_STOCK_THRESHOLD,
  branchStockTotals,
  thresholdFor,
  stockUnchanged,
  planBranchStockAlerts,
  applyBranchStockAlerts,
  _resetSettingsCache: () => { settingsCache = null; settingsAt = 0; },
};
