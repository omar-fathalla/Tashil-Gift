/**
 * TAG-130: one receipt that qualifies in two campaigns, claimed by an
 * anonymous rep the way UnifiedMultiCampaignClaimScreen now does it: one
 * receipt per campaign created WITHOUT claim fields, then one server claim
 * per campaign with that receipt id.
 *
 * Run from functions/: npm run test:emulator (demo-* project only).
 */
const test = require("node:test");
const { settlePublicSlug } = require("./settle_public_slug");
const assert = require("node:assert");
const admin = require("../admin_sdk");
const { applyCampaignPrizeClaim } = require("../security_functions")._testing;

const PROJECT = process.env.GCLOUD_PROJECT || "";
const RUN = !!process.env.FIRESTORE_EMULATOR_HOST && PROJECT.startsWith("demo-");

const DAY = 24 * 3600 * 1000;
const BARCODE = "6221134031478";
const UID = "rep-anon-130";
const RECEIPT_NO = "130-777";
let db;

function campaign(id, extra = {}) {
  const now = Date.now();
  return Object.assign({
    eventName: `TAG-130 ${id}`, companySlug: "bundle130", isActive: true,
    startDate: admin.firestore.Timestamp.fromMillis(now - 10 * DAY),
    endDate: admin.firestore.Timestamp.fromMillis(now + 10 * DAY),
    balanceMode: "campaign_only", allowMultipleChances: false, maxChancesPerReceipt: 1,
    promotionalRules: [{
      id: `r_${id}`, conditionType: "by_spend", minSpend: 100, selectedBarcodes: [BARCODE],
      linkedGifts: [{ giftId: `g_${id}`, giftName: `قسيمة ${id}`, quantity: 1 }],
    }],
    allocatedPrizes: [{ giftId: `g_${id}`, name: `قسيمة ${id}`, giftType: "voucher", unitValue: 50, branchId: "b1", remainingQuantity: 5 }],
  }, extra);
}

const receiptId = (eventId) => `rcpt_${eventId}_${RECEIPT_NO}`;

// What the fixed screen creates for a normal campaign: no game_played,
// claimed_gifts, claim_status, claimed_at or prize_won.
function createdReceipt(eventId, extra = {}) {
  return Object.assign({
    campaignId: eventId, companySlug: "bundle130", submittedByUid: UID, branch_id: "b1",
    receipt_number: RECEIPT_NO, is_multi_campaign_bundle: true, bundle_campaign_count: 2,
    status: "accepted", is_valid: true, game_type: "directGift", total_value: 200,
    timestamp: admin.firestore.Timestamp.now(),
    extracted_products: [{ name: "جلاكسي شوكولاتة", price: 200, quantity: 1, barcode: BARCODE, isTargetCompany: true }],
  }, extra);
}

function claimPatch(id, serial) {
  return {
    game_played: true, game_type: "directGift", prize_won: `قسيمة ${id}`,
    claimed_gifts: [{ giftId: `g_${id}`, giftName: `قسيمة ${id}`, quantity: 1, unitValue: 50, isVoucher: true, voucher_serials: [serial] }],
    voucher_serials: [serial], voucher_serial: serial,
    event_id: `E130_${id}`, branch_id: "b1", remaining_chances: 0,
    claim_status: "handed_over", claimed_at: new Date().toISOString(),
  };
}

const claim = (id, serial) => applyCampaignPrizeClaim(db, {
  eventId: `E130_${id}`, receiptId: receiptId(`E130_${id}`), actor: { anonymous: true, uid: UID },
  decrements: [{ prizeIdentifier: `g_${id}`, branchId: "b1", count: 1, unitValue: 50, isVoucher: true, gameType: "directGift" }],
  receiptPatch: claimPatch(id, serial),
});

async function stock(id) {
  return (await db.collection("events").doc(`E130_${id}`).get()).data().allocatedPrizes[0].remainingQuantity;
}

test.before(async () => {
  if (!RUN) return;
  admin.initializeApp({ projectId: PROJECT });
  db = admin.firestore();
  for (const id of ["a", "b"]) {
    await db.collection("events").doc(`E130_${id}`).set(campaign(id));
    await db.collection("receipts_transactions").doc(receiptId(`E130_${id}`)).set(createdReceipt(`E130_${id}`));
  }
  await settlePublicSlug(db, "bundle130", { eventIds: ["E130_a", "E130_b"] });
});

test("anonymous rep claims both campaigns of one receipt, each with its own receipt id", { skip: !RUN }, async () => {
  await claim("a", "S-A1");
  await claim("b", "S-B1");
  assert.strictEqual(await stock("a"), 4);
  assert.strictEqual(await stock("b"), 4);
  for (const [id, serial] of [["a", "S-A1"], ["b", "S-B1"]]) {
    const r = (await db.collection("receipts_transactions").doc(receiptId(`E130_${id}`)).get()).data();
    assert.strictEqual(r.game_played, true);
    assert.strictEqual(r.remaining_chances, 0);
    assert.ok(r.claimedAt instanceof admin.firestore.Timestamp);
    assert.deepStrictEqual(r.claimed_gifts.map((g) => [g.giftId, g.quantity]), [[`g_${id}`, 1]]);
    assert.deepStrictEqual(r.claimed_gifts[0].voucher_serials, [serial], "serials kept with camelCase keys");
  }
});

test("a second claim of the same campaign is already_claimed and stock is unchanged", { skip: !RUN }, async () => {
  await assert.rejects(claim("a", "S-A2"), (err) => {
    assert.strictEqual(err.code, "failed-precondition", String(err && err.message));
    assert.strictEqual(err.details.reason, "already_claimed");
    return true;
  });
  assert.strictEqual(await stock("a"), 4);
});

test("the old screen's receipt (game_played true at create) is refused as already_claimed", { skip: !RUN }, async () => {
  await db.collection("events").doc("E130_old").set(campaign("old"));
  await db.collection("receipts_transactions").doc(receiptId("E130_old")).set(createdReceipt("E130_old", {
    game_played: true, claim_status: "handed_over", prize_won: "قسيمة old",
  }));
  await assert.rejects(claim("old", "S-O1"), (err) => err.details && err.details.reason === "already_claimed");
  assert.strictEqual(await stock("old"), 5);
});

test("a consuming campaign in the same bundle stays open while the normal one is claimed", { skip: !RUN }, async () => {
  await db.collection("events").doc("E130_c").set(campaign("c", { spendLadderMode: "consuming" }));
  await db.collection("events").doc("E130_n").set(campaign("n"));
  await db.collection("receipts_transactions").doc(receiptId("E130_c")).set(createdReceipt("E130_c", {
    game_type: "chooseGift", game_played: false, prize_won: "", remaining_chances: 1, target_company_total: 200,
  }));
  await db.collection("receipts_transactions").doc(receiptId("E130_n")).set(createdReceipt("E130_n"));
  await settlePublicSlug(db, "bundle130", { eventIds: ["E130_c", "E130_n"] });
  await claim("n", "S-N1");
  assert.strictEqual(await stock("n"), 4);
  const c = (await db.collection("receipts_transactions").doc(receiptId("E130_c")).get()).data();
  assert.strictEqual(c.game_played, false);
  assert.strictEqual(c.remaining_chances, 1);
  assert.strictEqual(await stock("c"), 5);
});
