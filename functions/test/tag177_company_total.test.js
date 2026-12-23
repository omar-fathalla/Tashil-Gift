// TAG-177: the claim counts the receipt lines; a stored company total above
// their sum never lets a receipt reach the minimum or earn another chance.
const test = require("node:test");
const assert = require("node:assert");
const { REASONS, evaluateClaimEligibility } = require("../campaign_eligibility");

const NOW = Date.parse("2026-11-04T09:00:00Z");
const line = (price, quantity = 1) => ({ name: "صنف", price, quantity, isTargetCompany: true });
const verdict = (minimumSpend, extra = {}) => evaluateClaimEligibility({
  event: {
    companySlug: "co", isActive: true, minimumSpend, promotionalRules: [], maxChancesPerReceipt: 0,
    startDate: new Date(Date.UTC(2026, 10, 1, 22)), endDate: new Date(Date.UTC(2026, 10, 6, 22)), ...extra,
  },
  receipt: {
    campaignId: "E", submittedByUid: "u1", branch_id: "b1", receipt_date: "04/11/2026",
    timestamp: new Date(NOW - 3600 * 1000), chances_earned: 2,
    target_company_total: 1652.5, total_value: 1652.5,
    extracted_products: [line(500), line(204, 2), line(400)],
  },
  nowMs: NOW,
});

test("lines of 1308 miss a 1400 minimum although 1652.50 is stored", () => {
  const v = verdict(1400);
  assert.strictEqual(v.ok, false);
  assert.strictEqual(v.code, REASONS.MIN_SPEND_NOT_MET);
  assert.strictEqual(v.details.counted, 1308);
});

test("lines of 1308 earn one chance at 800, not the two of 1652.50", () => {
  const v = verdict(800, { allowMultipleChances: true, multiplierBasis: "spend" });
  assert.strictEqual(v.ok, true);
  assert.strictEqual(v.serverUnits, 1);
});
