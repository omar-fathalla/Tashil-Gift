// TAG-273, step 2: the silent comparison (functions/scan_compare.js).
const test = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const { loadScanRules } = require("../scan");
const { compareNewReceipt } = require("../scan_compare");
const { writeProductSetVersion } = require("../product_set");

const fill = JSON.parse(fs.readFileSync(path.join(__dirname, "..", "..", "test", "fixtures", "barcode_fill_parity.json"), "utf8"));
const scan = loadScanRules();

/** Just enough Firestore: documents by path, and the three filters the readers use. */
function fakeDb(docs) {
  const writes = [];
  const set = async (p, data) => { writes.push(p); docs[p] = data; };
  const doc = (p) => ({
    path: p,
    get: async () => ({ exists: p in docs, data: () => docs[p] }),
    set: (data) => set(p, data),
    collection: (name) => collection(`${p}/${name}`),
  });
  const query = (base, filters) => ({
    where: (field, op, value) => query(base, [...filters, (d) => (op === "==" ? d[field] === value
      : op === "in" ? value.includes(d[field])
        : (d[field] || []).some((x) => value.includes(x)))]),
    get: async () => ({
      docs: Object.keys(docs).filter((p) => p.startsWith(`${base}/`) && !p.slice(base.length + 1).includes("/"))
        .filter((p) => filters.every((f) => f(docs[p]))).map((p) => ({ id: p.split("/").pop(), data: () => docs[p] })),
    }),
  });
  const collection = (base) => ({ ...query(base, []), doc: (id) => doc(`${base}/${id}`) });
  return {
    writes,
    collection,
    doc,
    bulkWriter: () => ({ onWriteError() {}, set: (ref, data) => { set(ref.path, data); }, close: async () => {} }),
  };
}

const A = { name: "جوي فادج البندق 6ق", barcode: "6221000000073" };
const B = { name: "كلوريل مبيض 1050جم", barcode: "6221000000080" };
const rule = {
  id: "r1", ruleTitle: "r1", triggerProduct: "list", conditionType: "by_spend", minSpend: 100, minQuantity: 1,
  selectedBarcodes: [A.barcode], selectedProductNames: [A.name], matchBrandWords: false, rewardType: "game_spin", rewardValue: "1",
};
const campaign = (over = {}) => ({ companySlug: "77", allowMultipleChances: false, spendLadderMode: "exclusive", promotionalRules: [rule], ...over });
const line = (over = {}) => ({ name: A.name, barcode: A.barcode, price: 120, quantity: 1, isTargetCompany: true, ...over });
const receipt = (over = {}) => ({
  campaignId: "e1", status: "accepted", chances_earned: 1, app_version: "2.0.1",
  customerName: "SECRET-NAME", customerPhone: "SECRET-PHONE", extracted_products: [line()], ...over,
});

async function run({ event = campaign(), saved = receipt(), on = true, extra = {}, prepare } = {}) {
  const db = fakeDb({ "system_settings/scan_server": { compare: on }, "events/e1": event, ...extra });
  if (prepare) await prepare(db);
  db.writes.length = 0;
  const logged = [];
  const out = await compareNewReceipt(db, "rcpt_1", saved, { log: (s) => logged.push(s) });
  return { out, logged, db };
}

test("off: nothing is judged or logged", async () => {
  for (const on of [false, null, "true"]) {
    const { out, logged } = await run({ on });
    assert.equal(out, null);
    assert.deepEqual(logged, []);
  }
});

test("same result: one line, no writes, no customer and no item name", async () => {
  const { out, logged, db } = await run();
  assert.equal(out.verdict, "same");
  assert.equal(out.changedLines, 0);
  assert.equal(logged.length, 1);
  assert.doesNotMatch(logged[0], /SECRET|جوي/);
  assert.deepEqual(db.writes, []);
});

test("the phone gave more, or less, than the server finds", async () => {
  const less = (await run({ saved: receipt({ chances_earned: 2 }) })).out;
  assert.deepEqual([less.verdict, less.phone, less.server, less.savedLines], ["server_less", 2, 1, 1]);
  const more = (await run({ saved: receipt({ status: "rejected", chances_earned: null }) })).out;
  assert.deepEqual([more.verdict, more.status, more.phone, more.server], ["server_more", "rejected", 0, 1]);
});

test("chances cancelled for stock were earned", async () => {
  assert.equal((await run({ saved: receipt({ chances_earned: 0, chances_cancelled_no_stock: 1 }) })).out.verdict, "same");
});

test("a line the phone left without a barcode, and the server fills", async () => {
  const saved = receipt({ status: "rejected", extracted_products: [line({ barcode: "" })] });
  // Listed by barcode only, so the name alone does not count.
  const { out } = await run({ saved });
  assert.deepEqual(out.lines, [{ line: 0, read: "", phone: "", server: A.barcode }]);
});

test("a line whose reading is lost is not compared", async () => {
  const saved = receipt({ extracted_products: [line({ barcode: "", barcodeSource: "catalog_name_fill", nameRead: "جوي فادج" })] });
  assert.equal((await run({ saved })).out.skipped, "lines_not_known");
  assert.equal((await run({ saved: receipt({ extracted_products: [] }) })).out.skipped, "no_lines");
  assert.equal((await run({ event: campaign({ promotionalRules: [] }) })).out.skipped, "no_rules");
});

test("a campaign with large lists: members come from its own collection", async () => {
  const stored = campaign();
  const prepare = async (db) => {
    const { summaries } = await writeProductSetVersion(db, "e1", [rule]);
    const { selectedBarcodes, selectedProductNames, ...rest } = rule;
    stored.promotionalRules = [{ ...rest, ...summaries.r1 }];
  };
  const extra = {
    "company_products/p1": { companySlug: "77", productName: A.name, barcode: A.barcode },
    "company_products/p2": { companySlug: "77", productName: B.name, barcode: B.barcode },
  };
  const { out } = await run({ event: stored, extra, prepare });
  assert.deepEqual([out.verdict, out.catalog], ["same", "server_catalog"]);
  const other = await run({ event: stored, extra, prepare, saved: receipt({ extracted_products: [line(B)] }) });
  assert.deepEqual([other.out.verdict, other.out.server], ["server_less", 0]);

  // The set is not complete: no answer, never "not eligible".
  const broken = await run({
    event: stored, extra,
    prepare: async () => { stored.promotionalRules = [{ ...stored.promotionalRules[0], productSetVersion: "missing" }]; },
  });
  assert.deepEqual([broken.out.severity, broken.out.failed, broken.out.verdict], ["WARNING", "product_set_unavailable", undefined]);
});

test("a failure is a log line, never an error", async () => {
  const db = { doc: () => ({ get: async () => ({ exists: true, data: () => ({ compare: true }) }) }), collection: () => { throw new Error("down"); } };
  const logged = [];
  const out = await compareNewReceipt(db, "rcpt_1", receipt(), { log: (s) => logged.push(s) });
  assert.equal(out.failed, "Error");
  assert.equal(logged.length, 1);
});

// What the phone stores after its own fill goes back to what was read.
const listRule = { ...rule, selectedBarcodes: fill.catalog.map((p) => p.barcode), selectedProductNames: fill.catalog.map((p) => p.name) };
for (const c of fill.cases) {
  test(`undo ${c.air}: ${c.line.name}`, async () => {
    const read = { ...c.line, quantity: 1, isTargetCompany: true };
    const { lines: [filled] } = await scan.judgeReceipt({ rules: [listRule], catalog: fill.catalog, lines: [read] });
    const owner = filled.barcode && fill.catalog.find((p) => p.barcode === filled.barcode);
    const stored = owner && !filled.name.includes(owner.name) ? { ...filled, name: `${filled.name} ${owner.name}` } : filled;
    const [back] = scan.originalLines({ lines: [stored], catalog: fill.catalog }).lines;
    if (filled.nameRead) return assert.equal(back, null);
    assert.deepEqual([back.name, back.barcode, back.barcodeSource || ""], [read.name, read.barcode || "", ""]);
  });
}
