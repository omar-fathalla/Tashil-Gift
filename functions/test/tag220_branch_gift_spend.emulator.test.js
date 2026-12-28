/**
 * TAG-220 on the Firestore emulator (demo-* only): the real queries, paging
 * and field selection behind the rep's daily spend log.
 */
const test = require("node:test");
const assert = require("node:assert/strict");
const admin = require("../admin_sdk");
const { branchGiftSpendHandler } = require("../branch_gift_spend");

const RUN = !!process.env.FIRESTORE_EMULATOR_HOST && (process.env.GCLOUD_PROJECT || "").startsWith("demo-");
const SMOUHA = "فرع سموحة (الإسكندرية)";
const MINI = "فرع سموحة ميني (الإسكندرية)";

test("a rep reads each branch's gifts of the day, complete past one page", { skip: !RUN }, async () => {
  admin.initializeApp({ projectId: process.env.GCLOUD_PROJECT });
  const db = admin.firestore();
  const E = `tag220_${Date.now()}`;
  await db.collection("events").doc(E).set({
    companySlug: E, isActive: true, branchIds: ["chain_201", "chain_202"], branchNames: [SMOUHA, MINI],
  });
  const noon = admin.firestore.Timestamp.fromDate(new Date("2026-12-26T10:00:00Z"));
  const eve = admin.firestore.Timestamp.fromDate(new Date("2026-12-25T10:00:00Z"));
  const receipt = (over) => ({
    campaignId: E, status: "accepted", is_valid: true, branch_id: "chain_201", branch_detected: SMOUHA, timestamp: noon,
    submittedByUid: "another-phone", customerPhone: "01000000123", game_played: true,
    claimed_gifts: [{ giftId: "g1", giftName: "كوب", quantity: 1 }], ...over,
  });
  // Batches, not bulkWriter: its waits do not keep the process alive, and the
  // test runner then sometimes ended before the writes did.
  const writes = [];
  const w = { set: (...args) => writes.push(args) };
  const col = db.collection("receipts_transactions");
  for (let i = 0; i < 1005; i++) w.set(col.doc(`${E}_${i}`), receipt());
  w.set(col.doc(`${E}_mini`), receipt({ branch_id: "chain_202", branch_detected: MINI }));
  w.set(col.doc(`${E}_noid`), receipt({ branch_id: admin.firestore.FieldValue.delete(), branch_detected: MINI }), { merge: true });
  w.set(col.doc(`${E}_eve`), receipt({ branch_id: "chain_202", branch_detected: MINI, timestamp: eve }));
  w.set(col.doc(`${E}_bad`), receipt({ branch_id: "chain_202", branch_detected: MINI, status: "rejected", is_valid: false }));
  w.set(col.doc(`${E}_other`), receipt({ campaignId: `${E}_other` }));
  for (let i = 0; i < writes.length; i += 400) {
    const batch = db.batch();
    for (const args of writes.slice(i, i + 400)) batch.set(...args);
    await batch.commit();
  }

  const count = async (data) => {
    const r = await branchGiftSpendHandler(db, {
      app: {}, auth: { uid: "rep", token: {} }, rawRequest: { headers: {} }, data: { campaignId: E, ...data },
    }, { pageSize: 1000 });
    assert.equal(JSON.stringify(r).includes("0100"), false);
    return [r.invoices, r.gifts.reduce((n, g) => n + g.quantity, 0)];
  };
  const day = "2026-12-26";
  assert.deepEqual(await count({ day, branchName: SMOUHA }), [1005, 1005]);
  assert.deepEqual(await count({ day, branchName: MINI }), [2, 2]);
  assert.deepEqual(await count({ day }), [1007, 1007]);
  assert.deepEqual(await count({ day: "2026-12-25", branchName: MINI }), [1, 1]);
  assert.deepEqual(await count({ branchName: MINI }), [3, 3]);
  assert.deepEqual(await count({}), [1008, 1008]);
});
