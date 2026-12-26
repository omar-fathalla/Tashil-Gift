// TAG-211: a receipt that earned two gifts and played one can go on with the
// second from the same device until the campaign closes.
const test = require("node:test");
const assert = require("node:assert/strict");
const { applyCampaignPrizeClaim, WHEEL_PICK_SENTINEL } = require("../security_functions")._testing;
const { checkReceiptDuplicateHandler, deterministicDocId, partialResumeInfo } = require("../receipt_duplicate_check");

const row = (giftId, rem) => ({
  giftId, name: `هدية ${giftId}`, giftType: "product", unitValue: 0,
  branchId: "b1", branchName: "فرع b1", allocatedQuantity: 50, remainingQuantity: rem,
});

function fakeDb(docs) {
  const store = new Map(Object.entries(docs).map(([k, v]) => [k, JSON.parse(JSON.stringify(v))]));
  const ref = (path) => ({
    path, id: path.split("/").pop(),
    collection: (name) => collection(`${path}/${name}`),
    set: async () => { shards.push(path); },
  });
  const snapOf = (r) => ({ exists: store.has(r.path), data: () => store.get(r.path), id: r.id, ref: r });
  const collection = (name) => {
    const q = { doc: (id) => ref(`${name}/${id}`), where: () => q, limit: () => q, _query: true };
    return q;
  };
  const writes = [];
  const shards = [];
  let queue = Promise.resolve();
  return {
    store, writes, shards, collection,
    // One transaction at a time, like Firestore's retries end up.
    runTransaction: (fn) => {
      const run = queue.then(() => fn({
        get: async (r) => (r._query ? { docs: [] } : snapOf(r)),
        update: (r, data) => { writes.push(r.path); store.set(r.path, Object.assign({}, store.get(r.path), data)); },
        set: (r, data) => { writes.push(r.path); store.set(r.path, Object.assign({}, store.get(r.path) || {}, data)); },
      }));
      queue = run.catch(() => {});
      return run;
    },
  };
}

const anon = { anonymous: true, uid: "u1" };
const staff = { staff: true, uid: "admin" };
const dbWith = (receipt = {}, event = {}) => fakeDb({
  "events/E": Object.assign({ companySlug: "c", isActive: true, allowMultipleChances: true, allocatedPrizes: [row("gold", 5), row("cup", 5)] }, event),
  "receipts_transactions/r1": Object.assign({ campaignId: "E", submittedByUid: "u1", branch_id: "b1", chances_earned: 2 }, receipt),
});
const spin = (db, spinIndex, { actor = anon, pick = 0, eventId = "E" } = {}) => applyCampaignPrizeClaim(db, {
  eventId, receiptId: "r1", actor, randomIndex: () => pick,
  decrements: [Object.assign(
    { prizeIdentifier: WHEEL_PICK_SENTINEL, wheelPick: true, branchId: "b1", candidates: ["هدية gold", "هدية cup"], count: 1, gameType: "wheel" },
    spinIndex === undefined ? {} : { spinIndex })],
});
const stock = (db) => db.store.get("events/E").allocatedPrizes.map((p) => p.remainingQuantity);

const event = { isActive: true };
const half = (over = {}) => Object.assign({
  status: "accepted", is_valid: true, submittedByUid: "u1", chances_earned: 2, remaining_chances: 1,
  game_played: true, game_type: "wheel", claimedAt: "t", prizes_won: ["هدية gold"],
  claimed_gifts: [{ giftId: "gold", giftName: "هدية gold", quantity: 1 }],
  branch_id: "b1", canonical_branch: "فرع b1", customerPhone: "01000000111",
}, over);
const info = (over, opts = {}) => partialResumeInfo(half(over), Object.assign({ uid: "u1", isMultiScan: false, event }, opts));

test("one of two played: one left, with the won gift and no full phone", () => {
  assert.deepEqual(info(), {
    chancesLeft: 1, giftsWon: ["هدية gold"], branchId: "b1", branchName: "فرع b1", phoneTail: "111",
  });
});
test("no time limit while the campaign is open", () => {
  assert.equal(info({ timestamp: new Date(Date.now() - 20 * 86400000) }).chancesLeft, 1);
});
test("never more than earned minus given", () => {
  assert.equal(info({ remaining_chances: 5 }).chancesLeft, 1);
});

for (const [name, over, opts] of [
  ["another device", {}, { uid: "u2" }],
  ["no caller", {}, { uid: "" }],
  ["all offers mode", {}, { isMultiScan: true }],
  ["campaign closed", {}, { event: { isActive: false } }],
  ["rep page closed", {}, { event: { isActive: true, isPromoterActive: false } }],
  ["campaign unknown", {}, { event: null }],
  ["rejected", { status: "rejected" }, {}],
  ["invalid", { is_valid: false }, {}],
  ["not played yet", { game_played: false }, {}],
  ["chances closed by the server", { remaining_chances: 0 }, {}],
  ["remaining chances missing", { remaining_chances: undefined }, {}],
  ["both gifts given", { claimed_gifts: [{ quantity: 1 }, { quantity: 1 }], prizes_won: ["a", "b"] }, {}],
  ["handed over", { claim_status: "handed_over" }, {}],
  ["direct gift", { game_type: "directGift" }, {}],
  ["won list does not match the gifts", { prizes_won: [] }, {}],
]) {
  test(`stays closed: ${name}`, () => assert.equal(info(over, opts), null));
}

const askDb = (db) => {
  const id = deterministicDocId("E", "123");
  return {
    collection: (n) => {
      const c = db.collection(n);
      if (n !== "receipts_transactions" && n !== "events") {
        return Object.assign({}, c, { doc: () => ({ get: async () => ({ exists: false, data: () => ({}) }) }), get: async () => ({ docs: [] }) });
      }
      const q = { where: () => q, limit: () => q, get: async () => ({ docs: [] }) };
      const path = (x) => `${n}/${x === id ? "r1" : x}`;
      return Object.assign(q, { doc: (x) => ({ get: async () => ({ id: x, exists: db.store.has(path(x)), data: () => db.store.get(path(x)) }) }) });
    },
    runTransaction: async (fn) => fn({
      getAll: async (...r) => r.map(() => ({ exists: false, data: () => ({}) })), get: async () => ({ exists: false }), set: () => {},
    }),
  };
};
const ask = (db, uid = "u1") => checkReceiptDuplicateHandler(askDb(db), {
  app: {}, auth: { uid, token: { firebase: { sign_in_provider: "anonymous" } } }, rawRequest: { headers: {} },
  data: { receiptNumber: "123", companySlug: "c", campaignId: "E" },
});

test("the whole trip: spin, leave, ask again, spin the rest, closed", async () => {
  const db = dbWith({ status: "accepted", is_valid: true });
  await spin(db, 0, { pick: 0 });
  db.store.get("receipts_transactions/r1").game_type = "wheel";

  const answer = await ask(db);
  assert.equal(answer.duplicate, true);
  assert.equal(answer.locked, true);
  assert.notEqual(answer.resumable, true, "older pages would replay the first gift");
  assert.equal(answer.receiptId, deterministicDocId("E", "123"));
  assert.equal(answer.partialResume.chancesLeft, 1);
  assert.equal((await ask(db, "u2")).partialResume, undefined);

  // Two tabs press at once: one gift, one deduction.
  const at = answer.partialResume.giftsWon.length;
  const [a, b] = await Promise.all([spin(db, at, { pick: 1 }), spin(db, at, { pick: 0 })]);
  assert.equal(a.wheelPick.label, "هدية cup");
  assert.equal(b.wheelPick.label, "هدية cup");
  assert.equal(b.replayed, true);
  assert.deepEqual(stock(db), [4, 4]);

  assert.equal((await ask(db)).partialResume, undefined);
  await assert.rejects(spin(db, 2));
  assert.deepEqual(stock(db), [4, 4]);
});
