/**
 * TAG-263 on the Firestore emulator (demo-* only): the stored summary equals
 * the receipts after repeats, races, deletes, branch changes and lost events.
 * The handlers are called directly; the running triggers stay switched off
 * (system_settings/daily_summary.write is only turned on for the last test).
 */
const test = require("node:test");
const assert = require("node:assert/strict");
const { initializeApp, deleteApp } = require("firebase-admin/app");
const { getFirestore } = require("firebase-admin/firestore");
const admin = require("../admin_sdk");
const daily = require("../daily_summary");
const { run } = require("../scripts/daily_summary");

const RUN = !!process.env.FIRESTORE_EMULATOR_HOST && (process.env.GCLOUD_PROJECT || "").startsWith("demo-");
const opts = { skip: !RUN };
let db;
let seq = 0;

test.before(() => {
  if (!RUN) return;
  admin.initializeApp({ projectId: process.env.GCLOUD_PROJECT });
  db = admin.firestore();
});

async function campaign(over = {}) {
  const id = `tag263_${Date.now()}_${seq++}`;
  await db.collection("events").doc(id).set({
    companySlug: id.toLowerCase(), isAllBranches: false, isActive: true,
    branchIds: ["ch_1", "ch_2"], branchNames: ["فرع سموحة", "فرع سموحة ميني"], ...over,
  });
  const col = db.collection("receipts_transactions");
  const receipt = (n, extra = {}) => ({
    campaignId: id, status: "accepted", is_valid: true, target_company_total: 100 + n, receipt_date: "26/12/2026",
    timestamp: admin.firestore.Timestamp.fromDate(new Date("2026-12-26T10:00:00Z")), branch_id: "ch_1",
    extracted_products: [{ name: `p${n % 3}`, quantity: 1, price: 10.1 }], claimed_gifts: [], ...extra,
  });
  return { id, col, receipt, ref: (n) => col.doc(`${id}_${n}`) };
}
const same = async (id) => {
  const r = await daily.compareCampaign(db, id);
  assert.deepEqual(r.different, []);
  assert.deepEqual(r.summary, r.receipts);
  return r.summary;
};

test("many receipts of one branch at once, each event twice", opts, async () => {
  const c = await campaign();
  const ns = Array.from({ length: 25 }, (_, i) => i);
  await Promise.all(ns.map((n) => c.ref(n).set(c.receipt(n))));
  await Promise.all([...ns, ...ns].map((n) => daily.withRetry(() => daily.applyReceipt(db, c.ref(n).id))));
  const t = await same(c.id);
  assert.deepEqual([t.receipts, t.accepted, t.sales], [25, 25, 2800]);
});

test("three server instances count one branch at the same time", opts, async () => {
  const c = await campaign();
  const ns = Array.from({ length: 24 }, (_, i) => i);
  await Promise.all(ns.map((n) => c.ref(n).set(c.receipt(n))));
  // Each has its own queue, as separate instances of the trigger do.
  const apps = [0, 1, 2].map((i) => initializeApp({ projectId: process.env.GCLOUD_PROJECT }, `tag263_${i}`));
  const dbs = apps.map((a) => getFirestore(a));
  assert.equal(new Set([db, ...dbs]).size, 4);
  try {
    await Promise.all(ns.map((n) => daily.withRetry(() => daily.applyReceipt(dbs[n % 3], c.ref(n).id))));
  } finally {
    await Promise.all(apps.map((a) => deleteApp(a)));
  }
  const t = await same(c.id);
  assert.deepEqual([t.receipts, t.accepted, t.sales], [24, 24, 2676]);
});

test("refused to accepted, claimed, recounted, moved to another branch, deleted", opts, async () => {
  const c = await campaign();
  const apply = () => daily.applyReceipt(db, c.ref(1).id);
  await c.ref(1).set(c.receipt(1, { status: "rejected", is_valid: false }));
  assert.equal(await apply(), "counted");
  assert.deepEqual([(await same(c.id)).receipts, (await same(c.id)).accepted], [1, 0]);
  for (const change of [
    { status: "accepted", is_valid: true },
    { claimed_gifts: [{ giftId: "v", giftName: "فاوتشر 50", giftType: "voucher", unitValue: 50, quantity: 1 }] },
    { target_company_total: 712.5, extracted_products: [{ name: "p9", quantity: 3, price: 5 }] },
    { branch_id: "ch_2" },
  ]) {
    await c.ref(1).update(change);
    assert.equal(await apply(), "counted");
    await same(c.id);
  }
  const t = await same(c.id);
  assert.deepEqual([t.docs, t.accepted, t.sales, t.gifts, t.vouchers], [2, 1, 712.5, 1, 50]);
  // A write that changes nothing the summary holds.
  await c.ref(1).update({ customerName: "x" });
  assert.equal(await apply(), "same");
  await c.ref(1).delete();
  assert.equal(await apply(), "removed");
  assert.equal(await apply(), "same");
  assert.equal((await same(c.id)).docs, 0);
});

test("an older reading that arrives late changes nothing", opts, async () => {
  const c = await campaign();
  await c.ref(1).set(c.receipt(1));
  // The reading is taken now and used after the receipt changed and was counted.
  let release;
  const held = new Promise((r) => { release = r; });
  let taken;
  const reading = new Promise((r) => { taken = r; });
  const slow = {
    collection: (n) => db.collection(n),
    getAll: async (...a) => {
      const out = await db.getAll(...a);
      if (a[0].path.startsWith("receipts_transactions/")) { taken(); await held; }
      return out;
    },
    runTransaction: (f) => db.runTransaction(f),
  };
  const late = daily.applyReceipt(slow, c.ref(1).id);
  await reading;
  await c.ref(1).update({ target_company_total: 900 });
  await daily.applyReceipt(db, c.ref(1).id);
  release();
  assert.equal(await late, "newer");
  assert.equal((await same(c.id)).sales, 900);
});

test("the campaign's branch list changes after the receipts", opts, async () => {
  const c = await campaign();
  await c.ref(1).set(c.receipt(1));
  await c.ref(2).set(c.receipt(2, { branch_id: "", branch_detected: "فرع الرحاب" }));
  await daily.repairCampaign(db, c.id);
  await db.collection("events").doc(c.id).update({ branchIds: ["ch_1", "ch_2", "ch_3"], branchNames: ["سموحة الكبير", "فرع سموحة ميني", "فرع الرحاب"] });
  assert.notEqual((await daily.compareCampaign(db, c.id)).different.length, 0);
  assert.equal(await daily.reassignBranches(db, c.id), 2);
  await same(c.id);
  assert.equal((await db.collection(daily.SUMMARIES).doc(`v2_${c.id}_ch_1_2026-12-26`).get()).data().branchName, "سموحة الكبير");
  assert.ok((await db.collection(daily.SUMMARIES).doc(`v2_${c.id}_ch_3_2026-12-26`).get()).exists);
});

test("lost events: the daily run repairs them; a difference it cannot repair hides the summary", opts, async () => {
  const c = await campaign();
  for (const n of [1, 2, 3]) await c.ref(n).set(c.receipt(n));
  await run(db, { mode: "write", on: true });
  await assert.rejects(run(db, { mode: "show", campaign: `${c.id}`, on: true }), /differs|write/);
  const filled = await run(db, { mode: "backfill", campaign: c.id });
  assert.equal(filled.different, 0);
  assert.equal((await run(db, { mode: "show", campaign: c.id, on: true })).ready, true);
  // Lost: a change and a delete.
  await c.ref(1).update({ target_company_total: 500 });
  await c.ref(2).delete();
  const wait = async () => {};
  const mine = (all) => all.find((r) => r.campaignId === c.id);
  const fixed = mine(await daily.dailyCheck(db, { wait }));
  assert.deepEqual(fixed.different, []);
  assert.equal((await same(c.id)).sales, 603);
  assert.equal((await daily.stateRef(db, c.id).get()).data().ready, true);
  // A total nobody can explain: not in any receipt's part.
  await db.collection(daily.SUMMARIES).doc(`v2_${c.id}_ch_1_2026-12-26`).update({ totalSalesAmount: 1 });
  assert.equal(mine(await daily.dailyCheck(db, { wait })).different.length, 1);
  assert.equal((await daily.stateRef(db, c.id).get()).data().ready, false);
  await assert.rejects(run(db, { mode: "reset", campaign: c.id }), /--write off/);
  await run(db, { mode: "write", on: false });
  await run(db, { mode: "reset", campaign: c.id });
  assert.equal((await run(db, { mode: "backfill", campaign: c.id })).different, 0);
  await same(c.id);
});

// TAG-377
test("customers follow the receipt, and only the daily check says an older summary has them", opts, async () => {
  const c = await campaign();
  const shoppers = async () => {
    const snap = await db.collection(daily.SUMMARIES).where("campaignId", "==", c.id).where("dayType", "==", "shopper").get();
    return Object.fromEntries(snap.docs.map((d) => [d.data().branchId, Object.values(d.data().shoppers)]));
  };
  await c.ref(1).set(c.receipt(1, { customerPhone: "01000000001" }));
  await c.ref(2).set(c.receipt(2, { customerPhone: "01000000001" }));
  await c.ref(3).set(c.receipt(3));
  assert.equal(await daily.repairCampaign(db, c.id), 3);
  await same(c.id);
  assert.deepEqual(await shoppers(), { ch_1: [2] });
  await c.ref(2).update({ branch_id: "ch_2" });
  await daily.applyReceipt(db, c.ref(2).id);
  assert.deepEqual(await shoppers(), { ch_1: [1], ch_2: [1] });
  await c.ref(2).update({ customerPhone: "" });
  await daily.applyReceipt(db, c.ref(2).id);
  assert.deepEqual(await shoppers(), { ch_1: [1] });

  // As the version before this one left it: no codes, no rev on the state.
  const parts = await db.collection(daily.PARTS).where("campaignId", "==", c.id).get();
  await Promise.all(parts.docs.map((d) => d.ref.update({ rev: 1, "part.shopper": "" })));
  for (const d of (await db.collection(daily.SUMMARIES).where("campaignId", "==", c.id).where("dayType", "==", "shopper").get()).docs) await d.ref.delete();
  await db.doc(daily.SETTINGS).set({ write: true }, { merge: true });
  await daily.stateRef(db, c.id).set({ campaignId: c.id, companySlug: c.id.toLowerCase(), kind: "state", ready: true });
  // A receipt written meanwhile is counted by the new rule; the state still does not promise the codes.
  await c.ref(1).update({ target_company_total: 200 });
  await daily.applyReceipt(db, c.ref(1).id);
  assert.equal((await daily.stateRef(db, c.id).get()).data().rev, undefined);
  const mine = (await daily.dailyCheck(db, { wait: async () => {} })).find((r) => r.campaignId === c.id);
  assert.deepEqual(mine.different, []);
  const state = (await daily.stateRef(db, c.id).get()).data();
  assert.deepEqual([state.ready, state.rev], [true, daily.REV]);
  assert.deepEqual(await shoppers(), { ch_1: [1] });
  await run(db, { mode: "write", on: false });
});
