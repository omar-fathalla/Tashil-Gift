// TAG-226: the «already uploaded» answer says what was counted and how many
// gifts were given, and never says something it is not sure of.
const test = require("node:test");
const assert = require("node:assert/strict");
const { checkReceiptDuplicateHandler, deterministicDocId } = require("../receipt_duplicate_check");

const ID = deterministicDocId("E", "173");
const rule = (id, minSpend, barcodes, over = {}) => Object.assign({
  id, conditionType: "by_spend", minSpend, matchBrandWords: false,
  selectedBarcodes: barcodes, selectedProductNames: barcodes.map((b) => `صنف ${b}`),
}, over);
const line = (barcode, price) => ({ name: `صنف ${barcode}`, barcode, price, quantity: 1, isTargetCompany: true });
const campaign = (over = {}) => Object.assign({
  companySlug: "c", isActive: true, allowMultipleChances: true, promotionalRules: [rule("r", 350, ["1", "2"])],
}, over);
// The real case: 731 of company items, 621 of them campaign items, one gift.
const receipt = (over = {}) => Object.assign({
  campaignId: "E", status: "accepted", is_valid: true, submittedByUid: "u1", timestamp: new Date(),
  target_company_total: 731, total_value: 731, chances_earned: 1, remaining_chances: 0,
  extracted_products: [line("1", 376), line("2", 245), line("9", 110)],
  game_played: true, game_type: "wheel", prizes_won: ["كوب"], claimed_gifts: [{ giftName: "كوب", quantity: 1 }],
  customerName: "اسم", customerPhone: "01000000111",
}, over);
const unplayed = (over = {}) => receipt(Object.assign({
  game_played: false, prizes_won: undefined, claimed_gifts: undefined, remaining_chances: 1,
}, over));

function dbOf(d, ev, content) {
  const q = { where: () => q, limit: () => q, select: () => q, get: async () => ({ docs: [] }) };
  const doc = (data) => ({ exists: data != null, data: () => data, id: ID });
  return {
    collection: (n) => {
      if (n === "events") {
        return { doc: () => ({
          get: async () => doc(ev),
          collection: () => ({ doc: () => ({ get: async () => doc(content) }) }),
        }) };
      }
      if (n === "rateLimits") return { doc: () => ({}) };
      return { doc: (id) => ({ get: async () => doc(id === ID ? d : null) }), ...q };
    },
    runTransaction: async (fn) => fn({
      getAll: async (...r) => r.map(() => ({ exists: false, data: () => ({}) })), get: async () => ({ exists: false }), set: () => {},
    }),
  };
}
const ask = async (d, { ev = campaign(), uid = "u2", data = {}, content } = {}) => {
  const r = await checkReceiptDuplicateHandler(dbOf(d, ev, content), {
    app: {}, auth: { uid }, rawRequest: { headers: {} },
    data: { receiptNumber: "173", companySlug: "c", campaignId: "E", ...data },
  });
  assert.equal(r.duplicate, true);
  assert.equal(r.locked, true);
  assert.ok(!JSON.stringify(r).includes("01000000111") && !JSON.stringify(r).includes("اسم"));
  return r;
};
const figures = ({ summary: s }) => [s.total, s.countedTotal, s.giftsGiven, s.giftsEarned];

test("731 of company items, 621 counted, one gift of one", async () => {
  const r = await ask(receipt());
  assert.deepEqual(figures(r), [731, 621, 1, 1]);
  assert.equal(r.otherDevice, undefined);
});
test("the gift date is when it was claimed, not when the receipt was accepted", async () => {
  const accepted = new Date("2026-12-27T16:22:00Z");
  const claimed = new Date("2026-12-27T17:03:00Z");
  const { summary } = await ask(receipt({ timestamp: accepted, claimedAt: { toDate: () => claimed } }));
  assert.equal(summary.redeemedAt, claimed.toISOString());
  assert.equal(summary.approvedAt, accepted.toISOString());
});
test("two gifts of two", async () => {
  const r = await ask(receipt({
    extracted_products: [line("1", 460.255), line("2", 245)], target_company_total: 705.26,
    chances_earned: 2, claimed_gifts: [{ quantity: 1 }, { quantity: 1 }],
  }));
  assert.deepEqual(figures(r), [705.26, 705.26, 2, 2]);
});
test("one of two: another device is told to use the first one, the same device goes on", async () => {
  const half = receipt({
    extracted_products: [line("1", 460), line("2", 245)], target_company_total: 705, chances_earned: 2, remaining_chances: 1,
  });
  const other = await ask(half);
  assert.deepEqual(figures(other), [705, 705, 1, 2]);
  assert.deepEqual(other.otherDevice, { started: true });
  assert.equal(other.partialResume, undefined);
  const same = await ask(half, { uid: "u1" });
  assert.equal(same.otherDevice, undefined);
  assert.equal(same.partialResume.chancesLeft, 1);
  assert.equal((await ask(half, { ev: campaign({ isActive: false }) })).otherDevice, undefined);
});
test("never played: another device within 24 hours, after it, and the same device", async () => {
  const r = await ask(unplayed());
  assert.deepEqual(r.otherDevice, { started: false });
  assert.deepEqual([r.summary.giftsGiven, r.summary.giftsEarned, r.summary.giftValue], [0, 1, "1 فرصة"]);
  const old = await ask(unplayed({ timestamp: new Date(Date.now() - 25 * 3600000) }));
  assert.equal(old.otherDevice, undefined);
  assert.equal(old.summary.giftsGiven, 0);
  const same = await ask(unplayed(), { uid: "u1" });
  assert.equal(same.resumable, true);
  assert.equal(same.otherDevice, undefined);
});
test("«all offers» check: no other-device hint", async () => {
  assert.equal((await ask(unplayed(), { data: { isMultiScan: true } })).otherDevice, undefined);
});

for (const [name, d, ev] of [
  ["items changed after the upload", receipt(), campaign({ promotionalRules: [rule("r", 350, ["1", "2", "9"])] })],
  ["no rules", receipt(), campaign({ promotionalRules: [], minimumSpend: 350 })],
  ["set-backed rule", receipt(), campaign({ promotionalRules: [rule("r", 350, [], { productSetVersion: "v1", productSetBarcodeCount: 2, productSetCount: 4, productSetHash: "h" })] })],
  ["consuming campaign", receipt(), campaign({ spendLadderMode: "consuming" })],
  ["quantity rule", receipt(), campaign({ promotionalRules: [rule("r", 0, ["1"], { conditionType: "by_quantity", minQuantity: 1 })] })],
  ["two ladders", receipt({ chances_earned: 2, claimed_gifts: [{ quantity: 2 }] }),
    campaign({ promotionalRules: [rule("a", 350, ["1"]), rule("b", 200, ["2"])] })],
]) {
  test(`${name}: gifts only, no counted amount`, async () => {
    const r = await ask(d, { ev });
    assert.equal(r.summary.countedTotal, undefined);
    assert.equal(r.summary.giftsGiven, r.summary.giftsEarned);
  });
}
test("lines above the company total: the amount is the capped one the gifts used", async () => {
  const r = await ask(receipt({ target_company_total: 600 }));
  assert.deepEqual(figures(r), [600, 600, 1, 1]);
});
test("a receipt cap and chances cancelled for stock still explain the amount", async () => {
  const lines = { extracted_products: [line("1", 1100)], target_company_total: 1100 };
  const capped = await ask(receipt({ ...lines, chances_earned: 2, claimed_gifts: [{ quantity: 2 }] }), { ev: campaign({ maxChancesPerReceipt: 2 }) });
  assert.equal(capped.summary.countedTotal, 1100);
  const cancelled = await ask(receipt({ ...lines, chances_earned: 1, chances_cancelled_no_stock: 2 }));
  assert.deepEqual(figures(cancelled), [1100, 1100, 1, 1]);
});
test("claimed without a gift list: from the chances left, and never 0 of 1", async () => {
  const direct = (over) => receipt({ claimed_gifts: undefined, prizes_won: undefined, prize_won: "100", ...over });
  assert.equal((await ask(direct())).summary.giftsGiven, 1);
  for (const over of [{ remaining_chances: undefined }, { remaining_chances: 1 }]) {
    const { summary } = await ask(direct(over));
    assert.equal(summary.giftsGiven, undefined);
    assert.equal(summary.giftsEarned, undefined);
    assert.equal(summary.status, "claimed");
  }
});
test("products kept outside the campaign doc are read; an error keeps the answer", async () => {
  const ev = campaign({ hasExternalContent: true });
  assert.equal((await ask(receipt(), { ev, content: { items: ["صنف 1"] } })).summary.countedTotal, 621);
  const failed = await ask(receipt(), { ev });
  assert.deepEqual(figures(failed), [731, undefined, 1, 1]);
});
