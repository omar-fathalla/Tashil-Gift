/**
 * TAG-233 on the local emulators (demo-* only): receipts are deleted while
 * other branches claim gifts and the waiting counts are folded. Every row must
 * end at what the remaining receipts say.
 *
 * Run from functions/: npm run test:emulator
 */
const test = require("node:test");
const assert = require("node:assert");
const admin = require("../admin_sdk");
const { applyCampaignPrizeClaim } = require("../security_functions")._testing;
const { deleteReceipt } = require("../receipt_delete");
const { foldStockUsed, _test: { fixSwitch } } = require("../stock_used");

const PROJECT = process.env.GCLOUD_PROJECT || "";
const RUN = !!process.env.FIRESTORE_EMULATOR_HOST && PROJECT.startsWith("demo-");
const opts = { skip: !RUN && "needs the emulators" };
const STOCK = 20;
let db;

test.before(() => {
  if (!RUN) return;
  admin.initializeApp({ projectId: PROJECT });
  db = admin.firestore();
});

async function seed(id, branches) {
  await db.doc(`events/${id}`).set({
    companySlug: `co-${id}`, isActive: true, balanceMode: "campaign_only",
    allocatedPrizes: Array.from({ length: branches }, (_, b) => ({
      giftId: "cup", name: "هدية cup", giftType: "product", unitValue: 0, branchId: `b${b}`, branchName: `فرع ${b}`,
      allocatedQuantity: STOCK, remainingQuantity: STOCK,
    })),
  });
}
const receipt = (id, name, b) => db.doc(`receipts_transactions/${id}_${name}`).set({
  campaignId: id, branch_id: `b${b}`, chances_earned: 1, status: "accepted", game_played: false,
});
const claim = (id, name, b) => applyCampaignPrizeClaim(db, {
  eventId: id, receiptId: `${id}_${name}`, actor: { system: true, uid: "t" },
  decrements: [{ prizeIdentifier: "cup", branchId: `b${b}`, count: 1, gameType: "claim" }],
  receiptPatch: { game_played: true },
});
const left = async (id) => {
  await foldStockUsed(db, id);
  return (await db.doc(`events/${id}`).get()).data().allocatedPrizes.map((p) => p.remainingQuantity);
};

test("deletes and claims at the same moment: no deduction and no return is lost", opts, async () => {
  for (const on of [true, false]) {
    fixSwitch(db, on);
    const id = `T233_${on ? "on" : "off"}`;
    // The emulator's locks time out when many write the one campaign doc.
    const branches = on ? 6 : 2;
    await seed(id, branches);
    for (let b = 0; b < branches; b++) {
      await receipt(id, `old${b}`, b);
      await receipt(id, `new${b}`, b);
      await claim(id, `old${b}`, b);
    }
    const work = [];
    for (let b = 0; b < branches; b++) {
      work.push(claim(id, `new${b}`, b));
      if (b % 2 === 0) {
        // The same receipt from two tabs.
        work.push(deleteReceipt(db, { receiptId: `${id}_old${b}` }));
        work.push(deleteReceipt(db, { receiptId: `${id}_old${b}` }));
      }
    }
    if (on) work.push(foldStockUsed(db, id));
    await Promise.all(work);
    assert.deepStrictEqual(await left(id), Array.from({ length: branches }, (_, b) => STOCK - (b % 2 === 0 ? 1 : 2)));
  }
});

test("a gift handed out between the delete's read and its write stays off the stock", opts, async () => {
  for (const on of [true, false]) {
    fixSwitch(db, on);
    const id = `T233_between_${on ? "on" : "off"}`;
    await seed(id, 2);
    await receipt(id, "old", 0);
    await receipt(id, "new", 1);
    await claim(id, "old", 0);
    await foldStockUsed(db, id);

    // What the page did before TAG-233: read, a claim lands, write the list back.
    const ref = db.doc(`events/${id}`);
    const rows = (await ref.get()).data().allocatedPrizes;
    await claim(id, "new", 1);
    await foldStockUsed(db, id);
    rows[0].remainingQuantity += 1;
    await ref.update({ allocatedPrizes: rows });
    assert.deepStrictEqual(await left(id), [STOCK, STOCK], "the old way loses the second branch's deduction");

    // Now: the claim starts while the delete holds its read.
    await seed(id, 2);
    await receipt(id, "new", 1);
    let other;
    const real = db.runTransaction.bind(db);
    db.runTransaction = (fn, o) => real(async (tx) => {
      const out = await fn(tx);
      if (!other) {
        db.runTransaction = real;
        other = claim(id, "new", 1).then(() => foldStockUsed(db, id));
        await new Promise((r) => setTimeout(r, 300));
      }
      return out;
    }, o);
    await ref.update({ allocatedPrizes: (await ref.get()).data().allocatedPrizes.map((p, i) => ({ ...p, remainingQuantity: STOCK - (i === 0 ? 1 : 0) })) });
    try {
      await deleteReceipt(db, { receiptId: `${id}_old` });
    } finally {
      db.runTransaction = real;
    }
    await other;
    assert.deepStrictEqual(await left(id), [STOCK, STOCK - 1]);
  }
});
