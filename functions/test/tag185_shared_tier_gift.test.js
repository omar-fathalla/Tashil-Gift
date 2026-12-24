"use strict";

// TAG-185: a gift two tiers share is counted once, the won list keeps the
// stock row's own name, and a receipt with no open tier is not spun again.
const test = require("node:test");
const assert = require("node:assert/strict");
const { applyCampaignPrizeClaim, playableChances, WHEEL_PICK_SENTINEL } =
  require("../security_functions")._testing;

const row = (giftId, rem, extra = {}) => Object.assign({
  giftId, name: `هدية ${giftId}`, giftType: "product", unitValue: 0,
  branchId: "b1", branchName: "فرع b1", allocatedQuantity: 50, remainingQuantity: rem,
}, extra);
const gift = (giftId, extra = {}) => Object.assign({ giftId, giftName: `هدية ${giftId}`, quantity: 1 }, extra);
const rule = (id, minSpend, gifts, extra = {}) => Object.assign({
  id, conditionType: "by_spend", minSpend, selectedBarcodes: ["111"], linkedGifts: gifts.map((g) => (typeof g === "string" ? gift(g) : g)),
}, extra);
const tiers = () => [rule("low", 200, ["cup"]), rule("high", 1000, ["gold"])];
const line = (total, extra = {}) => Object.assign({ name: "صنف الحملة", barcode: "111", price: total, quantity: 1, isTargetCompany: true }, extra);

function fakeDb(event, receipt, more = {}) {
  const docs = Object.assign({
    "events/E": Object.assign({ isActive: true, companySlug: "c", promotionalRules: tiers() }, event),
    "receipts_transactions/r1": Object.assign({ campaignId: "E", submittedByUid: "u1", branch_id: "b1" }, receipt),
  }, more);
  const store = new Map(Object.entries(docs).map(([k, v]) => [k, JSON.parse(JSON.stringify(v))]));
  let wrote = false;
  const ref = (path) => ({ path, id: path.split("/").pop(), collection: (n) => collection(`${path}/${n}`) });
  const snapOf = (r) => ({ exists: store.has(r.path), data: () => store.get(r.path), id: r.id, ref: r });
  const collection = (name) => {
    const filters = [];
    const q = {
      doc: (id) => ref(`${name}/${id}`),
      where: (f, op, v) => { filters.push([f, v]); return q; },
      _run: () => [...store.keys()].filter((k) => k.startsWith(`${name}/`) && !k.slice(name.length + 1).includes("/"))
        .map((k) => snapOf(ref(k))).filter((s) => filters.every(([f, v]) => s.data()[f] === v)),
    };
    return q;
  };
  return {
    store, collection,
    receipt: () => store.get("receipts_transactions/r1"),
    left: (id) => store.get("events/E").allocatedPrizes.find((p) => p.giftId === id).remainingQuantity,
    runTransaction: async (fn) => {
      wrote = false;
      return fn({
        get: async (r) => {
          assert.equal(wrote, false, "Firestore refuses a read after a write");
          return r._run ? { docs: r._run() } : snapOf(r);
        },
        update: (r, data) => { wrote = true; store.set(r.path, Object.assign({}, store.get(r.path), data)); },
        set: (r, data) => { wrote = true; store.set(r.path, Object.assign({}, store.get(r.path) || {}, data)); },
      });
    },
  };
}
const everyGift = ["هدية cup", "هدية gold"];
const spin = (db, { candidates = everyGift, at = 0, actor = { anonymous: true, uid: "u1" }, patch = {} } = {}) =>
  applyCampaignPrizeClaim(db, {
    eventId: "E", receiptId: "r1", actor, receiptPatch: patch, randomIndex: () => at,
    decrements: [{ prizeIdentifier: WHEEL_PICK_SENTINEL, wheelPick: true, branchId: "b1", candidates, count: 1, gameType: "wheel" }],
  });
const stock = (cup, gold) => [row("cup", cup), row("gold", gold)];
const receiptOf = (total, chances, extra = {}) =>
  Object.assign({ extracted_products: [line(total)], chances_earned: chances }, extra);

test("playable chances: a shared row counts once, and a chance moves to make room", () => {
  const count = (slots, units) => playableChances(slots, new Map(Object.entries(units)));
  assert.equal(count([["cup"], ["cup"]], { cup: 1 }), 1);
  assert.equal(count([["cup", "gold"], ["cup"]], { cup: 1, gold: 1 }), 2);
  assert.equal(count([["a", "b"], ["b", "c"], ["a"], ["b"]], { a: 1, b: 1, c: 1 }), 3);
  assert.equal(count([["a"], ["a"], ["a"]], { a: 2 }), 2);
  assert.equal(count([[], ["a"]], { a: 0 }), 0);
});

test("two tiers sharing one last cup leave no open chance after it is won", async () => {
  const rules = [rule("low", 200, ["cup"]), rule("high", 1000, ["cup"])];
  const db = fakeDb({ allocatedPrizes: [row("cup", 1)], promotionalRules: rules }, receiptOf(1200, 2));
  assert.deepEqual((await spin(db)).wheelPick, { label: "هدية cup", giftName: "هدية cup", giftId: "cup", remainingChances: 0 });
  assert.equal(db.receipt().remaining_chances, 0);
});

test("a chance stays open when the higher tier can move to its other gift", async () => {
  const rules = [rule("low", 200, ["cup"]), rule("high", 1000, ["cup", "gold"])];
  const db = fakeDb({ allocatedPrizes: [row("cup", 1), row("gold", 2)], promotionalRules: rules, allowMultipleChances: true }, receiptOf(2200, 3));
  const out = await spin(db, { at: 1 });
  assert.deepEqual([out.wheelPick.giftId, out.wheelPick.remainingChances], ["gold", 2]);
});

test("the won list keeps the stock row's name, not the text the device sent", async () => {
  const rows = [row("cup", 5, { name: "كوب حراري" }), row("gold", 5)];
  const db = fakeDb({ allocatedPrizes: rows }, receiptOf(250, 1));
  await spin(db, { candidates: ["كوب"] });
  assert.deepEqual(db.receipt().prizes_won, ["كوب حراري"]);
  assert.equal(db.receipt().prize_won, "كوب حراري");
});

test("no open tier: refused as already claimed, staff still get the last tier", async () => {
  const played = () => receiptOf(250, 1, {
    game_played: true, remaining_chances: 1, claimed_gifts: [{ giftId: "cup", giftName: "هدية cup", quantity: 1 }],
  });
  // Two pieces per offer, so the unit cap alone would still let a second spin in.
  const rules = [rule("low", 200, [gift("cup", { quantity: 2 })]), rule("high", 1000, ["gold"])];
  const event = { allocatedPrizes: [row("cup", 5), row("gold", 5)], promotionalRules: rules };
  const db = fakeDb(event, played());
  await assert.rejects(spin(db), (e) => e.code === "failed-precondition" && e.details.reason === "already_claimed");
  assert.equal(db.left("cup"), 5);
  const staff = fakeDb(event, played());
  assert.equal((await spin(staff, { actor: { staff: true, uid: "admin" } })).wheelPick.giftId, "cup");
});
