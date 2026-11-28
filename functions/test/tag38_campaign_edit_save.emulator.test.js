/**
 * TAG-38 against the Firestore emulator (demo- project only): a claim that
 * runs while an admin saves an edit is never lost, and two admins changing
 * stock from the same opened copy cannot both write (stockRev).
 *
 * Run from functions/: npm run test:emulator
 */
const test = require("node:test");
const assert = require("node:assert/strict");
const admin = require("../admin_sdk");
const { applyCampaignPrizeClaim } = require("../security_functions")._testing;
const { saveCampaignEditHandler, STOCK_MOVED } = require("../campaign_edit_save");

const PROJECT = process.env.GCLOUD_PROJECT || "";
const RUN = !!process.env.FIRESTORE_EMULATOR_HOST && PROJECT.startsWith("demo-");
const DAY = 24 * 3600 * 1000;
const BARCODE = "6221134038888";
let db;

const adminAuth = (uid) => ({ uid, token: { role: "admin", firebase: { sign_in_provider: "password" } } });
const row = (alloc, rem) => ({ giftId: "g1", name: "قسيمة 50", giftType: "voucher", unitValue: 50, branchId: "b1", allocatedQuantity: alloc, remainingQuantity: rem });

async function seed(id, { stockRev = 0, receipts = 0 } = {}) {
  const now = Date.now();
  await db.collection("events").doc(id).set({
    eventName: "TAG-38", companySlug: "tag38", isActive: true,
    startDate: admin.firestore.Timestamp.fromMillis(now - DAY),
    endDate: admin.firestore.Timestamp.fromMillis(now + DAY),
    balanceMode: "campaign_only", allowMultipleChances: false, maxChancesPerReceipt: 1, minimumSpend: 100,
    promotionalRules: [{ id: "r1", conditionType: "by_spend", minSpend: 100, selectedBarcodes: [BARCODE],
      linkedGifts: [{ giftId: "g1", giftName: "قسيمة 50", quantity: 1 }] }],
    allocatedPrizes: [row(10, 10)],
    stockRev,
  });
  for (let i = 0; i < receipts; i++) {
    await db.collection("receipts_transactions").doc(`${id}_R${i}`).set({
      campaignId: id, submittedByUid: `rep${i}`, branch_id: "b1", chances_earned: 1,
      timestamp: admin.firestore.Timestamp.now(), game_played: false,
      extracted_products: [{ name: "منتج", price: 200, quantity: 1, barcode: BARCODE, isTargetCompany: true }],
    });
  }
}

const claim = (id, i) => applyCampaignPrizeClaim(db, {
  eventId: id, receiptId: `${id}_R${i}`, actor: { anonymous: true, uid: `rep${i}` },
  decrements: [{ prizeIdentifier: "g1", branchId: "b1", count: 1 }], receiptPatch: { game_played: true },
});

const stored = async (id) => (await db.collection("events").doc(id).get()).data();

test.before(() => {
  if (!RUN) return;
  admin.initializeApp({ projectId: PROJECT });
  db = admin.firestore();
});

test("claims racing an edit that raises the total are all kept", { skip: !RUN }, async () => {
  const id = "tag38_claims";
  await seed(id, { receipts: 3 });
  const edit = saveCampaignEditHandler(db, {
    auth: adminAuth("a1"),
    data: { eventId: id, fields: { welcomeTitle: "x" }, openedPrizes: [row(10, 10)], draftPrizes: [row(20, 10)], openedStockRev: 0 },
  });
  await Promise.all([edit, claim(id, 0), claim(id, 1), claim(id, 2)]);
  const data = await stored(id);
  assert.equal(data.allocatedPrizes[0].allocatedQuantity, 20);
  assert.equal(data.allocatedPrizes[0].remainingQuantity, 17, "20 total - 3 handed out");
  assert.equal(data.stockRev, 1);
  assert.equal(data.welcomeTitle, "x");
});

test("two admins changing stock from the same opened copy: one wins, the other is refused", { skip: !RUN }, async () => {
  const id = "tag38_two_admins";
  await seed(id, { stockRev: 2 });
  const save = (uid, total) => saveCampaignEditHandler(db, {
    auth: adminAuth(uid),
    data: { eventId: id, openedPrizes: [row(10, 10)], draftPrizes: [row(total, 10)], openedStockRev: 2 },
  });
  const results = await Promise.allSettled([save("a1", 15), save("a2", 30)]);
  const ok = results.filter((r) => r.status === "fulfilled");
  const refused = results.filter((r) => r.status === "rejected");
  assert.equal(ok.length, 1);
  assert.equal(refused.length, 1);
  assert.equal(refused[0].reason.code, "failed-precondition");
  assert.equal(refused[0].reason.message, STOCK_MOVED);
  const data = await stored(id);
  assert.equal(data.stockRev, 3);
  assert.ok([15, 30].includes(data.allocatedPrizes[0].allocatedQuantity));
  assert.equal(data.allocatedPrizes[0].remainingQuantity, data.allocatedPrizes[0].allocatedQuantity);
});
