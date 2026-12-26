// TAG-207: «إعادة الفحص» on a refused attempt of a paper that was accepted
// under another document must not pay it twice.
const test = require("node:test");
const assert = require("node:assert");
const { fakeDb } = require("./support/fake_firestore");
const { deterministicDocId } = require("../receipt_duplicate_check");
const { applyCampaignPrizeClaim } = require("../security_functions")._testing;
const { findAcceptedCopyHandler, chancesLeft } = require("../receipt_accepted_copy");

const NUMBER = "113/3/245/261226";
const ACCEPTED = deterministicDocId("E", NUMBER);
const LINES = [{ name: "أ", barcode: "111", price: 200, quantity: 1 }, { name: "ب", barcode: "222", price: 150, quantity: 2 }];
const OTHER = [{ name: "ج", barcode: "333", price: 90, quantity: 1 }, { name: "د", barcode: "444", price: 35, quantity: 3 }];
const ADMIN = { uid: "admin", token: { role: "admin", firebase: { sign_in_provider: "password" } } };

const row = (branchId) => ({ giftId: "g", name: "هدية", giftType: "voucher", unitValue: 50, branchId, remainingQuantity: 10 });
const event = (extra = {}) => ({
  companySlug: "co", eventName: "حملة", isActive: true, balanceMode: "campaign_only", allowMultipleChances: true,
  maxChancesPerReceipt: 2, branchIds: ["fathalla_245", "fathalla_201"], allocatedPrizes: [row("fathalla_245"), row("fathalla_201")], ...extra,
});
const receipt = (extra = {}) => ({
  campaignId: "E", companySlug: "co", submittedByUid: "rep", status: "accepted", is_valid: true, receipt_number: NUMBER,
  branch_id: "fathalla_245", receipt_date: "26/12/2026", chances_earned: 1, game_played: false,
  target_company_total: 500, extracted_products: LINES, timestamp: new Date(), ...extra,
});
const refused = (extra = {}) => receipt({ status: "rejected", is_valid: false, chances_earned: 0, ...extra });
const setup = (docs) => fakeDb({ "events/E": event(), "events/F": event(),
  ...Object.fromEntries(Object.entries(docs).map(([id, d]) => [`receipts_transactions/${id}`, d])) });
const claim = (db, receiptId, extra = {}) => applyCampaignPrizeClaim(db, {
  eventId: "E", receiptId, branchId: "fathalla_245", decrements: [{ prizeIdentifier: "هدية", count: 1, unitValue: 50, isVoucher: true }],
  receiptPatch: { game_played: true, claimed_gifts: [{ giftId: "g", giftName: "هدية", quantity: 1 }] },
  actor: { anonymous: true, uid: "rep" }, ...extra,
});
const STAFF = { actor: { staff: true, uid: "admin" } };
const stock = (db) => db.store.get("events/E").allocatedPrizes[0].remainingQuantity;
const find = (db, receiptId, data = {}, auth = ADMIN) => findAcceptedCopyHandler(db, { auth, data: { receiptId, ...data } });
const isDuplicate = (e) => e.details && e.details.reason === "duplicate_receipt";
/** What a recheck writes before the game opens. */
const recheckAccepts = (db, id, extra = {}) => Object.assign(db.store.get(`receipts_transactions/${id}`),
  { status: "accepted", is_valid: true, chances_earned: 1, game_played: false, ...extra });

test("refused attempt accepted by a recheck after the paper was played: the claim is refused, stock untouched", async () => {
  const db = setup({ [ACCEPTED]: receipt(), attempt: refused() });
  await claim(db, ACCEPTED);
  assert.strictEqual(stock(db), 9);
  recheckAccepts(db, "attempt");
  await assert.rejects(claim(db, "attempt", STAFF), isDuplicate);
  assert.strictEqual(stock(db), 9);
});

test("same for a number of another shape, which has no claim lock", async () => {
  const number = "0042000117735";
  const db = setup({ a: receipt({ receipt_number: number }), attempt: refused({ receipt_number: number }) });
  await claim(db, "a");
  recheckAccepts(db, "attempt");
  await assert.rejects(claim(db, "attempt", STAFF), isDuplicate);
  assert.strictEqual(stock(db), 9);
});

test("a receipt that earned two gifts keeps its second one, and never gets a third", async () => {
  const db = setup({ [ACCEPTED]: receipt({ chances_earned: 2 }), attempt: refused() });
  await claim(db, ACCEPTED, STAFF);
  assert.deepStrictEqual((await find(db, "attempt")).copy.chancesLeft, 1);
  recheckAccepts(db, "attempt", { chances_earned: 2 });
  await assert.rejects(claim(db, "attempt", STAFF), isDuplicate, "the second gift belongs to the accepted record");
  await claim(db, ACCEPTED, STAFF);
  assert.strictEqual(stock(db), 8);
  assert.strictEqual((await find(db, "attempt")).copy.chancesLeft, 0);
  await assert.rejects(claim(db, ACCEPTED, STAFF));
  assert.strictEqual(stock(db), 8);
});

test("staff still claim a rechecked receipt that has no other record", async () => {
  const db = setup({ attempt: refused() });
  recheckAccepts(db, "attempt");
  await claim(db, "attempt", STAFF);
  assert.strictEqual(stock(db), 9);
});

test("staff: different receipts that share a short number are not refused", async () => {
  const SHORT = "113";
  for (const other of [
    { branch_id: "fathalla_201" },
    { receipt_date: "25/12/2026" },
    { target_company_total: 195, extracted_products: OTHER },
    { campaignId: "F" },
  ]) {
    const db = setup({ paid: receipt({ receipt_number: SHORT, game_played: true, claimedAt: new Date(), ...other }), attempt: receipt({ receipt_number: SHORT }) });
    assert.strictEqual((await find(db, "attempt")).copy, null, JSON.stringify(other));
    await claim(db, "attempt", STAFF);
    assert.strictEqual(stock(db), 9);
  }
  const db = setup({ paid: receipt({ receipt_number: SHORT, game_played: true, claimedAt: new Date() }), attempt: receipt({ receipt_number: SHORT }) });
  await assert.rejects(claim(db, "attempt", STAFF), isDuplicate, "same short number, day, branch and total");
});

test("lookup: the played copy, the unplayed copy, or none", async () => {
  const db = setup({ [ACCEPTED]: receipt(), attempt: refused(), alone: refused({ receipt_number: "9/9/245/261226" }) });
  const before = JSON.stringify([...db.store]);
  let r = await find(db, "attempt");
  assert.deepStrictEqual(r.copy, { receiptId: ACCEPTED, receiptNumber: NUMBER, campaignId: "E", claimed: false, chancesLeft: 1, gift: null });
  assert.strictEqual(r.own.accepted, false);
  assert.strictEqual((await find(db, "alone")).copy, null);
  assert.strictEqual(JSON.stringify([...db.store]), before, "read-only");
  await claim(db, ACCEPTED);
  r = await find(db, "attempt");
  assert.strictEqual(r.copy.claimed, true);
  assert.strictEqual(r.copy.chancesLeft, 0);
  r = await find(db, ACCEPTED);
  assert.strictEqual(r.copy, null, "the refused attempt is not a copy");
  assert.deepStrictEqual([r.own.claimed, r.own.chancesLeft], [true, 0]);
});

test("lookup: two refused attempts never hide each other", async () => {
  const db = setup({ a: refused(), b: refused() });
  assert.strictEqual((await find(db, "a")).copy, null);
});

test("lookup: unreadable number, then the new read finds the paper", async () => {
  const db = setup({ [ACCEPTED]: receipt(), attempt: refused({ receipt_number: "REJ_1766740000000", branch_id: "", receipt_date: "" }) });
  assert.strictEqual((await find(db, "attempt")).copy, null);
  const read = { receiptNumber: "113", receiptDate: "26/12/2026", branchId: "fathalla_245", companyTotal: 500, lines: LINES };
  assert.strictEqual((await find(db, "attempt", { read })).copy.receiptId, ACCEPTED, "short number of the accepted full one");
  assert.strictEqual((await find(db, "attempt", { read: { ...read, receiptNumber: NUMBER } })).copy.receiptId, ACCEPTED);
  assert.strictEqual((await find(db, "attempt", { read, campaignId: "F" })).copy, null, "another campaign");
});

test("lookup is for staff only", async () => {
  const db = setup({ attempt: refused() });
  for (const auth of [null, { uid: "u", token: { firebase: { sign_in_provider: "anonymous" } } }, { uid: "p", token: { role: "partner" } }]) {
    await assert.rejects(find(db, "attempt", {}, auth), (e) => e.code === "permission-denied");
  }
  await assert.rejects(find(db, "missing"), (e) => e.code === "not-found");
  await assert.rejects(find(db, "a/b"), (e) => e.code === "invalid-argument");
});

test("chances left", () => {
  assert.strictEqual(chancesLeft({ chances_earned: 2 }), 2);
  assert.strictEqual(chancesLeft({}), 1);
  assert.strictEqual(chancesLeft({ game_played: true, chances_earned: 2 }), 0, "old records have no count: nothing is offered");
  assert.strictEqual(chancesLeft({ game_played: true, chances_earned: 2, remaining_chances: 1 }), 1);
  assert.strictEqual(chancesLeft({ status: "accepted", claimed_gifts: [{ giftId: "g" }] }), 0);
});
