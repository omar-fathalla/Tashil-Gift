// TAG-263: what a receipt adds to the daily summary (the same cases as
// test/tag263_daily_summary_parity_test.dart), and the script's guards.
const test = require("node:test");
const assert = require("node:assert/strict");
const path = require("node:path");
const fs = require("node:fs");
const daily = require("../daily_summary");
const { plan } = require("../scripts/daily_summary");

const fixtures = JSON.parse(fs.readFileSync(path.join(__dirname, "..", "..", "test", "fixtures", "daily_summary_cases.json"), "utf8"));
const campaignOf = (ev, chain) => ({ id: ev.id, companySlug: ev.companySlug, ...daily.branchOptions(ev, chain) });
const campaign = campaignOf(fixtures.campaign);
const add = (receipts, at = campaign) => receipts.reduce((out, r) => daily.count(out, r, at), new Map());

for (const c of fixtures.cases) {
  test(c.name, () => {
    const { part, branchId, branchKey, receiptDay } = daily.contribution(c.receipt, campaign);
    const e = c.expected;
    assert.equal(part.accepted, e.accepted);
    if (!e.accepted) {
      assert.deepEqual([part.sales, part.gifts, part.products], [0, [], []]);
      return;
    }
    assert.equal(part.sales, e.sales);
    assert.equal(receiptDay, e.day);
    assert.equal(branchId, e.branchId ?? "");
    assert.equal(branchKey, e.branchId ?? "unknown");
    assert.equal(part.gifts.reduce((n, g) => n + g.count, 0), e.gifts);
    assert.equal(part.gifts.reduce((n, g) => n + (g.type === "voucher" ? g.totalValue : 0), 0), e.vouchers);
    assert.deepEqual(part.products.map((p) => [p.name, p.quantity, p.totalSales]), e.products);
  });
}

test("one day and branch: the totals and lists the screens read", () => {
  const base = { ...fixtures.cases[0].receipt, timestamp: "2026-12-26T12:00:00Z", analysis_duration_seconds: 10 };
  const docs = add([
    base,
    { ...base, target_company_total: 0.1, claimed_gifts: [], extracted_products: [base.extracted_products[0]] },
    { ...base, target_company_total: 0.2, claimed_gifts: [base.claimed_gifts[0]], extracted_products: [] },
    { ...base, status: "rejected", is_valid: false, analysis_duration_seconds: 4 },
  ]);
  assert.deepEqual([...docs.keys()].sort(), ["v2_camp1_fathalla_201_2026-12-26", "v2u_camp1_fathalla_201_2026-12-26"]);
  const d = docs.get("v2_camp1_fathalla_201_2026-12-26");
  assert.deepEqual(
    [d.schema, d.companySlug, d.campaignId, d.dayType, d.dateStr, d.branchId, d.receiptsCount, d.invoicesCount, d.rejectedCount, d.totalSalesAmount, d.totalUnits, d.totalGiftsCount, d.totalVouchersValue],
    [2, "2027", "camp1", "receipt", "2026-12-26", "fathalla_201", 4, 3, 1, 813.05, 5, 4, 100]);
  assert.deepEqual([d.acceptedDurationSum, d.acceptedDurationCount, d.rejectedDurationSum, d.rejectedDurationCount], [30, 3, 4, 1]);
  assert.deepEqual(d.gifts.map((g) => [g.name, g.type, g.count, g.totalValue]).sort(), [["فاوتشر 50 جنيه", "voucher", 2, 100], ["كوب", "gift", 2, 0]].sort());
  assert.deepEqual(d.products.find((p) => p.name === "صنف"), { name: "صنف", barcode: "622", isTarget: true, quantity: 4, totalSales: 402, rows: 2 });
  assert.equal(docs.get("v2u_camp1_fathalla_201_2026-12-26").products, undefined);
});

test("the printed day and the upload day are counted apart", () => {
  const docs = add([{ ...fixtures.cases[0].receipt, timestamp: "2026-12-27T00:10:00Z" }]);
  assert.deepEqual([...docs.keys()].sort(), ["v2_camp1_fathalla_201_2026-12-26", "v2u_camp1_fathalla_201_2026-12-27"]);
});

test("a campaign in the whole chain takes the chain's branches, and a receipt's own word while they are unknown", () => {
  const ev = { id: "c", companySlug: "x", isAllBranches: true, retailChainId: "ch", branchNames: [], branchIds: [] };
  const receipt = { status: "accepted", branch_id: "ch_7", branch_detected: "فرع كذا" };
  const known = campaignOf(ev, [{ id: "ch_7", name: "فرع النزهة" }]);
  assert.equal(daily.contribution(receipt, known).branchName, "فرع النزهة");
  const open = campaignOf(ev, null);
  assert.deepEqual([open.open, daily.contribution(receipt, open).branchId], [true, "ch_7"]);
});

test("the branch signature follows the branch list, not the stock", () => {
  const ev = fixtures.campaign;
  const sold = { ...ev, allocatedPrizes: ev.allocatedPrizes.map((p) => ({ ...p, remainingQuantity: 1 })) };
  assert.equal(daily.branchSignature(ev), daily.branchSignature(sold));
  assert.notEqual(daily.branchSignature(ev), daily.branchSignature({ ...ev, branchNames: ["فرع آخر", ...ev.branchNames.slice(1)] }));
  assert.notEqual(daily.branchSignature(ev), daily.branchSignature(null));
});

test("script: production writes need the approval, a comparison does not", () => {
  const P = "tashil-gift";
  assert.deepEqual(plan(["--campaign", "e"], P), { mode: "compare", campaign: "e", on: null });
  for (const argv of [["--write", "on"], ["--campaign", "e", "--backfill"], ["--campaign", "e", "--show", "on"], ["--campaign", "e", "--reset"]]) {
    assert.throws(() => plan(argv, P), /approved-by/);
    assert.ok(plan([...argv, "--approved-by", "M"], P));
    assert.ok(plan(argv, "tashil-gift-dev"));
  }
  assert.throws(() => plan([], P), /--campaign/);
  assert.throws(() => plan(["--write"], "tashil-gift-dev"), /on or off/);
  assert.throws(() => plan(["--write", "on", "--backfill"], "tashil-gift-dev"), /one of/);
});

test("the documents the portal screens are tested with are the ones made here", () => {
  // After a change of the receipts: UPDATE_FIXTURE=1 node --test test/tag263_daily_summary.test.js
  const file = path.join(__dirname, "..", "..", "test", "fixtures", "daily_summary_screens.json");
  const f = JSON.parse(fs.readFileSync(file, "utf8"));
  const docs = Object.fromEntries([...add(f.receipts, { ...campaignOf(f.campaign), shopperKey: "test" })].filter(([, d]) => d.dayType !== "upload"));
  if (process.env.UPDATE_FIXTURE) fs.writeFileSync(file, `${JSON.stringify({ ...f, docs }, null, 1)}\n`);
  else assert.deepEqual(docs, f.docs);
});

// TAG-377
test("customers: one code per phone in a campaign, refused receipts and missing phones left out, taken out again", () => {
  const at = { ...campaign, shopperKey: "k" };
  const r = (extra) => ({ ...fixtures.cases[0].receipt, ...extra });
  const docs = add([r({ customerPhone: "01000000001" }), r({ customer_phone: " 01000000001 " }), r({ userPhone: "01000000002" }),
    r({}), r({ customerPhone: "null" }), r({ customerPhone: "01000000003", status: "rejected", is_valid: false })], at);
  const d = docs.get("v2s_camp1_fathalla_201_2026-12-26");
  assert.deepEqual([d.dayType, d.receiptsCount, Object.values(d.shoppers).sort()], ["shopper", 3, [1, 2]]);
  assert.ok(!JSON.stringify([...docs]).includes("0100000000"));
  const code = (key, id) => daily.contribution(r({ customerPhone: "01000000001" }), { ...campaign, id, shopperKey: key }).part.shopper;
  assert.equal(new Set([code("k", "camp1"), code("k", "camp2"), code("other", "camp1")]).size, 3);
  assert.equal(code("", "camp1"), "");
});
