// TAG-165: one paper receipt read once as 7366/2/201/211226 and once as 7366.
const test = require("node:test");
const assert = require("node:assert");
const { fakeDb } = require("./support/fake_firestore");
const { checkReceiptDuplicateHandler, deterministicDocId } = require("../receipt_duplicate_check");
const { applyCampaignPrizeClaim } = require("../security_functions")._testing;
const { parseReceiptNumber, receiptIdentities, clearlyDifferent } = require("../receipt_identity");

const FULL = "7366/2/201/211226";
const SHORT = "7366";
const LINES = [{ name: "أ", barcode: "111", price: 200, quantity: 1 }, { name: "ب", barcode: "222", price: 150, quantity: 2 }];
const OTHER = [{ name: "ج", barcode: "333", price: 90, quantity: 1 }, { name: "د", barcode: "444", price: 35, quantity: 3 }];

const row = (branchId, rem = 10) => ({ giftId: "g", name: "هدية", giftType: "voucher", unitValue: 50, branchId, remainingQuantity: rem });
const event = (extra = {}) => ({
  companySlug: "co", eventName: "حملة", isActive: true, balanceMode: "campaign_only", allowMultipleChances: false,
  maxChancesPerReceipt: 1, branchIds: ["chain_201", "chain_305"], allocatedPrizes: [row("chain_201"), row("chain_305")], ...extra,
});
const receipt = (number, extra = {}) => ({
  campaignId: "E", companySlug: "co", submittedByUid: "rep", status: "accepted", is_valid: true, receipt_number: number,
  branch_id: "chain_201", receipt_date: "21/12/2026", chances_earned: 1, game_played: false,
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
    branchId: "chain_201", receiptDate: "21/12/2026", companyTotal: 500, lines: LINES, ...extra,
  },
});
const claim = (db, number, { eventId = "E", ...extra } = {}) => applyCampaignPrizeClaim(db, {
  eventId, receiptId: idOf(number, eventId), actor: { anonymous: true, uid: "rep" },
  decrements: [{ prizeIdentifier: "g", branchId: "chain_201", count: 1 }], receiptPatch: { game_played: true }, ...extra,
});
const stock = (db, i = 0, e = "E") => db.store.get(`events/${e}`).allocatedPrizes[i].remainingQuantity;
const refused = (err) => {
  assert.strictEqual(err.code, "failed-precondition", err.stack);
  assert.strictEqual(err.details.reason, "duplicate_receipt");
  return true;
};

test("receipt number shapes", () => {
  assert.deepStrictEqual(parseReceiptNumber("٧٣٦٦/٢/٢٠١/٢١١٢٢٦"), { kind: "full", trans: "7366", pos: "2", store: "201", day: 20261221 });
  assert.deepStrictEqual(parseReceiptNumber("0018"), { kind: "short", trans: "18" });
  assert.deepStrictEqual(parseReceiptNumber("64/6/241"), { kind: "partial", trans: "64", pos: "6", store: "241" });
  for (const n of ["", null, "TP0001000420897", "07611-019260005484", "1200010004208", "18/1/250/991399", "1/2/3/4/5"]) {
    assert.strictEqual(parseReceiptNumber(n), null, String(n));
  }
});

for (const [first, second] of [[FULL, SHORT], [SHORT, FULL], [FULL, "7366/2/201"], ["7366/2/201", FULL], ["7366/2/201", SHORT], [SHORT, "7366/2/201"]]) {
  // A short number does not look up partial ones by id (cost); the claim does refuse it.
  if (first !== "7366/2/201" || second !== SHORT) test(`${second} after ${first}: the check refuses it, played or not`, async () => {
    for (const extra of [{}, { game_played: true, claimed_gifts: [{ giftId: "g" }] }]) {
      const r = await check(setup([receipt(first, extra)]), second);
      assert.strictEqual(r.duplicate, true);
      assert.strictEqual(r.locked, true);
      assert.notStrictEqual(r.resumable, true);
    }
  });

  test(`${second} after ${first}: both saved, only one claim takes stock`, async () => {
    const db = setup([receipt(first), receipt(second)]);
    await claim(db, first);
    const before = JSON.stringify([...db.store]);
    await assert.rejects(claim(db, second), refused);
    assert.strictEqual(JSON.stringify([...db.store]), before, "a refused claim writes nothing");
    assert.strictEqual(stock(db), 9);
  });

  if (first !== "7366/2/201" || second !== SHORT) test(`${second} after ${first} was claimed before the locks existed: refused`, async () => {
    const db = setup([receipt(first, { game_played: true, claimedAt: new Date() }), receipt(second)]);
    await assert.rejects(claim(db, second), refused);
    assert.strictEqual(stock(db), 10);
  });
}

for (const [name, first, second, hints] of [
  // With the same lines too they are one paper: tag225_misread_twin.test.js.
  ["another till, both full", receipt("18/1/201/211226", { extracted_products: OTHER }), receipt("18/13/201/211226"), {}],
  ["another branch", receipt("7366/2/305/211226", { branch_id: "chain_305", extracted_products: OTHER }), receipt(SHORT), {}],
  ["another day", receipt("7366/2/201/201226", { receipt_date: "20/12/2026" }), receipt(SHORT), {}],
  ["short, another day", receipt(SHORT, { receipt_date: "20/12/2026" }), receipt(FULL), {}],
  ["another trans", receipt("736/2/201/211226"), receipt(SHORT), {}],
  ["other till read short, different paper", receipt("7366/9/201/211226", { target_company_total: 195, extracted_products: OTHER }), receipt(SHORT), {}],
  ["short was another paper", receipt(SHORT, { target_company_total: 195, extracted_products: OTHER }), receipt(FULL), {}],
  ["no certain branch", receipt(FULL), receipt(SHORT, { branch_id: "" }), { branchId: "" }],
  ["no readable date", receipt(FULL), receipt(SHORT, { receipt_date: "" }), { receiptDate: "" }],
  ["rejected before", receipt(FULL, { status: "rejected", is_valid: false }), receipt(SHORT), {}],
  ["another chain's number", receipt("TP0001000420897"), receipt("420897"), {}],
]) {
  test(`allowed: ${name}`, async () => {
    const r = await check(setup([first]), second.receipt_number, hints);
    assert.strictEqual(r.duplicate, false);
    const db = setup([first, second]);
    if (first.status === "accepted") await claim(db, first.receipt_number);
    const before = stock(db);
    await claim(db, second.receipt_number);
    assert.strictEqual(stock(db), before - 1);
  });
}

test("same trans in another campaign is allowed", async () => {
  const events = { E: event(), F: event() };
  const f = receipt(FULL, { campaignId: "F" });
  assert.strictEqual((await check(setup([f], events), SHORT)).duplicate, false);
  const db = setup([f, receipt(SHORT)], events);
  await claim(db, FULL, { eventId: "F" });
  await claim(db, SHORT);
  assert.strictEqual(stock(db), 9);
});

test("a different company total with the same lines is still the same paper", async () => {
  const db = setup([receipt(FULL)]);
  assert.strictEqual((await check(db, SHORT, { companyTotal: 350 })).duplicate, true);
  assert.strictEqual(clearlyDifferent({ target_company_total: 1 }, { target_company_total: 900 }), false, "no lines: not different");
});

test("later rounds of the same receipt are not refused by their own lock", async () => {
  const db = setup([receipt(FULL, { chances_earned: 3 }), receipt(SHORT, { chances_earned: 3 })],
    { E: event({ allowMultipleChances: true, maxChancesPerReceipt: 3 }) });
  for (let i = 0; i < 3; i++) await claim(db, FULL);
  await assert.rejects(claim(db, SHORT), refused);
  assert.strictEqual(stock(db), 7);
});

test("old app: no branch, date or lines sent", async () => {
  const none = { branchId: undefined, receiptDate: undefined, companyTotal: undefined, lines: undefined };
  assert.strictEqual((await check(setup([receipt(SHORT)]), FULL, none)).duplicate, true, "a full number carries its own branch and day");
  const db = setup([receipt(FULL), receipt(SHORT)]);
  assert.strictEqual((await check(db, "9999", none)).duplicate, false);
  await claim(db, FULL);
  await assert.rejects(claim(db, SHORT), refused);
  assert.strictEqual(stock(db), 9);
});

test("malformed hints are dropped, not refused", async () => {
  const r = await check(setup([]), SHORT, { branchId: 5, receiptDate: {}, companyTotal: "x", lines: [null, 3] });
  assert.strictEqual(r.duplicate, false);
});

test("TAG-163: the rep's own unplayed receipt resumes under its saved number", async () => {
  const r = await check(setup([receipt(FULL, { chances_earned: 2 })]), SHORT, {}, "rep");
  assert.strictEqual(r.resumable, true);
  assert.strictEqual(r.receiptId, idOf(FULL));
  assert.strictEqual(r.resume.chancesEarned, 2);
  const other = await check(setup([receipt(FULL, { chances_earned: 2 })]), SHORT, {}, "rep2");
  assert.notStrictEqual(other.resumable, true);
});

test("combined upload: one component is the other form of a paid receipt", async () => {
  const combined = `${SHORT} + 90/1/201/211226`;
  assert.strictEqual((await check(setup([receipt(FULL)]), combined)).duplicate, true);
  const db = setup([receipt(combined), receipt(FULL)]);
  await claim(db, combined);
  await assert.rejects(claim(db, FULL), refused);
  assert.strictEqual((await check(db, "90", {})).duplicate, true, "found through the claim lock");
  assert.strictEqual(stock(db), 9);
});

test("«كل العروض»: checked on the company's active campaigns", async () => {
  const db = setup([receipt(FULL, { campaignId: "F" })], { E: event(), F: event() });
  assert.strictEqual((await check(db, SHORT, { campaignId: null, isMultiScan: true })).duplicate, true);
});

test("staff are refused too (TAG-207), and nothing is deducted or locked", async () => {
  const db = setup([receipt(FULL), receipt(SHORT)]);
  await claim(db, FULL);
  await assert.rejects(claim(db, SHORT, { actor: { staff: true, uid: "admin" } }), refused);
  assert.strictEqual(stock(db), 9);
  assert.deepStrictEqual(Object.keys(db.store.get("receipt_claim_locks/E_chain_201_20261221_7366").receipts), [idOf(FULL)]);
});

test("a lock whose receipt was deleted does not refuse", async () => {
  const db = setup([receipt(FULL), receipt(SHORT)]);
  await claim(db, FULL);
  db.store.delete(`receipts_transactions/${idOf(FULL)}`);
  await claim(db, SHORT);
  assert.strictEqual(stock(db), 8);
});

test("ambiguous day/month: the day inside the campaign is used", () => {
  const ts = (s) => ({ toMillis: () => Date.parse(s) });
  const e = event({ startDate: ts("2026-12-01T00:00:00Z"), endDate: ts("2026-12-31T00:00:00Z") });
  const day = (receiptDate) => receiptIdentities({ event: e, campaignId: "E", numbers: [SHORT], branchId: "chain_201", receiptDate }).map((i) => i.day);
  assert.deepStrictEqual(day("05/12/2026"), [20261205]);
  assert.deepStrictEqual(day("12/05/2026"), [20261205]);
  assert.deepStrictEqual(day("21/12/2025"), [20261221], "misread year, same rule as the claim");
  assert.deepStrictEqual(day("01/02/2027"), []);
});

for (const [first, second] of [[FULL, SHORT], [SHORT, FULL]]) {
  test(`cropped photo (1 of 3 lines, lower total): ${second} after ${first} is refused`, async () => {
    const three = [...LINES, { name: "هـ", barcode: "555", price: 60, quantity: 1 }];
    const whole = receipt(first, { target_company_total: 560, extracted_products: three });
    const cropped = receipt(second, { target_company_total: 200, extracted_products: [LINES[0]] });
    assert.strictEqual((await check(setup([whole]), second, { companyTotal: 200, lines: [LINES[0]] })).locked, true);
    const db = setup([whole, cropped]);
    await claim(db, first);
    await assert.rejects(claim(db, second), refused);
    assert.strictEqual(stock(db), 9);
  });
}

test("two different papers share a lock, and each still refuses its own second number", async () => {
  // Till 9 (OTHER) and a short read of till 2 (LINES) both print trans 7366.
  const till9 = receipt("7366/9/201/211226", { target_company_total: 195, extracted_products: OTHER });
  const db = setup([till9, receipt(SHORT), receipt(FULL)]);
  await claim(db, till9.receipt_number);
  await claim(db, SHORT);
  const lock = db.store.get("receipt_claim_locks/E_chain_201_20261221_7366");
  assert.strictEqual(Object.keys(lock.receipts).length, 2, "the first paper stays in the lock");
  await assert.rejects(claim(db, FULL), refused);
  assert.strictEqual((await check(db, SHORT, { companyTotal: 195, lines: OTHER })).duplicate, true);
  assert.strictEqual(stock(db), 8);
});

/** Counts the documents read through getAll while `fn` runs. */
async function readsOf(db, fn) {
  let reads = 0;
  const getAll = db.getAll;
  db.getAll = (...refs) => { reads += refs.length; return getAll(...refs); };
  const run = db.runTransaction;
  db.runTransaction = (f) => run((tx) => {
    const txGetAll = tx.getAll;
    return f(Object.assign(tx, { getAll: (...refs) => { reads += refs.length; return txGetAll(...refs); } }));
  });
  await fn();
  return reads;
}
const COMBINED = Array.from({ length: 10 }, (_, i) => String(7001 + i)).join(" + ");

test("reads: one receipt", async () => {
  assert.strictEqual(await readsOf2(FULL), 1 + 3, "full: lock, short, partial, read backwards");
  assert.strictEqual(await readsOf2(SHORT), 1 + 60, "short: lock and one id per till");
  assert.strictEqual(await readsOf2(SHORT, { exactDocId: true }), 0, "the second look does not search again");
  const db = setup([receipt(SHORT)]);
  assert.strictEqual(await readsOf(db, () => claim(db, SHORT)), 1 + 60, "claim");
});
async function readsOf2(number, extra) {
  const db = setup([]);
  return readsOf(db, () => check(db, number, extra));
}

test("reads: a combined upload of 10 short numbers is capped", async () => {
  assert.strictEqual(await readsOf2(COMBINED), 10 + 300);
  const db = setup([receipt(COMBINED)]);
  assert.strictEqual(await readsOf(db, () => claim(db, COMBINED)), 10 + 300);
});

test("reads: «كل العروض» with 12 campaigns is capped and skips other branches", async () => {
  const events = (n, extra) => Object.fromEntries(Array.from({ length: n }, (_, i) => [`E${i}`, event(extra)]));
  const multi = { campaignId: null, isMultiScan: true };
  const run = (ev, number) => { const db = setup([], ev); return readsOf(db, () => check(db, number, multi)); };
  assert.strictEqual(await run(events(12), SHORT), 10 * (1 + 60));
  assert.strictEqual(await run(events(12), COMBINED), 10 * (10 + 60));
  const elsewhere = { branchIds: ["chain_305"], allocatedPrizes: [row("chain_305")] };
  assert.strictEqual(await run({ ...events(9, elsewhere), F: event() }, SHORT), 1 + 60);
  assert.strictEqual(await run(events(2, { ...elsewhere, isAllBranches: true }), SHORT), 2 * (1 + 60), "all branches: not skipped");
});
