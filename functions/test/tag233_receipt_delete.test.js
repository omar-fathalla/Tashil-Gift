// TAG-233: deleting a receipt puts its gifts back on the branch stock, once,
// and measures the room on what the row really has left (claims still waiting
// in stock_used included).
const test = require("node:test");
const assert = require("node:assert/strict");
const { fakeDb } = require("./support/fake_firestore");
const { applyCampaignPrizeClaim } = require("../security_functions")._testing;
const { foldStockUsed } = require("../stock_used");
const { deleteReceiptHandler, STOCK_ROW_MISSING } = require("../receipt_delete");

const auth = (role, provider = "password") => ({ uid: "a", token: { role, email: "a@x.test", firebase: { sign_in_provider: provider } } });
const ADMIN = auth("admin");
const row = (branchId, giftId, remainingQuantity, extra = {}) => Object.assign({
  giftId, name: `هدية ${giftId}`, giftType: "product", unitValue: 0, branchId, branchName: `فرع ${branchId}`,
  allocatedQuantity: 10, remainingQuantity,
}, extra);
const voucher = (branchId, value, remaining) => row(branchId, `v${value}`, remaining, { name: `فواتشر ${value} جنيه`, giftType: "voucher", unitValue: value });
const played = (extra) => Object.assign({
  campaignId: "E", receipt_number: "1/2/3", status: "accepted", game_played: true, branch_id: "b1",
}, extra);

function seed({ on = true, rows, receipt, event = {}, more = {} }) {
  return fakeDb(Object.assign({
    "system_settings/claims": { branchStockQueue: on },
    "events/E": Object.assign({ companySlug: "co", isActive: true, balanceMode: "campaign_only", allocatedPrizes: rows }, event),
    "receipts_transactions/R": receipt,
  }, more));
}
const del = (db, data = {}, who = ADMIN) => deleteReceiptHandler(db, { auth: who, data: { receiptId: "R", ...data } });
const left = (db, id = "E") => db.store.get(`events/${id}`).allocatedPrizes.map((p) => p.remainingQuantity);
const exists = (db) => db.store.has("receipts_transactions/R");
const under = (db, prefix) => [...db.store].filter(([k]) => k.startsWith(prefix)).map(([, v]) => v);

for (const on of [true, false]) {
  test(`claim then delete, queue ${on ? "on" : "off"}: the balance is exactly what it was`, async () => {
    for (const fold of [false, true]) {
      // The row is full, so a room measured on the stored number would lose the gift.
      const db = seed({ on, rows: [row("b1", "cup", 10), row("b2", "cup", 10)], receipt: played({ game_played: false, chances_earned: 1 }) });
      const claim = (receiptId, branchId) => applyCampaignPrizeClaim(db, {
        eventId: "E", receiptId, actor: { staff: true, uid: "a" },
        decrements: [{ prizeIdentifier: "cup", branchId, count: 1, gameType: "claim" }],
      });
      await claim("R", "b1");
      // Another branch's gift must stay off.
      db.store.set("receipts_transactions/R2", played({ game_played: false, branch_id: "b2", chances_earned: 1 }));
      await claim("R2", "b2");
      if (fold) await foldStockUsed(db, "E");
      const res = await del(db);
      assert.equal(res.returned[0].remainingQuantity, 10);
      await foldStockUsed(db, "E");
      assert.deepEqual(left(db), [10, 9]);
      assert.equal(exists(db), false);
    }
  });
}

test("deleted from two tabs: the gift and the counters go back once", async () => {
  const db = seed({ rows: [row("b1", "cup", 5)], receipt: played({ claimed_gifts: [{ giftId: "cup", giftName: "هدية cup", quantity: 1 }] }) });
  assert.equal((await del(db)).deleted, true);
  const again = await del(db);
  assert.equal(again.ok, true);
  assert.equal(again.deleted, false);
  assert.deepEqual(left(db), [6]);
  assert.equal(under(db, "events/E/sharded_counters/claims_total/").reduce((n, x) => n + x.count, 0), -1);
  const moves = under(db, "gift_stock_movements/");
  assert.equal(moves.length, 1);
  assert.deepEqual([moves[0].quantityChange, moves[0].previousAvailable, moves[0].newAvailable, moves[0].companySlug], [1, 5, 6, "co"]);
});

test("two gifts, one of them a voucher known only by its value, go back to the receipt's own branch", async () => {
  const db = seed({
    rows: [row("b2", "cup", 5), voucher("b1", 50, 3), voucher("b1", 150, 3), row("b1", "cup", 5)],
    receipt: played({ claimed_gifts: [{ giftId: "cup", giftName: "هدية cup", quantity: 2 }, { giftName: "فواتشر 50", unitValue: 50, isVoucher: true }] }),
  });
  await del(db);
  assert.deepEqual(left(db), [5, 4, 3, 7]);
});

test("the stock never passes the allocation, and a row already over it is not cut", async () => {
  for (const [now, then] of [[10, 10], [12, 12]]) {
    const db = seed({ rows: [row("b1", "cup", now)], receipt: played({ claimed_gifts: [{ giftId: "cup" }] }) });
    await del(db);
    assert.deepEqual(left(db), [then]);
  }
});

test("old receipts: no claimed_gifts, no branch id", async () => {
  const names = [{ prizes_won: ["هدية cup", "هدية pen"], prize_won: "هدية cup + هدية pen" }, { prize_won: "هدية cup" }];
  for (const [i, extra] of names.entries()) {
    const db = seed({
      rows: [row("b1", "cup", 5, { branchName: "فرع سموحة" }), row("b1", "pen", 5, { branchName: "فرع سموحة" }), row("b2", "cup", 5)],
      receipt: played({ branch_id: undefined, branch_detected: "سموحة (الإسكندرية)", ...extra }),
    });
    await del(db);
    assert.deepEqual(left(db), i === 0 ? [6, 6, 5] : [6, 5, 5]);
  }
});

test("no row to return to: nothing is deleted until the admin says so", async () => {
  const cases = [
    // The gift is held by other branches only; a general row never stands in for a branch.
    [[row("b2", "cup", 5), row("", "cup", 5, { branchName: "" })], {}],
    // Two branches hold it and the receipt has no branch.
    [[row("b1", "cup", 5), row("b2", "cup", 5)], { branch_id: "" }],
    // Another gift whose name contains this one's.
    [[row("b1", "other", 5, { name: "هدية cup كبيرة" })], {}],
  ];
  for (const [rows, extra] of cases) {
    const db = seed({ rows, receipt: played({ claimed_gifts: [{ giftId: "cup", giftName: "هدية cup" }], ...extra }) });
    const before = left(db);
    await assert.rejects(del(db), (e) => e.code === "failed-precondition" && e.details.reason === STOCK_ROW_MISSING &&
      e.details.gifts[0] === "هدية cup");
    assert.equal(exists(db), true);
    assert.equal((await del(db, { withoutReturn: true })).deleted, true);
    assert.equal(exists(db), false);
    assert.deepEqual(left(db), before);
  }
});

test("a receipt that took no stock is just deleted", async () => {
  for (const receipt of [
    { campaignId: "E", status: "rejected", branch_id: "b1" },
    { campaignId: "E", status: "accepted", branch_id: "b1", claimed_gifts: [{ giftId: "cup" }] }, // listed by an old recheck, never played
    played({ prize_won: "لم يفز" }),
  ]) {
    const db = seed({ rows: [row("b1", "cup", 5)], receipt });
    assert.equal((await del(db)).deleted, true);
    assert.deepEqual(left(db), [5]);
  }
  const gone = seed({ rows: [], receipt: played({ campaignId: "GONE", claimed_gifts: [{ giftId: "cup" }] }) });
  assert.equal((await del(gone)).deleted, true);
});

test("a gift taken from another campaign of the company goes back there", async () => {
  const general = (giftId, n) => row("", giftId, n, { branchName: "" });
  const db = seed({
    rows: [general("pen", 5)],
    receipt: played({ claimed_gifts: [{ giftId: "cup", giftName: "هدية cup" }], claim_stock_sources: [{ prizeIdentifier: "cup", count: 1, stockEventId: "S" }] }),
    more: { "events/S": { companySlug: "co", isActive: true, allocatedPrizes: [general("cup", 4)] } },
  });
  await del(db);
  assert.deepEqual([left(db), left(db, "S")], [[5], [5]]);
});

test("only an admin", async () => {
  const db = seed({ rows: [row("b1", "cup", 5)], receipt: played({ claimed_gifts: [{ giftId: "cup" }] }) });
  const partner = { uid: "p", token: { role: "partner", companySlug: "co", partnerAccess: "ops", firebase: { sign_in_provider: "custom" } } };
  for (const who of [null, auth("", "anonymous"), auth("admin", "anonymous"), auth("rep_uploader"), partner]) {
    await assert.rejects(del(db, {}, who), (e) => ["permission-denied", "unauthenticated"].includes(e.code));
  }
  await assert.rejects(del(db, { receiptId: "a/b" }), (e) => e.code === "invalid-argument");
  assert.equal(exists(db), true);
  assert.deepEqual(left(db), [5]);
  assert.equal((await del(db, {}, auth("super_admin"))).deleted, true);
});
