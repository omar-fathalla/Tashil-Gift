// TAG-227: a misread receipt uploaded again opens the chances it had earned,
// once, and only for the same device and paper.
const test = require("node:test");
const assert = require("node:assert/strict");
const { applyCampaignPrizeClaim, WHEEL_PICK_SENTINEL } = require("../security_functions")._testing;
const { checkReceiptDuplicateHandler, deterministicDocId } = require("../receipt_duplicate_check");
const { decideRecount, recountReceiptHandler, recountableChances, MAX_REFUSED } = require("../receipt_recount");
const { plan, run } = require("../scripts/recount_switch");

const NUMBER = "70/10/250/271226";
const ID = deterministicDocId("E", NUMBER);
const PHOTO = "receipts/c/E/new.jpg";
const NOW = Date.parse("2026-12-27T12:00:00Z");

const line = (name, barcode, price, quantity = 1) => ({ name, barcode, price, quantity, isTargetCompany: true });
const CELEBRATIONS = line("سيليبريشن 340جم", "5000159484695", 310);
const GALAXY = line("جلاكسى مينى", "6221134000017", 140);
const CDM = line("كادبورى بندق", "7622210100017", 110, 3);
const PAPER = [CELEBRATIONS, GALAXY, CDM];
// The first photo: one name and barcode misread, one price read low. 450 counted.
const MISREAD = [line("شيرباج باج مشكل", "5000139609814", 310), { ...GALAXY, price: 120 }, CDM];

const stockRow = (giftId) => ({
  giftId, name: `هدية ${giftId}`, giftType: "product", unitValue: 0,
  branchId: "fathalla_250", branchName: "الرحاب", allocatedQuantity: 5, remainingQuantity: 5,
});
const EVENT = {
  companySlug: "c", isActive: true, gameType: "wheel", allowMultipleChances: true, maxChancesPerReceipt: 2,
  branchIds: ["fathalla_250"], allocatedPrizes: [stockRow("gold"), stockRow("cup")],
  promotionalRules: [{
    id: "r", conditionType: "by_spend", minSpend: 350, discountTolerance: 5, allowMultipliers: true, matchBrandWords: false,
    selectedBarcodes: PAPER.map((l) => l.barcode), selectedProductNames: PAPER.map((l) => l.name),
  }],
};
const total = (lines) => lines.reduce((s, l) => s + l.price * l.quantity, 0);
const stored = (over = {}) => ({
  campaignId: "E", companySlug: "c", submittedByUid: "u1", status: "accepted", is_valid: true,
  receipt_number: NUMBER, branch_id: "fathalla_250", receipt_date: "27/12/2026", timestamp: new Date(NOW - 3600e3),
  extracted_products: MISREAD, target_company_total: 450, total_value: 450, chances_earned: 1, game_played: false, ...over,
});
const played = (over = {}) => stored({
  game_played: true, game_type: "wheel", claimedAt: "t", remaining_chances: 0, prizes_won: ["هدية gold"],
  claimed_gifts: [{ giftId: "gold", giftName: "هدية gold", quantity: 1, ruleId: "r" }], ...over,
});
const reading = (lines = PAPER, over = {}) => ({
  receipt_date: "27/12/26", branch_id: "fathalla_250",
  target_company_total: total(lines), total_value: total(lines), extracted_products: lines, ...over,
});
const decide = (receipt, { read = reading(), chances = 2, event = EVENT, uid = "u1" } = {}) =>
  decideRecount({ stored: receipt, read, chances, events: { stored: event, read: event }, uid, nowMs: NOW });

test("the misread paper goes from one chance to two, played or not", () => {
  assert.deepEqual(decide(played()), { units: 2 });
  assert.deepEqual(decide(stored()), { units: 2 });
});

test("never above the campaign's maximum, nor above what the page asks", () => {
  const big = [...PAPER, line("كادبورى بندق", CDM.barcode, 1000)];
  assert.deepEqual(decide(played(), { read: reading(big), chances: 9 }), { units: 2 });
  assert.deepEqual(decide(played(), { chances: 1 }), { refused: "no_more_chances" });
});

for (const [name, receipt, opts, refused] of [
  ["another device", played(), { uid: "u2" }, "not_recountable"],
  ["counted again before", played({ recount: { byUid: "u1" } }), {}, "not_recountable"],
  ["too many refused tries", played({ recount_refused: MAX_REFUSED }), {}, "not_recountable"],
  ["rejected", played({ status: "rejected" }), {}, "not_recountable"],
  ["campaign closed", played(), { event: { ...EVENT, isActive: false } }, "not_recountable"],
  ["rep page closed", played(), { event: { ...EVENT, isPromoterActive: false } }, "not_recountable"],
  ["consuming campaign", played(), { event: { ...EVENT, spendLadderMode: "consuming" } }, "not_recountable"],
  ["direct gift campaign", played(), { event: { ...EVENT, gameType: "directGift" } }, "not_recountable"],
  ["direct gift receipt", played({ game_type: "directGift" }), {}, "not_recountable"],
  ["short number", played({ receipt_number: "70" }), {}, "not_recountable"],
  ["two receipts together", played({ component_receipt_numbers: [NUMBER, "71/10/250/271226"] }), {}, "not_recountable"],
  ["unplayed for more than a day", stored({ timestamp: new Date(NOW - 30 * 3600e3) }), {}, "not_recountable"],
  ["another day", played(), { read: reading(PAPER, { receipt_date: "26/12/26" }) }, "not_same_paper"],
  ["another branch", played(), { read: reading(PAPER, { branch_id: "fathalla_210" }) }, "not_same_paper"],
  ["other lines", played(), { read: reading([line("أ", "1", 400), line("ب", "2", 400), CDM]) }, "not_same_paper"],
  ["the same reading", played(), { read: reading(MISREAD) }, "no_more_chances"],
  ["the second chance was cancelled for lack of stock", played({ chances_cancelled_no_stock: 1 }), {}, "no_more_chances"],
  ["both gifts given", played({ chances_earned: 2, extracted_products: PAPER }), {}, "not_recountable"],
]) {
  test(`refused: ${name}`, () => assert.deepEqual(decide(receipt, opts), { refused }));
}

test("an item added to the campaign later opens nothing on old receipts", () => {
  const before = [line("صنف جديد", "6221134999999", 310), GALAXY, CDM];
  const event = { ...EVENT, promotionalRules: [{
    ...EVENT.promotionalRules[0], selectedBarcodes: [...PAPER.map((l) => l.barcode), "6221134999999"],
  }] };
  assert.deepEqual(decide(played({ extracted_products: before }), { read: reading(before), event }), { refused: "no_more_chances" });
});

test("the offer needs a receipt that one more chance would let play", () => {
  const ask = (d) => recountableChances(d, { uid: "u1", event: EVENT, nowMs: NOW });
  assert.equal(ask(played()), 1);
  assert.equal(ask(played({ prizes_won: [] })), null);
  assert.equal(ask(null), null);
});

/* ---------- the callable, with a small store ---------- */

function fakeDb(docs) {
  const store = new Map(Object.entries(docs));
  const writes = [];
  const collection = (name) => {
    const q = {
      doc: (id) => ref(`${name}/${id}`), where: () => q, select: () => q, limit: () => q, _query: true,
      get: async () => ({ docs: [], empty: true }),
    };
    return q;
  };
  const ref = (path) => ({
    path, id: path.split("/").pop(), collection: (name) => collection(`${path}/${name}`),
    get: async () => snapOf(path), set: async () => {},
  });
  const snapOf = (path) => ({ exists: store.has(path), data: () => store.get(path), id: path.split("/").pop() });
  const apply = (r, data) => {
    writes.push(r.path);
    const next = { ...store.get(r.path) };
    for (const [k, v] of Object.entries(data)) {
      next[k] = v && v.constructor.name === "NumericIncrementTransform" ? (next[k] || 0) + v.operand : v;
    }
    store.set(r.path, next);
  };
  let queue = Promise.resolve();
  return {
    store, writes, collection, doc: ref,
    getAll: async (...refs) => refs.map((r) => snapOf(r.path)),
    runTransaction: (fn) => {
      const turn = queue.then(() => fn({
        get: async (r) => (r._query ? { docs: [] } : snapOf(r.path)), update: apply, set: apply,
      }));
      queue = turn.catch(() => {});
      return turn;
    },
  };
}
const dbWith = (receipt, { on = true, event = EVENT } = {}) => fakeDb({
  "events/E": event, [`receipts_transactions/${ID}`]: receipt, "system_settings/claims": { recountMisreadReceipts: on },
});
const bucketOf = (uploaderUid) => ({ file: () => ({ getMetadata: async () => [{ metadata: { uploaderUid } }] }) });
const noFile = { file: () => ({ getMetadata: async () => { throw Object.assign(new Error("none"), { code: 404 }); } }) };
const ask = (uid, data) => ({ app: {}, auth: { uid, token: { firebase: { sign_in_provider: "anonymous" } } }, data });
const recount = (db, { uid = "u1", bucket = bucketOf("u1"), lines = PAPER, ...over } = {}) => recountReceiptHandler(db, ask(uid, {
  campaignId: "E", receiptNumber: NUMBER, receiptDate: "27/12/26", branchId: "fathalla_250",
  companyTotal: total(lines), chances: 2, lines, photoPaths: [PHOTO], ...over,
}), { bucket, now: () => NOW });
const receiptOf = (db) => db.store.get(`receipts_transactions/${ID}`);
const spin = (db, spinIndex) => applyCampaignPrizeClaim(db, {
  eventId: "E", receiptId: ID, actor: { anonymous: true, uid: "u1" }, randomIndex: () => 0, nowMs: NOW,
  receiptPatch: { game_played: true, game_type: "wheel" },
  decrements: [{
    prizeIdentifier: WHEEL_PICK_SENTINEL, wheelPick: true, branchId: "fathalla_250",
    candidates: ["هدية gold", "هدية cup"], count: 1, gameType: "wheel", spinIndex,
  }],
});
const stockLeft = (db) => db.store.get("events/E").allocatedPrizes.reduce((s, p) => s + p.remainingQuantity, 0);

test("from the first spin to the second gift: two gifts, stock less two, no third", async () => {
  const db = dbWith(stored());
  await spin(db, 0);
  assert.equal(receiptOf(db).remaining_chances, 0);
  assert.equal(stockLeft(db), 9);

  const out = await recount(db);
  assert.equal(out.raised, true);
  assert.equal(out.receiptId, ID);
  assert.deepEqual([out.partialResume.chancesLeft, out.partialResume.giftsWon.length], [1, 1]);
  assert.deepEqual([out.from.chances, out.to.chances], [1, 2]);
  assert.equal(stockLeft(db), 9, "counting again takes no stock");

  await spin(db, 1);
  assert.equal(receiptOf(db).claimed_gifts.length, 2);
  assert.equal(stockLeft(db), 8);
  await assert.rejects(spin(db, 2), /already claimed/);
  assert.deepEqual(await recount(db), { raised: false, reason: "not_recountable" });
  assert.equal(stockLeft(db), 8);
});

test("what was stored before is kept, with the new photo", async () => {
  const db = dbWith(played());
  await recount(db);
  const d = receiptOf(db);
  assert.deepEqual([d.target_company_total, d.chances_earned, d.remaining_chances], [780, 2, 1]);
  assert.deepEqual(d.recount.productsBefore, MISREAD);
  assert.deepEqual([d.recount.totalBefore, d.recount.totalAfter, d.recount.photoPaths], [450, 780, [PHOTO]]);
  assert.deepEqual([d.receipt_date, d.branch_id, d.claimed_gifts.length], ["27/12/2026", "fathalla_250", 1]);
});

test("two requests at the same moment: one raise", async () => {
  const db = dbWith(played());
  const out = await Promise.all([recount(db), recount(db)]);
  assert.deepEqual(out.map((o) => o.raised), [true, false]);
  assert.equal(receiptOf(db).chances_earned, 2);
  assert.equal(receiptOf(db).remaining_chances, 1);
});

test("a receipt never played plays both", async () => {
  const db = dbWith(stored());
  const out = await recount(db);
  assert.equal(out.resumable, true);
  assert.equal(out.resume.chancesEarned, 2);
  await spin(db, 0);
  await spin(db, 1);
  assert.equal(stockLeft(db), 8);
});

test("nothing is written when it is off, not owned, or the photo is not there", async () => {
  for (const [db, opts] of [
    [dbWith(played(), { on: false }), {}],
    [dbWith(played()), { uid: "u2", bucket: bucketOf("u2") }],
    [dbWith(played()), { bucket: noFile }],
    [dbWith(played()), { bucket: bucketOf("u9") }],
    [dbWith(played()), { photoPaths: ["receipts/other/x.jpg"] }],
  ]) {
    assert.equal((await recount(db, opts)).raised, false);
    assert.deepEqual(db.writes.filter((p) => p.startsWith("receipts")), []);
  }
});

test("refused readings are counted, and stop after the limit", async () => {
  const db = dbWith(played());
  for (let i = 0; i < MAX_REFUSED; i++) {
    assert.deepEqual(await recount(db, { lines: MISREAD }), { raised: false, reason: "no_more_chances" });
  }
  assert.equal(receiptOf(db).recount_refused, MAX_REFUSED);
  assert.deepEqual(await recount(db), { raised: false, reason: "not_recountable" });
});

test("a total above the lines is cut to the lines", async () => {
  const db = dbWith(played());
  await recount(db, { companyTotal: 99999 });
  assert.equal(receiptOf(db).target_company_total, 780);
});

test("bad input is refused", async () => {
  for (const over of [{ lines: [] }, { photoPaths: [] }, { chances: 0 }, { campaignId: "a/b" }]) {
    await assert.rejects(recount(dbWith(played()), over), { code: "invalid-argument" });
  }
});

const check = (db, uid = "u1") => checkReceiptDuplicateHandler(db, ask(uid, { receiptNumber: NUMBER, companySlug: "c", campaignId: "E" }));

test("the duplicate check offers it under its own key, to the same device, when on", async () => {
  const offered = await check(dbWith(played()));
  assert.deepEqual([offered.locked, offered.recount], [true, { chancesEarned: 1 }]);
  assert.equal(offered.partialResume, undefined);
  assert.equal((await check(dbWith(played()), "u2")).recount, undefined);
  assert.equal((await check(dbWith(played(), { on: false }))).recount, undefined);
});

test("switch script: production needs an approval name", () => {
  assert.equal(plan(["--on"], "tashil-gift-dev"), "on");
  assert.equal(plan([], "tashil-gift"), "show");
  assert.throws(() => plan(["--on"], "tashil-gift"), /approved-by/);
  assert.throws(() => plan(["--on", "--off"], "tashil-gift-dev"), /--on or --off/);
  assert.equal(typeof run, "function");
});

/* TAG-273: a photo that the server read itself */
const scanOf = (over = {}) => ({
  uid: "u1", campaignIds: ["E"], receiptNumber: NUMBER, receiptDate: "27/12/26", isValid: true,
  products: PAPER, targetCompanyTotal: total(PAPER), ...over,
});

test("the server's reading of the photo decides, not the lines the phone sent", async () => {
  const db = dbWith(stored());
  db.store.set("receipt_scans/S", scanOf({ products: stored().extracted_products, targetCompanyTotal: stored().target_company_total }));
  assert.equal((await recount(db, { serverScanId: "S" })).raised, false, "the phone's lines alone would have raised it");

  db.store.set("receipt_scans/S", scanOf());
  assert.equal((await recount(db, { serverScanId: "S", lines: stored().extracted_products })).raised, true);
  assert.equal(receiptOf(db).server_scan_id, "S");
  assert.deepEqual(receiptOf(db).extracted_products.map((l) => l.barcode), PAPER.map((l) => l.barcode));
});

test("a reading of another person or paper is not used", async () => {
  for (const over of [{ uid: "u2" }, { receiptNumber: "1/2/250/271226" }, { campaignIds: ["F"] }]) {
    const db = dbWith(stored());
    db.store.set("receipt_scans/S", scanOf({ products: [], targetCompanyTotal: 0, ...over }));
    assert.equal((await recount(db, { serverScanId: "S" })).raised, true);
    assert.notEqual(receiptOf(db).server_scan_id, "S");
  }
});
