/**
 * TAG-237 on the Firestore emulator (demo-* only): one phone asking many
 * things at once gets every answer, each one is counted, and the limit holds.
 */
const test = require("node:test");
const assert = require("node:assert/strict");
const admin = require("../admin_sdk");
const { branchGiftSpendHandler } = require("../branch_gift_spend");
const { LIMITS } = require("../rate_limit");

const RUN = !!process.env.FIRESTORE_EMULATOR_HOST && (process.env.GCLOUD_PROJECT || "").startsWith("demo-");

test("25 different questions at once all answer, and the count stops the calls after the max", { skip: !RUN }, async () => {
  admin.initializeApp({ projectId: process.env.GCLOUD_PROJECT });
  const db = admin.firestore();
  const E = `tag237_${Date.now()}`;
  await db.collection("events").doc(E).set({ companySlug: E, isActive: true, branchIds: ["b1"], branchNames: ["فرع نيس2"] });
  await db.collection("receipts_transactions").doc(`${E}_1`).set({
    campaignId: E, status: "accepted", branch_id: "b1", branch_detected: "فرع نيس2",
    timestamp: admin.firestore.Timestamp.fromDate(new Date("2026-12-01T10:00:00Z")),
    claimed_gifts: [{ giftId: "g1", giftName: "كوب", quantity: 1 }],
  });
  const call = (day) => branchGiftSpendHandler(db, {
    app: {}, auth: { uid: E, token: {} }, rawRequest: { headers: {} }, data: { campaignId: E, branchName: "فرع نيس2", day },
  }, { log: { info() {}, error: assert.fail } });
  // All in one counter minute.
  const left = 60000 - (Date.now() % 60000);
  if (left < 20000) await new Promise((r) => setTimeout(r, left + 50));

  const days = Array.from({ length: 25 }, (_, i) => `2026-12-${String(i + 1).padStart(2, "0")}`);
  const answers = await Promise.all(days.map(call));
  assert.deepEqual(answers.map((a) => a.invoices), days.map((d) => (d === "2026-12-01" ? 1 : 0)));

  const max = LIMITS.branchSpend[0].max;
  for (let i = days.length; i < max; i++) await call("2026-12-01");
  await assert.rejects(call("2026-12-01"), (e) => e.code === "resource-exhausted");
});
