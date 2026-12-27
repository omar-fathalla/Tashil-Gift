// TAG-216: a balances save changes only the edited cells, from the stock
// stored at save time. A gift given while the save runs stays off, two people
// editing one cell do not overwrite each other, and pages opened before the
// change (they send every row) are put on the stored stock too.
const test = require("node:test");
const assert = require("node:assert/strict");
const { fakeDb } = require("./support/fake_firestore");
const { applyCampaignPrizeClaim } = require("../security_functions")._testing;
const { bulk, applyEdits, mergeSentRows } = require("../branch_allocations")._test;
const { foldStockUsed } = require("../stock_used");

const BRANCH = { b1: "فرع سموحة", b2: "فرع سموحة ميني" };
const row = (branchId, giftId, allocatedQuantity, remainingQuantity) => ({
  giftId, name: `هدية ${giftId}`, giftType: "product", unitValue: 0, branchId, branchName: BRANCH[branchId] || "",
  allocatedQuantity, remainingQuantity,
});
const edit = (branchId, giftId, from, to) => {
  const { allocatedQuantity, remainingQuantity, ...rest } = row(branchId, giftId, 0, 0);
  return Object.assign(rest, { from, to });
};

/** 3 cups of b1 were given; the receipts say so. */
function seed({ on = false, rows = [row("b1", "cup", 20, 17), row("b1", "pen", 20, 20), row("b2", "cup", 20, 20)], event = {} } = {}) {
  const receipts = Object.fromEntries([1, 2, 3].map((n) => [`receipts_transactions/old${n}`, {
    campaignId: "E", branch_id: "b1", status: "accepted", claimed_gifts: [{ giftId: "cup", giftName: "هدية cup", quantity: 1 }],
  }]));
  return fakeDb({
    "system_settings/claims": { branchStockQueue: on },
    "events/E": {
      companySlug: "co", eventName: "حملة", isActive: true, balanceMode: "campaign_only", allocatedPrizes: rows,
      branchIds: ["b1", "b2"], branchNames: [BRANCH.b1, BRANCH.b2], ...event,
    },
    ...receipts,
  });
}

const claim = async (db, branchId, giftId, id) => {
  await applyCampaignPrizeClaim(db, {
    eventId: "E", actor: { staff: true, uid: "a" }, decrements: [{ prizeIdentifier: giftId, branchId, count: 1, gameType: "claim" }],
  });
  db.store.set(`receipts_transactions/${id}`, {
    campaignId: "E", branch_id: branchId, status: "accepted", claimed_gifts: [{ giftId, giftName: `هدية ${giftId}`, quantity: 1 }],
  });
};
const save = (db, edits, extra = {}) => bulk(db, { events: [{ eventId: "E", edits }], ...extra }, "co", "t");
const stock = (db) => db.store.get("events/E").allocatedPrizes
  .map((p) => `${p.branchId}/${p.giftId} ${p.allocatedQuantity}-${p.remainingQuantity}`);
const movements = (db) => [...db.store].filter(([k]) => k.startsWith("gift_stock_movements/")).map(([, v]) => v);

/** Allocated minus remaining is what the receipts say, on every row. */
function assertMatchesReceipts(db) {
  for (const p of db.store.get("events/E").allocatedPrizes) {
    const given = [...db.store].filter(([k, r]) => k.startsWith("receipts_transactions/") && r.branch_id === p.branchId)
      .flatMap(([, r]) => r.claimed_gifts).filter((g) => g.giftId === p.giftId).length;
    assert.equal(p.allocatedQuantity - p.remainingQuantity, given, `${p.branchId}/${p.giftId}`);
  }
}

/** Runs [during] after the receipts were read and before the campaign is written. */
function inSaveWindow(db, during) {
  const inner = db.runTransaction;
  db.runTransaction = async (fn) => {
    db.runTransaction = inner;
    await during();
    return inner(fn);
  };
}

test("only the edited cell changes, and the stock log holds the written numbers", async () => {
  const db = seed();
  const res = await save(db, [edit("b1", "cup", 20, 30)], { performedBy: "مشرف" });
  assert.deepEqual(stock(db), ["b1/cup 30-27", "b1/pen 20-20", "b2/cup 20-20"]);
  assertMatchesReceipts(db);
  assert.equal(res.movements, 1);
  const [m] = movements(db);
  assert.deepEqual(
    [m.movementType, m.quantityChange, m.previousTotal, m.newTotal, m.previousAvailable, m.newAvailable, m.performedBy],
    ["branch_allocation_increase", 10, 20, 30, 17, 27, "مشرف"]);
});

for (const on of [false, true]) {
  test(`gifts given while the save runs stay off (branch queue ${on ? "on" : "off"})`, async () => {
    const db = seed({ on });
    inSaveWindow(db, async () => {
      await claim(db, "b1", "cup", "new1");
      await claim(db, "b2", "cup", "new2");
    });
    await save(db, [edit("b1", "cup", 20, 30)]);
    await foldStockUsed(db, "E");
    assert.deepEqual(stock(db), ["b1/cup 30-26", "b1/pen 20-20", "b2/cup 20-19"]);
    assertMatchesReceipts(db);
  });

  test(`the same for a page that sends every row (branch queue ${on ? "on" : "off"})`, async () => {
    const db = seed({ on });
    inSaveWindow(db, async () => {
      await claim(db, "b1", "cup", "new1");
      await claim(db, "b2", "cup", "new2");
    });
    await bulk(db, { events: [{ eventId: "E", allocatedPrizes: [row("b1", "cup", 30, 27), row("b1", "pen", 20, 20), row("b2", "cup", 20, 20)] }] }, "co", "t");
    await foldStockUsed(db, "E");
    assert.deepEqual(stock(db), ["b1/cup 30-26", "b1/pen 20-20", "b2/cup 20-19"]);
    assertMatchesReceipts(db);
  });
}

test("two people on one cell: the second is refused and told the new number", async () => {
  const db = seed();
  await save(db, [edit("b1", "cup", 20, 30)]);
  await assert.rejects(save(db, [edit("b1", "cup", 20, 25), edit("b1", "pen", 20, 40)]), (e) => {
    assert.equal(e.code, "failed-precondition");
    assert.deepEqual(e.details, { reason: "balance_changed" });
    assert.match(e.message, /من 20 لـ 30/);
    return true;
  });
  assert.deepEqual(stock(db), ["b1/cup 30-27", "b1/pen 20-20", "b2/cup 20-20"], "nothing of the refused save is written");
  await save(db, [edit("b1", "cup", 30, 25)]);
  assert.deepEqual(stock(db)[0], "b1/cup 25-22");
});

test("two people on two cells: both stay", async () => {
  const db = seed();
  inSaveWindow(db, () => save(db, [edit("b2", "cup", 20, 50)]));
  await save(db, [edit("b1", "cup", 20, 30)]);
  assert.deepEqual(stock(db), ["b1/cup 30-27", "b1/pen 20-20", "b2/cup 50-50"]);
});

test("the same save sent twice (its answer got lost) counts once", async () => {
  const db = seed();
  await save(db, [edit("b1", "cup", 20, 30)]);
  await save(db, [edit("b1", "cup", 20, 30)]);
  assert.equal(stock(db)[0], "b1/cup 30-27");
  assert.equal(movements(db).length, 1);
});

test("never below what was given, also when the gift is given while the save runs", async () => {
  const db = seed();
  await assert.rejects(save(db, [edit("b1", "cup", 20, 2)]), /أقل من المنصرف \(3 قطعة\)/);
  inSaveWindow(db, () => claim(db, "b1", "cup", "new1"));
  await assert.rejects(save(db, [edit("b1", "cup", 20, 3)]), /أقل من المنصرف \(4 قطعة\)/);
  assert.equal(stock(db)[0], "b1/cup 20-16");
  await save(db, [edit("b1", "cup", 20, 4)]);
  assert.equal(stock(db)[0], "b1/cup 4-0");
  assertMatchesReceipts(db);
});

test("a counter above the receipts (old data) can still be lowered to the receipts", async () => {
  const db = seed({ rows: [row("b1", "cup", 20, 10)] });
  await save(db, [edit("b1", "cup", 20, 5)]);
  assert.equal(stock(db)[0], "b1/cup 5-0");
});

test("a new row starts with what the branch already gave taken off", async () => {
  const db = seed({ rows: [row("b2", "cup", 20, 20)] });
  const res = await save(db, [edit("b1", "cup", 0, 50)]);
  assert.deepEqual(stock(db), ["b2/cup 20-20", "b1/cup 50-47"]);
  assert.equal(res.adjustedRemaining.length, 1);
});

test("an edit never lands on the similar-named branch, and finds a row saved without an id", () => {
  const stored = [row("b2", "cup", 20, 20), Object.assign(row("b1", "cup", 9, 9), { branchId: "" })];
  const { rows } = applyEdits(stored, [{ row: row("b1", "cup", 0, 0), from: 9, to: 12 }]);
  assert.deepEqual(rows.map((p) => [p.branchId, p.allocatedQuantity]), [["b2", 20], ["b1", 12]]);
});

test("shared stock: edited as itself, and it ends when the gift gets branch stock", () => {
  const shared = row("", "cup", 20, 15);
  const kept = applyEdits([shared, row("", "pen", 5, 5)], [{ row: row("", "cup", 0, 0), from: 20, to: 25 }]).rows;
  assert.deepEqual(kept.map((p) => [p.branchName, p.allocatedQuantity, p.remainingQuantity]), [["", 25, 20], ["", 5, 5]]);
  const split = applyEdits([shared, row("", "pen", 5, 5)], [{ row: row("b1", "cup", 0, 0), from: 0, to: 7 }]).rows;
  assert.deepEqual(split.map((p) => `${p.branchId}/${p.giftId}`), ["/pen", "b1/cup"]);
});

test("a branch row the old page has not seen is kept", () => {
  const stored = [row("b1", "cup", 20, 17), row("b2", "cup", 8, 8)];
  assert.deepEqual(mergeSentRows(stored, [row("b1", "cup", 20, 20)]), stored);
});

test("bad edits are refused", async () => {
  const db = seed();
  for (const e of [{ ...edit("b1", "cup", 20, 5), to: -1 }, { ...edit("b1", "cup", 20, 5), from: "20" }, { from: 0, to: 5 }, null]) {
    await assert.rejects(save(db, [e]), { code: "invalid-argument" });
  }
});
