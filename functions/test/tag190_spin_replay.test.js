// TAG-190: a spin whose answer was lost is answered again from the receipt.
// No second deduction, no writes, no counters, whatever changed since.
const test = require("node:test");
const assert = require("node:assert/strict");
const { applyCampaignPrizeClaim, WHEEL_PICK_SENTINEL } = require("../security_functions")._testing;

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
const played = {
  game_played: true, claimedAt: "t", remaining_chances: 0, prizes_won: ["هدية gold", "هدية cup"],
  claimed_gifts: [{ giftId: "gold", giftName: "هدية gold", quantity: 1 }, { giftId: "cup", giftName: "هدية cup", quantity: 1 }],
};

test("lost answer: the next press returns the same gift, then the second spin is new", async () => {
  const db = dbWith();
  const first = await spin(db, 0, { pick: 0 });
  assert.equal(first.wheelPick.label, "هدية gold");
  assert.equal(first.replayed, false);
  const writes = db.writes.length;
  const shards = db.shards.length;

  const again = await spin(db, 0, { pick: 1 });
  assert.deepEqual(again.wheelPick, first.wheelPick);
  assert.equal(again.replayed, true);
  assert.deepEqual(stock(db), [4, 5]);
  assert.equal(db.writes.length, writes);
  assert.equal(db.shards.length, shards);

  const second = await spin(db, 1, { pick: 1 });
  assert.equal(second.wheelPick.label, "هدية cup");
  assert.equal(second.wheelPick.remainingChances, 0);
  assert.deepEqual(stock(db), [4, 4]);
  assert.deepEqual(db.store.get("receipts_transactions/r1").prizes_won, ["هدية gold", "هدية cup"]);
});

test("the last chance and a closed campaign are still answered, also for staff", async () => {
  for (const actor of [anon, staff]) {
    const db = dbWith(played, { isActive: false });
    const last = await spin(db, 1, { actor });
    assert.deepEqual(last.wheelPick, { label: "هدية cup", giftName: "هدية cup", giftId: "cup", remainingChances: 0 });
    // Two gifts not shown yet: the first answer keeps a chance for the second.
    assert.equal((await spin(db, 0, { actor })).wheelPick.remainingChances, 1);
    assert.equal(db.writes.length + db.shards.length, 0);
  }
});

test("a gift list of another length gives the name only", async () => {
  const db = dbWith(Object.assign({}, played, { claimed_gifts: [{ giftId: "gold", giftName: "x", quantity: 2 }] }));
  const out = await spin(db, 1);
  assert.equal(out.wheelPick.label, "هدية cup");
  assert.equal(out.wheelPick.giftId, "");
});

test("two requests for the same spin take one gift", async () => {
  const db = dbWith();
  const [a, b] = await Promise.all([spin(db, 0, { pick: 0 }), spin(db, 0, { pick: 1 })]);
  assert.equal(a.wheelPick.label, b.wheelPick.label);
  assert.deepEqual(stock(db), [4, 5]);
});

test("a missing, bad or too high index never replays", async () => {
  for (const index of [undefined, null, -1, 0.5, "0", 101]) {
    await assert.rejects(spin(dbWith(played), index), (e) => e.details.reason === "already_claimed", String(index));
  }
  await assert.rejects(spin(dbWith(played), 2), (e) => e.details.reason === "already_claimed");
  const db = dbWith();
  assert.equal((await spin(db, 5, { pick: 1 })).replayed, false);
  assert.deepEqual(stock(db), [5, 4]);
  // Old clients spin as before.
  await spin(db, undefined, { pick: 1 });
  assert.deepEqual(stock(db), [5, 3]);
});

test("an unplayed receipt that carries prizes_won is not a replay", async () => {
  const db = dbWith({ prizes_won: ["هدية gold"] });
  assert.equal((await spin(db, 0, { pick: 1 })).replayed, false);
});

test("another user, another campaign or a closed campaign is refused as before", async () => {
  await assert.rejects(spin(dbWith(played), 0, { actor: { anonymous: true, uid: "u2" } }), (e) => e.code === "permission-denied");
  const other = dbWith(played);
  other.store.set("events/F", { isActive: true, companySlug: "c", allocatedPrizes: [] });
  await assert.rejects(spin(other, 0, { eventId: "F" }), (e) => e.code === "permission-denied");
  await assert.rejects(spin(dbWith({}, { isActive: false }), 0), (e) => /not active/.test(e.message));
});
