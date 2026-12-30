#!/usr/bin/env node
/**
 * TAG-271: does cleanupReceiptInbox work on tashil-gift-dev? DEV ONLY.
 *
 * Run from the repo's functions/ folder (for firebase-admin), signed in to dev:
 *   node scripts/check_inbox_cleanup_dev.js --seed     before 03:30 Cairo: 2 campaigns, 3 photos, 1 receipt, all made up
 *   (the job runs by itself at 03:30 Cairo; this script never starts it)
 *   node scripts/check_inbox_cleanup_dev.js --check    after 03:35 Cairo; read only
 *   node scripts/check_inbox_cleanup_dev.js --remove   deletes only what --seed made
 */
const path = require("path");
const { createRequire } = require("module");
const need = createRequire(path.join(process.cwd(), "package.json"));
const { initializeApp } = need("firebase-admin/app");
const { getFirestore, Timestamp } = need("firebase-admin/firestore");
const { getStorage } = need("firebase-admin/storage");

const PROJECT = "tashil-gift-dev";
const SLUG = "zz-tag271-cleanup";
const DAY = 24 * 3600_000;
const OLD = "tag271-cleanup-ended", LIVE = "tag271-cleanup-running";
const UNUSED = "tag271-clean-unused", USED = "tag271-clean-used", WAITING = "tag271-clean-running";
const RECEIPT = "rcpt_tag271_cleanup_check";
const photo = (id) => `receipts/${SLUG}/inbox/${id}_part0.jpg`;

initializeApp({ projectId: PROJECT, storageBucket: `${PROJECT}.firebasestorage.app` });
const db = getFirestore();
const bucket = getStorage().bucket();
const at = (days) => Timestamp.fromMillis(Date.now() + days * DAY);

async function seed() {
  // isActive false: no rep, portal or public list ever sees these campaigns.
  const event = (end) => ({
    eventName: "TAG-271 cleanup check", companySlug: SLUG, targetCompany: SLUG,
    // pausedManually: the nightly job opens other closed campaigns by their dates.
    isActive: false, isPromoterActive: false, pausedManually: true, startDate: at(-30), endDate: at(end),
  });
  await db.doc(`events/${OLD}`).set(event(-10));
  await db.doc(`events/${LIVE}`).set(event(10));
  for (const [id, campaignId] of [[UNUSED, OLD], [USED, OLD], [WAITING, LIVE]]) {
    await bucket.file(photo(id)).save(Buffer.from("test"), { contentType: "image/jpeg" });
    await db.doc(`receipt_inbox/${id}`).set({
      submittedByUid: "tag271-check", companySlug: SLUG, campaignId, timestamp: at(-12), parts: 1,
    });
  }
  await db.doc(`receipts_transactions/${RECEIPT}`).set({
    campaignId: OLD, companySlug: SLUG, status: "rejected", storage_path: photo(USED),
    storage_paths: [photo(USED)], timestamp: at(-12),
  });
  console.log("seeded; --check after 03:35 Cairo");
}

async function check() {
  const doc = async (id) => (await db.doc(`receipt_inbox/${id}`).get()).exists;
  const file = async (id) => (await bucket.file(photo(id)).exists())[0];
  const mark = await file(USED) ? (await bucket.file(photo(USED)).getMetadata())[0].metadata : null;
  const results = [
    ["ended campaign, unused: record gone", !(await doc(UNUSED))],
    ["ended campaign, unused: photo gone", !(await file(UNUSED))],
    ["ended campaign, used by a receipt: record gone", !(await doc(USED))],
    ["ended campaign, used by a receipt: photo kept and marked", mark?.usedByReceipt === "true"],
    ["campaign not over: record kept", await doc(WAITING)],
    ["campaign not over: photo kept", await file(WAITING)],
  ];
  for (const [what, ok] of results) console.log(ok ? "PASS" : "FAIL", what);
  process.exitCode = results.every(([, ok]) => ok) ? 0 : 1;
}

async function remove() {
  for (const id of [UNUSED, USED, WAITING]) {
    await db.doc(`receipt_inbox/${id}`).delete();
    await bucket.file(photo(id)).delete({ ignoreNotFound: true });
  }
  await db.doc(`receipts_transactions/${RECEIPT}`).delete();
  await db.recursiveDelete(db.doc(`events/${OLD}`));
  await db.recursiveDelete(db.doc(`events/${LIVE}`));
  console.log("removed");
}

const run = { "--seed": seed, "--check": check, "--remove": remove }[process.argv[2]];
if (!run) { console.error("use --seed, --check or --remove"); process.exit(2); }
run().catch((e) => { console.error(e.message); process.exit(1); });
