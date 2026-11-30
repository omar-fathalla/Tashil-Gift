/**
 * TAG-101 (TAG-99 phase 2) against the emulators (demo- project only): a
 * campaign whose rules keep their products in events/{id}/products is
 * claimed through the real transaction (hydrateEventProductSets with real
 * queries), the dry run and the app's resolve callable give the same members,
 * a missing meta doc fails closed, saveCampaignEdit refuses an incomplete
 * version, and prune keeps only the referenced version.
 *
 * Run from functions/: npm run test:emulator
 */
const test = require("node:test");
const assert = require("node:assert/strict");
const admin = require("../admin_sdk");
const { applyCampaignPrizeClaim } = require("../security_functions")._testing;
const ps = require("../product_set");
const { resolveReceiptProductSetsHandler, saveCampaignProductSetHandler } = require("../campaign_product_set");
const { dryRunCampaignEligibilityHandler } = require("../campaign_dry_run");
const { saveCampaignEditHandler } = require("../campaign_edit_save");

const PROJECT = process.env.GCLOUD_PROJECT || "";
const RUN = !!process.env.FIRESTORE_EMULATOR_HOST && PROJECT.startsWith("demo-");
const DAY = 24 * 3600 * 1000;
const ADMIN = { uid: "admin1", token: { role: "admin", firebase: { sign_in_provider: "password" } } };
const ANON = { uid: "anon1", token: { firebase: { sign_in_provider: "anonymous" } } };
let db;

// Real EAN-13 codes: the last digit is a check digit, so no two codes share
// their first 12 digits (a 12-digit receipt code is a prefix of exactly one).
const ean13 = (twelve) => {
  const sum = [...twelve].reduce((s, d, i) => s + Number(d) * (i % 2 ? 3 : 1), 0);
  return twelve + String((10 - (sum % 10)) % 10);
};
const CODES = Array.from({ length: 2000 }, (_, i) => ean13(String(622115500000 + i)));
const NAMES = Array.from({ length: 500 }, (_, i) => `كنور تجربة ${i}`);
const RULES = [
  { id: "t200", conditionType: "by_spend", minSpend: 200, selectedBarcodes: CODES, selectedProductNames: NAMES,
    linkedGifts: [{ giftId: "g200", giftName: "قسيمة 200", quantity: 1 }] },
  { id: "t400", conditionType: "by_spend", minSpend: 400, selectedBarcodes: CODES, selectedProductNames: NAMES,
    linkedGifts: [{ giftId: "g400", giftName: "قسيمة 400", quantity: 1 }] },
];

function campaign(rules) {
  const now = Date.now();
  return {
    eventName: "TAG-101 fixture", companySlug: "tag101", isActive: true,
    startDate: admin.firestore.Timestamp.fromMillis(now - 10 * DAY),
    endDate: admin.firestore.Timestamp.fromMillis(now + 10 * DAY),
    balanceMode: "campaign_only", allowMultipleChances: false, maxChancesPerReceipt: 1,
    promotionalRules: rules,
    allocatedPrizes: [
      { giftId: "g200", name: "قسيمة 200", giftType: "voucher", unitValue: 200, branchId: "b1", remainingQuantity: 5 },
      { giftId: "g400", name: "قسيمة 400", giftType: "voucher", unitValue: 400, branchId: "b1", remainingQuantity: 5 },
    ],
  };
}

async function convertedCampaign(eventId) {
  const res = await saveCampaignProductSetHandler(db, { auth: ADMIN, data: { eventId, rules: RULES } });
  assert.equal(res.ok, true);
  assert.ok(res.reports.every((r) => r.ok));
  const rules = RULES.map((r) => ps.compactRule(r, res.summaries[r.id]));
  await db.collection("events").doc(eventId).set(campaign(rules));
  return res;
}

const receipt = (eventId, products) => ({
  campaignId: eventId, submittedByUid: ANON.uid, receipt_date: new Date().toISOString().slice(0, 10),
  timestamp: admin.firestore.Timestamp.now(), extracted_products: products,
});

const claim = (eventId, receiptId, giftId) => applyCampaignPrizeClaim(db, {
  eventId, receiptId, actor: { anonymous: true, uid: ANON.uid },
  decrements: [{ prizeIdentifier: giftId, branchId: "b1", count: 1 }],
  receiptPatch: { game_played: true },
});

const remaining = async (eventId, giftId) => {
  const d = (await db.collection("events").doc(eventId).get()).data();
  return d.allocatedPrizes.find((p) => p.giftId === giftId).remainingQuantity;
};

test.before(() => {
  if (!RUN) return;
  admin.initializeApp({ projectId: PROJECT });
  db = admin.firestore();
});

test("set-backed campaign: claim, dry run and resolve agree; non-members never count", { skip: !RUN }, async () => {
  const eventId = "tag101-claim";
  const res = await convertedCampaign(eventId);
  const stored = (await db.collection("events").doc(eventId).get()).data();
  assert.ok(JSON.stringify(stored.promotionalRules).length < 3000);
  assert.equal(stored.promotionalRules[0].selectedBarcodes, undefined);

  // 250 of members (exact, 12-digit prefix variant, name-only) -> 200 tier.
  const members = [
    { name: "سطر 1", barcode: CODES[10], price: 100, quantity: 1 },
    { name: "سطر 2", barcode: CODES[20].slice(0, -1), price: 100, quantity: 1 },
    { name: NAMES[7], barcode: "", price: 50, quantity: 1 },
    { name: "شركة تانية", barcode: "6299999999999", price: 900, quantity: 1 },
  ];
  await db.collection("receipts_transactions").doc("r-ok").set(receipt(eventId, members));

  const resolved = await resolveReceiptProductSetsHandler(db, { auth: ANON, data: { eventId, lines: members } });
  assert.deepEqual(resolved.rules.t200.selectedBarcodes.sort(), [CODES[10], CODES[20]].sort());
  assert.deepEqual(resolved.rules.t200.selectedProductNames, [NAMES[7]]);
  assert.ok(resolved.reads <= 4, `reads ${resolved.reads}`);

  const dry = await dryRunCampaignEligibilityHandler(db, { auth: ADMIN, data: { eventId, receiptId: "r-ok" } });
  assert.equal(dry.ok, true, dry.message);

  await claim(eventId, "r-ok", "g200");
  assert.equal(await remaining(eventId, "g200"), 4);

  // Only the outsider line (900) -> rejected, nothing decremented.
  await db.collection("receipts_transactions").doc("r-out").set(receipt(eventId, [members[3]]));
  await assert.rejects(claim(eventId, "r-out", "g200"));
  assert.equal(await remaining(eventId, "g200"), 4);
  assert.ok(res.docCount >= CODES.length + NAMES.length);
});

test("missing meta doc fails closed; edit save refuses an incomplete version", { skip: !RUN }, async () => {
  const eventId = "tag101-meta";
  const res = await convertedCampaign(eventId);
  await db.collection("events").doc(eventId).collection("products").doc(ps.metaDocId(res.setVersion)).delete();
  await db.collection("receipts_transactions").doc("r-meta")
    .set(receipt(eventId, [{ name: "سطر", barcode: CODES[1], price: 300, quantity: 1 }]));
  await assert.rejects(claim(eventId, "r-meta", "g200"), (e) => e.details && e.details.reason === "campaign_product_set_unavailable");
  assert.equal(await remaining(eventId, "g200"), 5);

  const rules = (await db.collection("events").doc(eventId).get()).data().promotionalRules;
  await assert.rejects(saveCampaignEditHandler(db, { auth: ADMIN, data: { eventId, fields: { promotionalRules: rules } } }),
    /لسه ما اتحفظتش/);
  const mixed = rules.concat([{ id: "inline", selectedBarcodes: ["1"] }]);
  await assert.rejects(saveCampaignEditHandler(db, { auth: ADMIN, data: { eventId, fields: { promotionalRules: mixed } } }),
    /بنفس الطريقة/);
});

test("prune keeps only the version the campaign references", { skip: !RUN }, async () => {
  const eventId = "tag101-prune";
  const first = await convertedCampaign(eventId);
  const second = await convertedCampaign(eventId);
  assert.notEqual(first.setVersion, second.setVersion);
  const out = await saveCampaignProductSetHandler(db, { auth: ADMIN, data: { eventId, mode: "prune" } });
  assert.deepEqual(out.kept, [second.setVersion]);
  assert.equal(out.deleted, first.docCount + 1);
  const left = await db.collection("events").doc(eventId).collection("products").where("setVersion", "==", first.setVersion).get();
  assert.equal(left.size, 0);
  await assert.rejects(saveCampaignProductSetHandler(db, { auth: ANON, data: { eventId, mode: "prune" } }));
});
