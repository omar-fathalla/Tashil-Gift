// TAG-128: a spend rule scoped to "every company product except the items of
// rule X" (productScope all_company_except). Server side of the shared parity
// cases in test/fixtures/eligibility_parity.json, plus the checks only the
// server makes (competitor brand, save validation, set-backed exclusion).
const test = require("node:test");
const assert = require("node:assert/strict");
const { evaluateClaimEligibility } = require("../campaign_eligibility");
const { exclusiveLadderUnits } = require("../exclusive_spend_ladder");
const { gtin14CartonMatch, productScopeMember, productScopeKey } = require("../product_scope");
const {
  buildProductSetDocs,
  candidatesFromDocs,
  hydrateRuleFromCandidates,
  hydrateEventProductSets,
  compactRule,
  productSetSummary,
  isSetBacked,
  lineLookupKeys,
  ProductSetUnavailable,
} = require("../product_set");
const { assertProductScopes, EditRejected } = require("../campaign_edit_save");

const NOW = Date.UTC(2026, 10, 28, 10, 0, 0);
const BRANDS = ["يونيليفر", "Unilever", "دوف", "Dove", "لوكس", "Lux", "صانسيلك", "كلير", "اكس", "Axe"];
const SCOPE = { type: "all_company_except", excludeRuleIds: ["rule_1"], brandWords: BRANDS };

function ladder(extra) {
  return [200, 400, 700].map((min, i) => Object.assign({
    id: `rule_${i + 2}`,
    ruleTitle: `اشتري ب ${min} جنيه من منتجات شركه يونيلفر`,
    conditionType: "by_spend",
    minSpend: min,
    discountTolerance: 5,
    selectedBarcodes: ["6221155607584"],
    productScope: SCOPE,
    linkedGifts: [{ giftId: "v50", quantity: 1, unitValue: 50, giftType: "voucher" }],
  }, extra || {}));
}

function event(rule1, extra) {
  return Object.assign({
    isActive: true,
    allowMultipleChances: true,
    spendLadderMode: "exclusive",
    promotionalRules: [rule1, ...ladder()],
  }, extra || {});
}

const RULE1_BARCODES = {
  id: "rule_1",
  ruleTitle: "اشترى ب300ج من الاصناف التالية فقط",
  conditionType: "by_spend",
  minSpend: 300,
  selectedBarcodes: ["6221155137111", "6221155115003"],
  matchBrandWords: false,
};

const line = (name, price, barcode, flag = true) => ({ name, price, quantity: 1, isTargetCompany: flag, barcode });

function claim(ev, lines) {
  return evaluateClaimEligibility({
    event: ev,
    receipt: { extracted_products: lines, receipt_date: "2026-11-28", timestamp: NOW },
    nowMs: NOW,
  });
}

test("GTIN-14 carton matches its EAN-13 item (pack digit 0 and not 0), nothing else", () => {
  assert.equal(gtin14CartonMatch("06221155137114", "6221155137111"), true);
  assert.equal(gtin14CartonMatch("16221155137111", "6221155137111"), true);
  assert.equal(gtin14CartonMatch("6221155137111", "36221155137112"), true);
  assert.equal(gtin14CartonMatch("16221155137211", "6221155137111"), false);
  assert.equal(gtin14CartonMatch("6221155137111", "6221155137111"), false);
  assert.equal(gtin14CartonMatch("1622115513711", "6221155137111"), false);
});

test("pool key: rules excluding the same rules share one ladder", () => {
  const [a, b] = ladder();
  assert.equal(productScopeKey(a), "scope:all_company_except:rule_1");
  assert.equal(productScopeKey(a), productScopeKey(b));
});

test("rule_1 barcode-only + scoped ladder: barcodeScoped is off, a new product counts on the server", () => {
  const r = claim(event(RULE1_BARCODES), [line("دوف شامبو جديد 400 مل", 210, "6221155999990")]);
  assert.equal(r.ok, true, r.code);
  assert.equal(r.serverUnits, 1);
});

test("a company-flagged line naming a competitor brand is refused on the server", () => {
  const r = claim(event(RULE1_BARCODES), [line("اريال جل 2 لتر", 250, "6221155999991")]);
  assert.equal(r.ok, false);
});

test("a company line with no readable name does not count", () => {
  const r = claim(event(RULE1_BARCODES), [line("---", 250, "6221155999992")]);
  assert.equal(r.ok, false);
});

test("rule_1's own items and their cartons stay out of the ladder", () => {
  const ev = event(RULE1_BARCODES);
  for (const barcode of ["6221155137111", "06221155137114", "16221155137111"]) {
    const units = exclusiveLadderUnits(ev, { extracted_products: [line("اكس اسبراي", 250, barcode)] });
    assert.equal(units, 0, barcode);
  }
  assert.equal(exclusiveLadderUnits(ev, { extracted_products: [line("صابون كرتونة", 250, "06221155215987")] }), 1);
});

test("an excluded rule that is missing fails closed (no line counts)", () => {
  const rules = ladder({ productScope: Object.assign({}, SCOPE, { excludeRuleIds: ["rule_9"] }) });
  assert.equal(productScopeMember(line("دوف", 250, "6221155999990"), rules[0], rules, () => false), false);
  const r = claim({ isActive: true, spendLadderMode: "exclusive", promotionalRules: [RULE1_BARCODES, ...rules] },
    [line("دوف شامبو جديد", 250, "6221155999990")]);
  assert.equal(r.ok, false);
});

test("a campaign without productScope keeps today's answer (old fields only)", () => {
  const old = ladder().map((r) => { const c = Object.assign({}, r); delete c.productScope; return c; });
  const ev = { isActive: true, allowMultipleChances: true, spendLadderMode: "exclusive", promotionalRules: [RULE1_BARCODES, ...old] };
  // Every rule names barcodes only, so a new product on no list is refused
  // exactly as before TAG-128 (the gap this ticket closes), and a listed
  // ladder item still counts.
  assert.equal(claim(ev, [line("دوف شامبو جديد 400 مل", 210, "6221155999990")]).ok, false);
  const listed = claim(ev, [line("دوف شامبو 400 مل", 210, "6221155607584")]);
  assert.equal(listed.ok, true);
  assert.equal(listed.serverUnits, 1);
});

test("set-backed exclusion: rule_1 as a product set still excludes its item and carton after hydration", () => {
  const VERSION = "ps128";
  const rule1 = Object.assign({}, RULE1_BARCODES);
  const { docs } = buildProductSetDocs([rule1], VERSION);
  const stored = [compactRule(rule1, Object.assign({ productSetVersion: VERSION }, productSetSummary(rule1))), ...ladder()];
  assert.equal(isSetBacked(stored[0]), true);
  for (const barcode of ["6221155137111", "06221155137114", "16221155137111"]) {
    const lines = [line("اكس اسبراي", 250, barcode)];
    assert.ok(lineLookupKeys(lines).barcodeKeys.includes("622115513711"), barcode);
    const candidates = candidatesFromDocs(docs, VERSION, lines);
    assert.equal(candidates.size, 1, `carton ${barcode} finds its item doc`);
    const hydrated = stored.map((r) => (isSetBacked(r) ? hydrateRuleFromCandidates(r, candidates) : r));
    assert.equal(exclusiveLadderUnits({ promotionalRules: hydrated }, { extracted_products: lines }), 0, barcode);
  }
});

test("set-backed exclusion: an incomplete set (_meta missing) fails closed", async () => {
  const VERSION = "ps128";
  const rule1 = compactRule(Object.assign({}, RULE1_BARCODES), Object.assign({ productSetVersion: VERSION }, productSetSummary(RULE1_BARCODES)));
  const db = {
    collection: () => ({ doc: () => ({ collection: () => ({ doc: () => ({ get: async () => ({ exists: false }) }) }) }) }),
  };
  await assert.rejects(
    hydrateEventProductSets(db, "e1", { promotionalRules: [rule1, ...ladder()] }, [line("اكس", 250, "6221155137111")]),
    ProductSetUnavailable,
  );
});

test("saveCampaignEdit refuses bad productScope references and old editors", () => {
  const ok = [RULE1_BARCODES, ...ladder()];
  assert.doesNotThrow(() => assertProductScopes({ rules: ok, currentRules: [], spendLadderMode: "exclusive" }));
  const withScope = (scope) => [RULE1_BARCODES, ...ladder({ productScope: Object.assign({}, SCOPE, scope) })];
  const refused = [
    withScope({ excludeRuleIds: ["rule_9"] }),
    withScope({ excludeRuleIds: ["rule_2"] }),
    withScope({ excludeRuleIds: [] }),
    withScope({ brandWords: [] }),
    withScope({ type: "something_else" }),
  ];
  for (const rules of refused) {
    assert.throws(() => assertProductScopes({ rules, currentRules: [], spendLadderMode: "exclusive" }), EditRejected);
  }
  // Consuming campaigns are not supported in this phase.
  assert.throws(() => assertProductScopes({ rules: ok, currentRules: [], spendLadderMode: "consuming" }), EditRejected);
  // An old editor drops the field: refused unless the new editor cleared it on purpose.
  const dropped = [RULE1_BARCODES, ...ladder().map((r) => { const c = Object.assign({}, r); delete c.productScope; return c; })];
  assert.throws(() => assertProductScopes({ rules: dropped, currentRules: ok, spendLadderMode: "exclusive" }), /حدّث الصفحة/);
  assert.doesNotThrow(() => assertProductScopes({
    rules: dropped, currentRules: ok, spendLadderMode: "exclusive", cleared: ["rule_2", "rule_3", "rule_4"],
  }));
});
