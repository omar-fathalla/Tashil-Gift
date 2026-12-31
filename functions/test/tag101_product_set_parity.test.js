// TAG-101 (TAG-99 phase 2): a campaign whose rules moved to
// events/{id}/products must get the SAME answer as the same campaign with
// the lists inline, for every receipt. The set-backed rules are rebuilt from
// the receipt lines (candidatesFromDocs: the in-memory twin of the two
// indexed queries) exactly as hydrateEventProductSets does on the claim.
const test = require("node:test");
const assert = require("node:assert/strict");
const path = require("node:path");
const fs = require("node:fs");
const { evaluateClaimEligibility } = require("../campaign_eligibility");
const { exclusiveLadderUnits } = require("../exclusive_spend_ladder");
const { poolKey, planConsumingClaim } = require("../consuming_spend_ladder");
const {
  buildProductSetDocs,
  candidatesFromDocs,
  hydrateRuleFromCandidates,
  compactRule,
  productSetSummary,
  isSetBacked,
  hasInlineLists,
  brandHints,
} = require("../product_set");
const { productSetVersionsOf, EditRejected } = require("../campaign_edit_save");

const FIX = path.join(__dirname, "..", "..", "test", "fixtures");
const readRaw = (name) => JSON.parse(fs.readFileSync(path.join(FIX, name), "utf8"));
// tag85/tag87 store the shared ladder list once ("$ladder").
const read = (name) => {
  const data = readRaw(name);
  const ladder = data && data.ladderBarcodes;
  if (ladder && Array.isArray(data.rules)) {
    data.rules = data.rules.map((r) => (r.selectedBarcodes === "$ladder" ? Object.assign({}, r, { selectedBarcodes: ladder }) : r));
  }
  return data;
};
const NOW = Date.UTC(2026, 10, 28, 10, 0, 0);
const VERSION = "pstest01";

/** The campaign as stored after conversion + the product docs. */
function convert(event) {
  const rules = (event.promotionalRules || []).map((r) => Object.assign({}, r));
  const withLists = rules.filter(hasInlineLists);
  const { docs } = buildProductSetDocs(withLists, VERSION);
  const stored = rules.map((r) => (hasInlineLists(r)
    ? compactRule(r, Object.assign({ productSetVersion: VERSION }, productSetSummary(r)))
    : r));
  return { stored: Object.assign({}, event, { promotionalRules: stored }), docs };
}

/** What the claim sees for this receipt (hydrateEventProductSets, in memory). */
function hydrate(stored, docs, lines) {
  const candidates = candidatesFromDocs(docs, VERSION, lines);
  return Object.assign({}, stored, {
    promotionalRules: stored.promotionalRules.map((r) => (isSetBacked(r) ? hydrateRuleFromCandidates(r, candidates) : r)),
  });
}

function verdicts(event, receipt) {
  const e = evaluateClaimEligibility({ event, receipt, nowMs: NOW });
  return {
    ok: e.ok,
    code: e.ok ? null : e.code,
    serverUnits: e.ok ? e.serverUnits : null,
    counted: e.ok ? null : (e.details && e.details.counted != null ? Math.round(e.details.counted * 100) : null),
    ladder: exclusiveLadderUnits(event, receipt),
  };
}

function assertSame(name, event, lines, extra) {
  const base = Object.assign({ isActive: true, allowMultipleChances: false, spendLadderMode: "exclusive" }, event);
  const receipt = Object.assign({ extracted_products: lines, receipt_date: "2026-11-28", timestamp: NOW }, extra || {});
  const { stored, docs } = convert(base);
  assert.ok(stored.promotionalRules.some(isSetBacked), `${name}: nothing converted`);
  const before = verdicts(base, receipt);
  const after = verdicts(hydrate(stored, docs, lines), receipt);
  assert.deepEqual(after, before, name);
  return before;
}

// Lines built from a rule's own lists: exact barcode, both prefix directions,
// a name-only member, a brand-in-name line, and an outsider.
function syntheticLines(rule) {
  const codes = (rule.selectedBarcodes || []).filter((c) => String(c).length >= 12);
  const names = rule.selectedProductNames || [];
  const lines = [];
  if (codes[0]) lines.push({ name: "سطر 1", barcode: codes[0], price: 120, quantity: 1, isTargetCompany: true });
  if (codes[1]) lines.push({ name: "سطر 2", barcode: String(codes[1]).slice(0, -1), price: 95, quantity: 2, isTargetCompany: false });
  if (codes[2]) lines.push({ name: "سطر 3", barcode: `${codes[2]}7`, price: 60, quantity: 1, isTargetCompany: true });
  if (names[3]) lines.push({ name: names[3], barcode: "", price: 45, quantity: 3, isTargetCompany: false });
  const brand = (rule.requiredBrands || [])[0];
  if (brand) lines.push({ name: `${brand} عبوة كبيرة`, barcode: "", price: 80, quantity: 1, isTargetCompany: true });
  lines.push({ name: "منتج من شركة تانية", barcode: "6299999999999", price: 300, quantity: 1, isTargetCompany: true });
  lines.push({ name: "دوف شامبو 400 مل", barcode: "6281006400000", price: 150, quantity: 1, isTargetCompany: true });
  return lines;
}

test("eligibility_parity.json: every case, inline == set-backed", () => {
  for (const c of read("eligibility_parity.json").cases) {
    const r = assertSame(c.name, c.event, c.receipt);
    assert.equal(r.ok, c.expected.eligible, c.name);
  }
});

test("Unilever real rules + receipt (tag85), exclusive and with multipliers", () => {
  const f = read("tag85_unilever_rule_scope.json");
  const lines = f.receipt.products;
  for (const allow of [false, true]) {
    assertSame(`tag85 allow=${allow}`, {
      promotionalRules: f.rules, maxChancesPerReceipt: f.maxChancesPerReceipt, allowMultipleChances: allow,
    }, lines, { target_company_total: f.receipt.targetCompanyTotal });
  }
  // TAG-87 rules on the same receipt.
  assertSame("tag87 rules", { promotionalRules: read("tag87_unilever_rules.json").rules }, lines);
});

test("Unilever rules: pool keys group the same rules after conversion", () => {
  const rules = read("tag85_unilever_rule_scope.json").rules;
  const { stored } = convert({ promotionalRules: rules });
  const group = (list) => {
    const keys = list.map(poolKey);
    return list.map((_, i) => keys.findIndex((k) => k === keys[i]));
  };
  assert.deepEqual(group(stored.promotionalRules), group(rules));
});

test("Knorr / Unilever receipts (tag67) with their campaign meta", () => {
  const f = read("tag67_knorr_unilever_receipts.json");
  const seen = new Set();
  for (const key of ["knorr", "unilever"]) {
    const block = f[key];
    for (const [rk, rv] of Object.entries(f.receipts)) {
      for (const mode of ["exclusive", block.meta.spendLadderMode || "exclusive"]) {
        const r = assertSame(`tag67 ${key}/${rk}/${mode}`,
          Object.assign({}, block.meta, { promotionalRules: block.rules, spendLadderMode: mode }), rv.products);
        seen.add(`${r.ok}:${r.code}`);
      }
    }
    assertSame(`tag67 ${key}/synthetic`, Object.assign({}, block.meta, { promotionalRules: block.rules }),
      syntheticLines(block.rules[0]));
  }
  assert.ok(seen.size >= 2, `expected both outcomes, saw ${[...seen]}`);
});

test("Cadbury and Galaxy rules (names + barcodes + brands), synthetic receipts incl. prefix variants", () => {
  for (const file of ["cadbury_oreo_dairymilk_rules.json", "galaxy_rules_20261029.json"]) {
    const rules = read(file);
    for (const [i, rule] of rules.entries()) {
      for (const allow of [false, true]) {
        assertSame(`${file} rule ${i} allow=${allow}`, { promotionalRules: rules, allowMultipleChances: allow },
          syntheticLines(rule));
      }
    }
  }
});

test("receipt with no member line, only company-flagged lines: same rejection", () => {
  const lines = [
    { name: "منتج من الشركة", barcode: "6299999999999", price: 400, quantity: 1, isTargetCompany: true },
    { name: "منتج بدون باركود", barcode: "", price: 300, quantity: 1, isTargetCompany: true },
  ];
  for (const file of ["cadbury_oreo_dairymilk_rules.json", "galaxy_rules_20261029.json"]) {
    const rules = read(file).map((r) => Object.assign({}, r, { requiredBrands: [], triggerProduct: "" }));
    const r = assertSame(`${file} no members`, { promotionalRules: rules }, lines);
    assert.equal(r.ok, false, file);
  }
});

test("consuming ladder: the same rounds after conversion", () => {
  const f = read("tag85_unilever_rule_scope.json");
  const event = { isActive: true, spendLadderMode: "consuming", allowMultipleChances: true, maxChancesPerReceipt: 10,
    promotionalRules: f.rules };
  const receipt = { extracted_products: f.receipt.products, receipt_date: "2026-11-28", timestamp: NOW, claimed_gifts: [] };
  const { stored, docs } = convert(event);
  const hydrated = hydrate(stored, docs, receipt.extracted_products);
  const ids = f.rules.flatMap((r) => (r.linkedGifts || []).map((g) => g.giftId)).filter(Boolean);
  for (const giftId of [...new Set(ids)]) {
    const dec = [{ prizeIdentifier: giftId, count: 1, claimSlot: 0 }];
    assert.deepEqual(planConsumingClaim(hydrated, receipt, dec), planConsumingClaim(event, receipt, dec), giftId);
  }
});

test("a line outside every set is not counted by the rebuilt rule (no widening)", () => {
  const rule = { id: "r1", conditionType: "by_spend", minSpend: 100, selectedBarcodes: ["6221155000001"],
    selectedProductNames: ["كنور مكعبات"] };
  const lines = [{ name: "كنور شوربة", barcode: "6221155999999", price: 200, quantity: 1 }];
  const { stored, docs } = convert({ promotionalRules: [rule] });
  const h = hydrate(stored, docs, lines).promotionalRules[0];
  assert.deepEqual(h.selectedBarcodes, []);
  assert.deepEqual(h.selectedProductNames, []);
  assert.equal(h.productSetCount, 2);
});

test("stored rule is small and keeps the summary only", () => {
  const codes = Array.from({ length: 50000 }, (_, i) => String(6220000000000 + i));
  const names = codes.map((c, i) => `منتج تجربة ${i}`);
  const rule = { id: "big", conditionType: "by_spend", minSpend: 200, selectedBarcodes: codes, selectedProductNames: names,
    selectedProductIds: codes };
  const { stored, docs } = convert({ promotionalRules: [rule] });
  const r = stored.promotionalRules[0];
  assert.equal(hasInlineLists(r), false);
  assert.equal(r.productSetCount, 100000);
  assert.ok(JSON.stringify(r).length < 4000, `stored rule ${JSON.stringify(r).length} chars`);
  assert.equal(docs.size, 100000);
  assert.deepEqual(brandHints(["دوف شامبو", "دوف بلسم", "لوكس صابون"]), ["دوف", "لوكس"]);
  // TAG-391: the reading leaves out the lines of a brand it is not told.
  const brands = (n) => Array.from({ length: n }, (_, i) => `براند${i} شامبو`);
  assert.deepEqual([50, 200, 201].map((n) => brandHints(brands(n)).length), [50, 200, 200]);
});

test("saveCampaignEdit guard: one place per rule, no mixed campaign", () => {
  const backed = { id: "a", productSetVersion: "ps1", productSetCount: 3 };
  assert.deepEqual(productSetVersionsOf([backed]), ["ps1"]);
  assert.deepEqual(productSetVersionsOf([{ id: "x", selectedBarcodes: ["1"] }]), []);
  assert.throws(() => productSetVersionsOf([Object.assign({ selectedBarcodes: ["1"] }, backed)]), EditRejected);
  assert.throws(() => productSetVersionsOf([backed, { id: "b", selectedProductNames: ["n"] }]), EditRejected);
  assert.throws(() => productSetVersionsOf([{ id: "c", productSetVersion: "bad version!" }]), EditRejected);
  // A rule with no products at all (brands only) may sit next to set-backed rules.
  assert.deepEqual(productSetVersionsOf([backed, { id: "d", requiredBrands: ["دوف"] }]), ["ps1"]);
});
