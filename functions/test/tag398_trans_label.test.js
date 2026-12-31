// TAG-398: "Trans:203" is the number 203, so it is the same paper as 203/4/201/211226.
const test = require("node:test");
const assert = require("node:assert");
const fs = require("node:fs");
const path = require("node:path");
const { fakeDb } = require("./support/fake_firestore");
const { deterministicDocId, labelledDocId, normalizeReceiptNumber } = require("../receipt_duplicate_check");
const { applyCampaignPrizeClaim } = require("../security_functions")._testing;
const { parseReceiptNumber, resolvePaperDoc } = require("../receipt_identity");

const FULL = "203/4/201/211226";
const LABELLED = "Trans:203";
const LINES = [{ name: "أ", barcode: "111", price: 200, quantity: 1 }, { name: "ب", barcode: "222", price: 150, quantity: 2 }];
const event = {
  companySlug: "co", eventName: "حملة", isActive: true, balanceMode: "campaign_only", allowMultipleChances: false,
  maxChancesPerReceipt: 1, branchIds: ["chain_201"],
  allocatedPrizes: [{ giftId: "g", name: "هدية", giftType: "voucher", unitValue: 50, branchId: "chain_201", remainingQuantity: 10 }],
};
const receipt = (number) => ({
  campaignId: "E", companySlug: "co", submittedByUid: "rep", status: "accepted", is_valid: true, receipt_number: number,
  branch_id: "chain_201", receipt_date: "21/12/2026", chances_earned: 1, game_played: false,
  target_company_total: 500, extracted_products: LINES, timestamp: new Date(),
});

test("the shared list of numbers", () => {
  const { cases } = JSON.parse(fs.readFileSync(path.join(__dirname, "../../test/fixtures/receipt_number_labels.json"), "utf8"));
  assert.ok(cases.length > 10);
  for (const c of cases) assert.strictEqual(normalizeReceiptNumber(c.raw), c.clean, c.raw);
});

test("the labelled number has an identity and the plain number's id", () => {
  assert.deepStrictEqual(parseReceiptNumber(LABELLED), { kind: "short", trans: "203" });
  assert.strictEqual(deterministicDocId("E", LABELLED), "rcpt_E_203");
  assert.strictEqual(labelledDocId("E", LABELLED), "rcpt_E_Trans_203");
});

// Both records were saved before the fix, the second under its old id.
for (const [paid, second] of [[LABELLED, FULL], [FULL, LABELLED]]) {
  test(`${paid} is paid, then ${second} is refused`, async () => {
    const idOf = (n) => labelledDocId("E", n);
    const db = fakeDb({
      "events/E": event,
      [`receipts_transactions/${idOf(paid)}`]: receipt(paid),
      [`receipts_transactions/${idOf(second)}`]: receipt(second),
    });
    const run = db.runTransaction;
    db.runTransaction = (fn) => run((tx) => fn(Object.assign(tx, { getAll: async (...r) => Promise.all(r.map((x) => x.get())) })));
    const claim = (n) => applyCampaignPrizeClaim(db, {
      eventId: "E", receiptId: idOf(n), actor: { anonymous: true, uid: "rep" },
      decrements: [{ prizeIdentifier: "g", branchId: "chain_201", count: 1 }], receiptPatch: { game_played: true },
    });
    await claim(paid);
    await assert.rejects(claim(second), (e) => (e.details || {}).reason === "duplicate_receipt");
    assert.strictEqual(db.store.get("events/E").allocatedPrizes[0].remainingQuantity, 9);
  });
}

test("an older app finds its own document under the labelled id", async () => {
  const db = fakeDb({ "receipts_transactions/rcpt_E_Trans_203": receipt(LABELLED) });
  const own = await resolvePaperDoc({ db, campaignId: "E", receiptNumber: "203", rawNumber: LABELLED, paper: null });
  assert.strictEqual(own.ref.id, "rcpt_E_Trans_203");
  assert.ok(own.snap.exists);
  const now = await resolvePaperDoc({ db, campaignId: "E", receiptNumber: "203", paper: null });
  assert.strictEqual(now.ref.id, "rcpt_E_203");
});
