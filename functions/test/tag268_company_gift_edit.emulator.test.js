/**
 * TAG-268 on the local emulators (demo-* only): a gift is renamed, gets a
 * picture or is asked to be deleted while other branches claim. Every deduction stays, with
 * the stock_used switches (TAG-218, TAG-266) off and on.
 *
 * Run from functions/: npm run test:emulator
 */
const test = require("node:test");
const assert = require("node:assert");
const admin = require("../admin_sdk");
const { applyCampaignPrizeClaim } = require("../security_functions")._testing;
const { updateGift, deleteGift } = require("../company_gift_edit");
const { foldStockUsed, _test: { fixSwitch } } = require("../stock_used");

const PROJECT = process.env.GCLOUD_PROJECT || "";
const RUN = !!process.env.FIRESTORE_EMULATOR_HOST && PROJECT.startsWith("demo-");
const opts = { skip: !RUN && "needs the emulators" };
const STOCK = 20;
const MODES = [["off", false, false], ["queue", true, false], ["live", true, true]];
let db;

test.before(() => {
  if (!RUN) return;
  admin.initializeApp({ projectId: PROJECT });
  db = admin.firestore();
});

/** Two gifts in every branch. The cup's rows have no gift id, as old campaigns do. */
async function seed(id, branches) {
  await db.doc(`company_gifts/${id}_cup`).set({ companySlug: `co-${id}`, giftName: "كوب", name: "كوب" });
  await db.doc(`company_gifts/${id}_bag`).set({ companySlug: `co-${id}`, giftName: "شنطة", name: "شنطة" });
  const rows = [];
  for (let b = 0; b < branches; b++) {
    for (const [giftId, name] of [["", "كوب"], [`${id}_bag`, "شنطة"]]) {
      rows.push({ giftId, name, giftType: "product", unitValue: 0, branchId: `b${b}`, branchName: `فرع ${b}`,
        allocatedQuantity: STOCK, remainingQuantity: STOCK });
    }
  }
  await db.doc(`events/${id}`).set({ companySlug: `co-${id}`, isActive: true, balanceMode: "campaign_only", allocatedPrizes: rows });
}
let n = 0;
async function claim(id, gift, b) {
  const receiptId = `${id}_r${++n}`;
  await db.doc(`receipts_transactions/${receiptId}`).set({
    campaignId: id, branch_id: `b${b}`, chances_earned: 1, status: "accepted", game_played: false,
  });
  return applyCampaignPrizeClaim(db, {
    eventId: id, receiptId, actor: { system: true, uid: "t" },
    decrements: [{ prizeIdentifier: gift, branchId: `b${b}`, count: 1, gameType: "claim" }],
    receiptPatch: { game_played: true },
  });
}
async function left(id, name) {
  await foldStockUsed(db, id);
  return (await db.doc(`events/${id}`).get()).data().allocatedPrizes.filter((p) => p.name === name).map((p) => p.remainingQuantity);
}

/** Runs [work] and starts [other] while work's transaction holds its reads. */
async function during(work, other) {
  let second;
  const real = db.runTransaction.bind(db);
  db.runTransaction = (fn, o) => real(async (tx) => {
    const out = await fn(tx);
    if (!second) {
      db.runTransaction = real;
      second = other();
      await new Promise((r) => setTimeout(r, 300));
    }
    return out;
  }, o);
  try {
    await work();
  } finally {
    db.runTransaction = real;
  }
  await second;
}

for (const [mode, on, live] of MODES) {
  test(`${mode}: a claim in another branch during a rename or a picture change stays off the stock`, opts, async () => {
    fixSwitch(db, on, live);
    const id = `t268_edit_${mode}`;
    await seed(id, 2);
    await claim(id, "كوب", 0); // waits in stock_used under the old name when the queue is on
    await during(() => updateGift(db, { giftId: `${id}_cup`, change: { name: "كوب حراري" } }), () => claim(id, `${id}_bag`, 1));
    assert.deepStrictEqual(await left(id, "كوب حراري"), [STOCK - 1, STOCK]);
    assert.deepStrictEqual(await left(id, "شنطة"), [STOCK, STOCK - 1]);
    await during(() => updateGift(db, { giftId: `${id}_bag`, change: { name: "", imageUrl: "https://x/y.png" } }),
      () => claim(id, `${id}_bag`, 0));
    assert.deepStrictEqual(await left(id, "شنطة"), [STOCK - 1, STOCK - 1]);
  });

  test(`${mode}: a delete asked for while the campaign runs is refused, and every claim stays off the stock`, opts, async () => {
    fixSwitch(db, on, live);
    const id = `t268_delete_${mode}`;
    await seed(id, 2);
    await claim(id, "كوب", 1);
    await claim(id, `${id}_bag`, 0);
    await assert.rejects(deleteGift(db, { giftId: `${id}_bag`, uid: "admin" }), { code: "failed-precondition" });
    await Promise.all([claim(id, "كوب", 0),
      assert.rejects(deleteGift(db, { giftId: `${id}_bag`, uid: "admin" }), { code: "failed-precondition" })]);
    assert.deepStrictEqual(await left(id, "كوب"), [STOCK - 1, STOCK - 1]);
    assert.deepStrictEqual(await left(id, "شنطة"), [STOCK - 1, STOCK]);
    assert.equal((await db.doc(`company_gifts/${id}_bag`).get()).exists, true);
  });
}

test("TAG-364: before the campaign opens the gift goes; from its first day on, it stays", opts, async () => {
  fixSwitch(db, true, true);
  const later = new Date(Date.now() + 5 * 86400000);
  await seed("t364_later", 2);
  await db.doc("events/t364_later").update({ startDate: later });
  await deleteGift(db, { giftId: "t364_later_bag", uid: "admin" });
  assert.deepStrictEqual(await left("t364_later", "كوب"), [STOCK, STOCK]);
  assert.deepStrictEqual(await left("t364_later", "شنطة"), []);

  await seed("t364_opens", 1);
  await db.doc("events/t364_opens").update({ startDate: later });
  const wanted = deleteGift(db, { giftId: "t364_opens_bag", uid: "admin", nowMs: later.getTime() });
  await assert.rejects(wanted, { code: "failed-precondition" });
  assert.deepStrictEqual(await left("t364_opens", "شنطة"), [STOCK]);
});

test("TAG-364: a campaign opened while a delete runs keeps the gift whole or lost it before it opened", opts, async () => {
  fixSwitch(db, true, true);
  for (let i = 0; i < 5; i++) {
    const id = `t364_race_${i}`;
    await seed(id, 2);
    await db.doc(`events/${id}`).update({ startDate: new Date(Date.now() + 5 * 86400000) });
    const [deleted] = await Promise.allSettled([
      deleteGift(db, { giftId: `${id}_bag`, uid: "admin" }),
      db.doc(`events/${id}`).update({ startDate: new Date(0) }),
    ]);
    if (deleted.status === "rejected") assert.equal(deleted.reason.code, "failed-precondition");
    const stays = deleted.status === "rejected";
    assert.deepStrictEqual(await left(id, "شنطة"), stays ? [STOCK, STOCK] : []);
    assert.equal((await db.doc(`company_gifts/${id}_bag`).get()).exists, stays);
    assert.deepStrictEqual(await left(id, "كوب"), [STOCK, STOCK]);
    assert.equal((await db.doc(`events/${id}`).get()).data().startDate.toMillis(), 0);
  }
});

test("many claims, an edit and a refused delete all at once", opts, async () => {
  fixSwitch(db, true, true);
  const id = "t268_burst", branches = 5;
  await seed(id, branches);
  const work = [];
  for (let b = 0; b < branches; b++) work.push(claim(id, "كوب", b), claim(id, "كوب", b));
  work.push(updateGift(db, { giftId: `${id}_cup`, change: { name: "", imageUrl: "https://x/y.png" } }));
  work.push(assert.rejects(deleteGift(db, { giftId: `${id}_bag`, uid: "admin" }), { code: "failed-precondition" }));
  work.push(foldStockUsed(db, id));
  await Promise.all(work);
  assert.deepStrictEqual(await left(id, "كوب"), Array(branches).fill(STOCK - 2));
});
