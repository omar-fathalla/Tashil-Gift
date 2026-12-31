/**
 * TAG-266 on the local Firestore emulator (demo-* only): a rush of claims with
 * branchStockLive on leaves the campaign doc alone, and nothing is lost when
 * it is brought up to date in the middle of it.
 */
const test = require("node:test");
const assert = require("node:assert");
const admin = require("../admin_sdk");
const { applyCampaignPrizeClaim } = require("../security_functions")._testing;
const {
  foldStockUsed, readUsed, stockAfterCount, sweepStockUsed, takeUsedOff, usedCollection, _test: { fixSwitch },
} = require("../stock_used");

const PROJECT = process.env.GCLOUD_PROJECT || "";
const RUN = !!process.env.FIRESTORE_EMULATOR_HOST && PROJECT.startsWith("demo-");
const opts = { skip: !RUN && "needs the emulators" };
const BRANCHES = 36;
let db;

test.before(() => {
  if (!RUN) return;
  // Its own project: the functions emulator reads the real switch (off) and
  // would bring these campaigns up to date in the middle of the test.
  admin.initializeApp({ projectId: `${PROJECT}-tag266` });
  db = admin.firestore();
});

/** About the size of the real campaign: 36 branches, 10 gifts. */
async function seed(id, stock = 100) {
  const allocatedPrizes = [];
  for (let b = 0; b < BRANCHES; b++) {
    for (let g = 0; g < 10; g++) {
      allocatedPrizes.push({
        giftId: `gift_${g}_0123456789abcdef`, name: `هدية المهرجان رقم ${g}`, giftType: "product", unitValue: 0,
        branchId: `fathalla_${200 + b}`, branchName: `فرع فتح الله رقم ${200 + b}`,
        allocatedQuantity: stock, remainingQuantity: stock,
      });
    }
  }
  await db.doc(`events/${id}`).set({
    companySlug: `co-${id}`, isActive: true, balanceMode: "campaign_only", allowMultipleChances: false, allocatedPrizes,
  });
}

const claim = (id, i) => applyCampaignPrizeClaim(db, {
  eventId: id, actor: { staff: true, uid: "t" },
  decrements: [{ prizeIdentifier: `gift_${i % 10}_0123456789abcdef`, branchId: `fathalla_${200 + (i % BRANCHES)}`, count: 1, gameType: "claim" }],
});

/**
 * Several claims share a branch here, and the emulator gives a waiting one up
 * ("Transaction lock timeout") when the test machine is slow. An aborted claim
 * wrote nothing, so it is sent again; the counts below catch one taken twice.
 */
async function claimOnBusyMachine(id, i) {
  for (let left = 3; ; left--) {
    try {
      return await claim(id, i);
    } catch (e) {
      if (left === 0 || e.code !== 10 || !/lock timeout/i.test(e.message)) throw e;
    }
  }
}

const shown = (id) => db.runTransaction(async (tx) => {
  const event = await tx.get(db.doc(`events/${id}`));
  return takeUsedOff(event.data().allocatedPrizes, await readUsed(db, tx, id)).rows
    .reduce((sum, r) => sum + r.remainingQuantity, 0);
}, { readOnly: true });

test("200 claims together: the campaign doc is not written, the shown stock is right", opts, async (t) => {
  fixSwitch(db, true, true);
  const id = "T266_rush";
  await seed(id);
  const ref = db.doc(`events/${id}`);
  const start = (await ref.get()).updateTime;
  let campaignSends = -1; // the first snapshot
  const stop = ref.onSnapshot(() => { campaignSends++; });
  t.after(stop); // an open listener keeps the process alive when the test fails
  const began = Date.now();
  await Promise.all(Array.from({ length: 200 }, (_, i) => claimOnBusyMachine(id, i)));
  assert.ok((await ref.get()).updateTime.isEqual(start), "a claim wrote the campaign doc");
  assert.strictEqual(await shown(id), 360 * 100 - 200);
  assert.strictEqual(campaignSends, 0);
  const size = (d) => Buffer.byteLength(JSON.stringify(d));
  const branch = await usedCollection(db, id).doc("b_fathalla_200").get();
  console.log(`TAG-266 | 200 claims ${Date.now() - began} ms | per claim an open page got ${size((await ref.get()).data())} bytes, now ${size(branch.data())}`);

  const totals = await sweepStockUsed(db);
  assert.strictEqual(totals.failed, 0);
  assert.strictEqual(await shown(id), 360 * 100 - 200);
  assert.strictEqual((await ref.get()).data().allocatedPrizes.reduce((sum, r) => sum + r.remainingQuantity, 0), 360 * 100 - 200);
});

test("claims while the counts are being moved: nothing is lost or taken twice", opts, async () => {
  fixSwitch(db, true, true);
  const id = "T266_fold";
  await seed(id);
  const work = Array.from({ length: 60 }, (_, i) => claim(id, i));
  for (let k = 0; k < 4; k++) work.push(foldStockUsed(db, id));
  await Promise.all(work);
  assert.strictEqual(await shown(id), 360 * 100 - 60);
  await foldStockUsed(db, id);
  assert.strictEqual(await shown(id), 360 * 100 - 60);
});

test("the trigger sees the stock before and after its own claim", opts, async () => {
  fixSwitch(db, true, true);
  const id = "T266_trigger";
  await seed(id, 1);
  await claim(id, 0);
  const after = (await usedCollection(db, id).doc("b_fathalla_200").get()).data();
  const stock = await stockAfterCount(db, id, "b_fathalla_200", null, after);
  assert.deepStrictEqual([stock.before[0].remainingQuantity, stock.rows[0].remainingQuantity, stock.ranOut], [1, 0, true]);
});
