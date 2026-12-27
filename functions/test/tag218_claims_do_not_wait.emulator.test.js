/**
 * TAG-218 on the local emulators (demo-* only): simultaneous claims with the
 * stock queue on and off, while balances are saved and counts are folded.
 * The timings are printed; the emulator's locks are stricter than the real
 * Firestore, so only compare them with each other.
 *
 * Run from functions/: npm run test:emulator
 */
const test = require("node:test");
const assert = require("node:assert");
const admin = require("../admin_sdk");
const { applyCampaignPrizeClaim } = require("../security_functions")._testing;
const { bulk } = require("../branch_allocations")._test;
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

const queue = (on) => fixSwitch(db, on);

/** 35 branches, like the real campaign, with a receipt per claim. */
async function seed(id, { branches = 35, stock = 100, receipts = 0 } = {}) {
  const allocatedPrizes = [];
  for (let b = 0; b < branches; b++) {
    for (const g of ["cup", "pen"]) {
      allocatedPrizes.push({
        giftId: g, name: `هدية ${g}`, giftType: "product", unitValue: 0, branchId: `b${b}`, branchName: `فرع ${b}`,
        allocatedQuantity: stock, remainingQuantity: stock,
      });
    }
  }
  await db.doc(`events/${id}`).set({
    companySlug: `co-${id}`, isActive: true, balanceMode: "campaign_only", allowMultipleChances: false,
    maxChancesPerReceipt: 1, allocatedPrizes,
  });
  const batch = db.batch();
  for (let i = 0; i < receipts; i++) {
    batch.set(db.doc(`receipts_transactions/${id}_${i}`), {
      campaignId: id, submittedByUid: `u${i}`, branch_id: `b${i % branches}`, chances_earned: 1, status: "accepted",
      timestamp: admin.firestore.Timestamp.now(), game_played: false,
    });
  }
  await batch.commit();
}

const claim = (id, i, branch, giftId = "cup") => applyCampaignPrizeClaim(db, {
  eventId: id, receiptId: `${id}_${i}`, actor: { system: true, uid: "t" },
  decrements: [{ prizeIdentifier: giftId, branchId: `b${branch}`, count: 1, gameType: "claim" }],
  receiptPatch: { game_played: true },
});

/** What a branch really has left: the campaign minus what is still waiting. */
async function cups(id, branch) {
  await foldStockUsed(db, id);
  return db.runTransaction(async (tx) => {
    const event = await tx.get(db.doc(`events/${id}`));
    const used = await tx.get(usedCollection(db, id).doc(`b_b${branch}`));
    const row = event.data().allocatedPrizes.find((p) => p.giftId === "cup" && p.branchId === `b${branch}`);
    return row.remainingQuantity - Object.entries((used.data() || {}).used || {})
      .reduce((sum, [key, u]) => sum + (key.startsWith("g:cup") ? u.n : 0), 0);
  });
}

test("claims of different branches at the same moment: all go through, timings", opts, async () => {
  for (const on of [false, true]) {
    queue(on);
    // Without the queue, more at once can run into the emulator's lock timeout:
    // that is the wait this ticket removes.
    for (const n of on ? [1, 5, 10, 20] : [1, 3]) {
      const id = `T218_${on ? "on" : "off"}_${n}`;
      await seed(id, { receipts: n });
      const times = await Promise.all(Array.from({ length: n }, async (_, i) => {
        const t = Date.now();
        await claim(id, i, i);
        return Date.now() - t;
      }));
      times.sort((a, b) => a - b);
      console.log(`TAG-218 queue ${on ? "on " : "off"} | ${n} branches together | middle ${times[Math.floor(n / 2)]} ms | slowest ${times[n - 1]} ms`);
      for (let b = 0; b < n; b++) assert.strictEqual(await cups(id, b), 99);
    }
  }
});

test("claims of one branch never hand out more than its stock", opts, async () => {
  for (const on of [false, true]) {
    queue(on);
    const id = `T218_last_${on ? "on" : "off"}`;
    await seed(id, { branches: 3, stock: 3, receipts: 5 });
    const t = Date.now();
    const out = await Promise.allSettled(Array.from({ length: 5 }, (_, i) => claim(id, i, 1)));
    console.log(`TAG-218 queue ${on ? "on " : "off"} | 5 claims in one branch with 3 left | ${Date.now() - t} ms`);
    assert.strictEqual(out.filter((r) => r.status === "fulfilled").length, 3,
      out.filter((r) => r.status === "rejected").map((r) => r.reason.message).join(" | "));
    assert.strictEqual(await cups(id, 1), 0);
  }
});

test("claims, folds and balance saves together, the switch flipped midway: nothing is lost", opts, async () => {
  const id = "T218_mix";
  await seed(id, { branches: 4, stock: 50, receipts: 24 });
  queue(true);
  const claims = async (from, to) => Promise.all(Array.from({ length: to - from }, (_, k) => claim(id, from + k, (from + k) % 4)));
  // As the screen does it: read the campaign, add 10 to one branch, save.
  const addTen = async () => {
    const rows = (await db.doc(`events/${id}`).get()).data().allocatedPrizes;
    const row = rows.find((p) => p.giftId === "cup" && p.branchId === "b3");
    row.allocatedQuantity += 10;
    row.remainingQuantity += 10;
    await bulk(db, { events: [{ eventId: id, allocatedPrizes: rows }], movements: [] }, `co-${id}`.toLowerCase(), "t");
  };
  await claims(0, 8);
  await Promise.all([claims(8, 16), foldStockUsed(db, id), foldStockUsed(db, id)]);
  queue(false);
  await Promise.all([claims(16, 20), foldStockUsed(db, id)]);
  queue(true);
  await claims(20, 24);
  // TAG-216: also when the counts reach the campaign between the read and the save.
  await addTen();
  assert.deepStrictEqual([await cups(id, 0), await cups(id, 1), await cups(id, 2), await cups(id, 3)], [44, 44, 44, 54]);
  const waiting = await usedCollection(db, id).where("units", ">", 0).get();
  assert.strictEqual(waiting.size, 0);
});

test("a balances screen read before the counts moved: the save goes through and no stock comes back", opts, async () => {
  const id = "T218_old_screen";
  await seed(id, { branches: 2, stock: 50, receipts: 1 });
  queue(true);
  const rows = (await db.doc(`events/${id}`).get()).data().allocatedPrizes;
  await claim(id, 0, 0);
  await foldStockUsed(db, id);
  await bulk(db, { events: [{ eventId: id, allocatedPrizes: rows }], movements: [] }, `co-${id}`.toLowerCase(), "t");
  assert.deepStrictEqual([await cups(id, 0), await cups(id, 1)], [49, 50]);
});

test("TAG-216: claims land while edited cells are saved, queue on and off: nothing is lost", opts, async () => {
  for (const on of [true, false]) {
    const id = `T216_mix_${on ? "on" : "off"}`;
    await seed(id, { branches: 4, stock: 50, receipts: 16 });
    queue(on);
    const cell = (await db.doc(`events/${id}`).get()).data().allocatedPrizes.find((p) => p.giftId === "cup" && p.branchId === "b3");
    const save = async () => {
      for (let k = 0; k < 4; k++) {
        const from = cell.allocatedQuantity + k * 10;
        await bulk(db, { events: [{ eventId: id, edits: [Object.assign({}, cell, { from, to: from + 10 })] }] }, `co-${id}`.toLowerCase(), "t");
      }
    };
    await Promise.all([save(), ...Array.from({ length: 16 }, (_, i) => claim(id, i, i % 4))]);
    await foldStockUsed(db, id);
    assert.deepStrictEqual([await cups(id, 0), await cups(id, 1), await cups(id, 2), await cups(id, 3)], [46, 46, 46, 86]);
  }
});

test("the trigger brings the campaign up to date by itself", { skip: !process.env.FIREBASE_AUTH_EMULATOR_HOST && "needs the functions emulator" }, async () => {
  const id = "T218_trigger";
  await seed(id, { branches: 2, receipts: 2 });
  queue(true);
  await Promise.all([claim(id, 0, 0), claim(id, 1, 1)]);
  let rows;
  for (let i = 0; i < 40; i++) {
    rows = (await db.doc(`events/${id}`).get()).data().allocatedPrizes;
    if (rows[0].remainingQuantity === 99 && rows[2].remainingQuantity === 99) return;
    await new Promise((r) => setTimeout(r, 500));
  }
  assert.fail(`still ${rows.map((p) => p.remainingQuantity)}`);
});
