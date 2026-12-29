// TAG-234: a till printed 337/7/268/271226 at 01:11 and again at 21:58. Two
// customers, one number. Only proof (printed time and other lines) makes two
// papers of it; anything missing or close stays one paper, paid once.
const test = require("node:test");
const assert = require("node:assert/strict");
const { fakeDb } = require("./support/fake_firestore");
const { checkReceiptDuplicateHandler, deterministicDocId } = require("../receipt_duplicate_check");
const { applyCampaignPrizeClaim } = require("../security_functions")._testing;
const { anotherPrint, resolvePaperDoc } = require("../receipt_identity");
const { findAcceptedCopyHandler } = require("../receipt_accepted_copy");
const { replaceReceiptHandler } = require("../receipt_replace");
const { recountReceiptHandler } = require("../receipt_recount");

const NUMBER = "337/7/268/271226";
const BASE = deterministicDocId("E", NUMBER);
const EVENING_ID = `${BASE}_t2158`;
const line = (barcode, price, quantity = 1) => ({ name: `صنف ${barcode}`, barcode, price, quantity, isTargetCompany: true });
const NIGHT = [line("111", 200), line("222", 169)];
const EVENING = [line("333", 90), line("444", 48.5, 3), line("555", 113)];

const event = (extra = {}) => ({
  companySlug: "co", eventName: "حملة", isActive: true, balanceMode: "campaign_only", allowMultipleChances: false,
  maxChancesPerReceipt: 1, branchIds: ["fathalla_268", "fathalla_235"],
  allocatedPrizes: [{ giftId: "g", name: "هدية", giftType: "voucher", unitValue: 50, branchId: "fathalla_268", remainingQuantity: 10 }], ...extra,
});
const receipt = (extra = {}) => ({
  campaignId: "E", companySlug: "co", submittedByUid: "rep", status: "accepted", is_valid: true, receipt_number: NUMBER,
  branch_id: "fathalla_268", receipt_date: "27/12/2026", receipt_time: "01:11", chances_earned: 1, game_played: false,
  target_company_total: 369, extracted_products: NIGHT, timestamp: new Date("2026-12-26T23:28:50Z"), ...extra,
});
const evening = (extra = {}) => receipt({
  receipt_time: "21:58", target_company_total: 348.5, extracted_products: EVENING, timestamp: new Date("2026-12-27T20:10:00Z"), ...extra,
});
const setup = (docs, ev = event()) => fakeDb({ "events/E": ev,
  ...Object.fromEntries(Object.entries(docs).map(([id, d]) => [`receipts_transactions/${id}`, d])) });
const auth = (uid) => ({ uid, token: { firebase: { sign_in_provider: "anonymous" } } });
const check = (db, r = evening(), extra = {}, uid = "rep") => checkReceiptDuplicateHandler(db, {
  app: {}, auth: auth(uid), rawRequest: { headers: {} },
  data: {
    receiptNumber: NUMBER, companySlug: "co", campaignId: "E", branchId: "fathalla_268", receiptDate: "27/12/2026",
    receiptTime: r.receipt_time, companyTotal: r.target_company_total, lines: r.extracted_products, ...extra,
  },
});
const claim = (db, receiptId, extra = {}) => applyCampaignPrizeClaim(db, {
  eventId: "E", receiptId, actor: { anonymous: true, uid: "rep" },
  decrements: [{ prizeIdentifier: "g", branchId: "fathalla_268", count: 1 }], receiptPatch: { game_played: true }, ...extra,
});
const STAFF = { actor: { staff: true, uid: "admin" } };
const stock = (db) => db.store.get("events/E").allocatedPrizes[0].remainingQuantity;
const isDuplicate = (e) => !!e.details && e.details.reason === "duplicate_receipt";
const get = (db, id) => db.store.get(`receipts_transactions/${id}`);

for (const [name, a, b, expected] of [
  ["the real case", receipt(), evening(), true],
  ["exactly two hours", receipt({ receipt_time: "19:58" }), evening(), true],
  ["one minute under two hours", receipt({ receipt_time: "19:59" }), evening(), false],
  ["the time misread, the lines the same", receipt(), receipt({ receipt_time: "21:58" }), false],
  ["the time misread and half of the lines", receipt(), receipt({ receipt_time: "21:58", target_company_total: 400, extracted_products: [NIGHT[0], line("9", 200)] }), false],
  ["other lines, near time", receipt(), evening({ receipt_time: "01:12" }), false],
  ["no time at all", receipt({ receipt_time: undefined }), evening({ receipt_time: "" }), false],
  ["a time that is not a time", receipt({ receipt_time: "25:11", timestamp: undefined }), evening(), false],
  ["no lines", receipt({ extracted_products: [] }), evening(), false],
  ["no total", receipt({ target_company_total: null }), evening(), false],
  ["a combined upload", receipt({ component_receipt_numbers: [NUMBER, "1/2/268/271226"] }), evening(), false],
  ["short numbers", receipt({ receipt_number: "337" }), evening({ receipt_number: "337" }), false],
  ["old record saved 01:28 Cairo", receipt({ receipt_time: undefined }), evening(), true],
  // 20:00Z is 22:00 in Cairo: later than 21:58, though its UTC clock is earlier.
  ["old record saved 22:00 Cairo", receipt({ receipt_time: undefined, timestamp: new Date("2026-12-27T20:00:00Z") }), evening(), false],
  ["old record saved 21:50 Cairo, inside the margin", receipt({ receipt_time: undefined, timestamp: new Date("2026-12-27T19:50:00Z") }), evening(), false],
  ["old record saved 21:40 Cairo", receipt({ receipt_time: undefined, timestamp: new Date("2026-12-27T19:40:00Z") }), evening(), true],
  ["old record without a save time", receipt({ receipt_time: undefined, timestamp: undefined }), evening(), false],
]) {
  test(`two papers? ${name}: ${expected}`, () => {
    assert.equal(anotherPrint(a, b), expected);
    assert.equal(anotherPrint(b, a), expected, "either order");
  });
}

test("the document's creation time counts when it is later than the stored one", () => {
  const old = receipt({ receipt_time: undefined });
  assert.equal(anotherPrint(evening(), old, [null, new Date("2026-12-27T20:00:00Z")]), false);
});

for (const played of [false, true]) {
  test(`the evening paper is accepted on its own document (first one played: ${played})`, async () => {
    const db = setup({ [BASE]: receipt(played ? { game_played: true, claimedAt: new Date() } : {}) });
    for (const extra of [{}, { exactDocId: true }]) {
      const r = await check(db, evening(), extra, "rep2");
      assert.equal(r.duplicate, false);
      assert.equal(r.receiptDocId, EVENING_ID);
    }
  });
}

test("a page that sends no time is refused as before, and an ordinary answer names no document", async () => {
  const old = { [BASE]: receipt() };
  const r = await check(setup(old), evening(), { receiptTime: undefined }, "rep2");
  assert.deepEqual([r.duplicate, r.locked, "receiptDocId" in r], [true, true, false]);
  assert.deepEqual(await check(setup({}), evening()), { duplicate: false, existingStatus: null });
  const multi = await check(setup(old), evening(), { isMultiScan: true }, "rep2");
  assert.equal(multi.duplicate, true, "all campaigns together keep the fixed ids");
});

test("the number query and the components query: another print passes, the same paper does not", async () => {
  for (const stored of [{}, { receipt_number: `${NUMBER} `, component_receipt_numbers: [NUMBER] }]) {
    // Saved under a random id, so only a query can meet it.
    assert.equal((await check(setup({ random: receipt(stored) }), evening(), {}, "rep2")).duplicate, false);
    const same = await check(setup({ random: receipt(stored) }), receipt({ receipt_time: "05:11" }), {}, "rep2");
    assert.equal(same.duplicate, true, JSON.stringify(stored));
  }
});

test("both papers are paid once each; stock goes down by two", async () => {
  for (const actor of [{}, STAFF]) {
    const db = setup({ [BASE]: receipt(), [EVENING_ID]: evening() });
    await claim(db, BASE, actor);
    await claim(db, EVENING_ID, actor);
    assert.equal(stock(db), 8);
    const lock = db.store.get("receipt_claim_locks/E_fathalla_268_20261227_337").receipts;
    assert.deepEqual(Object.keys(lock).sort(), [BASE, EVENING_ID].sort(), "one shared lock");
    // A third record of either paper is refused whatever its document is called.
    for (const [id, d] of [[`${BASE}_t2159`, evening({ receipt_time: "21:59" })], [`${BASE}_t0112`, receipt({ receipt_time: "01:12" })]]) {
      db.store.set(`receipts_transactions/${id}`, d);
      await assert.rejects(claim(db, id, actor), isDuplicate);
    }
    assert.equal(stock(db), 8);
  }
});

test("the same paper with a misread time or misread lines gets no second gift", async () => {
  for (const second of [receipt({ receipt_time: "21:11" }), evening({ receipt_time: "" }), evening({ receipt_time: "02:30" })]) {
    const db = setup({ [BASE]: receipt(), again: second });
    await claim(db, BASE);
    await assert.rejects(claim(db, "again"), isDuplicate);
    assert.equal(stock(db), 9);
  }
});

test("editing a paid receipt afterwards does not turn its paper into another one", async () => {
  const db = setup({ [BASE]: receipt(), again: receipt({ receipt_time: "01:12" }) });
  await claim(db, BASE);
  Object.assign(get(db, BASE), { receipt_time: "21:58", target_company_total: 348.5, extracted_products: EVENING });
  await assert.rejects(claim(db, "again"), isDuplicate);
  assert.equal(stock(db), 9);
});

test("a lock from before this change has no printed time, whatever the receipt says now", async () => {
  const db = setup({ [BASE]: receipt({ game_played: true, claimedAt: new Date(), receipt_time: "01:11", timestamp: new Date("2026-12-27T20:00:00Z") }), [EVENING_ID]: evening() });
  db.store.set("receipt_claim_locks/E_fathalla_268_20261227_337", { receipts: { [BASE]: { kind: "full", pos: "7" } } });
  await assert.rejects(claim(db, EVENING_ID), isDuplicate);
});

test("the evening paper uploaded again is met on its own document, a minute off too", async () => {
  for (const time of ["21:58", "21:59"]) {
    const db = setup({ [BASE]: receipt({ game_played: true }), [EVENING_ID]: evening({ timestamp: new Date() }) });
    const mine = await check(db, evening({ receipt_time: time }));
    assert.deepEqual([mine.duplicate, mine.resumable, mine.receiptId, mine.receiptDocId], [true, true, EVENING_ID, EVENING_ID]);
    assert.equal((await check(db, evening({ receipt_time: time }), {}, "other")).resumable, undefined);
  }
});

test("the evening paper's second gift goes on from its own document (TAG-211)", async () => {
  const db = setup({ [BASE]: receipt({ game_played: true }), [EVENING_ID]: evening({
    game_played: true, game_type: "wheel", chances_earned: 2, remaining_chances: 1, prizes_won: ["هدية"], claimed_gifts: [{ giftId: "g", quantity: 1 }],
  }) });
  const r = await check(db);
  assert.equal(r.receiptId, EVENING_ID);
  assert.equal(r.partialResume.chancesLeft, 1);
});

test("a refused evening attempt is uploaded again on its own document", async () => {
  const db = setup({ [BASE]: receipt(), [EVENING_ID]: evening({ status: "rejected", is_valid: false }) });
  assert.equal((await check(db, evening(), { exactDocId: true })).exactDocExists, true);
  const payload = { ...evening(), timestamp: undefined };
  delete payload.timestamp;
  const before = JSON.stringify(get(db, BASE));
  const out = await replaceReceiptHandler(db, {
    app: {}, auth: auth("rep"), rawRequest: { headers: {} }, data: { campaignId: "E", receiptNumber: NUMBER, receipt: payload },
  });
  assert.deepEqual([out.mode, out.receiptId], ["reupload", EVENING_ID]);
  assert.equal(JSON.stringify(get(db, BASE)), before);
});

test("a recount of the evening paper touches the evening paper only (TAG-227)", async () => {
  const items = [...NIGHT, ...EVENING];
  const db = setup({
    [BASE]: receipt(),
    [EVENING_ID]: evening({ timestamp: new Date(), extracted_products: EVENING.slice(0, 2), target_company_total: 235.5 }),
  }, event({
    gameType: "wheel", allowMultipleChances: true, maxChancesPerReceipt: 3,
    promotionalRules: [{
      id: "r", conditionType: "by_spend", minSpend: 150, allowMultipliers: true, matchBrandWords: false,
      selectedBarcodes: items.map((l) => l.barcode), selectedProductNames: items.map((l) => l.name),
    }],
  }));
  db.store.set("system_settings/claims", { recountMisreadReceipts: true });
  const before = JSON.stringify(get(db, BASE));
  const out = await recountReceiptHandler(db, {
    app: {}, auth: auth("rep"), rawRequest: { headers: {} },
    data: {
      campaignId: "E", receiptNumber: NUMBER, chances: 2, photoPaths: ["receipts/co/E/new.jpg"], lines: EVENING,
      branchId: "fathalla_268", receiptDate: "27/12/2026", receiptTime: "21:58", companyTotal: 348.5,
    },
  }, { bucket: { file: () => ({ getMetadata: async () => [{ metadata: { uploaderUid: "rep" } }] }) } });
  assert.deepEqual([out.raised, out.receiptId, out.reason], [true, EVENING_ID, undefined]);
  assert.equal(JSON.stringify(get(db, BASE)), before);
});

test("the admin recheck finds each paper's own accepted record only (TAG-207)", async () => {
  const admin = { uid: "admin", token: { role: "admin", firebase: { sign_in_provider: "password" } } };
  const db = setup({
    [BASE]: receipt({ game_played: true, claimedAt: new Date() }),
    night: receipt({ status: "rejected", is_valid: false }),
    late: evening({ status: "rejected", is_valid: false }),
    blurred: receipt({ status: "rejected", is_valid: false, receipt_time: undefined, extracted_products: [], target_company_total: 0 }),
  });
  const find = async (receiptId, read) => (await findAcceptedCopyHandler(db, { auth: admin, data: { receiptId, read } })).copy;
  assert.equal((await find("night")).receiptId, BASE);
  assert.equal(await find("late"), null);
  assert.equal((await find("blurred")).receiptId, BASE);
  const read = { receiptNumber: NUMBER, receiptDate: "27/12/2026", receiptTime: "21:58", companyTotal: 348.5, lines: EVENING };
  assert.equal(await find("blurred", read), null);
});

test("without a readable time there is nothing to save the second paper under", async () => {
  const db = setup({ [BASE]: evening() });
  const paper = receipt({ receipt_time: "", timestamp: new Date("2026-12-26T23:28:50Z") });
  const { ref, reused } = await resolvePaperDoc({ db, campaignId: "E", receiptNumber: NUMBER, paper });
  assert.deepEqual([ref.id, reused], [BASE, false]);
});
