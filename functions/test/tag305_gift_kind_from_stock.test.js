// TAG-305: a claimed gift is recorded as the stock row says (voucher or not,
// and its value), whatever the device guessed from the name.
const test = require("node:test");
const assert = require("node:assert/strict");
const { applyCampaignPrizeClaim, WHEEL_PICK_SENTINEL } = require("../security_functions")._testing;
const { giftsOf } = require("../daily_summary");

const row = (giftId, name, extra = {}) => ({
  giftId, name, giftType: "product", unitValue: 0,
  branchId: "b1", branchName: "فرع b1", allocatedQuantity: 9, remainingQuantity: 9, ...extra,
});
const CARD = row("card", "كارت 100", { giftType: "voucher", unitValue: 100 });
const MUG = row("mug", "مج");

function fakeDb(docs) {
  const store = new Map(Object.entries(docs).map(([k, v]) => [k, JSON.parse(JSON.stringify(v))]));
  const ref = (path) => ({
    path, id: path.split("/").pop(), collection: (name) => collection(`${path}/${name}`), set: async () => {},
  });
  const collection = (name) => {
    const q = { doc: (id) => ref(`${name}/${id}`), where: () => q, limit: () => q, _query: true };
    return q;
  };
  const write = (r, data) => store.set(r.path, { ...store.get(r.path), ...data });
  return {
    store, collection,
    runTransaction: (fn) => fn({
      get: async (r) => (r._query ? { docs: [] } : { exists: store.has(r.path), data: () => store.get(r.path), id: r.id, ref: r }),
      update: write, set: write,
    }),
  };
}
const dbWith = (rows, chances = 1) => fakeDb({
  "events/E": { companySlug: "c", isActive: true, allowMultipleChances: true, allocatedPrizes: rows },
  "receipts_transactions/r1": { campaignId: "E", submittedByUid: "u1", branch_id: "b1", chances_earned: chances },
});
const claim = async (db, decrement, gifts, remaining = 0) => {
  const out = await applyCampaignPrizeClaim(db, {
    eventId: "E", receiptId: "r1", actor: { anonymous: true, uid: "u1" }, randomIndex: () => 0,
    decrements: [{ branchId: "b1", count: 1, ...decrement }],
    receiptPatch: { game_played: true, remaining_chances: remaining, ...(gifts ? { claimed_gifts: gifts } : {}) },
  });
  return { out, gifts: db.store.get("receipts_transactions/r1").claimed_gifts };
};
const sent = (giftId, giftName, extra = {}) => ({ giftId, giftName, quantity: 1, unitValue: 0, isVoucher: false, ...extra });
const brief = (gifts) => gifts.map((g) => [g.giftId, g.isVoucher, g.unitValue, g.quantity]);

// What each game sends today for a card whose name has no known word.
const games = {
  scratch: [{ prizeIdentifier: "كارت 100", gameType: "scratch" }, [sent("", "كارت 100")]],
  "choose gift": [{ prizeIdentifier: "card", gameType: "chooseGift", unitValue: 100 }, [sent("card", "كارت 100", { unitValue: 100 })]],
  "direct gift": [{ prizeIdentifier: "card", gameType: "directGift", unitValue: 100, isVoucher: true }, [sent("card", "كارت 100", { unitValue: 100, isVoucher: true })]],
  wheel: [{ prizeIdentifier: WHEEL_PICK_SENTINEL, wheelPick: true, candidates: ["كارت 100"], gameType: "wheel" }, undefined],
};
for (const [name, [decrement, gifts]] of Object.entries(games)) {
  test(`${name}: the card is a 100 EGP voucher, and the daily summary counts it`, async () => {
    const db = dbWith([CARD, MUG]);
    const saved = (await claim(db, decrement, gifts)).gifts;
    assert.deepEqual(brief(saved), [["card", true, 100, 1]]);
    assert.deepEqual(giftsOf({ claimed_gifts: saved }).map((g) => [g.type, g.totalValue]), [["voucher", 100]]);
    assert.deepEqual(db.store.get("events/E").allocatedPrizes.map((r) => r.remainingQuantity), [8, 9]);
  });
}

test("a gift the client did not describe is recorded from the row too", async () => {
  const saved = (await claim(dbWith([CARD]), { prizeIdentifier: "card", unitValue: 5 })).gifts;
  assert.deepEqual(brief(saved), [["card", true, 100, 1]]);
});

test("a product stays a product, even with a voucher word in its name", async () => {
  const mug = await claim(dbWith([CARD, MUG]), { prizeIdentifier: "مج" }, [sent("", "مج")]);
  assert.deepEqual(brief(mug.gifts), [["mug", false, 0, 1]]);
  const named = row("box", "علبة قسيمة");
  const box = await claim(dbWith([named]), { prizeIdentifier: "علبة قسيمة" }, [sent("", "علبة قسيمة", { isVoucher: true })]);
  assert.deepEqual(brief(box.gifts), [["box", false, 0, 1]]);
});

test("a row without a type: by its value and name, else as the device sent it", async () => {
  const old = row("v", "قسيمة شراء", { giftType: undefined, unitValue: 50 });
  assert.deepEqual(brief((await claim(dbWith([old]), { prizeIdentifier: "v" }, [sent("v", "قسيمة شراء")])).gifts), [["v", true, 50, 1]]);
  const unknown = row("k", "كارت", { giftType: undefined });
  const as = sent("k", "كارت", { unitValue: 25, isVoucher: true });
  assert.deepEqual(brief((await claim(dbWith([unknown]), { prizeIdentifier: "k" }, [as])).gifts), [["k", true, 25, 1]]);
});

test("a voucher row without a value keeps the value the device sent", async () => {
  const noValue = row("card", "كارت", { giftType: "voucher" });
  const saved = (await claim(dbWith([noValue]), { prizeIdentifier: "card" }, [sent("card", "كارت", { unitValue: 75 })])).gifts;
  assert.deepEqual(brief(saved), [["card", true, 75, 1]]);
});

test("two chances: each gift by its own row, and the first one is not touched", async () => {
  const db = dbWith([CARD, MUG], 2);
  await claim(db, { prizeIdentifier: "كارت 100" }, [sent("", "كارت 100")], 1);
  const first = JSON.stringify(db.store.get("receipts_transactions/r1").claimed_gifts[0]);
  const { gifts } = await claim(db, { prizeIdentifier: "مج" }, [sent("", "كارت 100"), sent("", "مج")]);
  assert.deepEqual(brief(gifts), [["card", true, 100, 1], ["mug", false, 0, 1]]);
  assert.equal(JSON.stringify(gifts[0]), first);
});

test("a repeated spin returns the saved gift and writes nothing", async () => {
  const db = dbWith([CARD], 2);
  const spin = { ...games.wheel[0], spinIndex: 0 };
  await claim(db, spin);
  const before = JSON.stringify([...db.store]);
  const { out } = await claim(db, spin);
  assert.equal(out.replayed, true);
  assert.equal(JSON.stringify([...db.store]), before);
});
