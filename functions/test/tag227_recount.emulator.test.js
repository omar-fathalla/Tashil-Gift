/**
 * TAG-227 on the Firestore emulator (demo-* only): the same misread receipt
 * counted again twice at the same moment, while its campaign takes other
 * claims, opens one chance and takes stock for exactly two gifts.
 */
const test = require("node:test");
const assert = require("node:assert");
const admin = require("../admin_sdk");
const { applyCampaignPrizeClaim, WHEEL_PICK_SENTINEL } = require("../security_functions")._testing;
const { deterministicDocId } = require("../receipt_duplicate_check");
const { recountReceiptHandler } = require("../receipt_recount");
const { run } = require("../scripts/recount_switch");

const RUN = !!process.env.FIRESTORE_EMULATOR_HOST && (process.env.GCLOUD_PROJECT || "").startsWith("demo-");

test("race: two recounts, then two spins of the same chance", { skip: !RUN }, async () => {
  admin.initializeApp({ projectId: process.env.GCLOUD_PROJECT });
  const db = admin.firestore();
  await run(db, "on");
  const line = (barcode, price) => ({ name: `صنف ${barcode}`, barcode, price, quantity: 1, isTargetCompany: true });
  const paper = [line("6221134000017", 400), line("6221134000024", 380)];
  const bucket = { file: () => ({ getMetadata: async () => [{ metadata: { uploaderUid: "rep" } }] }) };
  for (let round = 0; round < 5; round++) {
    const E = `tag227_${Date.now()}_${round}`;
    const number = "70/10/250/271226";
    const receipt = db.collection("receipts_transactions").doc(deterministicDocId(E, number));
    await db.collection("events").doc(E).set({
      companySlug: "tag227", isActive: true, gameType: "wheel", balanceMode: "campaign_only", allowMultipleChances: true, maxChancesPerReceipt: 2,
      branchIds: ["chain_250"],
      allocatedPrizes: [{ giftId: "g", name: "هدية", giftType: "voucher", unitValue: 50, branchId: "chain_250", remainingQuantity: 5 }],
      promotionalRules: [{
        id: "r", conditionType: "by_spend", minSpend: 350, allowMultipliers: true, matchBrandWords: false,
        selectedBarcodes: paper.map((l) => l.barcode), selectedProductNames: paper.map((l) => l.name),
      }],
    });
    await receipt.set({
      campaignId: E, companySlug: "tag227", submittedByUid: "rep", status: "accepted", receipt_number: number,
      branch_id: "chain_250", receipt_date: "27/12/2026", timestamp: admin.firestore.FieldValue.serverTimestamp(),
      chances_earned: 1, game_played: false, target_company_total: 400, total_value: 400,
      extracted_products: [paper[0], line("5000139609814", 380)],
    });
    const spin = (spinIndex) => applyCampaignPrizeClaim(db, {
      eventId: E, receiptId: receipt.id, actor: { anonymous: true, uid: "rep" },
      decrements: [{ prizeIdentifier: WHEEL_PICK_SENTINEL, wheelPick: true, branchId: "chain_250", candidates: ["هدية"], count: 1, gameType: "wheel", spinIndex }],
      receiptPatch: { game_played: true, game_type: "wheel" },
    });
    await spin(0);
    const recount = () => recountReceiptHandler(db, {
      app: {}, auth: { uid: "rep", token: { firebase: { sign_in_provider: "anonymous" } } },
      data: {
        campaignId: E, receiptNumber: number, receiptDate: "27/12/2026", branchId: "chain_250",
        companyTotal: 780, chances: 2, lines: paper, photoPaths: ["receipts/tag227/new.jpg"],
      },
    }, { bucket });
    const counted = await Promise.all([recount(), recount()]);
    assert.strictEqual(counted.filter((c) => c.raised).length, 1, JSON.stringify(counted));
    await Promise.allSettled([spin(1), spin(1)]);
    const d = (await receipt.get()).data();
    assert.deepStrictEqual([d.chances_earned, d.remaining_chances, d.claimed_gifts.length], [2, 0, 2]);
    assert.strictEqual((await db.collection("events").doc(E).get()).data().allocatedPrizes[0].remainingQuantity, 3);
    await assert.rejects(spin(2));
  }
  assert.strictEqual((await run(db, "show")).recounted.length, 5);
});
