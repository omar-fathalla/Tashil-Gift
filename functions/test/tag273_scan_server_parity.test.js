// TAG-273: the app's rules compiled to JavaScript give the answers of the
// shared fixtures. Dart twin: test/tag273_scan_server_parity_test.dart.
const test = require("node:test");
const assert = require("node:assert/strict");
const { createHash } = require("node:crypto");
const path = require("node:path");
const fs = require("node:fs");
const { loadScanRules } = require("../scan");

const fixture = (name) => JSON.parse(fs.readFileSync(path.join(__dirname, "..", "..", "test", "fixtures", name), "utf8"));
const rules = loadScanRules();

for (const c of fixture("eligibility_parity.json").cases) {
  test(`decision: ${c.name}`, async () => {
    const r = await rules.judgeReceipt({
      rules: c.event.promotionalRules,
      lines: c.receipt,
      allowMultipleChances: c.event.allowMultipleChances,
      spendLadderMode: c.event.spendLadderMode,
    });
    assert.equal(r.eligible, c.expected.eligible);
    if (c.expected.units != null) assert.equal(r.units, c.expected.units);
    if (c.expected.pageValue != null) assert.equal(r.value, c.expected.pageValue);
  });
}

const fill = fixture("barcode_fill_parity.json");
const listRule = {
  id: "rule_1", ruleTitle: "rule_1", triggerProduct: "list", conditionType: "by_spend", minSpend: 10, minQuantity: 1,
  selectedBarcodes: fill.catalog.map((p) => p.barcode), selectedProductNames: fill.catalog.map((p) => p.name),
  matchBrandWords: false, rewardType: "voucher", rewardValue: "50",
};
for (const c of fill.cases) {
  test(`fill ${c.air}: ${c.line.name}`, async () => {
    const r = await rules.judgeReceipt({
      rules: [listRule],
      catalog: fill.catalog,
      lines: [{ ...c.line, quantity: 1, isTargetCompany: true }],
    });
    const line = r.lines[0];
    assert.deepEqual(
      { barcode: line.barcode || "", source: line.barcodeSource || "", name: line.name, barcodeRead: line.barcodeRead || "", nameRead: line.nameRead || "" },
      { name: c.line.name, barcodeRead: "", nameRead: "", ...c.expect },
    );
  });
}

for (const c of fixture("receipt_reading_parity.json").cases) {
  test(`reading: ${c.name}`, async () => {
    assert.equal(createHash("sha256").update(rules.buildInstructions(c)).digest("hex"), c.promptSha256, "the text given to the reading changed");
    const got = await rules.judgeReading(c);
    assert.deepEqual(Object.fromEntries(Object.keys(c.expected).map((k) => [k, got[k]])), c.expected);
    assert.equal(got.readingRepair, c.expected.readingRepair, "TAG-313: only a broken answer is marked");
  });
}

test("a set-backed rule without its members is refused, not judged on empty lists", async () => {
  await assert.rejects(
    rules.judgeReceipt({ rules: [{ ...listRule, productSetVersion: "v1", productSetCount: 900 }], lines: [] }),
    { code: "product_set_unavailable" },
  );
});

test("the bundle leaves nothing on the process globals", () => {
  assert.equal(globalThis.tashilScan, undefined);
  assert.equal(globalThis.self, undefined);
});
