/**
 * TAG-271 on the Firestore emulator (demo-* only): one photo is paid once per
 * campaign, whatever numbers it was read with, and the cleanup deletes only
 * what no campaign can use any more.
 */
const test = require("node:test");
const assert = require("node:assert/strict");
const { initializeApp } = require("firebase-admin/app");
const { getFirestore, Timestamp } = require("firebase-admin/firestore");
const { applyCampaignPrizeClaim } = require("../security_functions")._testing;
const { cleanupReceiptInbox } = require("../receipt_inbox");

const RUN = !!process.env.FIRESTORE_EMULATOR_HOST && (process.env.GCLOUD_PROJECT || "").startsWith("demo-");
const opts = { skip: !RUN };
// Its own project id: the functions emulator's triggers stay out of it.
const db = getFirestore(initializeApp({ projectId: "demo-tag271" }, "tag271"));
let n = 0;
const unique = () => `t271-${Date.now()}-${n++}`;

async function campaign(id, slug, extra = {}) {
  await db.collection("events").doc(id).set({
    companySlug: slug, isActive: true, balanceMode: "campaign_only", allowMultipleChances: true, maxChancesPerReceipt: 2,
    branchIds: ["chain_201"],
    allocatedPrizes: [{ giftId: "g", name: "هدية", giftType: "voucher", unitValue: 50, branchId: "chain_201", remainingQuantity: 5 }],
    ...extra,
  });
}
// Different trans, till and lines: nothing but the photo links the receipts.
const receiptOf = (eventId, slug, number, extra = {}) => ({
  campaignId: eventId, companySlug: slug, submittedByUid: "rep", status: "accepted", receipt_number: number,
  branch_id: "chain_201", receipt_date: "21/12/2026", chances_earned: 1, game_played: false,
  extracted_products: [{ name: number, barcode: "111", price: 200, quantity: 1, isTargetCompany: true }],
  ...extra,
});
const inbox = (id, slug, eventId, extra = {}) => db.collection("receipt_inbox").doc(id).set({
  submittedByUid: "rep", companySlug: slug, campaignId: eventId, parts: 1, timestamp: Timestamp.now(), ...extra,
});
const claim = (eventId, receiptId, extra = {}) => applyCampaignPrizeClaim(db, {
  eventId, receiptId, actor: { anonymous: true, uid: "rep" },
  decrements: [{ prizeIdentifier: "g", branchId: "chain_201", count: 1 }], receiptPatch: { game_played: true }, ...extra,
});
const stock = async (id) => (await db.collection("events").doc(id).get()).data().allocatedPrizes[0].remainingQuantity;
const reason = (r) => r.reason && r.reason.details && r.reason.details.reason;
const refusedWith = (code) => (e) => e.details && e.details.reason === code;

async function twoReadings(E, slug, C) {
  await campaign(E, slug);
  await inbox(C, slug, E);
  for (const [id, number] of [[`${E}_a`, "11/1/201/211226"], [`${E}_b`, "77/2/201/211226"]]) {
    await db.collection("receipts_transactions").doc(id).set(receiptOf(E, slug, number, { capture_id: C }));
  }
}

test("one photo read as two numbers: the second claim is refused", opts, async () => {
  const E = unique();
  const C = unique();
  await twoReadings(E, "acme", C);
  await claim(E, `${E}_a`);
  assert.deepEqual((await db.collection("receipt_inbox").doc(C).get()).data().paid, { [E]: `${E}_a` });
  await assert.rejects(claim(E, `${E}_b`), refusedWith("duplicate_receipt"));
  assert.equal(await stock(E), 4);
});

test("both claims at the same moment: one gift", opts, async () => {
  for (let round = 0; round < 5; round++) {
    const E = unique();
    await twoReadings(E, "acme", unique());
    const results = await Promise.allSettled([claim(E, `${E}_a`), claim(E, `${E}_b`)]);
    assert.deepEqual(results.filter((r) => r.status === "rejected").map(reason), ["duplicate_receipt"]);
    assert.equal(await stock(E), 4);
  }
});

test("staff cannot pay the photo twice either", opts, async () => {
  const E = unique();
  await twoReadings(E, "acme", unique());
  await claim(E, `${E}_a`);
  await assert.rejects(claim(E, `${E}_b`, { actor: { staff: true, uid: "admin" } }), refusedWith("duplicate_receipt"));
});

test("the second chance of the paid receipt still plays", opts, async () => {
  const E = unique();
  const C = unique();
  await campaign(E, "acme");
  await inbox(C, "acme", E);
  await db.collection("receipts_transactions").doc(`${E}_a`).set(
    receiptOf(E, "acme", "11/1/201/211226", { capture_id: C, chances_earned: 2, remaining_chances: 2 }));
  await claim(E, `${E}_a`);
  await claim(E, `${E}_a`);
  assert.equal(await stock(E), 3);
});

test("two campaigns of one company: one gift in each", opts, async () => {
  const E = unique();
  const F = unique();
  const C = unique();
  await campaign(E, "acme");
  await campaign(F, "acme");
  await inbox(C, "acme", E);
  for (const id of [E, F]) {
    await db.collection("receipts_transactions").doc(`${id}_a`).set(receiptOf(id, "acme", "11/1/201/211226", { capture_id: C }));
    await claim(id, `${id}_a`);
    assert.equal(await stock(id), 4);
  }
  assert.deepEqual((await db.collection("receipt_inbox").doc(C).get()).data().paid, { [E]: `${E}_a`, [F]: `${F}_a` });
});

test("a capture_id that is missing, or another rep's or company's, is refused in both paths", opts, async () => {
  const E = unique();
  await campaign(E, "acme");
  const other = unique();
  const company = unique();
  await inbox(other, "acme", E, { submittedByUid: "someone" });
  await inbox(company, "globex", E);
  for (const C of [other, company, unique(), "a/b", 7]) {
    const id = `${E}_${n++}`;
    const receipt = receiptOf(E, "acme", "11/1/201/211226", { capture_id: C });
    await assert.rejects(claim(E, id, {
      actor: { system: true, uid: "rep", allowCreateReceipt: true }, receiptCreate: receipt,
    }), refusedWith("capture_mismatch"), `create ${C}`);
    assert.equal((await db.collection("receipts_transactions").doc(id).get()).exists, false);
    await db.collection("receipts_transactions").doc(id).set(receipt);
    await assert.rejects(claim(E, id), refusedWith("capture_mismatch"), `existing ${C}`);
  }
  assert.equal(await stock(E), 5);
});

test("a receipt created by the claim records the photo as paid", opts, async () => {
  const E = unique();
  const C = unique();
  await campaign(E, "acme");
  await inbox(C, "acme", E);
  await claim(E, `${E}_a`, {
    actor: { system: true, uid: "rep", allowCreateReceipt: true },
    receiptCreate: receiptOf(E, "acme", "11/1/201/211226", { capture_id: C }),
  });
  assert.deepEqual((await db.collection("receipt_inbox").doc(C).get()).data().paid, { [E]: `${E}_a` });
});

test("without capture_id nothing changes: two papers, two gifts, no inbox record", opts, async () => {
  const E = unique();
  await campaign(E, "acme");
  for (const [id, number] of [[`${E}_a`, "11/1/201/211226"], [`${E}_b`, "77/2/201/211226"]]) {
    await db.collection("receipts_transactions").doc(id).set(receiptOf(E, "acme", number));
    await claim(E, id);
  }
  assert.equal(await stock(E), 3);
});

test("cleanup: only finished campaigns and old photos without a record", opts, async () => {
  const nowMs = Date.parse("2027-02-01T12:00:00Z");
  const slug = unique();
  await db.collection("companies").doc(slug).set({ name: "x" });
  const [ended, justEnded, running] = [unique(), unique(), unique()];
  await campaign(ended, slug, { isActive: false, endDate: Timestamp.fromMillis(Date.parse("2027-01-10T22:00:00Z")) });
  await campaign(justEnded, slug, { isActive: false, endDate: Timestamp.fromMillis(Date.parse("2027-01-28T22:00:00Z")) });
  await campaign(running, slug);
  for (const e of [ended, justEnded, running]) {
    await inbox(`${e}-c`, slug, e, { timestamp: Timestamp.fromMillis(Date.parse("2027-01-05T10:00:00Z")) });
  }
  const old = "2027-01-05T10:00:00Z";
  const files = new Map([
    ...[ended, justEnded, running].map((e) => [`receipts/${slug}/inbox/${e}-c_part1.jpg`, old]),
    [`receipts/${slug}/inbox/lost-photo-1_part1.jpg`, old],
    [`receipts/${slug}/inbox/lost-photo-2_part1.jpg`, "2027-01-31T10:00:00Z"],
    [`receipts/${slug}/inbox/${ended}-c_part2.jpg`, old],
    [`receipts/${slug}/inbox/lost-photo-3_part1.jpg`, old],
    [`receipts/${slug}/ev1/123.jpg`, old],
  ]);
  // A receipt points to these two: they stay, and are asked about once.
  await db.collection("receipts_transactions").doc(`${ended}-many`)
    .set({ storage_path: "x", storage_paths: ["x", `receipts/${slug}/inbox/${ended}-c_part2.jpg`] });
  await db.collection("receipts_transactions").doc(`${ended}-one`)
    .set({ storage_path: `receipts/${slug}/inbox/lost-photo-3_part1.jpg` });
  const marks = new Map();
  const bucket = {
    getFiles: async ({ prefix }) => [[...files].filter(([k]) => k.startsWith(prefix))
      .map(([name, timeCreated]) => ({ name, metadata: { timeCreated, metadata: marks.get(name) } }))],
    file: (p) => ({
      delete: async () => void files.delete(p),
      setMetadata: async ({ metadata }) => void marks.set(p, metadata),
    }),
  };
  // Small pages: the walk must not stop at the records it keeps.
  const totals = await cleanupReceiptInbox({ db, bucket, nowMs, pageSize: 1 });
  assert.equal(totals.kept, 2);
  assert.equal((await cleanupReceiptInbox({ db, bucket, nowMs, pageSize: 1 })).kept, 0);
  const left = async (e) => (await db.collection("receipt_inbox").doc(`${e}-c`).get()).exists;
  assert.deepEqual([await left(ended), await left(justEnded), await left(running)], [false, true, true]);
  assert.deepEqual([...files.keys()].sort(), [
    `receipts/${slug}/ev1/123.jpg`,
    `receipts/${slug}/inbox/${ended}-c_part2.jpg`,
    `receipts/${slug}/inbox/lost-photo-3_part1.jpg`,
    `receipts/${slug}/inbox/${justEnded}-c_part1.jpg`,
    `receipts/${slug}/inbox/${running}-c_part1.jpg`,
    `receipts/${slug}/inbox/lost-photo-2_part1.jpg`,
  ].sort());
});
