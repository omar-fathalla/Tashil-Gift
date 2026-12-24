"use strict";

// TAG-183: on a campaign with several rules the wheel gives a gift of the
// rule the receipt met, never of another tier. Out of stock = a refusal.
const test = require("node:test");
const assert = require("node:assert/strict");
const { applyCampaignPrizeClaim, NO_BRANCH_STOCK_MESSAGE, WHEEL_PICK_SENTINEL } =
  require("../security_functions")._testing;
const { evaluateClaimEligibility, metRules } = require("../campaign_eligibility");
const parity = require("../../test/fixtures/eligibility_parity.json");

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
const noStock = (e) => e.message === NO_BRANCH_STOCK_MESSAGE && e.details.reason === "no_branch_stock";
const stock = (cup, gold) => [row("cup", cup), row("gold", gold)];
const receiptOf = (total, chances, extra = {}) =>
  Object.assign({ extracted_products: [line(total)], chances_earned: chances }, extra);

test("a 200 receipt never gets the 1000 gift, whatever the device sends", async () => {
  for (const candidates of [everyGift, ["هدية gold"], []]) {
    for (const at of [0, 1]) {
      const db = fakeDb({ allocatedPrizes: stock(5, 5) }, receiptOf(250, 1));
      assert.equal((await spin(db, { candidates, at })).wheelPick.giftId, "cup");
      assert.equal(db.left("gold"), 5);
    }
  }
});

test("a tier out of stock is refused and nothing is taken", async () => {
  const low = fakeDb({ allocatedPrizes: stock(0, 5) }, receiptOf(250, 1));
  await assert.rejects(spin(low), noStock);
  assert.equal(low.left("gold"), 5);
  assert.equal(low.receipt().game_played, undefined);
  const high = fakeDb({ allocatedPrizes: stock(5, 0) }, receiptOf(1100, 1));
  await assert.rejects(spin(high), noStock);
  assert.equal(high.left("cup"), 5);
});

test("1200 = one spin per tier, highest first, and a third spin is refused", async () => {
  const db = fakeDb({ allocatedPrizes: stock(5, 5) }, receiptOf(1200, 2));
  const first = await spin(db);
  assert.deepEqual([first.wheelPick.giftId, first.wheelPick.remainingChances], ["gold", 1]);
  const second = await spin(db);
  assert.deepEqual([second.wheelPick.giftId, second.wheelPick.remainingChances], ["cup", 0]);
  assert.deepEqual(db.receipt().claimed_gifts.map((g) => g.ruleId), ["high", "low"]);
  await assert.rejects(spin(db), /already claimed/);
});

test("2200 with several chances = two from 1000 and one from 200", async () => {
  const db = fakeDb({ allocatedPrizes: stock(5, 5), allowMultipleChances: true }, receiptOf(2200, 3));
  const won = [];
  for (let i = 0; i < 3; i++) won.push((await spin(db)).wheelPick.giftId);
  assert.deepEqual(won, ["gold", "gold", "cup"]);
});

test("1200 with the 1000 tier out of stock = one 200 spin and no open chance", async () => {
  const db = fakeDb({ allocatedPrizes: stock(5, 0) }, receiptOf(1200, 2));
  const out = await spin(db);
  assert.deepEqual([out.wheelPick.giftId, out.wheelPick.remainingChances], ["cup", 0]);
  assert.equal(db.receipt().remaining_chances, 0);
});

test("chances past the units left in the tier are closed too", async () => {
  const db = fakeDb({ allocatedPrizes: stock(0, 2), allowMultipleChances: true }, receiptOf(3000, 3));
  assert.equal((await spin(db)).wheelPick.remainingChances, 1);
  assert.equal((await spin(db)).wheelPick.remainingChances, 0);
});

test("rules without an id are told apart by their place", async () => {
  const rules = tiers().map((r) => Object.assign(r, { id: "" }));
  const db = fakeDb({ allocatedPrizes: stock(5, 5), promotionalRules: rules }, receiptOf(1200, 2));
  assert.equal((await spin(db)).wheelPick.giftId, "gold");
  assert.equal((await spin(db)).wheelPick.giftId, "cup");
  assert.deepEqual(db.receipt().claimed_gifts.map((g) => g.ruleId), ["#1", "#0"]);
});

test("a ruleId from the device is dropped", async () => {
  const db = fakeDb({ allocatedPrizes: stock(5, 5) }, receiptOf(1200, 2));
  const fake = { claimed_gifts: [{ giftId: "gold", giftName: "هدية gold", quantity: 1, ruleId: "low" }] };
  await spin(db, { patch: fake });
  assert.equal(db.receipt().claimed_gifts[0].ruleId, "high");
  assert.equal((await spin(db, { patch: fake })).wheelPick.giftId, "cup");
});

test("a gift recorded before this change uses up its own tier; an unknown one uses the top", async () => {
  const played = (g) => receiptOf(1200, 2, { game_played: true, remaining_chances: 1, claimed_gifts: [g] });
  const cup = fakeDb({ allocatedPrizes: stock(5, 5) }, played({ giftId: "", giftName: "هدية cup", quantity: 1 }));
  assert.equal((await spin(cup)).wheelPick.giftId, "gold");
  const other = fakeDb({ allocatedPrizes: stock(5, 5) }, played({ giftId: "zz", giftName: "هدية قديمة", quantity: 1 }));
  assert.equal((await spin(other)).wheelPick.giftId, "cup");
});

test("names that contain each other stay in their own tier", async () => {
  const rules = [rule("low", 200, [{ giftId: "", giftName: "كوب" }]), rule("high", 1000, [{ giftId: "", giftName: "كوب حراري" }])];
  const rows = [row("", 5, { name: "كوب حراري" }), row("", 5, { name: "كوب" })];
  for (const at of [0, 1]) {
    const db = fakeDb({ allocatedPrizes: rows, promotionalRules: rules }, receiptOf(250, 1));
    assert.equal((await spin(db, { candidates: ["كوب حراري", "كوب"], at })).wheelPick.giftName, "كوب");
  }
});

test("staff: a met tier out of stock is refused; a receipt that met nothing keeps the override", async () => {
  const staff = { staff: true, uid: "admin" };
  await assert.rejects(spin(fakeDb({ allocatedPrizes: stock(0, 5) }, receiptOf(250, 1)), { actor: staff }), noStock);
  const db = fakeDb({ allocatedPrizes: stock(0, 5) }, receiptOf(50, 1));
  assert.equal((await spin(db, { actor: staff })).wheelPick.giftId, "gold");
});

test("a combo rule: the 200 receipt drops the 1000 combo, and nothing else is refused", async () => {
  const combo = (tolerance) => [rule("low", 200, ["cup"]),
    rule("high", 1000, ["gold"], { conditionType: "combo_spend", matchMode: "AND", requiredBrands: ["نستله", "كيت كات"], discountTolerance: tolerance })];
  const other = line(5000, { name: "أرز سائب", barcode: "999", isTargetCompany: false });
  for (const at of [0, 1]) {
    const db = fakeDb({ allocatedPrizes: stock(5, 5), promotionalRules: combo(0) }, { extracted_products: [line(250), other], chances_earned: 1 });
    assert.equal((await spin(db, { at })).wheelPick.giftId, "cup");
  }
  const met = (tolerance, total) => metRules({ event: { promotionalRules: combo(tolerance) }, receipt: receiptOf(total, 1) }).rules.map((r) => r.id);
  assert.deepEqual(met(0, 990), ["low"]);
  assert.deepEqual(met(10, 990), ["low", "high"]);
  assert.deepEqual(met(0, 5000), ["low", "high"]);
});

test("a rule without products is measured on the whole receipt; quantity rules are never dropped", () => {
  const rules = [rule("open", 1000, ["gold"], { selectedBarcodes: [] }), rule("qty", 0, ["cup"], { conditionType: "by_quantity", minQuantity: 9 })];
  const met = (lines) => metRules({ event: { promotionalRules: rules }, receipt: { extracted_products: lines } });
  const other = line(900, { name: "أرز سائب", barcode: "999", isTargetCompany: false });
  assert.deepEqual(met([line(250), other]).rules.map((r) => r.id), ["open", "qty"]);
  assert.deepEqual(met([line(250)]).rules.map((r) => r.id), ["qty"]);
  assert.deepEqual(met([]).rules.map((r) => r.id), ["open", "qty"]);
});

test("an old rule with only linkedGiftId counts as linked", async () => {
  const rules = [Object.assign(rule("low", 200, []), { linkedGiftId: "cup", linkedGiftName: "هدية cup" }), rule("high", 1000, ["gold"])];
  for (const at of [0, 1]) {
    const db = fakeDb({ allocatedPrizes: [...stock(5, 5), row("free", 5)], promotionalRules: rules }, receiptOf(250, 1));
    assert.equal((await spin(db, { at })).wheelPick.giftId, "cup");
  }
});

test("a met rule that links no gift draws only from gifts no rule links", async () => {
  const rules = [rule("low", 200, []), rule("high", 1000, ["gold"])];
  const db = fakeDb({ allocatedPrizes: [...stock(0, 5), row("free", 5)], promotionalRules: rules }, receiptOf(250, 1));
  assert.equal((await spin(db, { at: 1 })).wheelPick.giftId, "free");
  await assert.rejects(spin(fakeDb({ allocatedPrizes: [row("gold", 5)], promotionalRules: rules }, receiptOf(250, 1))), noStock);
});

test("one rule, or rules without gifts: the pick is as before", async () => {
  const one = fakeDb({ allocatedPrizes: stock(0, 5), promotionalRules: [rule("low", 200, ["cup"])] }, receiptOf(250, 1));
  assert.equal((await spin(one)).wheelPick.giftId, "gold");
  assert.equal(one.receipt().claimed_gifts[0].ruleId, undefined);
  const none = fakeDb({ allocatedPrizes: stock(5, 5), promotionalRules: [rule("low", 200, []), rule("high", 1000, [])] }, receiptOf(250, 1));
  assert.equal((await spin(none, { at: 1 })).wheelPick.giftId, "gold");
});

test("every-branch campaign and the shared company pool follow the tier", async () => {
  const general = { branchId: "", branchName: "" };
  const all = fakeDb({ allocatedPrizes: [row("cup", 5, general), row("gold", 5, general)] }, receiptOf(250, 1));
  assert.equal((await spin(all, { at: 1 })).wheelPick.giftId, "cup");
  const sibling = { isActive: true, companySlug: "c", allocatedPrizes: [row("", 1, Object.assign({ name: "هدية cup" }, general))] };
  const pooled = fakeDb({ allocatedPrizes: [row("gold", 1, general)], allowMultipleChances: true }, receiptOf(1200, 2), { "events/S": sibling });
  assert.equal((await spin(pooled)).wheelPick.giftId, "gold");
  const second = await spin(pooled);
  assert.equal(second.wheelPick.giftName, "هدية cup");
  assert.equal(pooled.store.get("events/S").allocatedPrizes[0].remainingQuantity, 0);
});

test("the number of chances is the same as the slots on every parity case", () => {
  let checked = 0;
  const now = Date.UTC(2026, 10, 28, 10, 0, 0);
  for (const c of parity.cases) {
    const event = Object.assign({ isActive: true, allowMultipleChances: false, spendLadderMode: "exclusive" }, c.event);
    const receipt = { extracted_products: c.receipt, receipt_date: "2026-11-28", timestamp: now };
    const verdict = evaluateClaimEligibility({ event, receipt, nowMs: now });
    const { slots } = metRules({ event, receipt });
    if (!verdict.ok || !slots) continue;
    assert.equal(slots.length, verdict.serverUnits, c.name);
    checked++;
  }
  assert.ok(checked > 0, "no parity case was compared");
});
