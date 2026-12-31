// TAG-306: saved receipts replayed on two versions of the scan rules.
const test = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const os = require("node:os");
const path = require("node:path");
const { spawnSync } = require("node:child_process");
const { replay } = require("../../tool/scan_server/replay");
const { buildProductSetDocs, compactRule, productSetSummary } = require("../product_set");

const FUNCTIONS = path.join(__dirname, "..");
const A = { id: "a", companySlug: "77", productName: "جوي فادج البندق 6ق", barcode: "6221000000073" };
const B = { id: "b", companySlug: "77", productName: "كلوريل مبيض 1050جم", barcode: "6221000000080" };
const N = { id: "n", companySlug: "77", productName: "فريرو روشيه كولكشن 15ق", barcode: "" };
const rule = {
  id: "r1", ruleTitle: "r1", triggerProduct: "list", conditionType: "by_spend", minSpend: 100, minQuantity: 1, allowMultipliers: true,
  selectedBarcodes: [A.barcode, B.barcode], selectedProductNames: [A.productName, B.productName],
  matchBrandWords: false, rewardType: "game_spin", rewardValue: "1",
};
const line = (over = {}) => ({ name: A.productName, barcode: A.barcode, price: 120, quantity: 1, isTargetCompany: true, ...over });
let n = 0;
const receipt = (lines, over = {}) => ({ id: `rcpt_${++n}`, receipt_number: `${n}/1/101`, branch_id: "x_101", receipt_date: "2026-12-20", products: lines, ...over });
const sample = (receipts, event = {}) => ({
  eventId: "e1", catalog: [A, B, N], receipts,
  event: { companySlug: "77", targetCompany: "شركة", isActive: true, allowMultipleChances: true, maxChancesPerReceipt: 2, spendLadderMode: "exclusive", promotionalRules: [rule], ...event },
});

const made = [];
test.after(() => made.forEach((d) => fs.rmSync(d, { recursive: true, force: true })));
/** A version of the functions whose rules see [edit] of every line. */
function version(edit) {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), "replay-version-"));
  made.push(dir);
  for (const f of fs.readdirSync(FUNCTIONS)) if (/\.js(on)?$/.test(f)) fs.copyFileSync(path.join(FUNCTIONS, f), path.join(dir, f));
  fs.cpSync(path.join(FUNCTIONS, "scan"), path.join(dir, "scan"), { recursive: true });
  fs.symlinkSync(fs.realpathSync(path.join(FUNCTIONS, "node_modules")), path.join(dir, "node_modules"));
  const file = path.join(dir, "scan", "index.js");
  const code = fs.readFileSync(file, "utf8");
  const edited = code.replace('judgeReceipt: answer("judgeReceipt")',
    `judgeReceipt: (i) => answer("judgeReceipt")({ ...i, lines: i.lines.map(${edit}) })`);
  assert.notEqual(edited, code);
  fs.writeFileSync(file, edited);
  return dir;
}
const run = (s, newRef = FUNCTIONS, over = {}) => replay({ oldRef: FUNCTIONS, newRef, sample: s, ...over });
const numbers = (rows) => rows.map((r) => r.number);

const every = () => [
  receipt([line()]),
  receipt([line({ barcode: "", name: "شيء تاني" })]),
  receipt([line({ barcodeSource: "catalog_fill", name: `جوي فادج ${A.productName}` })]),
  receipt([line({ barcodeSource: "catalog_guess" })]),
  receipt([line({ barcodeSource: "catalog_digit_fix", barcodeRead: "6221000000079" })]),
  receipt([line({ barcodeSource: "catalog_name_fill", barcode: "", name: N.productName, nameRead: "فريرو روشيه كول" })]),
  receipt([line(), line({ barcodeSource: "catalog_guess", barcode: "", nameRead: "س" })]),
];

test("the same version twice: nothing changed, and a lost reading is counted, not guessed", async () => {
  const r = await run(sample(every()));
  assert.deepEqual([r.verdict, r.extraGifts, r.lostGifts, r.receipts, r.notComparable, r.instructionsChanged], ["same", 0, 0, 5, 2, false]);
  assert.equal(r.old.rules, r.new.rules);
});

test("a version that counts less stops", async () => {
  const s = sample([receipt([line()]), receipt([line({ price: 220 })]), receipt([line({ price: 500 })])]);
  const r = await run(s, version("(l) => ({ ...l, price: l.price / 2 })"));
  assert.equal(r.verdict, "stop");
  assert.deepEqual(numbers(r.refused), [s.receipts[0].receipt_number]);
  assert.deepEqual(numbers(r.less), [s.receipts[1].receipt_number]);
  // 500 and 250 are both over the campaign's two gifts.
  assert.equal(r.lostGifts, 2);
});

test("a version that counts more shows how many gifts", async () => {
  const s = sample([receipt([line({ price: 60 })]), receipt([line({ price: 110 })]), receipt([line({ price: 300 })])]);
  const r = await run(s, version("(l) => ({ ...l, price: l.price * 2 })"));
  assert.equal(r.verdict, "needs_approval");
  assert.deepEqual([numbers(r.accepted), numbers(r.more), r.extraGifts], [[s.receipts[0].receipt_number], [s.receipts[1].receipt_number], 2]);
});

test("one gift per receipt stays one", async () => {
  const s = sample([receipt([line({ price: 110 })])], { allowMultipleChances: false });
  const r = await run(s, version("(l) => ({ ...l, price: l.price * 5 })"));
  assert.equal(r.verdict, "same");
});

test("a filled line the new version leaves out is unsure, not changed", async () => {
  const s = sample([receipt([line({ barcodeSource: "catalog_fill", name: `جوي فادج البن ${A.productName}` })])]);
  const r = await run(s, version('(l) => ({ ...l, name: "سطر تاني خالص" })'));
  assert.deepEqual([r.unsure.length, r.refused.length, r.verdict], [1, 0, "same"]);
});

test("a campaign with large lists reads its members from the sample", async () => {
  const summary = { productSetVersion: "v1", ...productSetSummary(rule) };
  const { docs } = buildProductSetDocs([rule], "v1");
  const s = sample([receipt([line()]), receipt([line({ barcode: "", name: "شيء تاني" })])], { promotionalRules: [compactRule(rule, summary)] });
  s.productSet = [...docs, ["_meta_v1", { setVersion: "v1", complete: true }]].map(([id, data]) => ({ id, data }));
  const r = await run(s, version("(l) => ({ ...l, price: l.price / 2 })"));
  assert.deepEqual([r.receipts, r.refused.length], [2, 1]);
});

test("the company's spellings on the new side (TAG-308): which receipts would gain", async () => {
  const s = sample([receipt([line()]), receipt([line({ barcode: "", name: "حوى فادق ٦" })])]);
  const same = await run(s, FUNCTIONS, { spellings: [{ spelling: B.productName, barcode: B.barcode }] });
  assert.equal(same.verdict, "same");
  const r = await run(s, FUNCTIONS, { spellings: [{ spelling: "حوى فادق ٦", barcode: A.barcode }] });
  assert.deepEqual([r.verdict, numbers(r.accepted), r.extraGifts], ["needs_approval", [s.receipts[1].receipt_number], 1]);
});

test("the command: exit code, and a report with no name, phone or id number", () => {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), "replay-cli-"));
  made.push(dir);
  const file = path.join(dir, "sample.json");
  const out = path.join(dir, "report.json");
  const secret = { customerName: "SECRET-NAME", customerPhone: "SECRET-PHONE", nationalId: "SECRET-ID" };
  fs.writeFileSync(file, JSON.stringify(sample([receipt([line()], secret)])));
  const cli = (newRef) => spawnSync(process.execPath, [path.join(FUNCTIONS, "..", "tool", "scan_server", "replay.js"),
    "--old", FUNCTIONS, "--new", newRef, "--sample", file, "--out", out], { encoding: "utf8" });
  assert.equal(cli(FUNCTIONS).status, 0);
  const less = cli(version("(l) => ({ ...l, price: 1 })"));
  assert.equal(less.status, 1, less.stderr);
  assert.doesNotMatch(fs.readFileSync(out, "utf8") + less.stdout, /SECRET|جوي/);
});
