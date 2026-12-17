/**
 * TAG-152: low branch gift-stock alerts for the admin.
 *
 * On every campaign write, the gift units left per branch are computed from
 * events.allocatedPrizes (same strict rule as the claim: once a campaign has
 * any branch row, general rows back no branch). When a branch drops below
 * the threshold an alert doc is opened (or updated) in
 * branch_stock_alerts/{eventId}__{branchKey}; when stock is refilled above
 * it, or the campaign stops, the alert is resolved. Admins read the open
 * alerts on the dashboard. Only this trigger writes the collection.
 *
 * Threshold: events.lowBranchStockThreshold (per campaign), else
 * system_settings/stock_alerts.lowBranchStockThreshold, else 10.
 */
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
    }
  }
  for (const [key, old] of prev) {
    if (next.has(key)) continue;
    if (old.allocated > 0 && old.remaining < threshold) {
      resolve.push({ docId: `${safeKey(eventId)}__${safeKey(key)}`, key });
    }
  }
  return { open, resolve };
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
  if (!plan.open.length && !plan.resolve.length) return { open: 0, resolve: 0 };
  const col = db.collection("branch_stock_alerts");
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

module.exports = {
  DEFAULT_LOW_STOCK_THRESHOLD,
  branchStockTotals,
  thresholdFor,
  stockUnchanged,
  planBranchStockAlerts,
  applyBranchStockAlerts,
  _resetSettingsCache: () => { settingsCache = null; settingsAt = 0; },
};
