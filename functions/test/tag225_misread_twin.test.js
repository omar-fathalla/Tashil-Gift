// TAG-225: one paper saved on another branch because only its short number was
// read; another till is always another paper. TAG-230: a number read from right to left.
const test = require("node:test");
const assert = require("node:assert");
const { fakeDb } = require("./support/fake_firestore");
const { checkReceiptDuplicateHandler, deterministicDocId } = require("../receipt_duplicate_check");
const { applyCampaignPrizeClaim } = require("../security_functions")._testing;
const { receiptIdentities } = require("../receipt_identity");

const FULL = "116/3/305/211226";
const OTHER_TILL = "116/4/305/211226";
const SHORT = "116";
const LINES = [{ name: "أ", barcode: "111", price: 200, quantity: 1 }, { name: "ب", barcode: "222", price: 150, quantity: 2 }];
const OTHER = [{ name: "ج", barcode: "333", price: 90, quantity: 1 }, { name: "د", barcode: "444", price: 35, quantity: 3 }];

const row = (branchId, rem = 10) => ({ giftId: "g", name: "هدية", giftType: "voucher", unitValue: 50, branchId, remainingQuantity: rem });
const event = (extra = {}) => ({
  companySlug: "co", eventName: "حملة", isActive: true, balanceMode: "campaign_only", allowMultipleChances: false,
  maxChancesPerReceipt: 1, branchIds: ["chain_201", "chain_305"], allocatedPrizes: [row("chain_201"), row("chain_305")], ...extra,
});
const receipt = (number, extra = {}) => ({
  campaignId: "E", companySlug: "co", submittedByUid: "rep", status: "accepted", is_valid: true, receipt_number: number,
  branch_id: "chain_305", receipt_date: "21/12/2026", chances_earned: 1, game_played: false,
  target_company_total: 500, extracted_products: LINES, timestamp: new Date(), ...extra,
});
const idOf = (n, c = "E") => deterministicDocId(c, n);

function setup(receipts, events = { E: event() }) {
  const docs = {};
  for (const [id, e] of Object.entries(events)) docs[`events/${id}`] = e;
  for (const r of receipts) docs[`receipts_transactions/${idOf(r.receipt_number, r.campaignId)}`] = r;
  const db = fakeDb(docs);
  // The duplicate check also runs where().limit() queries on receipts and
  // reads the rate limiter; equality, "in" and array filters are enough.
  const base = db.collection;
  db.collection = (name) => {
    const c = base(name);
    const query = (filters) => ({
      where: (f, op, v) => query(filters.concat([[f, op, v]])),
      limit: () => query(filters),
      select: () => query(filters),
      get: async () => {
        const all = await c.get();
        const docs2 = all.docs.filter((d) => filters.every(([f, op, v]) => {
          const x = d.data()[f];
          if (op === "==") return x === v;
          if (op === "in") return v.includes(x);
          if (op === "array-contains-any") return Array.isArray(x) && x.some((y) => v.includes(y));
          if (op === ">") return x > v;
          throw new Error(op);
        }));
        return { docs: docs2, empty: !docs2.length, size: docs2.length };
      },
    });
    return { ...c, where: (f, op, v) => query([[f, op, v]]) };
  };
  const run = db.runTransaction;
  db.runTransaction = (fn) => run((tx) => fn(Object.assign(tx, {
    getAll: async (...refs) => Promise.all(refs.map((r) => r.get())),
  })));
  return db;
}

const check = (db, receiptNumber, extra = {}, uid = "rep2") => checkReceiptDuplicateHandler(db, {
  app: {}, auth: { uid, token: { firebase: { sign_in_provider: "anonymous" } } }, rawRequest: { headers: {} },
  data: {
    receiptNumber, companySlug: "co", campaignId: "E",
    branchId: "chain_305", receiptDate: "21/12/2026", companyTotal: 500, lines: LINES, ...extra,
  },
});
const claim = (db, number, { eventId = "E", ...extra } = {}) => applyCampaignPrizeClaim(db, {
  eventId, receiptId: idOf(number, eventId), actor: { anonymous: true, uid: "rep" },
  decrements: [{ prizeIdentifier: "g", branchId: "chain_305", count: 1 }], receiptPatch: { game_played: true }, ...extra,
});
const stock = (db, i = 1, e = "E") => db.store.get(`events/${e}`).allocatedPrizes[i].remainingQuantity;
const refused = (err) => {
  assert.strictEqual(err.code, "failed-precondition", err.stack);
  assert.strictEqual(err.details.reason, "duplicate_receipt");
  return true;
};

const WRONG_BRANCH = { branch_id: "chain_201" };
const without = (key) => LINES.map((l) => ({ ...l, [key]: "" }));

for (const [name, first, second] of [
  ["short number on the wrong branch, then the full one", receipt(SHORT, WRONG_BRANCH), receipt(FULL)],
  ["the full number, then a short one on the wrong branch", receipt(FULL), receipt(SHORT, WRONG_BRANCH)],
  ["a barcode missing in one read", receipt(FULL), receipt(SHORT, { ...WRONG_BRANCH, extracted_products: without("barcode") })],
  ["the lines in another order", receipt(FULL), receipt(SHORT, { ...WRONG_BRANCH, extracted_products: [...LINES].reverse() })],
]) {
  test(`TAG-225 same paper: ${name}`, async () => {
    const hints = { branchId: second.branch_id, lines: second.extracted_products };
    const r = await check(setup([first]), second.receipt_number, hints);
    assert.strictEqual(r.duplicate, true);
    assert.strictEqual(r.locked, true);
    for (const actor of [{ anonymous: true, uid: "rep" }, { staff: true, uid: "admin" }]) {
      const db = setup([first, second]);
      await claim(db, first.receipt_number);
      const before = JSON.stringify([...db.store]);
      // An older page sends no hints; the claim reads the saved receipt.
      await assert.rejects(claim(db, second.receipt_number, { actor }), refused);
      assert.strictEqual(JSON.stringify([...db.store]), before, "a refused claim writes nothing");
    }
  });
}

const GUESSED = receipt(SHORT, WRONG_BRANCH);
const ONE = { extracted_products: [LINES[0]], target_company_total: 200 };
for (const [name, first, second] of [
  // 90/10/418 and 90/16/418 of 29/10: same lines and total, printed 2.5 hours apart.
  ["another till, the same lines and total", receipt(FULL), receipt(OTHER_TILL)],
  ["guessed branch, other lines", GUESSED, receipt(FULL, { extracted_products: OTHER, target_company_total: 195 })],
  ["guessed branch, other lines, one total", GUESSED, receipt(FULL, { extracted_products: OTHER })],
  ["guessed branch, one line more", GUESSED, receipt(FULL, { extracted_products: [...LINES, OTHER[0]] })],
  ["guessed branch, a barcode differs", GUESSED, receipt(FULL, { extracted_products: [LINES[0], { ...LINES[1], barcode: "999" }] })],
  ["guessed branch, a quantity differs", GUESSED, receipt(FULL, { extracted_products: [LINES[0], { ...LINES[1], quantity: 1 }] })],
  ["guessed branch, the same single line", receipt(SHORT, { ...WRONG_BRANCH, ...ONE }), receipt(FULL, ONE)],
  ["two printed stores, the same lines", receipt("116/3/201/211226", WRONG_BRANCH), receipt(FULL)],
  ["guessed branch, another day", receipt(SHORT, { ...WRONG_BRANCH, receipt_date: "20/12/2026" }), receipt(FULL)],
  ["guessed branch, another trans", receipt("117", WRONG_BRANCH), receipt(FULL)],
  ["the other one was refused", receipt(SHORT, { ...WRONG_BRANCH, status: "rejected", is_valid: false }), receipt(FULL)],
  ["no lines read", receipt(SHORT, { ...WRONG_BRANCH, extracted_products: [] }), receipt(FULL, { extracted_products: [] })],
]) {
  test(`TAG-225 two papers: ${name}`, async () => {
    const hints = { branchId: second.branch_id, lines: second.extracted_products, companyTotal: second.target_company_total };
    assert.strictEqual((await check(setup([first]), second.receipt_number, hints)).duplicate, false);
    const db = setup([first, second]);
    if (first.status === "accepted") await claim(db, first.receipt_number, { decrements: [{ prizeIdentifier: "g", branchId: first.branch_id, count: 1 }] });
    const before = stock(db);
    await claim(db, second.receipt_number);
    assert.strictEqual(stock(db), before - 1);
  });
}

test("TAG-225: the rep's own unplayed receipt resumes when it was saved on a wrong branch", async () => {
  const r = await check(setup([receipt(SHORT, { ...WRONG_BRANCH, chances_earned: 2 })]), FULL, {}, "rep");
  assert.strictEqual(r.resumable, true);
  assert.strictEqual(r.receiptId, idOf(SHORT));
});

// 90/2/305 read backwards is 305/2/90; the campaign has no store 90.
const PRINTED = "90/2/305/211226";
const BACKWARDS = "305/2/90/211226";
const REAL = "305/2/305/211226";

test("TAG-230: the receipt whose number looks like a backwards one is accepted", async () => {
  const wrong = receipt(BACKWARDS, { extracted_products: OTHER, target_company_total: 195 });
  assert.strictEqual((await check(setup([wrong]), REAL)).duplicate, false);
  const db = setup([wrong, receipt(REAL)]);
  await claim(db, BACKWARDS);
  await claim(db, REAL);
  assert.strictEqual(stock(db), 8);
});

for (const [first, second] of [[PRINTED, BACKWARDS], [BACKWARDS, PRINTED]]) {
  test(`TAG-230: ${second} after ${first} is one paper`, async () => {
    assert.strictEqual((await check(setup([receipt(first)]), second)).duplicate, true);
    const db = setup([receipt(first), receipt(second)]);
    await claim(db, first);
    await assert.rejects(claim(db, second), refused);
    assert.strictEqual(stock(db), 9);
  });
}

test("TAG-230: only a number that cannot be right is turned round", () => {
  const of = (number, branchId = "chain_305", e = event()) => {
    const [i] = receiptIdentities({ event: e, campaignId: "E", numbers: [number], branchId, receiptDate: "21/12/2026" });
    return [i.trans, i.store, i.branch];
  };
  assert.deepStrictEqual(of(BACKWARDS), ["90", "305", "chain_305"]);
  assert.deepStrictEqual(of("305/2/90"), ["90", "305", "chain_305"]);
  assert.deepStrictEqual(of(REAL), ["305", "305", "chain_305"]);
  assert.deepStrictEqual(of("305/2/201/211226"), ["305", "201", "chain_201"], "a store of the campaign");
  assert.deepStrictEqual(of("90/2/77/211226"), ["90", "77", "chain_305"], "the trans is not this branch");
  assert.deepStrictEqual(of(BACKWARDS, "chain_201"), ["305", "90", "chain_201"], "another branch");
  const open = event({ isAllBranches: true, branchIds: [], allocatedPrizes: [] });
  assert.deepStrictEqual(of(BACKWARDS, "chain_305", open), ["305", "90", "chain_305"], "no branch list");
  const twins = event({ branchIds: ["chain_305", "other_305"], allocatedPrizes: [] });
  assert.deepStrictEqual(of(BACKWARDS, "chain_305", twins), ["305", "90", "chain_305"], "two branches with one code");
});
