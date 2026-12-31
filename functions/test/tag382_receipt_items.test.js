// TAG-382: the campaign's items on one receipt, for the opened card in the rep
// app's receipts log.
const test = require("node:test");
const assert = require("node:assert/strict");
const { listBranchReceiptsHandler } = require("../list_branch_receipts");

const event = (over = {}) => ({
  isActive: true, isPromoterActive: true, companySlug: "acme",
  branchNames: ["سموحة", "ميامي"], branchIds: ["b1", "b2"],
  promotionalRules: [{
    id: "r1", conditionType: "by_spend", minSpend: 100, matchBrandWords: false,
    selectedBarcodes: ["6220000000012"], selectedProductNames: ["ويفر تجربة فانيليا"],
  }],
  ...over,
});
const line = (name, barcode, quantity, price, more = {}) =>
  ({ name, barcode, quantity, price, isTargetCompany: false, ...more });
const receipt = (over = {}) => ({
  campaignId: "E", branch_id: "b1", branch_detected: "سموحة", status: "accepted",
  customerName: "عميل تجربة", customerPhone: "01000000000", image_url: "https://x/y.jpg",
  extracted_products: [
    line("شوكولاتة تجربة", "6220000000012", 3, 45),
    line("أرز برّه العرض", "6220000000999", 1, 80),
    line("ويفر تجربة فانيليا", "", 2, 84.5),
  ],
  ...over,
});

function fakeDb({ ev = event(), receipts = { R: receipt() }, over = false, extra = {} } = {}) {
  const log = { masks: [], listed: 0 };
  const ref = (path) => ({
    path,
    get: async () => {
      const d = path === "events/E" ? ev : extra[path];
      return { exists: d !== undefined, data: () => d };
    },
    collection: (c) => ({ doc: (id) => ref(`${path}/${c}/${id}`) }),
  });
  const list = {
    where: () => list, orderBy: () => list, limit: () => list, select: () => list,
    get: async () => { log.listed++; return { docs: [] }; },
  };
  return {
    log,
    collection: (c) => ({ ...list, doc: (id) => ref(`${c}/${id}`) }),
    getAll: async (r, { fieldMask }) => {
      log.masks.push(fieldMask);
      const d = receipts[r.path.split("/")[1]];
      // As Firestore: only the asked fields come back.
      const seen = d && Object.fromEntries(Object.entries(d).filter(([k]) => fieldMask.includes(k)));
      return [{ exists: !!d, data: () => seen }];
    },
    runTransaction: async (fn) => fn({
      getAll: async (...refs) => refs.map(() => ({ exists: over, data: () => ({ count: 1e9 }) })),
      get: async () => ({ exists: over, data: () => ({ count: 1e9 }) }),
      set: () => {},
    }),
  };
}
const ask = (db, data = {}, auth = { uid: "rep" }) => listBranchReceiptsHandler(db, {
  app: {}, auth, rawRequest: { headers: {} }, data: { campaignId: "E", branchName: "سموحة", receiptId: "R", ...data },
});

test("only the campaign's lines come back, each with the amount it counts for", async () => {
  const db = fakeDb();
  assert.deepEqual(await ask(db), {
    items: [
      { name: "شوكولاتة تجربة", barcode: "6220000000012", quantity: 3, price: 45, total: 135 },
      { name: "ويفر تجربة فانيليا", barcode: "", quantity: 2, price: 84.5, total: 169 },
    ],
  });
  assert.equal(db.log.listed, 0, "the list is not read");
});

test("nothing about the customer or the photo is read or sent", async () => {
  const db = fakeDb();
  const sent = JSON.stringify(await ask(db));
  assert.deepEqual(db.log.masks, [["campaignId", "branch_id", "branch_detected", "extracted_products"]]);
  for (const secret of ["عميل تجربة", "01000000000", "y.jpg"]) assert.ok(!sent.includes(secret), secret);
});

test("a receipt of another branch or campaign, or a missing one, is not found", async () => {
  const receipts = {
    otherBranch: receipt({ branch_id: "b2", branch_detected: "ميامي" }),
    otherCampaign: receipt({ campaignId: "E2" }),
    noBranch: receipt({ branch_id: null, branch_detected: null }),
  };
  for (const receiptId of [...Object.keys(receipts), "missing"]) {
    await assert.rejects(ask(fakeDb({ receipts }), { receiptId }), { code: "not-found" }, receiptId);
  }
  // As in the list: by the name when the receipt was saved without a branch id.
  const byName = fakeDb({ receipts: { R: receipt({ branch_id: null }) } });
  assert.equal((await ask(byName)).items.length, 2);
});

test("the list's own checks come first", async () => {
  await assert.rejects(ask(fakeDb({ ev: event({ isActive: false }) })), { code: "permission-denied" });
  await assert.rejects(ask(fakeDb({ ev: event({ isPromoterActive: false }) })), { code: "permission-denied" });
  await assert.rejects(ask(fakeDb(), { branchName: "فرع غريب" }), { code: "permission-denied" });
  await assert.rejects(ask(fakeDb({ over: true })), { code: "resource-exhausted" });
  await assert.rejects(
    ask(fakeDb(), {}, { uid: "p", token: { role: "partner", companySlug: "other" } }), { code: "permission-denied" });
  for (const receiptId of ["", "a/b", "..", 5, {}, "x".repeat(401)]) {
    await assert.rejects(ask(fakeDb(), { receiptId }), { code: "invalid-argument" }, String(receiptId));
  }
});

test("no saved lines is null; lines with none of the campaign's is an empty list", async () => {
  const read = async (extracted_products) =>
    (await ask(fakeDb({ receipts: { R: receipt({ extracted_products }) } }))).items;
  assert.equal(await read(undefined), null);
  assert.deepEqual(await read([line("أرز برّه العرض", "6220000000999", 1, 80)]), []);
});

test("a missing price is null, never zero; a missing quantity is one", async () => {
  const db = fakeDb({ receipts: { R: receipt({ extracted_products: [
    line("شوكولاتة تجربة", "6220000000012", 1, 0),
    line("شوكولاتة تجربة", "6220000000012", null, 33.333),
  ] }) } });
  const { items } = await ask(db);
  assert.deepEqual(items.map((i) => [i.quantity, i.price, i.total]), [[1, null, null], [1, 33.33, 33.33]]);
});

test("a consuming campaign counts the line after its discount, and so does the card", async () => {
  const receipts = { R: receipt({ extracted_products: [
    line("شوكولاتة تجربة", "6220000000012", 2, 50, { discountAmount: 5 }),
  ] }) };
  const totals = async (ev) => (await ask(fakeDb({ ev, receipts }))).items.map((i) => [i.price, i.total]);
  assert.deepEqual(await totals(event({ spendLadderMode: "consuming" })), [[45, 90]]);
  assert.deepEqual(await totals(event()), [[50, 100]]);
});

test("a campaign that names no product counts the company's lines", async () => {
  const receipts = { R: receipt({ extracted_products: [
    line("صنف الشركة", "", 1, 10, { isTargetCompany: true }), line("صنف تاني", "", 1, 20),
  ] }) };
  const { items } = await ask(fakeDb({ ev: event({ promotionalRules: [], minimumSpend: 5 }), receipts }));
  assert.deepEqual(items.map((i) => i.name), ["صنف الشركة"]);
});

test("a large campaign's products are read from their own documents, or it is a failure", async () => {
  const ev = event({ promotionalRules: [], hasExternalContent: true });
  delete ev.requiredProducts;
  await assert.rejects(ask(fakeDb({ ev })), { code: "unavailable" });
  const extra = { "events/E/content/products": { items: ["ويفر تجربة فانيليا"], chunks: 0, count: 1 } };
  assert.deepEqual((await ask(fakeDb({ ev, extra }))).items.map((i) => i.name), ["ويفر تجربة فانيليا"]);
});

test("a rule whose product set is missing is a failure, not «no items»", async () => {
  const ev = event({ promotionalRules: [{
    id: "r1", conditionType: "by_spend", minSpend: 100, matchBrandWords: false,
    productSetVersion: "ps1", productSetCount: 900,
  }] });
  await assert.rejects(ask(fakeDb({ ev })), { code: "unavailable" });
});
