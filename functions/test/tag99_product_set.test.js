/**
 * TAG-99 (phase 2 foundation): product set docs, the two set equalities,
 * batched persistence and the receipt-line-only lookup. Uses the real
 * (sanitized) Unilever rules of test/fixtures/tag85_unilever_rule_scope.json.
 */
const test = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const { explicitMember, poolKey } = require("../consuming_spend_ladder");
const { namesBrandOutsideCampaign } = require("../known_brands");
const ps = require("../product_set");

const FIX = JSON.parse(fs.readFileSync(path.join(__dirname, "../../test/fixtures/tag85_unilever_rule_scope.json"), "utf8"));
const RULES = FIX.rules.map((r) => Object.assign({}, r, {
  selectedBarcodes: r.selectedBarcodes === "$ladder" ? FIX.ladderBarcodes : r.selectedBarcodes,
}));
const LINES = FIX.receipt.products;

/** In-memory stand-in for the two Firestore queries of resolveCandidates. */
function fakeResolve(docs, setVersion, lines) {
  const keys = ps.lineLookupKeys(lines);
  const codes = new Set(keys.barcodeKeys);
  const names = new Set(keys.normNames);
  const out = new Map();
  for (const [id, d] of docs) {
    if (d.setVersion !== setVersion) continue;
    if (d.kind === "barcode" && d.barcodeKeys.some((k) => codes.has(k))) out.set(id, d);
    if (d.kind === "name" && names.has(d.normName)) out.set(id, d);
  }
  return out;
}

test("barcode keys: 13+ digits also stored without the last digit", () => {
  assert.deepEqual(ps.barcodeKeys(" 6221155610669 "), ["6221155610669", "622115561066"]);
  assert.deepEqual(ps.barcodeKeys("622115561066"), ["622115561066"]);
  assert.deepEqual(ps.barcodeKeys(""), []);
});

test("names and barcodes become separate docs: no zip, no catalog name, empty names dropped", () => {
  const rule = {
    id: "r1",
    selectedBarcodes: ["6221155610669", " 111 ", "111"],
    selectedProductNames: ["كلوس اب 100 مل", "  ", "صانسيلك  شامبو!"],
    selectedProductIds: ["catalog-1", "catalog-2", "catalog-3"],
  };
  const { docs } = ps.buildProductSetDocs([rule], 4);
  const list = [...docs.values()];
  const barcodes = list.filter((d) => d.kind === "barcode");
  const names = list.filter((d) => d.kind === "name");
  assert.equal(barcodes.length, 2);
  assert.equal(names.length, 2);
  for (const d of barcodes) {
    assert.equal(d.normName, undefined);
    assert.equal(d.name, undefined);
  }
  for (const d of names) assert.equal(d.barcode, undefined);
  assert.deepEqual(names.map((d) => d.name).sort(), ["صانسيلك  شامبو!", "كلوس اب 100 مل"].sort());
  assert.ok(docs.has("4_6221155610669"));
  assert.ok([...docs.keys()].filter((k) => k.startsWith("4_n_")).length === 2);
  assert.ok(list.every((d) => d.setVersion === 4 && d.ruleIds.join() === "r1"));
});

test("shared barcodes across rules share one doc with every ruleId", () => {
  const { docs } = ps.buildProductSetDocs(RULES.slice(1), 1);
  assert.equal(docs.size, new Set(FIX.ladderBarcodes.map((b) => String(b).trim())).size);
  for (const d of docs.values()) assert.deepEqual(d.ruleIds, ["rule_2", "rule_3", "rule_4"]);
});

test("Unilever rules: both set equalities hold for all four rules", () => {
  const withNames = RULES.map((r, i) => Object.assign({}, r, {
    // names are not in the fixture; synthetic, independent of the barcodes
    selectedProductNames: i === 0 ? ["اكس اسبراي 150 مل", "سيجنال 120مل", "لوكس شاور جيل 500مل"] : ["دوف صابون 135 جم"],
  }));
  const { docs } = ps.buildProductSetDocs(withNames, 2);
  for (const rule of withNames) {
    const report = ps.setEqualityReport(rule, docs);
    assert.equal(report.ok, true, JSON.stringify(report));
    assert.equal(report.barcodes.before, report.barcodes.after);
    assert.equal(report.names.before, report.names.after);
  }
});

test("set equality report names the extra and missing elements", () => {
  const rule = { id: "r1", selectedBarcodes: ["1", "2"], selectedProductNames: ["شامبو كلير"] };
  const { docs } = ps.buildProductSetDocs([rule], 1);
  docs.delete("1_2");
  docs.set("1_n_x", { kind: "name", name: "اسم من الكتالوج", normName: "اسم من الكتالوج", ruleIds: ["r1"], setVersion: 1 });
  const report = ps.setEqualityReport(rule, docs);
  assert.equal(report.ok, false);
  assert.deepEqual(report.barcodes.missing, ["2"]);
  assert.deepEqual(report.names.extra, ["اسم من الكتالوج"]);
});

test("lookup on receipt lines gives the same membership as the full rule (exact, prefix variants, names, brands)", () => {
  const lines = LINES.concat([
    { name: "سطر بباركود أطول", barcode: `${FIX.ladderBarcodes[0]}7` },
    { name: "سطر بباركود أقصر", barcode: String(FIX.ladderBarcodes[1]).slice(0, -1) },
    { name: "كود مقطوع", barcode: String(FIX.ladderBarcodes[2]).slice(0, 9) },
    { name: "دوف صابون 135 جم", barcode: "" },
    { name: "شامبو من براند تاني", barcode: "999" },
    { name: "", barcode: "" },
  ]);
  const rules = RULES.map((r) => Object.assign({}, r, { selectedProductNames: ["دوف صابون 135 جم", "صانسيلك"] }));
  const { docs } = ps.buildProductSetDocs(rules, 3);
  const candidates = fakeResolve(docs, 3, lines);
  assert.ok(candidates.size < docs.size / 100, `candidates ${candidates.size} of ${docs.size}`);
  for (const rule of rules) {
    const hydrated = ps.hydrateRuleFromCandidates(rule, candidates);
    for (const line of lines) {
      assert.equal(explicitMember(line, hydrated), explicitMember(line, rule), `${rule.id} / ${line.name} / ${line.barcode}`);
    }
  }
});

test("productSetHash groups rules exactly like poolKey's barcode part", () => {
  const [r1, r2, r3, r4] = RULES;
  assert.equal(ps.productSetHash(r2), ps.productSetHash(r3));
  assert.equal(ps.productSetHash(r3), ps.productSetHash(r4));
  assert.notEqual(ps.productSetHash(r1), ps.productSetHash(r2));
  assert.equal(poolKey(r2) === poolKey(r3), ps.productSetHash(r2) === ps.productSetHash(r3));
  assert.equal(ps.productSetHash({ id: "x", selectedBarcodes: [] }), "");
});

test("covered brand tokens answer namesBrandOutsideCampaign like the full name list", () => {
  const names = ["صانسيلك شامبو 600 مل", "كلوس اب 100 مل", "لوكس صابون", "شامبو بانتين"];
  const tokens = ps.coveredBrandTokens(names);
  const lines = LINES.map((l) => l.name).concat(["تايد 3 كيلو", "دوف صابون", "بانتين بلسم", "ريكسونا مزيل", "شاي ليبتون"]);
  for (const line of lines) {
    assert.equal(namesBrandOutsideCampaign(line, tokens), namesBrandOutsideCampaign(line, names), line);
  }
});

test("summary kept on the rule is small and counts both sets", () => {
  const rule = Object.assign({}, RULES[1], { selectedProductNames: ["دوف صابون"] });
  const s = ps.productSetSummary(rule);
  assert.equal(s.productSetBarcodeCount, new Set(FIX.ladderBarcodes).size);
  assert.equal(s.productSetCount, s.productSetBarcodeCount + 1);
  assert.equal(s.hasItemScope, true);
  assert.ok(JSON.stringify(s).length < 2000);
});

test("persistProductSet writes in batches of 500", async () => {
  const commits = [];
  const db = {
    collection: () => ({ doc: () => ({ collection: () => ({ doc: (id) => ({ id }) }) }) }),
    batch: () => {
      const ops = [];
      return { set: (ref, data) => ops.push([ref.id, data]), commit: async () => commits.push(ops.length) };
    },
  };
  const { docs } = ps.buildProductSetDocs(RULES.slice(1), 1);
  const res = await ps.persistProductSet(db, "e1", docs);
  assert.equal(res.written, docs.size);
  assert.equal(res.batches, Math.ceil(docs.size / 500));
  assert.ok(commits.every((n) => n <= 500));
});

test("lookup keys: one query chunk per 30 keys", () => {
  const lines = Array.from({ length: 40 }, (_, i) => ({ name: `منتج ${i}`, barcode: `6221155${String(i * 10).padStart(6, "0")}` }));
  lines.push({ name: "منتج 0", barcode: lines[0].barcode });
  const keys = ps.lineLookupKeys(lines);
  assert.equal(keys.barcodeKeys.length, 80);
  assert.equal(keys.normNames.length, 40);
  assert.equal(Math.ceil(keys.barcodeKeys.length / ps.QUERY_CHUNK) + Math.ceil(keys.normNames.length / ps.QUERY_CHUNK), 5);
});

test("norm() parity fixture shared with the app's serverNorm", () => {
  const { norm } = require("../consuming_spend_ladder");
  const fix = JSON.parse(fs.readFileSync(path.join(__dirname, "../../test/fixtures/server_norm_cases.json"), "utf8"));
  for (const c of fix.cases) assert.equal(norm(c.input), c.expected, c.input);
});
