// TAG-154: the server picks the wheel gift. The pick is uniform over the
// gift types that still have stock in the receipt branch, the gift is taken
// in the same transaction, and the device can neither choose nor narrow it.
const test = require("node:test");
const assert = require("node:assert/strict");
const {
  applyCampaignPrizeClaim, pickWheelPrize, NO_BRANCH_STOCK_MESSAGE, WHEEL_PICK_SENTINEL, wheelLabelOfRow,
} = require("../security_functions")._testing;

const row = (giftId, branchId, rem, extra = {}) => Object.assign({
  giftId, name: `هدية ${giftId}`, giftType: "product", unitValue: 0,
  branchId, branchName: branchId ? `فرع ${branchId}` : "", allocatedQuantity: 50, remainingQuantity: rem,
}, extra);

function fakeDb(docs) {
  const store = new Map(Object.entries(docs).map(([k, v]) => [k, JSON.parse(JSON.stringify(v))]));
  const ref = (path) => ({ path, id: path.split("/").pop() });
  const snapOf = (r) => ({ exists: store.has(r.path), data: () => store.get(r.path), id: r.id, ref: r });
  const collection = (name) => {
    const filters = [];
    const q = {
      doc: (id) => ref(`${name}/${id}`),
      where: (f, op, v) => { filters.push([f, v]); return q; },
      _query: true,
      _run: () => [...store.keys()].filter((k) => k.startsWith(`${name}/`))
        .map((k) => snapOf(ref(k))).filter((s) => filters.every(([f, v]) => s.data()[f] === v)),
    };
    return q;
  };
  const writes = [];
  return {
    store, writes, collection,
    runTransaction: async (fn) => fn({
      get: async (r) => (r._query ? { docs: r._run() } : snapOf(r)),
      update: (r, data) => { writes.push(["update", r.path]); store.set(r.path, Object.assign({}, store.get(r.path), data)); },
      set: (r, data) => { writes.push(["set", r.path]); store.set(r.path, Object.assign({}, store.get(r.path) || {}, data)); },
    }),
  };
}
const actor = { anonymous: true, uid: "u1" };
const receiptAt = (branch, extra = {}) => Object.assign({ campaignId: "E", submittedByUid: "u1", branch_id: branch }, extra);
const spin = (branchId, candidates, extra = {}) => Object.assign(
  { prizeIdentifier: WHEEL_PICK_SENTINEL, wheelPick: true, branchId, candidates, count: 1, gameType: "wheel" }, extra);
const at = (i) => () => i;

// Branch b1: g1 empty, g2 and g3 in stock. Branch b2 holds plenty of g1.
const strictRows = () => [row("g1", "b1", 0), row("g2", "b1", 4), row("g3", "b1", 1), row("g1", "b2", 30)];
const allLabels = ["هدية g1", "هدية g2", "هدية g3"];

test("the pick never lands on a gift without stock in the receipt branch", async () => {
  const seen = new Set();
  for (let i = 0; i < 2; i++) {
    const db = fakeDb({
      "events/E": { companySlug: "583", isActive: true, allocatedPrizes: strictRows() },
      "receipts_transactions/r1": receiptAt("b1"),
    });
    const out = await applyCampaignPrizeClaim(db, {
      eventId: "E", receiptId: "r1", actor, decrements: [spin("b1", allLabels)], randomIndex: at(i),
    });
    seen.add(out.wheelPick.label);
    const rows = db.store.get("events/E").allocatedPrizes;
    assert.equal(rows[0].remainingQuantity, 0, "empty g1 row untouched");
    assert.equal(rows[3].remainingQuantity, 30, "other branch never taken");
  }
  assert.deepEqual([...seen].sort(), ["هدية g2", "هدية g3"]);
});

test("the pick is uniform over gift types, not weighted by stock", async () => {
  const sizes = [];
  const prizes = strictRows();
  await pickWheelPrize({
    prizes, decrement: spin("b1", allLabels), hint: receiptAt("b1"), event: { allocatedPrizes: prizes },
    loadSiblings: async () => [],
    randomIndex: (n) => { sizes.push(n); return 0; },
  });
  assert.deepEqual(sizes, [2], "g2 (4 left) and g3 (1 left) are one option each");
});

test("the server deducts the picked gift and records it on the receipt", async () => {
  const db = fakeDb({
    "events/E": { companySlug: "583", isActive: true, allocatedPrizes: strictRows() },
    "receipts_transactions/r1": receiptAt("b1", { chances_earned: 2 }),
  });
  const out = await applyCampaignPrizeClaim(db, {
    eventId: "E", receiptId: "r1", actor, decrements: [spin("b1", allLabels)], randomIndex: at(0),
    receiptPatch: { game_played: true, game_type: "wheel", prize_won: "هدية g1", prizes_won: ["هدية g1"], remaining_chances: 1 },
  });
  assert.equal(out.wheelPick.label, "هدية g2");
  assert.equal(out.wheelPick.giftId, "g2");
  const rows = db.store.get("events/E").allocatedPrizes;
  assert.equal(rows[1].remainingQuantity, 3);
  const rc = db.store.get("receipts_transactions/r1");
  assert.deepEqual(rc.prizes_won, ["هدية g2"], "the client's own prize text is replaced");
  assert.equal(rc.prize_won, "هدية g2");
  assert.equal(rc.claimed_gifts.length, 1);
  assert.equal(rc.claimed_gifts[0].giftId, "g2");
  assert.equal(rc.remaining_chances, 1);
});

test("second chance: a fresh pick with the live stock, appended to the won list", async () => {
  const db = fakeDb({
    "events/E": { companySlug: "583", isActive: true, allocatedPrizes: strictRows() },
    "receipts_transactions/r1": receiptAt("b1", { chances_earned: 2 }),
  });
  await applyCampaignPrizeClaim(db, {
    eventId: "E", receiptId: "r1", actor, decrements: [spin("b1", allLabels)], randomIndex: at(1),
    receiptPatch: { remaining_chances: 1 },
  });
  // g3 is now empty in b1, so only g2 is left for the second spin.
  const sizes = [];
  const out = await applyCampaignPrizeClaim(db, {
    eventId: "E", receiptId: "r1", actor, decrements: [spin("b1", allLabels)],
    randomIndex: (n) => { sizes.push(n); return n - 1; },
    receiptPatch: { remaining_chances: 0 },
  });
  assert.deepEqual(sizes, [1]);
  assert.equal(out.wheelPick.label, "هدية g2");
  const rc = db.store.get("receipts_transactions/r1");
  assert.deepEqual(rc.prizes_won, ["هدية g3", "هدية g2"]);
  assert.equal(rc.claimed_gifts.length, 2);
  assert.equal(rc.remaining_chances, 0);
});

test("the device cannot narrow the wheel when the rules link no gifts", async () => {
  const sizes = [];
  const prizes = strictRows();
  const out = await pickWheelPrize({
    prizes, decrement: spin("b1", ["هدية g3"]), hint: receiptAt("b1"), event: { allocatedPrizes: prizes },
    loadSiblings: async () => [], randomIndex: (n) => { sizes.push(n); return 0; },
  });
  assert.deepEqual(sizes, [2], "every in-stock gift of the branch is in the pool");
  assert.equal(out.option.label, "هدية g3");
});

test("the device cannot add a gift the rules do not hand out", async () => {
  const prizes = [row("g2", "b1", 4), row("g9", "b1", 4)];
  const event = { allocatedPrizes: prizes, promotionalRules: [{ linkedGifts: [{ giftId: "g2", giftName: "هدية g2", quantity: 1 }] }] };
  const sizes = [];
  const out = await pickWheelPrize({
    prizes, decrement: spin("b1", ["هدية g2", "هدية g9"]), hint: receiptAt("b1"), event,
    loadSiblings: async () => [], randomIndex: (n) => { sizes.push(n); return n - 1; },
  });
  assert.deepEqual(sizes, [1]);
  assert.equal(out.option.label, "هدية g2");
});

test("a branch with no stock at all gets the no-stock message and nothing is written", async () => {
  const db = fakeDb({
    "events/E": { companySlug: "583", isActive: true, allocatedPrizes: [row("g1", "b1", 0), row("g2", "b1", 0), row("g1", "b2", 9)] },
    "receipts_transactions/r1": receiptAt("b1"),
  });
  await assert.rejects(
    applyCampaignPrizeClaim(db, { eventId: "E", receiptId: "r1", actor, decrements: [spin("b1", ["هدية g1", "هدية g2"])] }),
    (e) => e.message === NO_BRANCH_STOCK_MESSAGE && e.details.reason === "no_branch_stock");
  assert.equal(db.writes.length, 0);
  assert.equal(db.store.get("events/E").allocatedPrizes[2].remainingQuantity, 9);
});

test("a branch without rows in a strict campaign gets the no-stock message", async () => {
  const db = fakeDb({
    "events/E": { companySlug: "583", isActive: true, allocatedPrizes: [row("g1", "b1", 5), row("g1", "", 50)] },
    "receipts_transactions/r1": receiptAt("b9"),
  });
  await assert.rejects(
    applyCampaignPrizeClaim(db, { eventId: "E", receiptId: "r1", actor, decrements: [spin("b9", ["هدية g1"])] }),
    (e) => e.message === NO_BRANCH_STOCK_MESSAGE);
  assert.equal(db.writes.length, 0);
});

test("all-branches campaign: picks among the shown gifts with shared stock, same as before", async () => {
  const prizes = [row("g1", "", 0), row("g2", "", 5), row("g3", "", 2)];
  const sizes = [];
  const db = fakeDb({
    "events/E": { companySlug: "583", isActive: true, allocatedPrizes: prizes },
    "receipts_transactions/r1": receiptAt("b7"),
  });
  const out = await applyCampaignPrizeClaim(db, {
    eventId: "E", receiptId: "r1", actor, decrements: [spin("b7", ["هدية g2", "هدية g3"])],
    randomIndex: (n) => { sizes.push(n); return 1; },
  });
  assert.deepEqual(sizes, [2]);
  assert.equal(out.wheelPick.label, "هدية g3");
  assert.equal(db.store.get("events/E").allocatedPrizes[2].remainingQuantity, 1);
});

test("a wheel spin claims one gift per call", async () => {
  const db = fakeDb({
    "events/E": { companySlug: "583", isActive: true, allocatedPrizes: strictRows() },
    "receipts_transactions/r1": receiptAt("b1"),
  });
  await assert.rejects(
    applyCampaignPrizeClaim(db, { eventId: "E", receiptId: "r1", actor, decrements: [spin("b1", allLabels), spin("b1", allLabels)] }),
    (e) => e.code === "invalid-argument");
  assert.equal(db.writes.length, 0);
});

test("an already claimed receipt is refused before any pick", async () => {
  const db = fakeDb({
    "events/E": { companySlug: "583", isActive: true, allocatedPrizes: strictRows() },
    "receipts_transactions/r1": receiptAt("b1", { game_played: true, remaining_chances: 0, prizes_won: ["هدية g2"] }),
  });
  await assert.rejects(
    applyCampaignPrizeClaim(db, { eventId: "E", receiptId: "r1", actor, decrements: [spin("b1", allLabels)] }),
    (e) => e.details && e.details.reason === "already_claimed");
  assert.equal(db.store.get("events/E").allocatedPrizes[1].remainingQuantity, 4);
});

test("voucher rows are labelled the way the wheel shows them", () => {
  assert.equal(wheelLabelOfRow({ name: "فواتشر", giftType: "voucher", unitValue: 50 }), "فواتشر (50 ج.م)");
  assert.equal(wheelLabelOfRow({ name: "فواتشر 50", giftType: "voucher", unitValue: 50 }), "فواتشر 50");
});

// TAG-182: the wheel shows gifts of other branches and gifts without a row.
// Even if a device sent them all, only stock of the receipt branch is drawn.
test("a gift with no stock in the receipt branch is never drawn, even when sent", async () => {
  const event = { promotionalRules: [{ linkedGifts: ["g1", "g2", "gold", "tablet"].map((g) => ({ giftId: g, giftName: `هدية ${g}`, quantity: 1 })) }] };
  const sent = ["هدية g1", "هدية g2", "هدية gold", "هدية tablet"];
  const picks = async (prizes) => {
    const seen = new Set();
    for (let i = 0; i < 4; i++) {
      const out = await pickWheelPrize({
        prizes, decrement: spin("b1", sent), hint: receiptAt("b1"), event: Object.assign({ allocatedPrizes: prizes }, event),
        loadSiblings: async () => [], randomIndex: at(i),
      });
      assert.equal(out.option.row.branchId, "b1");
      seen.add(out.option.label);
    }
    return [...seen];
  };
  const rows = [row("g1", "b1", 0), row("g2", "b1", 4), row("gold", "b2", 9)];
  assert.deepEqual(await picks(rows), ["هدية g2"]);
  // Stock put in the branch during the day, also for a gift without any row before.
  assert.deepEqual((await picks([...rows, row("gold", "b1", 1), row("tablet", "b1", 1)])).sort(),
    ["هدية g2", "هدية gold", "هدية tablet"]);
});
