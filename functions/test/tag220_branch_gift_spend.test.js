// TAG-220: who may read a branch's spent gifts, what counts, and on which day.
const test = require("node:test");
const assert = require("node:assert/strict");
const { branchGiftSpendHandler, _test } = require("../branch_gift_spend");

const { cairoDayRange, SpendCounter, giftsOf } = _test;
const iso = (ms) => new Date(ms).toISOString();
const at = (text) => ({ toMillis: () => Date.parse(text) });

test("a day is Cairo midnight to midnight, in winter and across the summer time change", () => {
  const day = (d) => { const r = cairoDayRange(d); return [iso(r.fromMs), iso(r.toMs)]; };
  assert.deepEqual(day("2026-12-26"), ["2026-12-25T22:00:00.000Z", "2026-12-26T22:00:00.000Z"]);
  assert.deepEqual(day("2026-07-10"), ["2026-07-09T21:00:00.000Z", "2026-07-10T21:00:00.000Z"]);
  for (const bad of ["2026-02-30", "26/12/2026", "2026-13-01", "today"]) assert.equal(cairoDayRange(bad), null);
});

test("gifts come from claimed_gifts, else from the won list of a played receipt", () => {
  assert.deepEqual(giftsOf({ claimed_gifts: [{ gift_id: "g", gift_name: "كوب", quantity: 2 }], prizes_won: ["كوب", "كوب"] }),
    [{ giftId: "g", name: "كوب", quantity: 2, isVoucher: false, unitValue: 0 }]);
  assert.deepEqual(giftsOf({ game_played: true, prizes_won: ["كوب", "لم يفز"] }).map((g) => g.name), ["كوب"]);
  assert.deepEqual(giftsOf({ game_played: true, prize_won: "كوب" }).map((g) => g.quantity), [1]);
  assert.deepEqual(giftsOf({ game_played: false, prize_won: "كوب" }), []);
});

test("the claim decides the day, refused receipts and other branches are left out, nothing counts twice", () => {
  const c = new SpendCounter(cairoDayRange("2026-12-26"), ["b_1"]);
  const gift = [{ giftId: "g", giftName: "كوب", quantity: 1 }];
  const add = (id, d) => c.add(id, { status: "accepted", branch_id: "b_1", claimed_gifts: gift, ...d });
  add("same", { timestamp: at("2026-12-26T10:00:00Z") });
  add("same", { timestamp: at("2026-12-26T10:00:00Z") });
  add("scanned before midnight, claimed after", { timestamp: at("2026-12-25T21:50:00Z"), claimedAt: at("2026-12-25T22:05:00Z") });
  add("claimed the next day", { timestamp: at("2026-12-26T21:50:00Z"), claimedAt: at("2026-12-26T22:05:00Z") });
  add("refused", { timestamp: at("2026-12-26T10:00:00Z"), status: "rejected" });
  add("other branch, same name", { timestamp: at("2026-12-26T10:00:00Z"), branch_id: "b_2" });
  add("whatsapp", { timestamp: at("2026-12-26T10:00:00Z"), status: undefined, is_valid: true });
  add("not played yet", { timestamp: at("2026-12-26T10:00:00Z"), claimed_gifts: undefined });
  assert.deepEqual(c.result(), {
    invoices: 4, gifts: [{ giftId: "g", name: "كوب", quantity: 3, isVoucher: false, unitValue: 0 }],
  });
});

function fakeDb(event) {
  const query = { where: () => query, orderBy: () => query, select: () => query, limit: () => query, get: async () => ({ docs: [] }) };
  return {
    collection: (name) => (name === "events" || name === "rateLimits" ? { doc: () => ({}) } : query),
    getAll: async (ev, ...counters) => [{ exists: !!event, data: () => event }, ...counters.slice(0, -1).map(() => ({ exists: false }))],
    batch: () => ({ set() {}, commit: async () => {} }),
  };
}

test("reps read open campaigns, a portal its own company and campaign, staff any", async () => {
  const open = { isActive: true, companySlug: "co", branchNames: ["فرع نيس2"], branchIds: ["b_1"] };
  const call = (event, token, data = {}, extra = {}) => branchGiftSpendHandler(fakeDb(event), {
    app: {}, auth: { uid: "u", token }, rawRequest: { headers: {} }, data: { campaignId: "e1", day: "2026-12-26", ...data }, ...extra,
  });
  const ok = (p) => p.then((r) => assert.deepEqual(r, { invoices: 0, gifts: [] }));
  const refused = (p, code) => assert.rejects(p, (e) => e.code === code);
  const partner = (over) => ({ role: "partner", companySlug: "co", ...over });

  await ok(call(open, {}));
  await ok(call(open, {}, { branchName: "فرع نيس2" }));
  await refused(call({ ...open, isActive: false }, {}), "permission-denied");
  await refused(call({ ...open, isPromoterActive: false }, {}), "permission-denied");
  await refused(call(open, {}, { branchName: "فرع نيس" }), "permission-denied");

  await ok(call({ ...open, isActive: false }, partner()));
  await ok(call(open, partner({ lockedEventId: "e1" })));
  await refused(call(open, partner({ lockedEventId: "e2" })), "permission-denied");
  await refused(call(open, partner({ companySlug: "other" })), "permission-denied");
  await refused(call({ ...open, companySlug: "" }, partner({ companySlug: "" })), "permission-denied");
  await ok(call({ ...open, isActive: false }, { role: "admin" }));

  await refused(call(null, {}), "not-found");
  await refused(call(open, {}, { day: "2026-02-30" }), "invalid-argument");
  await refused(call(open, {}, { campaignId: "a/b" }), "invalid-argument");
  await refused(call(open, {}, {}, { app: undefined }), "failed-precondition");
  await refused(call(open, {}, {}, { auth: undefined }), "unauthenticated");
});
