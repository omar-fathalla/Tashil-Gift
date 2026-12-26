// TAG-218: with the queue on, a claim writes only its own branch's stock_used
// doc, and the fold moves the counts onto the campaign. What is handed out and
// what is refused stay exactly as they were.
const test = require("node:test");
const assert = require("node:assert/strict");
const { fakeDb } = require("./support/fake_firestore");
const { applyCampaignPrizeClaim } = require("../security_functions")._testing;
const { bulk, settlement } = require("../branch_allocations")._test;
const { foldStockUsed, takeUsedOff, rowSlots, bucketOf, addedUnits, STALE_MS } = require("../stock_used");
const { plan, run } = require("../scripts/stock_used_status");

const row = (branchId, giftId, remainingQuantity, extra = {}) => Object.assign({
  giftId, name: `هدية ${giftId}`, giftType: "product", unitValue: 0, branchId, branchName: `فرع ${branchId}`,
  allocatedQuantity: 20, remainingQuantity,
}, extra);

function seed({ on = true, rows = [row("b1", "cup", 5), row("b1", "pen", 5), row("b2", "cup", 5)], event = {}, more = {} } = {}) {
  return fakeDb(Object.assign({
    "system_settings/claims": { branchStockQueue: on },
    "events/E": Object.assign({ companySlug: "co", isActive: true, balanceMode: "campaign_only", allocatedPrizes: rows }, event),
  }, more));
}

const claim = (db, branchId, giftId, { count = 1, ...input } = {}) => applyCampaignPrizeClaim(db, Object.assign({
  eventId: "E", actor: { staff: true, uid: "a" },
  decrements: [{ prizeIdentifier: giftId, branchId, count, gameType: "claim" }],
}, input));

const left = (db, id = "E") => db.store.get(`events/${id}`).allocatedPrizes.map((p) => p.remainingQuantity);
const used = (db, bucket, id = "E") => db.store.get(`events/${id}/stock_used/${bucket}`);

test("queue on: only the branch's own doc is written, then the fold brings the campaign up to date", async () => {
  const db = seed();
  const first = await claim(db, "b1", "cup");
  const second = await claim(db, "b1", "cup", { count: 2 });
  assert.equal(first.applied[0].remainingQuantity, 4);
  assert.equal(second.applied[0].remainingQuantity, 2);
  assert.deepEqual(left(db), [5, 5, 5]);
  assert.equal(used(db, "b_b1").units, 3);
  assert.equal(used(db, "b_b2"), undefined);

  assert.equal(await foldStockUsed(db, "E"), 3);
  assert.deepEqual(left(db), [2, 5, 5]);
  assert.equal(used(db, "b_b1").units, 0);
  assert.equal(await foldStockUsed(db, "E"), 0);
  assert.deepEqual(left(db), [2, 5, 5]);
});

test("a claim reads the stock of its own branch only", async () => {
  const db = seed({ rows: Array.from({ length: 30 }, (_, i) => row(`b${i}`, "cup", 5)) });
  const reads = [];
  const inner = db.runTransaction;
  db.runTransaction = (fn) => inner((tx) => fn(Object.assign({}, tx, {
    get: (r) => { if (r.path && r.path.includes("stock_used")) reads.push(r.path); return tx.get(r); },
  })));
  await claim(db, "b7", "cup");
  assert.deepEqual(reads, ["events/E/stock_used/b_b7"]);
  reads.length = 0;
  await applyCampaignPrizeClaim(db, {
    eventId: "E", actor: { staff: true, uid: "a" },
    decrements: [{ prizeIdentifier: "wheel", branchId: "b8", count: 1, gameType: "wheel", wheelPick: true, candidates: ["هدية cup"] }],
  });
  assert.deepEqual(reads, ["events/E/stock_used/b_b8"]);
});

test("the last unit is handed out once, before and after a fold", async () => {
  for (const fold of [false, true]) {
    const db = seed({ rows: [row("b1", "cup", 1)] });
    await claim(db, "b1", "cup");
    if (fold) await foldStockUsed(db, "E");
    await assert.rejects(claim(db, "b1", "cup"), (e) => e.code === "failed-precondition" || e.code === "resource-exhausted");
    await foldStockUsed(db, "E");
    assert.deepEqual(left(db), [0]);
  }
});

test("a wheel spin never lands on a gift whose last unit is still in the queue", async () => {
  const db = seed({ rows: [row("b1", "cup", 1), row("b1", "pen", 5)], event: { gameType: "wheel" } });
  await claim(db, "b1", "cup");
  const spin = () => applyCampaignPrizeClaim(db, {
    eventId: "E", actor: { staff: true, uid: "a" }, randomIndex: () => 0,
    decrements: [{ prizeIdentifier: "wheel", branchId: "b1", count: 1, gameType: "wheel", wheelPick: true, candidates: ["هدية cup", "هدية pen"] }],
  });
  for (let i = 0; i < 3; i++) assert.equal((await spin()).wheelPick.giftId, "pen");
});

test("queue off: the campaign is written directly, with what was still waiting", async () => {
  const db = seed({ on: false });
  db.store.set("events/E/stock_used/b_b1", {
    eventId: "E", bucket: "b_b1", units: 2, sinceMs: Date.now(),
    used: { "g:cup#0": { n: 2, giftId: "cup", name: "هدية cup", branchId: "b1", branchName: "فرع b1" } },
  });
  const res = await claim(db, "b1", "cup");
  assert.equal(res.applied[0].remainingQuantity, 2);
  assert.deepEqual(left(db), [2, 5, 5]);
  assert.equal(used(db, "b_b1").units, 0);
});

test("the fold is not running: the next claim of the branch moves its counts itself", async () => {
  const db = seed();
  await claim(db, "b1", "cup", { nowMs: Date.now() - STALE_MS - 1000 });
  await claim(db, "b1", "cup");
  assert.deepEqual(left(db), [3, 5, 5]);
  assert.equal(used(db, "b_b1").units, 0);
});

test("stock taken from another campaign of the company is queued on that campaign", async () => {
  const db = seed({
    rows: [row("", "pen", 5, { branchName: "" })], event: { balanceMode: "shared" },
    more: { "events/S": { companySlug: "co", isActive: true, allocatedPrizes: [row("", "cup", 5, { branchName: "" })] } },
  });
  const res = await claim(db, "", "cup");
  assert.equal(res.applied[0].stockEventId, "S");
  assert.deepEqual(left(db, "S"), [5]);
  assert.equal(await foldStockUsed(db, "S"), 1);
  assert.deepEqual(left(db, "S"), [4]);
});

test("saving balances while claims wait: both the change and the claims stay", async () => {
  const db = seed();
  await claim(db, "b1", "cup", { count: 2 });
  // The screen read 5 from the campaign and adds 10.
  const rows = db.store.get("events/E").allocatedPrizes.map((p) => Object.assign({}, p));
  rows[0].allocatedQuantity += 10;
  rows[0].remainingQuantity += 10;
  await bulk(db, { events: [{ eventId: "E", allocatedPrizes: rows }], movements: [] }, "co", "t");
  assert.deepEqual(left(db), [13, 5, 5]);
  assert.equal(used(db, "b_b1").units, 0);
  assert.equal(await foldStockUsed(db, "E"), 0);
});

test("a settlement starts the new wave full: older claims are not taken off it", async () => {
  const db = seed();
  await claim(db, "b1", "cup", { count: 2 });
  const rows = db.store.get("events/E").allocatedPrizes.map((p) => Object.assign({}, p, { remainingQuantity: 20 }));
  await settlement(db, {
    eventId: "E", allocatedPrizes: rows,
    settlement: { branchSnapshots: {}, totalAllocatedBefore: 60, totalClaimed: 2, totalReturned: 58, newAllocatedStock: 60 },
    movement: { giftId: "E", giftName: "تسوية", movementType: "settlement_cycle", quantityChange: 0, previousTotal: 0, newTotal: 0, previousAvailable: 0, newAvailable: 0 },
  }, "co", "t");
  assert.equal(await foldStockUsed(db, "E"), 0);
  assert.deepEqual(left(db), [20, 20, 20]);
});

test("counts find their row after the campaign changed, and a removed row is reported", () => {
  const snap = (id, entries) => ({ id, exists: true, data: () => ({ used: entries }) });
  const entry = { n: 2, giftId: "cup", name: "هدية cup", branchId: "", branchName: "فرع سموحة" };
  const bucket = bucketOf({ branchName: "سموحة" });
  assert.equal(bucket, bucketOf({ branchName: "فرع سموحة (اسكندرية)" }));
  // The row got its branch id after the claim.
  const moved = takeUsedOff([row("b9", "cup", 5, { branchName: "سموحة" })], [snap(bucket, { "g:cup#0": entry })]);
  assert.equal(moved.rows[0].remainingQuantity, 3);
  const gone = takeUsedOff([row("b9", "pen", 5)], [snap(bucket, { "g:cup#0": entry })]);
  assert.deepEqual([gone.rows[0].remainingQuantity, gone.unmatched], [5, [entry]]);
});

test("two rows of one gift in one branch keep separate counts", () => {
  assert.deepEqual(rowSlots([row("b1", "cup", 1), row("b1", "cup", 1), row("b2", "cup", 1)]).map((x) => `${x.bucket}/${x.key}`),
    ["b_b1/g:cup#0", "b_b1/g:cup#1", "b_b2/g:cup#0"]);
});

test("the trigger runs for a claim and not for the fold's own write", () => {
  assert.equal(addedUnits(null, { units: 1 }), true);
  assert.equal(addedUnits({ units: 1 }, { units: 2 }), true);
  assert.equal(addedUnits({ units: 2 }, { units: 0 }), false);
});

test("the script needs an approval to write to production", () => {
  assert.equal(plan(["--project", "tashil-gift"], "tashil-gift"), "show");
  assert.throws(() => plan(["--on"], "tashil-gift"), /approved-by/);
  assert.equal(plan(["--on", "--approved-by", "x"], "tashil-gift"), "on");
  assert.equal(plan(["--fold"], "tashil-gift-dev"), "fold");
  assert.throws(() => plan(["--on", "--off"], "tashil-gift-dev"), /one of/);
  assert.equal(typeof run, "function");
});
