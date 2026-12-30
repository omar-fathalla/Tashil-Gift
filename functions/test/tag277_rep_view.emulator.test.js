/**
 * TAG-277 on the local emulator (demo-* only): whatever writes the campaign or
 * its stock, and in whatever order the triggers arrive, events/{id}/rep_view
 * ends equal to the campaign.
 *
 * Run from functions/: npm run test:emulator
 */
const test = require("node:test");
const assert = require("node:assert/strict");
const admin = require("../admin_sdk");
const { applyCampaignPrizeClaim } = require("../security_functions")._testing;
const { bulk, settlement } = require("../branch_allocations")._test;
const { deleteReceipt } = require("../receipt_delete");
const { buildRepView, syncRepView, sweepRepViews, onEventWritten, onStockUsedWritten } = require("../rep_view");
const { foldStockUsed, takeUsedOff, _test: { fixSwitch } } = require("../stock_used");
const { run } = require("../scripts/rep_view");

const PROJECT = process.env.GCLOUD_PROJECT || "";
const RUN = !!process.env.FIRESTORE_EMULATOR_HOST && PROJECT.startsWith("demo-");
const opts = { skip: !RUN && "needs the emulators" };
let db;

test.before(() => {
  if (!RUN) return;
  // A project of its own: the script below looks at every campaign there is.
  admin.initializeApp({ projectId: "demo-tag277" });
  db = admin.firestore();
});

const row = (b, g, n = 50) => ({
  giftId: g, name: `هدية ${g}`, giftType: "product", unitValue: 0, branchId: `b${b}`, branchName: `فرع ${b}`,
  allocatedQuantity: n, remainingQuantity: n,
});
async function seed(id, branches, stock = 50, gifts = ["cup", "pen"]) {
  const all = Array.from({ length: branches }, (_, b) => b);
  await db.doc(`events/${id}`).set({
    companySlug: "co", eventName: "مهرجان", isActive: true, isPromoterActive: true, balanceMode: "campaign_only",
    isAllBranches: false, branchIds: all.map((b) => `b${b}`), branchNames: all.map((b) => `فرع ${b}`),
    allocatedPrizes: all.flatMap((b) => gifts.map((g) => row(b, g, stock))),
  });
}
async function claim(id, name, b, gift = "cup") {
  await db.doc(`receipts_transactions/${id}_${name}`).set({
    campaignId: id, branch_id: `b${b}`, chances_earned: 1, status: "accepted", game_played: false,
  });
  return applyCampaignPrizeClaim(db, {
    eventId: id, receiptId: `${id}_${name}`, actor: { system: true, uid: "t" },
    decrements: [{ prizeIdentifier: gift, branchId: `b${b}`, count: 1, gameType: "claim" }],
    receiptPatch: { game_played: true },
  });
}
async function stored(id) {
  const snap = await db.collection(`events/${id}/rep_view`).get();
  return Object.fromEntries(snap.docs.map((d) => [d.id, d.data()]));
}
async function wanted(id) {
  const event = (await db.doc(`events/${id}`).get()).data();
  const used = (await db.collection(`events/${id}/stock_used`).get()).docs;
  return Object.fromEntries(buildRepView(event, takeUsedOff(event.allocatedPrizes, used).rows));
}
async function assertSame(id, step) {
  const clean = (docs) => {
    const out = structuredClone(JSON.parse(JSON.stringify(docs)));
    if (out.base) out.base.repView.sourceUpdatedAt = null;
    return out;
  };
  assert.deepEqual(clean(await stored(id)), clean(await wanted(id)), step);
}
/** What the two triggers do for a write that touched these branches. */
const eventTrigger = (id) => onEventWritten(db, id, {}, {});
async function usedTrigger(id, b) {
  const after = (await db.doc(`events/${id}/stock_used/b_b${b}`).get()).data();
  await onStockUsedWritten(db, { eventId: id, bucket: `b_b${b}` }, after);
}

test("after every kind of write the copy equals the campaign", opts, async () => {
  fixSwitch(db, true, true, true);
  const id = "T277_kinds";
  await seed(id, 3);
  await eventTrigger(id);
  await assertSame(id, "new campaign");
  assert.deepEqual(Object.keys(await stored(id)).sort(), ["b_b0", "b_b1", "b_b2", "base"]);

  await claim(id, "r0", 0);
  await usedTrigger(id, 0);
  await assertSame(id, "claim");
  assert.equal((await stored(id)).b_b0.rows[0].remainingQuantity, 49);
  assert.equal((await db.doc(`events/${id}`).get()).data().allocatedPrizes[0].remainingQuantity, 50);

  await foldStockUsed(db, id);
  assert.equal(await syncRepView(db, id), 0, "a fold changes no number, so nothing is written");
  await assertSame(id, "fold");

  await claim(id, "r1", 1);
  await usedTrigger(id, 1);
  await bulk(db, { events: [{ eventId: id, edits: [{ ...row(1, "cup"), from: 50, to: 60 }] }], movements: [] }, "co", "t");
  await eventTrigger(id);
  await assertSame(id, "balances save");
  assert.equal((await stored(id)).b_b1.rows[0].remainingQuantity, 59);

  assert.equal((await deleteReceipt(db, { receiptId: `${id}_r1` })).deleted, true);
  await eventTrigger(id);
  await assertSame(id, "receipt deleted");

  await settlement(db, {
    eventId: id, allocatedPrizes: (await db.doc(`events/${id}`).get()).data().allocatedPrizes
      .map((p) => ({ ...p, allocatedQuantity: 20, remainingQuantity: 20 })),
    settlement: { branchSnapshots: {}, totalAllocatedBefore: 1, totalClaimed: 1, totalReturned: 0, newAllocatedStock: 120 },
    movement: { giftId: id, giftName: "تسوية", movementType: "settlement_cycle", quantityChange: 0, previousTotal: 0, newTotal: 0, previousAvailable: 0, newAvailable: 0 },
  }, "co", "t");
  await eventTrigger(id);
  await assertSame(id, "settlement");

  await db.doc(`events/${id}`).update({ eventName: "اسم جديد", isPromoterActive: false });
  await eventTrigger(id);
  await assertSame(id, "campaign edited");
  assert.equal((await stored(id)).base.isPromoterActive, false);

  await db.doc(`events/${id}`).update({ branchIds: ["b0", "b2"], branchNames: ["فرع 0", "فرع 2"] });
  await eventTrigger(id);
  await assertSame(id, "branch removed");
  assert.equal((await stored(id)).b_b1, undefined);

  await db.doc(`events/${id}`).delete();
  await eventTrigger(id);
  assert.deepEqual(await stored(id), {});
});

test("triggers that come late, twice and in reverse end at the last state", opts, async () => {
  fixSwitch(db, true, true, true);
  const id = "T277_order";
  await seed(id, 3);
  await eventTrigger(id);
  await claim(id, "a", 0);
  await claim(id, "b", 1);
  await db.doc(`events/${id}`).update({ eventName: "بعد" });
  await claim(id, "c", 0);
  for (const late of [() => eventTrigger(id), () => usedTrigger(id, 0), () => usedTrigger(id, 1), () => usedTrigger(id, 0), () => eventTrigger(id)]) await late();
  await assertSame(id);

  // A run that read an older campaign can never write over a newer copy.
  await Promise.all([claim(id, "d", 2), syncRepView(db, id), syncRepView(db, id, { bucket: "b_b2" }), syncRepView(db, id)]);
  await Promise.all([usedTrigger(id, 2), eventTrigger(id)]);
  await assertSame(id);
});

test("anyStockLeft follows the last gift and its return", opts, async () => {
  fixSwitch(db, true, true, true);
  const id = "T277_last";
  await seed(id, 2, 1, ["cup"]);
  await eventTrigger(id);
  await claim(id, "a", 0);
  await usedTrigger(id, 0);
  assert.equal((await stored(id)).base.repView.anyStockLeft, true);
  await claim(id, "b", 1);
  await usedTrigger(id, 1);
  assert.equal((await stored(id)).base.repView.anyStockLeft, false);
  await foldStockUsed(db, id);
  await bulk(db, { events: [{ eventId: id, edits: [{ ...row(1, "cup"), from: 1, to: 3 }] }], movements: [] }, "co", "t");
  await eventTrigger(id);
  assert.equal((await stored(id)).base.repView.anyStockLeft, true);
  await assertSame(id);
});

test("200 gifts at the same time: none is refused and every branch is right", { ...opts, timeout: 240000 }, async () => {
  fixSwitch(db, true, true, true);
  const id = "T277_rush", branches = 20;
  await seed(id, branches);
  await eventTrigger(id);
  const jobs = Array.from({ length: 200 }, (_, i) => i);
  await Promise.all(Array.from({ length: branches }, async (_, b) => {
    for (const i of jobs.filter((n) => n % branches === b)) {
      await claim(id, `r${i}`, b, i % 3 ? "cup" : "pen");
      usedTrigger(id, b).catch(() => {}); // As the trigger does: beside the next claim.
    }
  }));
  await Promise.all(Array.from({ length: branches }, (_, b) => usedTrigger(id, b)));
  await eventTrigger(id);
  await assertSame(id);
  const docs = await stored(id);
  for (let b = 0; b < branches; b++) {
    assert.equal(docs[`b_b${b}`].rows.reduce((n, r) => n + r.remainingQuantity, 0), 90, `branch ${b}`);
  }
});

test("off: nothing is written; the script builds every copy and takes them away", opts, async () => {
  const id = "T277_switch";
  await seed(id, 2);
  fixSwitch(db, true, true, false);
  await eventTrigger(id);
  assert.deepEqual(await stored(id), {});
  const dry = await run(db, "show");
  assert.equal(dry.changedDocs[id], 3);
  assert.deepEqual(await stored(id), {});
  const on = await run(db, "on", 0);
  assert.deepEqual([on.on, on.failed], [true, 0]);
  await assertSame(id);
  assert.deepEqual((await run(db, "show")).changedDocs, {});
  // A write whose trigger was lost is picked up by the sweep.
  await db.doc(`events/${id}`).update({ eventName: "من غير trigger" });
  fixSwitch(db, true, true, false);
  assert.equal(await sweepRepViews(db), 0);
  fixSwitch(db, true, true, true);
  assert.equal(await sweepRepViews(db), 1);
  await assertSame(id);
  const off = await run(db, "off", 0);
  assert.equal(off.on, false);
  assert.deepEqual(await stored(id), {});
});
