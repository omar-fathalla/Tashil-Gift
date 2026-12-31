// TAG-273, step 3: the whole scan on the server (scan_receipt.js), its switch,
// and the claim that counts from the server's own reading (scan_record.js).
const test = require("node:test");
const assert = require("node:assert/strict");
const { HttpsError } = require("firebase-functions/v2/https");
const { fakeDb } = require("./support/fake_firestore");
const { scanReceiptHandler, _test: { readPhoto } } = require("../scan_receipt");
const { loadScanVersion } = require("../scan");
const { parseServerScan } = require("../scan_switch");
const { serverScanValue } = require("../scripts/scan_server_switch");
const { withScannedLines } = require("../scan_record");
const { applyCampaignPrizeClaim } = require("../security_functions")._testing;
const { buildNewDoc } = require("../receipt_replace");
const { writeProductSetVersion } = require("../product_set");
const { cases } = require("../../test/fixtures/receipt_reading_parity.json");

const ACCEPTED = cases[0];
const time = (ms) => ({ toMillis: () => ms });
/** The stored campaign of a reading case. */
const eventOf = ({ campaign: c }) => ({
  companySlug: "77", eventName: "عرض", isActive: true, isPromoterActive: true, targetCompany: c.targetCompany, minimumSpend: c.minimumSpend,
  requiredProducts: c.requiredProducts, customPrompt: "", retailChainName: c.retailChainName, retailChainId: "fathalla",
  branchIds: c.campaignBranchIds, branchNames: c.campaignBranchNames, isAllBranches: c.isAllBranches,
  startDate: time(c.startMs), endDate: time(c.endMs), allowMultipleChances: c.allowMultipleChances,
  multiplierBasis: c.multiplierBasis, maxChancesPerReceipt: c.maxChancesPerReceipt, promotionalRules: c.promotionalRules,
});
const branchDocs = (c) => Object.fromEntries(c.registeredBranches.map(({ id, ...b }) => [`branches/${id}`, { ...b, retailChainId: "fathalla", commercialReg: "SECRET" }]));
const ON = { on: true, campaigns: ["e1"] };
const answerText = (text) => ({ candidates: [{ content: { parts: [{ text }] } }] });

let scans = 0;
const newScanId = () => `00000000-0000-4000-8000-${String(++scans).padStart(12, "0")}`;

function setup({ kase = ACCEPTED, event = {}, serverScan = ON, docs = {}, texts = [kase.reading] } = {}) {
  const db = fakeDb({
    "system_settings/scan_server": { serverScan }, "events/e1": { ...eventOf(kase), ...event }, ...branchDocs(kase.campaign), ...docs,
  });
  const calls = [];
  const call = (p) => async (model) => {
    calls.push({ model, ...p });
    const next = texts[Math.min(calls.length, texts.length) - 1];
    if (next instanceof Error) throw next;
    return answerText(next);
  };
  const ask = (data, over = {}) => scanReceiptHandler(db, { app: {}, auth: { uid: "rep1", token: {} }, rawRequest: { headers: {}, ip: "1.1.1.1" }, data, ...over }, { apiKey: () => "k", call });
  const scan = (over = {}) => ask({
    mode: "scan", tier: "receipt_fast", scanId: newScanId(), eventIds: ["e1"], primaryId: "e1", isMulti: false, branchId: "",
    images: [{ mimeType: "image/jpeg", data: "QUJD" }], ...over,
  });
  const kept = () => [...db.store].filter(([p]) => p.startsWith("receipt_scans/")).map(([p, d]) => ({ id: p.split("/")[1], ...d }));
  return { db, calls, ask, scan, kept };
}

test("the switch: off, another campaign, an empty list or another branch means the phone scans", async () => {
  for (const serverScan of [null, { on: false, campaigns: ["e1"] }, { on: true, campaigns: ["e2"] }, { on: true }, { on: "true", campaigns: ["*"] }, { ...ON, branches: ["b9"] }]) {
    const { ask, scan, calls } = setup({ serverScan });
    assert.deepEqual(await ask({ mode: "status", eventIds: ["e1"], branchId: "b1" }), { on: false });
    assert.deepEqual(await scan({ branchId: "b1" }), { on: false });
    assert.equal(calls.length, 0);
  }
  const { ask } = setup({ serverScan: { ...ON, branches: ["b1"] } });
  assert.deepEqual(await ask({ mode: "status", eventIds: ["e1"], branchId: "b1" }), { on: true });
  assert.deepEqual(await ask({ mode: "status", eventIds: ["e1", "e2"], branchId: "b1" }), { on: false });
  assert.deepEqual(parseServerScan({ on: true, campaigns: ["*"], rulesVersion: "x" }), { on: true, campaigns: ["*"], branches: [], rulesVersion: "current" });
});

test("the switch script writes a whole setting and asks for a campaign", () => {
  assert.deepEqual(serverScanValue("on", { campaigns: ["e1"], branches: [], rules: null }), { on: true, campaigns: ["e1"], branches: [], rulesVersion: "current" });
  assert.deepEqual(serverScanValue("off", { campaigns: [], branches: [], rules: null }), { on: false });
  assert.throws(() => serverScanValue("on", { campaigns: [], branches: [], rules: null }), /--campaign/);
});

test("a stopped campaign is left to the phone", async () => {
  const { scan, calls } = setup({ event: { isActive: false } });
  assert.deepEqual(await scan(), { on: false });
  assert.equal(calls.length, 0);
});

test("the server's answer is the app's own judgement of the same reading", async () => {
  // The cases whose offer the page judges from the campaign's own lists.
  const same = cases.filter((c) => c.campaign.promotionalRules?.length && c.catalog.length === 4 && c.imageCount === 1
    && !c.campaign.customPrompt && !c.campaign.allowComplementaryReceipts && c.campaign.targetCompany === ACCEPTED.campaign.targetCompany
    && c.campaign.minimumSpend === ACCEPTED.campaign.minimumSpend && !c.campaign.spendLadderMode);
  assert.ok(same.length >= 12, `${same.length} cases`);
  for (const kase of same) {
    const { scan } = setup({ kase });
    const { result } = await scan();
    for (const key of ["receiptNumber", "receiptDate", "receiptTime", "targetCompanyTotal", "isValid", "chancesEarned", "matchedRuleId", "extractedProducts", "message", "unfulfilledConditions"]) {
      if (kase.expected[key] !== undefined) assert.deepEqual(result[key], kase.expected[key], `${kase.name}: ${key}`);
    }
  }
});

test("one call reads, judges, keeps the reading and answers in the page's shape", async () => {
  const { scan, calls, kept } = setup();
  const out = await scan();
  assert.equal(calls.length, 1);
  const { body } = calls[0];
  assert.equal(calls[0].model, loadScanVersion("current").request.model);
  assert.deepEqual(body.generationConfig, loadScanVersion("current").request.generationConfig);
  assert.match(body.contents[0].parts[0].text, /كادبوري/);
  assert.deepEqual(body.contents[0].parts[1], { inlineData: { mimeType: "image/jpeg", data: "QUJD" } });
  assert.equal(out.on, true);
  assert.equal(out.result.isValid, true);
  assert.equal(out.catalog_failed, false);
  assert.equal(out.catalog_load.source, "campaign_rules");
  assert.deepEqual([out.branch_load.status, out.branch_load.count], ["ok", 2]);
  assert.deepEqual(out.members, {});
  const [scanDoc] = kept();
  assert.equal(scanDoc.id, out.scanId);
  assert.equal(scanDoc.uid, "rep1");
  assert.deepEqual(scanDoc.campaignIds, ["e1"]);
  assert.deepEqual(scanDoc.products, out.result.extractedProducts);
  assert.equal(scanDoc.readings[0].text, ACCEPTED.reading);
  assert.equal(scanDoc.expiresAt.toMillis(), Math.max(ACCEPTED.campaign.endMs, scanDoc.createdAt.toMillis()) + 30 * 24 * 60 * 60 * 1000);
});

test("a refused receipt comes with its message in three languages (TAG-307)", async () => {
  const codes = {};
  for (const kase of cases.filter((c) => !c.expected.error)) {
    const { scan } = setup({ kase, texts: [kase.reading, kase.reading, kase.reading] });
    const out = await scan().catch(() => null);
    if (!out || !out.on) continue;
    assert.equal(!!out.issue, !out.result.isValid, kase.name);
    if (!out.issue) continue;
    codes[out.issue.code] = (codes[out.issue.code] || 0) + 1;
    for (const field of ["title", "hint"]) assert.deepEqual(Object.keys(out.issue[field]), ["ar", "en", "hi"]);
    assert.match(out.issue.action, /^(retake|close)$/);
  }
  assert.deepEqual(codes, { belowMinimum: 1, handwritten: 1, noProducts: 3, outOfDate: 1, promoNotMet: 2, screenCapture: 1, tampered: 1, wrongBranch: 1 });
});

test("the same scan asked again is answered without a second reading", async () => {
  const { scan, calls, kept } = setup();
  const scanId = newScanId();
  const first = await scan({ scanId });
  assert.deepEqual(await scan({ scanId }), first);
  assert.equal(calls.length, 1);
  assert.equal(kept().length, 1);
  await scan();
  assert.equal(calls.length, 2);
});

test("only the amount is short: one second reading, as the page does (TAG-205)", async () => {
  const lines = (quantity) => JSON.stringify({ ...JSON.parse(ACCEPTED.reading), targetCompanyTotal: 100 * quantity,
    extractedProducts: [{ name: "كادبورى ديرى ميلك", price: 100, quantity, barcode: "6221000000014", isTargetCompany: true },
      { name: "زيت ذرة", price: 195, quantity: 1, barcode: "", isTargetCompany: false }] });
  const { scan, calls, kept } = setup({ texts: [lines(2), lines(4)] });
  const out = await scan();
  assert.equal(calls.length, 2);
  assert.equal(out.result.isValid, true);
  assert.equal(out.second_read.used, true);
  assert.equal(kept()[0].readings.length, 2);
});

test("a campaign whose items need the company catalog (TAG-157), and one with an item set (TAG-101)", async () => {
  const rule = ACCEPTED.campaign.promotionalRules[0];
  const products = Object.fromEntries(ACCEPTED.catalog.map((p, i) => [`company_products/p${i}`, { companySlug: "77", productName: p.name, barcode: p.barcode }]));
  const docs = { ...products, "company_products_meta/77": { version: 3 } };
  const byCatalog = await setup({ event: { promotionalRules: [{ ...rule, matchBrandWords: true }] }, docs }).scan();
  assert.equal(byCatalog.catalog_load.source, "server_catalog");
  assert.equal(byCatalog.catalog_load.catalog_count, 4);
  assert.equal(byCatalog.result.isValid, true);

  const { selectedBarcodes, selectedProductNames, ...bare } = rule;
  const { db, scan } = setup({ docs });
  const writer = { collection: db.collection, bulkWriter: () => ({ onWriteError() {}, set: (ref, data) => ref.set(data), close: async () => {} }) };
  const { summaries } = await writeProductSetVersion(writer, "e1", [rule]);
  await db.doc("events/e1").update({ promotionalRules: [{ ...bare, ...summaries.r350 }] });
  const bySet = await scan();
  assert.equal(bySet.result.isValid, true);
  assert.deepEqual(bySet.members.e1.r350.selectedBarcodes, ["6221000000014"]);
});

test("reading: a failure goes to the fallback, a slow one does not, a quota refusal waits once", async () => {
  const request = { ...loadScanVersion("current").request, model: "m-flash-1", fallbacks: ["m-2"] };
  const route = { overrides: {}, fallback: "m-2", hedgeAfterMs: 0 };
  const read = async (answers) => {
    const models = [];
    const call = () => async (model) => {
      models.push(model);
      const a = answers.shift();
      if (a instanceof Error) throw a;
      return answerText(a);
    };
    const out = await readPhoto({ apiKey: "k", request, route, instructions: "x", images: [], budgetMs: 20000, call }).catch((e) => e.code);
    return { out: out.text || out, models };
  };
  assert.deepEqual(await read([new HttpsError("internal", "x"), "ok"]), { out: "ok", models: ["m-flash-1", "m-2"] });
  assert.deepEqual(await read(["", "ok"]), { out: "ok", models: ["m-flash-1", "m-2"] });
  assert.deepEqual(await read([new HttpsError("deadline-exceeded", "x"), "ok"]), { out: "deadline-exceeded", models: ["m-flash-1"] });
  assert.deepEqual(await read([new HttpsError("resource-exhausted", "x"), "ok"]), { out: "ok", models: ["m-flash-1", "m-flash-1"] });
});

test("a failed reading answers with its own code and keeps nothing, so the phone or a retry goes on", async () => {
  const { scan, kept, db } = setup({ texts: [new HttpsError("unavailable", "x")] });
  await assert.rejects(scan(), (e) => e.code === "unavailable");
  assert.equal(kept().length, 0);
  assert.equal([...db.store.keys()].filter((p) => p.startsWith("receipt_scan_results/")).length, 0);
});

test("who may ask, and with what", async () => {
  const { ask, scan } = setup();
  await assert.rejects(ask({ mode: "status", eventIds: ["e1"] }, { app: null }), (e) => e.code === "failed-precondition");
  await assert.rejects(ask({ mode: "status", eventIds: ["e1"] }, { auth: null }), (e) => e.code === "unauthenticated");
  for (const over of [{ eventIds: [] }, { eventIds: ["a/b"] }, { primaryId: "e2" }, { eventIds: ["e1", "e2"] }, { images: [] },
    { images: [{ mimeType: "text/html", data: "x" }] }, { scanId: "nope" }]) {
    await assert.rejects(scan(over), (e) => e.code === "invalid-argument", JSON.stringify(over));
  }
});

// ------------------------------------------------------------------ the claim

const LINE = { name: ACCEPTED.catalog[0].name, barcode: ACCEPTED.catalog[0].barcode, price: 100, isTargetCompany: true };
const scanDoc = (over = {}) => ({ uid: "rep1", campaignIds: ["e1"], receiptNumber: "1/2/224/151226", products: [{ ...LINE, quantity: 4 }], targetCompanyTotal: 400, ...over });
const saved = (over = {}) => ({
  campaignId: "e1", submittedByUid: "rep1", status: "accepted", is_valid: true, receipt_number: "1/2/224/151226", receipt_date: "15/12/2026",
  branch_id: "fathalla_224", canonical_branch: "عجمي ستار", chances_earned: 1, server_scan_id: "s1",
  extracted_products: [{ ...LINE, quantity: 4 }], target_company_total: 400, ...over,
});
async function claim({ receipt, scan = scanDoc() }) {
  const stock = [{ giftId: "g", name: "هدية", branchId: "fathalla_224", branchName: "عجمي ستار", allocatedQuantity: 9, remainingQuantity: 9 }];
  const db = fakeDb({
    "events/e1": { ...eventOf(ACCEPTED), allocatedPrizes: stock }, "receipts_transactions/r1": receipt, ...(scan ? { "receipt_scans/s1": scan } : {}),
  });
  try {
    await applyCampaignPrizeClaim(db, {
      eventId: "e1", receiptId: "r1", actor: { anonymous: true, uid: "rep1" }, nowMs: Date.UTC(2026, 11, 15, 12),
      decrements: [{ prizeIdentifier: "g", branchId: "fathalla_224", count: 1 }], receiptPatch: { game_played: true },
    });
    return "paid";
  } catch (e) {
    return (e.details && e.details.reason) || e.code || e.message;
  }
}

test("the claim counts what the server read, not what the phone saved", async () => {
  const one = [{ ...LINE, quantity: 1 }];
  assert.equal(await claim({ receipt: saved() }), "paid");
  assert.equal(await claim({ receipt: saved(), scan: scanDoc({ products: one, targetCompanyTotal: 100 }) }), "min_spend_not_met");
  assert.equal(await claim({ receipt: saved({ extracted_products: one, target_company_total: 100 }) }), "paid");
});

test("a scan of another rep, campaign or number, a missing one, or a staff recheck counts nothing of itself", async () => {
  const short = { products: [{ ...LINE, quantity: 1 }], targetCompanyTotal: 100 };
  for (const over of [{ uid: "rep2" }, { campaignIds: ["e2"] }, { receiptNumber: "9/9/224/151226" }]) {
    assert.equal(await claim({ receipt: saved(), scan: scanDoc({ ...short, ...over }) }), "paid", JSON.stringify(over));
  }
  assert.equal(await claim({ receipt: saved(), scan: null }), "paid");
  assert.equal(await claim({ receipt: saved({ rechecked_at: 1 }), scan: scanDoc(short) }), "paid");
});

test("a consuming campaign keeps its saved total; new lines without a scan drop the old scan", async () => {
  const db = fakeDb({ "receipt_scans/s1": scanDoc() });
  const receipt = saved({ target_company_total: 250, extracted_products: [] });
  const out = await withScannedLines(db, receipt, { spendLadderMode: "consuming" }, "e1");
  assert.equal(out.target_company_total, 250);
  assert.equal(out.extracted_products.length, 1);
  assert.equal((await withScannedLines(db, receipt, {}, "e1")).target_company_total, 400);
  assert.equal("server_scan_id" in buildNewDoc(saved(), { extracted_products: [] }, "replace", "admin"), false);
  assert.equal(buildNewDoc(saved(), { extracted_products: [], server_scan_id: "s2" }, "replace", "admin").server_scan_id, "s2");
});

test("a line under one of the company's spellings leaves with its barcode, so the phone counts it too (TAG-308)", async () => {
  const [barcode, other] = ACCEPTED.campaign.promotionalRules[0].selectedBarcodes;
  const spelled = "كندرلا دبلومات";
  const reading = JSON.parse(ACCEPTED.reading);
  reading.extractedProducts = [
    { name: spelled, price: 100, quantity: 4, barcode: "", isTargetCompany: true },
    { name: "زيت ذرة", price: 195, quantity: 1, barcode: "", isTargetCompany: false },
  ];
  const docs = {
    "company_spellings_meta/77": { version: 1 },
    "company_product_spellings/77__a": { companySlug: "77", spelling: spelled, barcode, active: true },
  };
  const run = async (companySpellings, more = {}) => {
    const { scan, kept } = setup({ event: { companySpellings }, docs: { ...docs, ...more }, texts: [JSON.stringify(reading)] });
    const { result } = await scan();
    assert.deepEqual(kept()[0].products.map((p) => p.barcode || ""), result.extractedProducts.map((p) => p.barcode || ""));
    return result;
  };
  const on = await run(true);
  assert.equal(on.isValid, true);
  assert.deepEqual(on.extractedProducts.map((p) => [p.name, p.barcode || "", p.barcodeSource || ""]), [[spelled, barcode, "company_spelling"], ["زيت ذرة", "", ""]]);
  const off = await run(false);
  assert.equal(off.extractedProducts[0].barcode || "", "");
  // Two items under one name: nobody knows which, so neither.
  const both = await run(true, { "company_product_spellings/77__b": { companySlug: "77", spelling: spelled, barcode: other, active: true } });
  assert.equal(both.extractedProducts[0].barcode || "", "");
});
