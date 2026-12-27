// TAG-210: saving balances never puts a branch back in a campaign that has its
// own branch list. The balances screen sends the name of every stock row, and
// the rows of a removed branch stay on the campaign (TAG-155).
const test = require("node:test");
const assert = require("node:assert/strict");
const { bulk } = require("../branch_allocations")._test;

const row = (branchId, branchName, quantity) =>
  ({ giftId: "g1", name: "كوب", branchId, branchName, allocatedQuantity: quantity, remainingQuantity: quantity, giftType: "product", unitValue: 0 });
const KEPT = row("b2", "فرع نيس2", 5);
const REMOVED = row("b1", "فرع نيس", 0);

async function save(event) {
  const doc = Object.assign({ companySlug: "co", allocatedPrizes: [KEPT, REMOVED] }, event);
  const query = { where: () => query, select: () => query, get: async () => ({ docs: [] }), doc: () => ({ get: async () => snap }), isQuery: true };
  const snap = { exists: true, get: (k) => doc[k] };
  let written = null;
  const db = {
    collection: () => query,
    batch: () => ({ update() {}, commit: async () => {} }),
    runTransaction: (fn) => fn({
      get: (ref) => ref.get(),
      update: (_ref, patch) => { written = patch; },
      set() {},
    }),
  };
  await bulk(db, {
    events: [{ eventId: "e1", allocatedPrizes: [row("b2", "فرع نيس2", 7), REMOVED], branchNames: ["فرع نيس2", "فرع نيس"] }],
    movements: [],
  }, "co", "tester");
  assert.equal(written.allocatedPrizes[0].allocatedQuantity, 7);
  return written.branchNames;
}

test("a campaign with its own branch list keeps it", async () => {
  assert.equal(await save({ branchNames: ["فرع نيس2"], branchIds: ["b2"], isAllBranches: false }), undefined);
  assert.equal(await save({ branchNames: ["فرع نيس2"], branchIds: ["b2"] }), undefined);
});

test("campaigns without an own list are saved as before", async () => {
  const both = ["فرع نيس2", "فرع نيس"];
  assert.deepEqual(await save({ branchNames: ["فرع نيس2"], isAllBranches: true }), both);
  assert.deepEqual(await save({ branchNames: [] }), both);
  assert.deepEqual(await save({}), both);
});
