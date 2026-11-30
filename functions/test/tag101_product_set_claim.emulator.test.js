/**
 * TAG-101 on the emulators (demo- project only): the real claim transaction
 * (applyCampaignPrizeClaim) on a campaign whose rules live in
 * events/{id}/products gives the same result as the same campaign inline,
 * for every actor (admin/staff, anonymous rep / customer, partner ops, the
 * WhatsApp webhook system actor) on an exclusive and a consuming ladder.
 * Plus: fail closed when the version's meta is missing, of another hash, or
 * the rule was erased by an old editor; an old client is told to update;
 * a claim racing with a new version + prune keeps reading its own version.
 *
 * Run from functions/: npm run test:emulator
 */
const test = require("node:test");
const assert = require("node:assert/strict");
const admin = require("../admin_sdk");
const { applyCampaignPrizeClaim } = require("../security_functions")._testing;
const ps = require("../product_set");
const { writeVersion, pruneVersions } = require("../product_set_callables");

const PROJECT = process.env.GCLOUD_PROJECT || "";
const RUN = !!process.env.FIRESTORE_EMULATOR_HOST && PROJECT.startsWith("demo-");
const DAY = 24 * 3600 * 1000;
let db;

const CODES = Array.from({ length: 600 }, (_, i) => `62211550${String(10000 + i)}`);
const NAMES = Array.from({ length: 200 }, (_, i) => `منتج تجريبي ${i}`).concat(["دوف صابون 135 جم"]);

function rules(mode) {
  const gift = (id, value) => (mode === "consuming"
    ? { rewardOptions: [{ kind: "voucher", giftId: id, giftType: "voucher", voucherAmount: value, label: `فواتشر ${value}` }] }
    : { linkedGifts: [{ giftId: id, giftName: `فواتشر ${value}`, quantity: 1, unitValue: value, giftType: "voucher" }] });
  return [
    Object.assign({ id: "t200", ruleTitle: "200", conditionType: "by_spend", minSpend: 200, triggerProduct: "يونيليفر",
      selectedBarcodes: CODES, selectedProductNames: NAMES }, gift("g50", 50)),
    Object.assign({ id: "t400", ruleTitle: "400", conditionType: "by_spend", minSpend: 400, triggerProduct: "يونيليفر",
      selectedBarcodes: CODES, selectedProductNames: NAMES }, gift("g100", 100)),
  ];
}

function campaign(mode, extra = {}) {
  const now = Date.now();
  return Object.assign({
    eventName: `TAG-101 ${mode}`, companySlug: "unilever-fixture", isActive: true,
    startDate: admin.firestore.Timestamp.fromMillis(now - 10 * DAY),
    endDate: admin.firestore.Timestamp.fromMillis(now + 10 * DAY),
    spendLadderMode: mode, allowMultipleChances: true, maxChancesPerReceipt: 3, balanceMode: "campaign_only",
    promotionalRules: rules(mode),
    allocatedPrizes: [
      { giftId: "g50", name: "فواتشر 50", giftType: "voucher", unitValue: 50, branchId: "b1", remainingQuantity: 10 },
      { giftId: "g100", name: "فواتشر 100", giftType: "voucher", unitValue: 100, branchId: "b1", remainingQuantity: 10 },
    ],
  }, extra);
}

// 260 by a 12-digit variant of a 13-digit set barcode, 180 by name only, plus
// an outsider: 440 counts -> the 400 tier (exclusive) / one 400 round (consuming).
const LINES = [
  { name: "شامبو", barcode: CODES[3].slice(0, -1), price: 260, quantity: 1, isTargetCompany: true },
  { name: "دوف - صابون 135 جم", barcode: "", price: 180, quantity: 1, isTargetCompany: true },
  { name: "نسكافيه", barcode: "1234567890123", price: 300, quantity: 1, isTargetCompany: false },
];

async function convert(eventId, event) {
  const res = await writeVersion(db, eventId, event.promotionalRules.map((r) => ({
    id: r.id, selectedBarcodes: r.selectedBarcodes, selectedProductNames: r.selectedProductNames })), "test", Date.now());
  return Object.assign({}, event, {
    productSetRuleIds: event.promotionalRules.map((r) => r.id).sort(),
    promotionalRules: event.promotionalRules.map((r) => {
      const out = Object.assign({}, r, res.rules[r.id], { productSetVersion: res.productSetVersion });
      delete out.selectedBarcodes;
      delete out.selectedProductNames;
      return out;
    }),
  });
}

async function seed(eventId, event, receiptId, uid) {
  await db.collection("events").doc(eventId).set(event);
  await db.collection("receipts_transactions").doc(receiptId).set({
    campaignId: eventId, submittedByUid: uid, branch_id: "b1", chances_earned: 2, game_played: false,
    timestamp: admin.firestore.Timestamp.now(), extracted_products: LINES,
  });
}

const ACTORS = {
  admin: { staff: true, uid: "admin1", clientSupportsProductSets: true },
  anonymous: { anonymous: true, uid: "rep1", clientSupportsProductSets: true },
  partner: { partner: true, uid: "rep1", clientSupportsProductSets: true, token: { companySlug: "unilever-fixture", partnerAccess: "ops" } },
  whatsapp: { system: true, uid: "waha-webhook" },
};

const decrementsFor = (mode) => (mode === "consuming"
  ? [{ prizeIdentifier: "g100", branchId: "b1", count: 1, unitValue: 100, isVoucher: true, gameType: "chooseGift", claimSlot: 0 }]
  : [{ prizeIdentifier: "g100", branchId: "b1", count: 1 }, { prizeIdentifier: "g50", branchId: "b1", count: 1 }]);

async function runClaim(eventId, receiptId, actor, mode) {
  try {
    const out = await applyCampaignPrizeClaim(db, { eventId, receiptId, actor, decrements: decrementsFor(mode), receiptPatch: { game_played: true } });
    const ev = (await db.collection("events").doc(eventId).get()).data();
    const r = (await db.collection("receipts_transactions").doc(receiptId).get()).data();
    return { ok: true, granted: out.applied.map((a) => [a.prizeIdentifier, a.count]), stock: ev.allocatedPrizes.map((p) => p.remainingQuantity),
      remaining: r.remaining_chances, trimmed: out.trimmed };
  } catch (e) {
    return { ok: false, code: e.code, reason: e.details && e.details.reason };
  }
}

test.before(() => {
  if (!RUN) return;
  admin.initializeApp({ projectId: PROJECT });
  db = admin.firestore();
});

for (const mode of ["exclusive", "consuming"]) {
  for (const [name, actor] of Object.entries(ACTORS)) {
    test(`${mode} / ${name}: product-set campaign claims exactly like the inline one`, { skip: !RUN }, async () => {
      const inline = campaign(mode);
      await seed(`I_${mode}_${name}`, inline, `RI_${mode}_${name}`, "rep1");
      const expected = await runClaim(`I_${mode}_${name}`, `RI_${mode}_${name}`, actor, mode);
      const converted = await convert(`P_${mode}_${name}`, campaign(mode));
      await seed(`P_${mode}_${name}`, converted, `RP_${mode}_${name}`, "rep1");
      const got = await runClaim(`P_${mode}_${name}`, `RP_${mode}_${name}`, actor, mode);
      assert.deepEqual(got, expected);
      assert.equal(expected.ok, true, JSON.stringify(expected));
      // The claim never writes the hydrated lists back.
      const ev = (await db.collection("events").doc(`P_${mode}_${name}`).get()).data();
      assert.ok(ev.promotionalRules.every((r) => r.selectedBarcodes === undefined && r.productSetVersion));
    });
  }
}

async function convertedSeed(id) {
  const ev = await convert(`F_${id}`, campaign("exclusive"));
  await seed(`F_${id}`, ev, `RF_${id}`, "rep1");
  return ev;
}
const claimF = (id, actor = ACTORS.anonymous) => runClaim(`F_${id}`, `RF_${id}`, actor, "exclusive");

test("fail closed: the version's meta doc is missing", { skip: !RUN }, async () => {
  const ev = await convertedSeed("nometa");
  await db.collection("events").doc("F_nometa").collection("products").doc(ps.metaDocId(ev.promotionalRules[0].productSetVersion)).delete();
  const out = await claimF("nometa");
  assert.deepEqual([out.ok, out.reason], [false, "product_set_unavailable"]);
  const stock = (await db.collection("events").doc("F_nometa").get()).data().allocatedPrizes.map((p) => p.remainingQuantity);
  assert.deepEqual(stock, [10, 10]);
});

test("fail closed: another hash on the rule, for staff too", { skip: !RUN }, async () => {
  const ev = await convertedSeed("hash");
  ev.promotionalRules[0].productSetHash = "0".repeat(64);
  await db.collection("events").doc("F_hash").set(ev);
  assert.equal((await claimF("hash", ACTORS.admin)).reason, "product_set_unavailable");
});

test("fail closed: an old editor dropped the rule's set (marker still on the campaign)", { skip: !RUN }, async () => {
  const ev = await convertedSeed("erased");
  ev.promotionalRules = ev.promotionalRules.map((r) => ({ id: r.id, conditionType: r.conditionType, minSpend: r.minSpend, linkedGifts: r.linkedGifts }));
  await db.collection("events").doc("F_erased").set(ev);
  assert.equal((await claimF("erased")).reason, "product_set_unavailable");
});

test("an old client (no capability) is told to update and nothing is written", { skip: !RUN }, async () => {
  await convertedSeed("old");
  const out = await claimF("old", { anonymous: true, uid: "rep1" });
  assert.deepEqual([out.ok, out.reason], [false, "client_update_required"]);
});

test("race: a new version is written and pruned while the campaign still points at the old one", { skip: !RUN }, async () => {
  const ev = await convertedSeed("race");
  const old = ev.promotionalRules[0].productSetVersion;
  // Admin writes the next version (not yet saved on the campaign) and runs prune.
  await writeVersion(db, "F_race", [{ id: "t200", selectedBarcodes: ["1"], selectedProductNames: [] }, { id: "t400", selectedBarcodes: ["1"], selectedProductNames: [] }], "test", Date.now());
  const [claimOut, pruneOut] = await Promise.all([claimF("race"), pruneVersions(db, "F_race", { graceMs: 0 })]);
  assert.equal(claimOut.ok, true, JSON.stringify(claimOut));
  assert.ok(!pruneOut.pruned.includes(old), "the referenced version is never pruned");
  assert.ok(await ps.readMeta(db, "F_race", old));
});
