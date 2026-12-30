const test = require("node:test");
const assert = require("node:assert/strict");
const {
  branchStockTotals, thresholdFor, stockUnchanged, planBranchStockAlerts,
  applyBranchStockAlerts, DEFAULT_LOW_STOCK_THRESHOLD, _resetSettingsCache,
} = require("../branch_stock_alerts");

const row = (gift, branch, rem, alloc = 20) => ({
  giftId: gift, name: gift, branchId: branch, branchName: branch ? `فرع ${branch}` : "",
  allocatedQuantity: alloc, remainingQuantity: rem,
});
const ev = (rows, extra = {}) => Object.assign({ eventName: "مهرجان", companySlug: "c", isActive: true, allocatedPrizes: rows }, extra);

test("default threshold is 10; campaign and global settings override it", () => {
  assert.equal(DEFAULT_LOW_STOCK_THRESHOLD, 10);
  assert.equal(thresholdFor({}, {}), 10);
  assert.equal(thresholdFor({}, { lowBranchStockThreshold: 5 }), 5);
  assert.equal(thresholdFor({ lowBranchStockThreshold: 3 }, { lowBranchStockThreshold: 5 }), 3);
  assert.equal(thresholdFor({ lowBranchStockThreshold: "x" }, {}), 10);
});

test("totals per branch skip general rows in a strict campaign", () => {
  const t = branchStockTotals([row("g1", "b1", 4), row("g2", "b1", 3), row("g1", "", 50)]);
  assert.equal(t.size, 1);
  assert.equal(t.get("b1").remaining, 7);
  const pool = branchStockTotals([row("g1", "", 6)]);
  assert.equal(pool.get("__all__").remaining, 6);
});

test("crossing below the threshold opens an alert", () => {
  const plan = planBranchStockAlerts("E", ev([row("g1", "b1", 10)]), ev([row("g1", "b1", 9)]), 10);
  assert.equal(plan.open.length, 1);
  assert.equal(plan.open[0].remaining, 9);
  assert.equal(plan.open[0].docId, "E__b1");
  assert.equal(plan.resolve.length, 0);
});

test("above the threshold: no write", () => {
  const plan = planBranchStockAlerts("E", ev([row("g1", "b1", 15)]), ev([row("g1", "b1", 14)]), 10);
  assert.deepEqual(plan, { open: [], resolve: [], check: [] });
});

test("refill above the threshold resolves the alert", () => {
  const plan = planBranchStockAlerts("E", ev([row("g1", "b1", 2)]), ev([row("g1", "b1", 30, 50)]), 10);
  assert.equal(plan.open.length, 0);
  assert.deepEqual(plan.resolve.map((r) => r.docId), ["E__b1"]);
});

test("stopped campaign resolves its alerts", () => {
  const plan = planBranchStockAlerts("E", ev([row("g1", "b1", 2)]), ev([row("g1", "b1", 2)], { isActive: false }), 10);
  assert.deepEqual(plan.resolve.map((r) => r.docId), ["E__b1"]);
});

test("a branch that never had stock raises no alert", () => {
  const plan = planBranchStockAlerts("E", null, ev([row("g1", "b1", 0, 0)]), 10);
  assert.equal(plan.open.length, 0);
});

test("unchanged stock skips the trigger", () => {
  assert.equal(stockUnchanged(ev([row("g1", "b1", 2)]), ev([row("g1", "b1", 2)], { eventName: "x" })), true);
  assert.equal(stockUnchanged(ev([row("g1", "b1", 2)]), ev([row("g1", "b1", 1)])), false);
});

test("apply writes open and resolved docs in one batch", async () => {
  _resetSettingsCache();
  const sets = [];
  const db = {
    collection: (name) => ({
      doc: (id) => ({
        path: `${name}/${id}`,
        get: async () => ({ exists: name === "system_settings", data: () => ({ lowBranchStockThreshold: 5 }) }),
      }),
    }),
    batch: () => ({ set: (ref, data) => sets.push([ref.path, data]), commit: async () => {} }),
  };
  const admin = { firestore: { FieldValue: { serverTimestamp: () => "TS" } } };
  const before = ev([row("g1", "b1", 6), row("g1", "b2", 1)]);
  const after = ev([row("g1", "b1", 4), row("g1", "b2", 30, 50)]);
  const out = await applyBranchStockAlerts(db, admin, "E", before, after);
  assert.deepEqual(out, { open: 1, resolve: 1 });
  const open = sets.find(([p]) => p === "branch_stock_alerts/E__b1")[1];
  assert.equal(open.status, "open");
  assert.equal(open.remaining, 4);
  assert.equal(open.threshold, 5);
  assert.equal(sets.find(([p]) => p === "branch_stock_alerts/E__b2")[1].status, "resolved");
});
