/**
 * TAG-327 on the local emulators (demo-* only): the agency saves balances from
 * the phone while gifts are given and somebody else saves too. Two people on
 * one cell: one wins, the other is told. No gift comes back, none is lost.
 *
 * Run from functions/: npm run test:emulator
 */
const test = require("node:test");
const assert = require("node:assert");
const admin = require("../admin_sdk");
const { applyCampaignPrizeClaim } = require("../security_functions")._testing;
const { updateBranchAllocationsHandler } = require("../branch_allocations");
const { foldStockUsed, usedCollection, _test: { fixSwitch } } = require("../stock_used");

const PROJECT = process.env.GCLOUD_PROJECT || "";
const RUN = !!process.env.FIRESTORE_EMULATOR_HOST && PROJECT.startsWith("demo-");
const opts = { skip: !RUN && "needs the emulators" };
let db;

test.before(() => {
  if (!RUN) return;
  admin.initializeApp({ projectId: PROJECT });
  db = admin.firestore();
});

const row = (branchId, giftId) => ({
  giftId, name: `هدية ${giftId}`, giftType: "product", unitValue: 0, branchId, branchName: `فرع ${branchId}`,
});

async function seed(id, { receipts }) {
  await db.doc(`events/${id}`).set({
    companySlug: "co", eventName: id, isActive: true, balanceMode: "campaign_only", allowMultipleChances: false,
    maxChancesPerReceipt: 1, branchIds: ["b0", "b1"], branchNames: ["فرع b0", "فرع b1"],
    allocatedPrizes: ["b0", "b1"].flatMap((b) => ["cup", "pen"].map((g) => ({
      ...row(b, g), allocatedQuantity: 50, remainingQuantity: 50,
    }))),
  });
  for (let i = 0; i < receipts; i++) {
    await db.doc(`receipts_transactions/${id}_${i}`).set({
      campaignId: id, submittedByUid: `u${i}`, branch_id: `b${i % 2}`, chances_earned: 1, status: "accepted",
      timestamp: admin.firestore.Timestamp.now(), game_played: false,
    });
  }
}

const person = (name) => db.doc(`portal_people/${name}`).set({
  name, status: "approved", credVersion: 1, companies: { co: { role: "agency_ops", access: "ops" } },
});

/** The call as the phone makes it: the token of one person, and the changed cells. */
const save = (personId, id, edits, token = {}) => updateBranchAllocationsHandler(db, {
  auth: personId === null ? { uid: "anon", token: { firebase: { sign_in_provider: "anonymous" } } } : {
    uid: personId,
    token: { role: "partner", companySlug: "co", partnerAccess: "ops", portalRole: "agency_ops", personId, credVersion: 1, ...token },
  },
  app: { appId: "test" }, rawRequest: { headers: {} },
  data: { action: "bulk", companySlug: "co", events: [{ eventId: id, edits }] },
});

const claim = (id, i) => applyCampaignPrizeClaim(db, {
  eventId: id, receiptId: `${id}_${i}`, actor: { system: true, uid: "t" },
  decrements: [{ prizeIdentifier: "cup", branchId: `b${i % 2}`, count: 1, gameType: "claim" }],
  receiptPatch: { game_played: true },
});

async function cups(id) {
  await foldStockUsed(db, id);
  assert.strictEqual((await usedCollection(db, id).where("units", ">", 0).get()).size, 0);
  return (await db.doc(`events/${id}`).get()).data().allocatedPrizes.filter((p) => p.giftId === "cup")
    .map((p) => `${p.branchId} ${p.allocatedQuantity}-${p.remainingQuantity}`);
}

for (const on of [true, false]) {
  test(`two people save the same cell while gifts are given (stock queue ${on ? "on" : "off"})`, opts, async () => {
    const id = `T327_${on ? "on" : "off"}`;
    await Promise.all([seed(id, { receipts: 6 }), person("sara"), person("omar")]);
    fixSwitch(db, on);
    const out = await Promise.allSettled([
      save("sara", id, [{ ...row("b0", "cup"), from: 50, to: 70 }]),
      save("omar", id, [{ ...row("b0", "cup"), from: 50, to: 60 }]),
      ...Array.from({ length: 6 }, (_, i) => claim(id, i)),
    ]);
    const saves = out.slice(0, 2);
    for (const r of out.slice(2)) assert.strictEqual(r.status, "fulfilled", r.reason && r.reason.message);
    const won = saves.findIndex((r) => r.status === "fulfilled");
    const lost = saves.filter((r) => r.status === "rejected");
    assert.strictEqual(lost.length, 1, saves.map((r) => r.reason && r.reason.message).join(" | "));
    assert.deepStrictEqual(lost[0].reason.details, { reason: "balance_changed" });
    const quota = won === 0 ? 70 : 60;
    assert.deepStrictEqual(await cups(id), [`b0 ${quota}-${quota - 3}`, "b1 50-47"]);

    // The one who lost saves again from the number of now, and is named.
    const again = won === 0 ? "omar" : "sara";
    await save(again, id, [{ ...row("b0", "cup"), from: quota, to: 40 }]);
    assert.deepStrictEqual(await cups(id), ["b0 40-37", "b1 50-47"]);
    const log = await db.collection("gift_stock_movements").where("companySlug", "==", "co").get();
    const names = log.docs.map((d) => d.data()).filter((m) => JSON.stringify(m).includes(id) && /^branch_allocation_/.test(m.movementType)).map((m) => m.performedBy);
    assert.deepStrictEqual(names.sort(), ["omar", "sara"]);
  });
}

test("who may not save: anonymous, view only, another company, a stopped person", opts, async () => {
  const id = "T327_no";
  await Promise.all([seed(id, { receipts: 0 }), person("sara")]);
  const edits = [{ ...row("b0", "cup"), from: 50, to: 70 }];
  const refused = (p) => assert.rejects(p, (e) => ["permission-denied", "unauthenticated"].includes(e.code));
  await refused(save(null, id, edits));
  await refused(save("sara", id, edits, { partnerAccess: "read" }));
  await refused(save("sara", id, edits, { companySlug: "other" }));
  await refused(save("sara", id, edits, { lockedEventId: "another" }));
  await db.doc("portal_people/sara").update({ status: "disabled" });
  await refused(save("sara", id, edits));
  assert.deepStrictEqual(await cups(id), ["b0 50-50", "b1 50-50"]);
});
