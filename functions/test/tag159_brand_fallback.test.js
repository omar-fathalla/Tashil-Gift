// TAG-159: «barcode, then name, then brand» (rule.brandFallback). Server side;
// the shared client/server cases are in test/fixtures/eligibility_parity.json
// (TAG-72 runner), the app twin is test/tag159_brand_fallback_test.dart.
const test = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const { brandFallbackMember, brandFallbackOf, hasBrandFallback, productScopeKey } = require("../product_scope");
const { namesBrandOutsideCampaign } = require("../known_brands");
const { exclusiveLadderUnits } = require("../exclusive_spend_ladder");
const { assertBrandFallbacks, EditRejected } = require("../campaign_edit_save");

const WORDS = ["ادكو", "ديفا", "فيبا", "فلفيتا", "ماكسيل ماجيك", "سوبر ماكس"];

function rule(extra) {
  return Object.assign({
    id: "rule_1",
    ruleTitle: "اشتري ب 350 من منتجات ادكو",
    conditionType: "by_spend",
    minSpend: 340,
    discountTolerance: 10,
    selectedBarcodes: ["6223000123457"],
    selectedProductNames: ["فيبا اوتوماتيك 3 كجم روابي"],
    matchBrandWords: false,
    linkedGifts: [{ giftId: "g50", quantity: 1, unitValue: 50, giftType: "voucher" }],
    brandFallback: { brandWords: WORDS },
  }, extra);
}

const line = (name, isTargetCompany = true) => ({ name, price: 350, quantity: 1, isTargetCompany });

test("brandFallbackMember: whole brand word on a company line, no foreign brand", () => {
  const outside = (name) => namesBrandOutsideCampaign(name, WORDS);
  assert.equal(brandFallbackMember(line("فلفيتا جيل اوتوما"), rule(), outside), true);
  assert.equal(brandFallbackMember(line("ماكسيل ماجيك 1ك"), rule(), outside), true);
  assert.equal(brandFallbackMember(line("فيبامكس 3 ك"), rule(), outside), false);
  assert.equal(brandFallbackMember(line("منظف زجاج 1ك"), rule(), outside), false);
  assert.equal(brandFallbackMember(line("فيبا 3 ك", false), rule(), outside), false);
  assert.equal(brandFallbackMember(line("فيبا كيت كات"), rule(), outside), false);
  assert.equal(brandFallbackMember(line("فيبا 3 ك"), rule({ brandFallback: undefined }), outside), false);
  assert.equal(brandFallbackMember(line("فيبا 3 ك"), rule({ brandFallback: { brandWords: [] } }), outside), false);
});

test("brandFallbackOf / hasBrandFallback", () => {
  assert.deepEqual(brandFallbackOf(rule({ brandFallback: { brandWords: ["فيبا", " فيبا ", ""] } })), { brandWords: ["فيبا"] });
  assert.equal(brandFallbackOf(rule({ brandFallback: { brandWords: [] } })), null);
  assert.equal(hasBrandFallback(rule({ brandFallback: { brandWords: [] } })), true);
  assert.equal(hasBrandFallback(rule({ brandFallback: undefined })), false);
});

test("exclusive ladder counts the brand line and loads the brand check itself", () => {
  const event = { promotionalRules: [rule()], allowMultipleChances: true };
  const receipt = { target_company_total: 350, extracted_products: [line("فلفيتا جيل اوتوما")] };
  assert.equal(exclusiveLadderUnits(event, receipt), 1);
  const foreign = { target_company_total: 350, extracted_products: [line("فيبا كيت كات")] };
  assert.equal(exclusiveLadderUnits(event, foreign), 0);
  const none = { promotionalRules: [rule({ brandFallback: undefined })], allowMultipleChances: true };
  assert.equal(exclusiveLadderUnits(none, receipt), 0);
});

test("productScopeKey is unchanged for all_company_except", () => {
  const key = productScopeKey({ productScope: { type: "all_company_except", excludeRuleIds: ["rule_1"], brandWords: ["x"] } });
  assert.equal(key, "scope:all_company_except:rule_1");
});

test("assertBrandFallbacks: save checks", () => {
  assert.doesNotThrow(() => assertBrandFallbacks({ rules: [rule()], currentRules: [], spendLadderMode: "exclusive" }));
  const refused = [
    [rule({ conditionType: "by_quantity" })],
    [rule({ brandFallback: { brandWords: [] } })],
    // No items: the brand would be the first step, not the third.
    [rule({ selectedBarcodes: [], selectedProductNames: [] })],
    [rule({ productScope: { type: "all_company_except", excludeRuleIds: ["rule_2"], brandWords: ["x"] } })],
  ];
  for (const rules of refused) {
    assert.throws(() => assertBrandFallbacks({ rules, currentRules: [], spendLadderMode: "exclusive" }), EditRejected);
  }
  assert.throws(() => assertBrandFallbacks({ rules: [rule()], currentRules: [], spendLadderMode: "consuming" }), EditRejected);
  // An old editor drops the field: refused unless the new editor cleared it on purpose.
  const dropped = [rule({ brandFallback: undefined })];
  assert.throws(() => assertBrandFallbacks({ rules: dropped, currentRules: [rule()], spendLadderMode: "exclusive" }), EditRejected);
  assert.doesNotThrow(() => assertBrandFallbacks({
    rules: dropped, currentRules: [rule()], spendLadderMode: "exclusive", cleared: ["rule_1"],
  }));
});

test("known_brands.json is the list the app ships (lib/core/constants/known_brands.dart)", () => {
  const json = require("../known_brands.json");
  const dart = fs.readFileSync(path.join(__dirname, "../../lib/core/constants/known_brands.dart"), "utf8");
  for (const group of json) {
    for (const token of [...group.company, ...group.brands]) assert.ok(dart.includes(JSON.stringify(token)), token);
  }
  assert.equal((dart.match(/\(company:/g) || []).length, json.length);
});
