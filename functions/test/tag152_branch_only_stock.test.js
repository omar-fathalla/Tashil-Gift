// TAG-152: each branch draws only from its own gift rows. Once a campaign
// has any branch row, a general (branchless) row never backs a branch and a
// row of another branch is never taken, in this campaign or the shared pool.
const test = require("node:test");
const assert = require("node:assert/strict");
const {
  strictBranchStock, isGeneralPrizeRow, resolvePrizeIndexForDecrement,
  findSharedPoolRow, applyCampaignPrizeClaim, NO_BRANCH_STOCK_MESSAGE,
} = require("../security_functions")._testing;

const row = (giftId, branchId, rem) => ({
  giftId, name: `هدية ${giftId}`, giftType: "product", unitValue: 0,
  branchId, branchName: branchId ? `فرع ${branchId}` : "", allocatedQuantity: 10, remainingQuantity: rem,
});
const dec = (branchId, extra = {}) => Object.assign({ prizeIdentifier: "g1", branchId, count: 1 }, extra);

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
const receiptAt = (branch) => ({ campaignId: "E", submittedByUid: "u1", branch_id: branch });

test("strict mode is on only when the campaign has a branch row", () => {
  assert.equal(strictBranchStock([row("g1", "", 5)]), false);
  assert.equal(strictBranchStock([]), false);
  assert.equal(strictBranchStock(undefined), false);
  assert.equal(strictBranchStock([row("g1", "", 5), row("g1", "b1", 1)]), true);
  assert.equal(isGeneralPrizeRow(row("g1", "", 5)), true);
  assert.equal(isGeneralPrizeRow(row("g1", "b1", 5)), false);
});

test("branch with its own stock takes its own row", () => {
  const rows = [row("g1", "b1", 3), row("g1", "b2", 3), row("g1", "", 50)];
  assert.equal(resolvePrizeIndexForDecrement(rows, dec("b2"), {}).index, 1);
});

test("branch with no row of its own: no general row, no other branch", () => {
  const rows = [row("g1", "b1", 3), row("g1", "", 50)];
  const r = resolvePrizeIndexForDecrement(rows, dec("b9"), {});
  assert.equal(r.index, -1);
  assert.equal(r.noBranchStock, true);
});

test("shared pool: general rows are ignored for a strict campaign", () => {
  const sibs = [{ eventId: "S", prizes: [row("g1", "", 9)] }];
  assert.equal(findSharedPoolRow(sibs, dec("b1"), "b1", { strict: true }), null);
  assert.deepEqual(findSharedPoolRow(sibs, dec("b1"), "b1", { strict: false }), { eventId: "S", index: 0 });
});

test("shared pool: a sibling that has branch rows never lends its general row", () => {
  const sibs = [{ eventId: "S", prizes: [row("g1", "b2", 4), row("g1", "", 9)] }];
  assert.equal(findSharedPoolRow(sibs, dec("b1"), "b1", { strict: false }), null);
  assert.deepEqual(findSharedPoolRow(sibs, dec("b2"), "b2", { strict: false }), { eventId: "S", index: 0 });
});

test("claim at a branch without stock: refused, nothing written, general and other rows untouched", async () => {
  const db = fakeDb({
    "events/E": { companySlug: "583", isActive: true, allocatedPrizes: [row("g1", "b1", 3), row("g1", "", 50)] },
    "events/S": { companySlug: "583", isActive: true, allocatedPrizes: [row("g1", "", 20)] },
    "receipts_transactions/r1": receiptAt("b9"),
  });
  await assert.rejects(
    applyCampaignPrizeClaim(db, { eventId: "E", receiptId: "r1", actor, decrements: [dec("b9")] }),
    (e) => e.message === NO_BRANCH_STOCK_MESSAGE && e.details.reason === "no_branch_stock");
  assert.equal(db.writes.length, 0);
  assert.equal(db.store.get("events/E").allocatedPrizes[0].remainingQuantity, 3);
  assert.equal(db.store.get("events/E").allocatedPrizes[1].remainingQuantity, 50);
  assert.equal(db.store.get("events/S").allocatedPrizes[0].remainingQuantity, 20);
});

test("claim at a branch whose own row is empty: insufficient stock, never another row", async () => {
  const db = fakeDb({
    "events/E": { companySlug: "583", isActive: true, allocatedPrizes: [row("g1", "b1", 0), row("g1", "b2", 7), row("g1", "", 50)] },
    "receipts_transactions/r1": receiptAt("b1"),
  });
  await assert.rejects(
    applyCampaignPrizeClaim(db, { eventId: "E", receiptId: "r1", actor, decrements: [dec("b1")] }),
    (e) => e.details && e.details.reason === "insufficient_stock");
  assert.equal(db.store.get("events/E").allocatedPrizes[1].remainingQuantity, 7);
  assert.equal(db.store.get("events/E").allocatedPrizes[2].remainingQuantity, 50);
});

test("claim at a branch with stock decrements its own row only", async () => {
  const db = fakeDb({
    "events/E": { companySlug: "583", isActive: true, allocatedPrizes: [row("g1", "b1", 2), row("g1", "", 50)] },
    "receipts_transactions/r1": receiptAt("b1"),
  });
  const out = await applyCampaignPrizeClaim(db, { eventId: "E", receiptId: "r1", actor, decrements: [dec("b1")] });
  assert.equal(out.applied[0].remainingQuantity, 1);
  assert.equal(db.store.get("events/E").allocatedPrizes[1].remainingQuantity, 50);
});

test("all-general campaign keeps its shared pool (unchanged behaviour)", async () => {
  const db = fakeDb({
    "events/E": { companySlug: "583", isActive: true, allocatedPrizes: [row("g1", "", 5)] },
    "receipts_transactions/r1": receiptAt("b7"),
  });
  const out = await applyCampaignPrizeClaim(db, { eventId: "E", receiptId: "r1", actor, decrements: [dec("b7")] });
  assert.equal(out.applied[0].remainingQuantity, 4);
});
