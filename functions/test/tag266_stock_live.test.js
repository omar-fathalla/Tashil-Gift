// TAG-266: with branchStockLive on, a claim leaves the campaign doc alone.
// The real stock (campaign minus stock_used) is what the pages show, and it
// must stay right after every kind of write.
const test = require("node:test");
const assert = require("node:assert/strict");
const { FieldValue } = require("firebase-admin/firestore");
const { fakeDb } = require("./support/fake_firestore");
const { applyCampaignPrizeClaim } = require("../security_functions")._testing;
const { bulk, settlement } = require("../branch_allocations")._test;
const { bucketOf, foldStockUsed, sweepStockUsed, stockLiveOn, takeUsedOff, LIVE_STALE_MS, STALE_MS } = require("../stock_used");
const { applyBranchStockAlerts, handleStockUsedWritten, _resetSettingsCache } = require("../branch_stock_alerts");
const { plan, run } = require("../scripts/stock_used_status");
const parity = require("../../test/fixtures/pending_stock_parity.json");

const admin = { firestore: { FieldValue } };
const row = (branchId, giftId, remainingQuantity, extra = {}) => Object.assign({
  giftId, name: `هدية ${giftId}`, giftType: "product", unitValue: 0, branchId, branchName: `فرع ${branchId}`,
  allocatedQuantity: 100, remainingQuantity,
}, extra);

function seed({ queue = true, live = true, rows = [row("b1", "cup", 30), row("b1", "pen", 30), row("b2", "cup", 30)], event = {}, more = {} } = {}) {
  _resetSettingsCache();
  return fakeDb(Object.assign({
    "system_settings/claims": { branchStockQueue: queue, branchStockLive: live },
    "events/E": Object.assign({ companySlug: "co", eventName: "مهرجان", isActive: true, balanceMode: "campaign_only", allocatedPrizes: rows }, event),
  }, more));
}

const usedDocs = (db, id) => [...db.store].filter(([k, v]) => k.startsWith(`events/${id}/stock_used/`) && v.units > 0)
  .map(([k, v]) => ({ id: k.split("/").pop(), exists: true, data: () => v }));
const written = (db, id = "E") => db.store.get(`events/${id}`).allocatedPrizes.map((p) => p.remainingQuantity);
/** What the pages show. */
const real = (db, id = "E") => takeUsedOff(db.store.get(`events/${id}`).allocatedPrizes, usedDocs(db, id)).rows.map((p) => p.remainingQuantity);

/** A claim, then the triggers it sets off, as they run on the server. */
async function claim(db, branchId, giftId, { count = 1, eventId = "E", ...input } = {}) {
  const before = new Map([...db.store].map(([k, v]) => [k, structuredClone(v)]));
  const res = await applyCampaignPrizeClaim(db, Object.assign({
    eventId, actor: { staff: true, uid: "a" },
    decrements: [{ prizeIdentifier: giftId, branchId, count, gameType: "claim" }],
  }, input));
  const folds = [];
  for (const [path, after] of [...db.store]) {
    const m = path.match(/^events\/([^/]+)\/stock_used\/([^/]+)$/);
    if (!m) continue;
    await handleStockUsedWritten(db, admin, { eventId: m[1], bucket: m[2] }, before.get(path) || null, structuredClone(after),
      async (d, id) => { folds.push(id); await foldStockUsed(d, id); });
  }
  return { res, folds };
}
const alert = (db, branch) => db.store.get(`branch_stock_alerts/E__${branch}`);

for (const c of parity) {
  test(`parity: ${c.name}`, () => {
    const snaps = c.used.map((used) => ({ id: bucketOf(Object.values(used)[0]), exists: true, data: () => ({ used }) }));
    assert.deepEqual(takeUsedOff(c.rows, snaps).rows.map((r) => r.remainingQuantity), c.left);
  });
}

test("a claim does not write the campaign doc, and the shown stock is right at once", async () => {
  const db = seed();
  const doc = JSON.stringify(db.store.get("events/E"));
  for (let i = 0; i < 5; i++) assert.deepEqual((await claim(db, "b1", "cup")).folds, []);
  await claim(db, "b2", "cup", { count: 2 });
  assert.equal(JSON.stringify(db.store.get("events/E")), doc);
  assert.deepEqual(real(db), [25, 30, 28]);
});

test("switch off: every claim moves its count as before", async () => {
  const db = seed({ live: false });
  assert.deepEqual((await claim(db, "b1", "cup")).folds, ["E"]);
  assert.deepEqual(written(db), [29, 30, 30]);
});

test("the switch means nothing without the queue, and off when the settings cannot be read", async () => {
  assert.equal(await stockLiveOn(seed()), true);
  assert.equal(await stockLiveOn(seed({ queue: false })), false);
  assert.equal(await stockLiveOn(fakeDb({})), false);
});

test("the last unit is moved at once, for pages opened before this change", async () => {
  const db = seed({ rows: [row("b1", "cup", 2), row("b1", "pen", 30)] });
  assert.deepEqual((await claim(db, "b1", "cup")).folds, []);
  assert.deepEqual((await claim(db, "b1", "cup")).folds, ["E"]);
  assert.deepEqual(written(db), [0, 30]);
  assert.deepEqual((await claim(db, "b1", "pen")).folds, []);
  await assert.rejects(claim(db, "b1", "cup"));
});

test("counts may wait for the sweep without the next claim writing the campaign", async () => {
  const db = seed();
  await claim(db, "b1", "cup", { nowMs: Date.now() - STALE_MS - 1000 });
  await claim(db, "b1", "cup");
  assert.deepEqual(written(db), [30, 30, 30]);
  assert.deepEqual(real(db), [28, 30, 30]);

  const stuck = seed();
  await claim(stuck, "b1", "cup", { nowMs: Date.now() - LIVE_STALE_MS - 1000 });
  await claim(stuck, "b1", "cup");
  assert.deepEqual(written(stuck), [28, 30, 30]);
});

test("the sweep moves the counts of every campaign, stopped ones too, whatever the switch", async () => {
  const db = seed({ more: { "events/S": { companySlug: "co2", isActive: true, balanceMode: "campaign_only", allocatedPrizes: [row("b1", "cup", 9)] } } });
  await claim(db, "b1", "cup");
  await claim(db, "b1", "cup", { eventId: "S" });
  db.store.get("events/S").isActive = false;
  db.store.get("system_settings/claims").branchStockLive = false;
  assert.deepEqual(await sweepStockUsed(db), { events: 2, units: 2, failed: 0 });
  assert.deepEqual([written(db), written(db, "S")], [[29, 30, 30], [8]]);
  assert.deepEqual(await sweepStockUsed(db), { events: 0, units: 0, failed: 0 });
});

test("shared stock: a gift taken from another campaign shows there at once and is never given twice", async () => {
  const db = seed({
    rows: [row("", "pen", 5, { branchName: "" })], event: { balanceMode: "shared" },
    more: { "events/S": { companySlug: "co", isActive: true, allocatedPrizes: [row("", "cup", 2, { branchName: "" })] } },
  });
  const first = await claim(db, "", "cup");
  assert.equal(first.res.applied[0].stockEventId, "S");
  assert.deepEqual([written(db, "S"), real(db, "S")], [[2], [1]]);
  // The campaign that owns the stock hands out the last one itself.
  await claim(db, "", "cup", { eventId: "S" });
  assert.deepEqual(real(db, "S"), [0]);
  await assert.rejects(claim(db, "", "cup"));
  await assert.rejects(claim(db, "", "cup", { eventId: "S" }));
});

test("after any mix of claims, saves, settlements, sweeps and switch flips the shown stock is right", async () => {
  // Fixed sequence of a small generator, so a failure can be run again.
  let x = 7;
  const rnd = (n) => (x = (x * 48271) % 2147483647) % n;
  const db = seed();
  const expected = [30, 30, 30];
  const at = [["b1", "cup"], ["b1", "pen"], ["b2", "cup"]];
  for (let step = 0; step < 300; step++) {
    const i = rnd(3);
    const [b, g] = at[i];
    const kind = rnd(12);
    if (kind < 8) {
      if (expected[i] === 0) await assert.rejects(claim(db, b, g));
      else { await claim(db, b, g); expected[i]--; }
    } else if (kind === 8) {
      await sweepStockUsed(db);
    } else if (kind === 9) {
      const from = db.store.get("events/E").allocatedPrizes[i].allocatedQuantity;
      await bulk(db, { events: [{ eventId: "E", edits: [{ ...row(b, g, 0), from, to: from + 5 }] }], movements: [] }, "co", "t");
      expected[i] += 5;
    } else if (kind === 10) {
      const { _test } = require("../stock_used");
      _test.fixSwitch(db, rnd(4) > 0, rnd(4) > 0);
    } else if (rnd(6) === 0) {
      const rows = db.store.get("events/E").allocatedPrizes.map((p) => Object.assign({}, p, { allocatedQuantity: 20, remainingQuantity: 20 }));
      await settlement(db, {
        eventId: "E", allocatedPrizes: rows,
        settlement: { branchSnapshots: {}, totalAllocatedBefore: 60, totalClaimed: 2, totalReturned: 58, newAllocatedStock: 60 },
        movement: { giftId: "E", giftName: "تسوية", movementType: "settlement_cycle", quantityChange: 0, previousTotal: 0, newTotal: 0, previousAvailable: 0, newAvailable: 0 },
      }, "co", "t");
      expected.fill(20);
    }
    assert.deepEqual(real(db), expected, `step ${step}`);
  }
  await sweepStockUsed(db);
  assert.deepEqual(written(db), expected);
});

test("low stock alerts follow the real stock, and close when it is refilled or the campaign stops", async () => {
  const rows = [row("b1", "cup", 12), row("b2", "cup", 50)];
  const db = seed({ rows });
  await claim(db, "b1", "cup", { count: 2 });
  assert.equal(alert(db, "b1"), undefined);
  await claim(db, "b1", "cup");
  assert.deepEqual([alert(db, "b1").status, alert(db, "b1").remaining], ["open", 9]);
  assert.equal(alert(db, "b2"), undefined);

  // The campaign doc itself never showed b1 below 10.
  const write = async (change) => {
    const before = structuredClone(db.store.get("events/E"));
    await change();
    await applyBranchStockAlerts(db, admin, "E", before, structuredClone(db.store.get("events/E")));
  };
  await write(() => bulk(db, { events: [{ eventId: "E", edits: [{ ...row("b1", "cup", 0), from: 100, to: 120 }] }], movements: [] }, "co", "t"));
  assert.equal(alert(db, "b1").status, "resolved");

  await claim(db, "b1", "cup", { count: 21 });
  assert.deepEqual([alert(db, "b1").status, alert(db, "b1").remaining], ["open", 8]);
  await write(() => { db.store.get("events/E").isActive = false; });
  assert.equal(alert(db, "b1").status, "resolved");
});

test("the count was moved before the trigger ran: nothing to do", async () => {
  const db = seed({ rows: [row("b1", "cup", 5)] });
  const after = { units: 1, used: { "g:cup#0": { n: 1, giftId: "cup", branchId: "b1" } } };
  await handleStockUsedWritten(db, admin, { eventId: "E", bucket: "b_b1" }, null, after, () => assert.fail("no fold"));
  assert.equal(alert(db, "b1"), undefined);
});

test("the script turns it on and off, and needs an approval for production", async () => {
  const db = seed({ live: false });
  assert.throws(() => plan(["--live-on"], "tashil-gift"), /approved-by/);
  assert.equal(plan(["--live-on"], "tashil-gift-dev"), "live-on");
  assert.deepEqual(await run(db, "live-on"), { on: true, live: true, waiting: {} });
  assert.deepEqual(await run(db, "live-off"), { on: true, live: false, waiting: {} });
});
