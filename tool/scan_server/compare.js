// TAG-273: 200 made-up receipts (cut and misspelled names of a 249-name list)
// judged by the Dart rules and by the compiled bundle must give equal answers.
//   node tool/scan_server/compare.js write cases.json
//   node tool/scan_server/compare.js check cases.json native.json
const fs = require("node:fs");
const path = require("node:path");
const { isDeepStrictEqual } = require("node:util");

const root = path.join(__dirname, "..", "..");
const [mode, casesFile, nativeFile] = process.argv.slice(2);

function makeCases() {
  const entries = JSON.parse(fs.readFileSync(path.join(root, "test/fixtures/tag256_long_rule_list.json"), "utf8")).entries;
  const catalog = entries.map(([barcode, name]) => ({ barcode, name }));
  const rule = {
    id: "rule_1", ruleTitle: "rule_1", triggerProduct: "list", conditionType: "by_spend", minSpend: 345,
    minQuantity: 1, discountTolerance: 0, selectedBarcodes: catalog.map((c) => c.barcode),
    selectedProductNames: catalog.map((c) => c.name), rewardType: "game_spin", rewardValue: "1",
    allowMultipliers: true, matchBrandWords: false,
  };
  let seed = 7;
  const rnd = (n) => (seed = (seed * 1103515245 + 12345) & 0x7fffffff) % n;
  const asRead = (name) => {
    const cut = name.slice(0, 17).trim();
    const i = 1 + rnd(Math.max(1, cut.length - 2));
    return rnd(3) === 0 ? cut.slice(0, i) + cut.slice(i + 1) : cut;
  };
  return Array.from({ length: 200 }, () => ({
    rules: [rule],
    catalog,
    allowMultipleChances: true,
    lines: Array.from({ length: 25 }, () => ({
      name: asRead(catalog[rnd(catalog.length)].name), price: 20 + rnd(80), quantity: 1 + rnd(2),
      isTargetCompany: true, barcode: "",
    })),
  }));
}

(async () => {
  if (mode === "write") return fs.writeFileSync(casesFile, JSON.stringify(makeCases()));
  const { loadScanRules } = require(path.join(root, "functions", "scan"));
  const rules = loadScanRules();
  const cases = JSON.parse(fs.readFileSync(casesFile, "utf8"));
  const native = JSON.parse(fs.readFileSync(nativeFile, "utf8"));
  const times = [];
  let different = 0;
  let filled = 0;
  for (let i = 0; i < cases.length; i++) {
    const t = performance.now();
    const got = await rules.judgeReceipt(cases[i]);
    times.push(performance.now() - t);
    filled += got.lines.filter((l) => l.barcodeSource).length;
    if (!isDeepStrictEqual(got, native[i])) different++;
  }
  times.sort((a, b) => a - b);
  console.log(`receipts=${cases.length} different=${different} lines filled=${filled} median=${times[100].toFixed(0)}ms p95=${times[190].toFixed(0)}ms`);
  // A list that fills nothing would compare nothing.
  if (native.length !== cases.length || different || filled < 1000) process.exit(1);
})();
