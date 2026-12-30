// TAG-322: a write made from one person's account carries the name the server
// has for them, and is refused once the person may not write any more, even
// with a token that is still valid. Shared users and admins stay as they were.
const test = require("node:test");
const assert = require("node:assert/strict");
const { fakeDb } = require("./support/fake_firestore");
const { updateBranchAllocationsHandler } = require("../branch_allocations");
const { replaceReceiptHandler } = require("../receipt_replace");
const { assertActivePerson } = require("../portal_people");
const { deterministicDocId } = require("../receipt_duplicate_check");

const UID = "p1";
const NAME = "محمود السيد";
const OPS = { co: { role: "agency_ops", access: "ops" } };
const person = (x = {}) => ({ name: NAME, phone: "+201000000001", status: "approved", credVersion: 2, companies: OPS, ...x });
const token = (x = {}) => ({
  role: "partner", companySlug: "co", partnerAccess: "ops", portalRole: "agency_ops", personId: UID, credVersion: 2,
  firebase: { sign_in_provider: "custom" }, ...x,
});
const shared = () => {
  const { personId, ...rest } = token();
  return rest;
};
const row = { giftId: "cup", name: "كوب", giftType: "product", unitValue: 0, branchId: "b1", branchName: "سموحة" };
const seed = (p) => fakeDb({
  "events/E": {
    companySlug: "co", eventName: "حملة", isActive: true, branchIds: ["b1"], branchNames: ["سموحة"],
    allocatedPrizes: [{ ...row, allocatedQuantity: 20, remainingQuantity: 20 }],
  },
  ...(p ? { [`portal_people/${UID}`]: p } : {}),
});
const call = (db, data, t = token(), uid = UID) => updateBranchAllocationsHandler(db, {
  app: {}, auth: { uid, token: t }, rawRequest: { headers: {} }, data: { companySlug: "co", ...data },
});
const BULK = {
  action: "bulk", performedBy: "اسم مكتوب", events: [{ eventId: "E", edits: [{ ...row, from: 20, to: 30 }] }],
  movements: [{ movementType: "branch_allocation_increase", giftId: "cup", giftName: "كوب", quantityChange: 1, previousTotal: 0, newTotal: 0, previousAvailable: 0, newAvailable: 0, performedBy: "اسم تاني" }],
};
const SETTLE = {
  action: "settlement", eventId: "E", allocatedPrizes: [{ ...row, allocatedQuantity: 5, remainingQuantity: 5 }],
  settlement: { settledBy: "اسم مكتوب", branchSnapshots: { b1: {} }, totalAllocatedBefore: 20, totalClaimed: 0, totalReturned: 20, newAllocatedStock: 5 },
  movement: { movementType: "settlement_cycle", giftId: "E", giftName: "تسوية", quantityChange: 0, previousTotal: 0, newTotal: 0, previousAvailable: 0, newAvailable: 0, performedBy: "اسم مكتوب" },
};
const under = (db, prefix) => [...db.store].filter(([k]) => k.startsWith(prefix)).map(([, v]) => v);
const allocated = (db) => db.store.get("events/E").allocatedPrizes[0].allocatedQuantity;

const REFUSED = {
  "no account document": null,
  stopped: person({ status: "disabled" }),
  "waiting for approval": person({ status: "pending" }),
  "password changed since the login": person({ credVersion: 3 }),
  "company taken away": person({ companies: { other: OPS.co } }),
  "view only now": person({ companies: { co: { role: "agency_ops", access: "read" } } }),
  "brand now": person({ companies: { co: { role: "brand_manager", access: "read" } } }),
  "no name": person({ name: "" }),
};

test("balance save: every log row has the person's own name and uid, not the sent one", async () => {
  const db = seed(person());
  await call(db, BULK);
  assert.equal(allocated(db), 30);
  const rows = under(db, "gift_stock_movements/");
  assert.ok(rows.length >= 1);
  for (const m of rows) assert.deepEqual([m.performedBy, m.performedByUid], [NAME, UID]);
});

test("settlement: the settlement and its log row have the person's own name and uid", async () => {
  const db = seed(person());
  await call(db, SETTLE);
  const [st] = under(db, "campaign_stock_settlements/");
  assert.deepEqual([st.settledBy, st.settledByUid], [NAME, UID]);
  const [m] = under(db, "gift_stock_movements/");
  assert.deepEqual([m.performedBy, m.performedByUid], [NAME, UID]);
});

for (const [why, doc] of Object.entries(REFUSED)) {
  test(`refused and nothing written: ${why}`, async () => {
    for (const data of [BULK, SETTLE]) {
      const db = seed(doc);
      await assert.rejects(call(db, data), (e) => e.code === "permission-denied" && e.details.reason === "person_inactive");
      assert.equal(allocated(db), 20);
      assert.equal(under(db, "gift_stock_movements/").length + under(db, "campaign_stock_settlements/").length, 0);
    }
  });
}

test("a personId of somebody else, or an empty one, is refused", async () => {
  for (const personId of ["p2", "", 0]) {
    await assert.rejects(call(seed(person()), BULK, token({ personId })), (e) => e.code === "permission-denied");
  }
});

test("the shared portal user and the admin keep the name the app sends", async () => {
  const admin = { role: "admin", email: "a@example.com", firebase: { sign_in_provider: "password" } };
  for (const t of [shared(), admin]) {
    const db = seed(null);
    await call(db, SETTLE, t, "portal_x");
    const [st] = under(db, "campaign_stock_settlements/");
    assert.equal(st.settledBy, "اسم مكتوب");
    assert.ok(!("settledByUid" in st));
    const [m] = under(db, "gift_stock_movements/");
    assert.equal(m.performedBy, "اسم مكتوب");
    assert.ok(!("performedByUid" in m));
  }
});

test("replaceReceipt: an active person passes the check, a stopped one does not", async () => {
  const id = deterministicDocId("E", "134/5/218");
  const run = (p, t = token()) => {
    const db = seed(p);
    db.store.set(`receipts_transactions/${id}`, { campaignId: "E", companySlug: "co", status: "rejected", is_valid: false });
    return replaceReceiptHandler(db, {
      app: {}, auth: { uid: UID, token: t }, rawRequest: { headers: {} },
      data: {
        campaignId: "E", receiptNumber: "134/5/218",
        receipt: { receipt_number: "134/5/218", campaignId: "E", companySlug: "co", status: "accepted", is_valid: true, total_value: 1, customerPhone: "0100", game_played: false, prize_won: null },
      },
    });
  };
  assert.equal((await run(person())).mode, "reupload");
  assert.equal((await run(null, shared())).mode, "reupload");
  await assert.rejects(run(person({ status: "disabled" })), (e) => e.details.reason === "person_inactive");
});

test("nothing is read for a caller without personId", async () => {
  const db = { collection: () => assert.fail("read") };
  assert.equal(await assertActivePerson(db, { uid: "x", token: shared() }, "co"), null);
});
