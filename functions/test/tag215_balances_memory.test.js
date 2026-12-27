// TAG-215: saving balances and the rep's branch history read only the receipt
// fields they use, never the photo saved inside some receipts.
const test = require("node:test");
const assert = require("node:assert/strict");
const { bulk } = require("../branch_allocations")._test;
const { listBranchReceiptsHandler } = require("../list_branch_receipts");

const PHOTO = "data:image/jpeg;base64,AAAA";
const RECEIPT = {
  campaignId: "e1", companySlug: "co", status: "accepted", image_url: PHOTO, branch_id: "b1", branch_detected: "فرع نيس2",
  receipt_number: "1/1/1", customerPhone: "01000000123", submittedByUid: "u1", prize_won: "كوب",
  timestamp: { toMillis: () => 5, toDate: () => new Date(5) },
  claimed_gifts: [{ giftId: "g1", giftName: "كوب", quantity: 3 }],
};

/** Firestore stand-in that applies select() like the server does. */
function fakeDb(event, seen) {
  const query = (name, filters = [], fields = null) => ({
    where: (f, op, v) => query(name, op === "==" ? [...filters, [f, v]] : filters, fields),
    orderBy: () => query(name, filters, fields),
    limit: () => query(name, filters, fields),
    select: (...f) => query(name, filters, f),
    doc: (id) => ({ id, get: async () => ({ exists: true, data: () => event, get: (k) => event[k] }) }),
    get: async () => {
      if (name !== "receipts_transactions" || filters.some(([f, v]) => RECEIPT[f] !== v)) return { docs: [], empty: true };
      const data = fields ? Object.fromEntries(fields.filter((f) => f in RECEIPT).map((f) => [f, RECEIPT[f]])) : RECEIPT;
      seen.push(data);
      return { docs: [{ id: "r1", data: () => data }], empty: false };
    },
  });
  return {
    collection: (name) => query(name),
    batch: () => ({ update() {}, commit: async () => {} }),
    runTransaction: (fn) => fn({
      get: async (ref) => (ref && ref.get ? ref.get() : { exists: false }),
      update: (_ref, patch) => { event.written = patch; },
      set() {},
    }),
  };
}

const row = (allocated, remaining) => ({
  giftId: "g1", name: "كوب", branchId: "b1", branchName: "فرع نيس2",
  allocatedQuantity: allocated, remainingQuantity: remaining, giftType: "product", unitValue: 0,
});

test("a balance save counts handed-out gifts without reading the photos", async () => {
  const seen = [];
  const event = { companySlug: "co", allocatedPrizes: [row(5, 2)], branchNames: ["فرع نيس2"], branchIds: ["b1"] };
  await bulk(fakeDb(event, seen), { events: [{ eventId: "e1", allocatedPrizes: [row(2, 2)] }], movements: [] }, "co", "t")
    .then(() => assert.fail("must refuse less than what was handed out"), (e) => assert.match(e.message, /3 قطعة/));
  await bulk(fakeDb(event, seen), { events: [{ eventId: "e1", allocatedPrizes: [row(9, 9)] }], movements: [] }, "co", "t");
  assert.equal(event.written.allocatedPrizes[0].remainingQuantity, 6);
  assert.ok(seen.length >= 2);
  for (const d of seen) assert.equal("image_url" in d, false);
});

test("the rep's branch history is complete and never reads the photos", async () => {
  const seen = [];
  const event = { isActive: true, branchNames: ["فرع نيس2"], branchIds: ["b1"] };
  const db = fakeDb(event, seen);
  const out = await listBranchReceiptsHandler(db, {
    app: {}, auth: { uid: "u1", token: {} }, data: { campaignId: "e1", branchId: "b1", branchName: "فرع نيس2" }, rawRequest: { headers: {} },
  });
  const { projectReceipt } = require("../list_branch_receipts");
  assert.deepEqual(out.receipts, [projectReceipt("r1", RECEIPT, "u1")]);
  for (const d of seen) assert.equal("image_url" in d, false);
});
