// TAG-221: photos whose Storage upload failed, moved by the server. Real
// Firestore (emulator), in-memory Storage. Its own project id, so the
// functions emulator's trigger does not touch these documents.
const { test, beforeEach } = require("node:test");
const assert = require("node:assert/strict");
const crypto = require("node:crypto");
const fs = require("node:fs");
const os = require("node:os");
const path = require("node:path");
const { initializeApp } = require("firebase-admin/app");
const { getFirestore } = require("firebase-admin/firestore");
const store = require("../receipt_photo_store");
const script = require("../scripts/move_embedded_receipt_photos");

const db = getFirestore(initializeApp({ projectId: "demo-tag221" }, "tag221"));
const UPLOAD = "1766770000000_abc";
const PATH = "receipts/acme/ev1/123_u1766770000000_abc.jpg";

function fakeBucket() {
  const files = new Map();
  const bucket = {
    name: "demo.firebasestorage.app",
    files,
    failSaves: 0,
    file: (p) => ({
      async save(bytes, options) {
        if (bucket.failSaves > 0) {
          bucket.failSaves--;
          throw new Error("storage is down");
        }
        if (options.preconditionOpts.ifGenerationMatch === 0 && files.has(p)) {
          throw Object.assign(new Error("exists"), { code: 412 });
        }
        files.set(p, { bytes: Buffer.from(bytes), custom: options.metadata.metadata, contentType: options.contentType });
      },
      async getMetadata() {
        const f = files.get(p);
        return [{ md5Hash: crypto.createHash("md5").update(f.bytes).digest("base64"), metadata: f.custom }];
      },
      async setMetadata(m) {
        files.get(p).custom = m.metadata;
      },
      download: async () => [files.get(p).bytes],
    }),
  };
  return bucket;
}

const receiptRef = (id) => db.collection("receipts_transactions").doc(id);
const photo = (size, seed = 7) => Buffer.alloc(size, seed);

async function seed(id, { parts = [1], photos = { 1: photo(500_000) }, receipt = {}, uploadId = UPLOAD, chunkBytes = 900_000 } = {}) {
  const ref = receiptRef(id);
  const batch = db.batch();
  batch.set(ref, {
    companySlug: "acme", campaignId: "ev1", submittedByUid: "rep1", status: "accepted", chances_earned: 2,
    storage_path: PATH, parts_count: 1,
    photo_upload: { id: UPLOAD, pending: true, parts, total: 1 },
    ...receipt,
  });
  for (const [part, bytes] of Object.entries(photos)) {
    const chunks = Math.ceil(bytes.length / chunkBytes);
    for (let c = 0; c < chunks; c++) {
      batch.set(ref.collection("pending_photos").doc(`${uploadId}_p${part}_${c}`), {
        uploadId, part: Number(part), chunk: c, chunks, size: bytes.length, bytes: bytes.subarray(c * chunkBytes, (c + 1) * chunkBytes),
      });
    }
  }
  await batch.commit();
  return ref;
}
const pendingCount = async (ref) => (await ref.collection("pending_photos").get()).size;

let bucket;
beforeEach(() => {
  bucket = fakeBucket();
});

test("a pending photo lands in Storage unchanged, linked, and leaves nothing behind", async () => {
  const bytes = crypto.randomBytes(1_500_000); // two chunks
  const ref = await seed("one", { photos: { 1: bytes } });
  assert.equal(await pendingCount(ref), 2);
  const r = await store.storePendingPhotos({ db, bucket, receiptId: "one" });
  assert.deepEqual(r, { status: "done", stored: 1, kept: 0 });
  const file = bucket.files.get(PATH);
  assert.ok(file.bytes.equals(bytes));
  assert.equal(file.custom.uploaderUid, "rep1");
  const d = (await ref.get()).data();
  assert.equal(d.image_url, `https://firebasestorage.googleapis.com/v0/b/${bucket.name}/o/${encodeURIComponent(PATH)}?alt=media&token=${file.custom.firebaseStorageDownloadTokens}`);
  assert.equal(d.photo_upload.pending, false);
  assert.deepEqual(d.photo_upload.parts, []);
  assert.equal(d.chances_earned, 2);
  assert.equal(await pendingCount(ref), 0);
});

test("a Storage failure keeps the bytes; the retry then moves them", async () => {
  const ref = await seed("retry");
  bucket.failSaves = 1;
  await assert.rejects(store.storePendingPhotos({ db, bucket, receiptId: "retry" }), /storage is down/);
  assert.equal(await pendingCount(ref), 1);
  assert.equal((await ref.get()).data().photo_upload.pending, true);
  bucket.failSaves = 2;
  const r = await store.storePendingPhotosWithRetry({ db, bucket, receiptId: "retry" }, { wait: async () => {} });
  assert.equal(r.stored, 1);
  assert.equal(await pendingCount(ref), 0);
});

test("only the failed part of a long receipt is filled in, in its own place", async () => {
  const ref = await seed("multi", {
    parts: [2], photos: { 2: photo(300_000) },
    receipt: {
      parts_count: 3, image_url: "https://x/1", image_urls: ["https://x/1", "", "https://x/3"],
      storage_path: "receipts/acme/ev1/a_part1.jpg",
      storage_paths: ["receipts/acme/ev1/a_part1.jpg", "receipts/acme/ev1/a_part2.jpg", "receipts/acme/ev1/a_part3.jpg"],
    },
  });
  await store.storePendingPhotos({ db, bucket, receiptId: "multi" });
  const d = (await ref.get()).data();
  assert.equal(d.image_urls.length, 3);
  assert.equal(d.image_urls[0], "https://x/1");
  assert.match(d.image_urls[1], /a_part2\.jpg/);
  assert.equal(d.image_urls[2], "https://x/3");
  assert.equal(d.image_url, "https://x/1");
});

test("the phone's own late upload is used, not duplicated", async () => {
  const bytes = photo(400_000);
  bucket.files.set(PATH, { bytes, custom: { uploaderUid: "rep1", firebaseStorageDownloadTokens: "tok" } });
  const ref = await seed("late", { photos: { 1: bytes } });
  await store.storePendingPhotos({ db, bucket, receiptId: "late" });
  assert.match((await ref.get()).data().image_url, /token=tok$/);
  assert.equal(bucket.files.size, 1);
});

for (const [name, existing, storagePath] of [
  ["another rep's file", { bytes: photo(500_000), custom: { uploaderUid: "rep2", firebaseStorageDownloadTokens: "secret" } }, PATH],
  ["a different photo", { bytes: photo(500_000, 9), custom: { uploaderUid: "rep1", firebaseStorageDownloadTokens: "secret" } }, PATH],
  ["another company's folder", null, "receipts/other/ev1/x.jpg"],
  ["a path outside receipts", null, "company_logos/logo.png"],
]) {
  test(`${name} is never linked or overwritten`, async () => {
    if (existing) bucket.files.set(PATH, existing);
    const ref = await seed("foreign", { receipt: { storage_path: storagePath } });
    await store.storePendingPhotos({ db, bucket, receiptId: "foreign" });
    const d = (await ref.get()).data();
    assert.doesNotMatch(d.image_url, /secret/);
    assert.match(d.storage_path, /^receipts\/acme\/ev1\/foreign_srv_/);
    assert.ok(bucket.files.get(d.storage_path).bytes.equals(photo(500_000)));
    if (existing) assert.equal(bucket.files.get(PATH), existing);
    else assert.equal(bucket.files.has(storagePath), false);
  });
}

test("a missing chunk is kept, never stored half", async () => {
  const ref = await seed("half", { photos: { 1: photo(1_500_000) } });
  await ref.collection("pending_photos").doc(`${UPLOAD}_p1_1`).delete();
  const r = await store.storePendingPhotos({ db, bucket, receiptId: "half" });
  assert.deepEqual([r.stored, r.kept, bucket.files.size], [0, 1, 0]);
  assert.equal(await pendingCount(ref), 1);
});

test("two runs at once store one file and link it once", async () => {
  const ref = await seed("twice");
  await Promise.all([1, 2].map(() => store.storePendingPhotosWithRetry({ db, bucket, receiptId: "twice" }, { wait: async () => {} })));
  assert.equal(bucket.files.size, 1);
  assert.equal((await ref.get()).data().photo_upload.pending, false);
  assert.equal(await pendingCount(ref), 0);
});

test("photos of a replaced scan and of a deleted receipt are cleaned up", async () => {
  const ref = await seed("replaced", { uploadId: "1766000000000_old" });
  await store.storePendingPhotos({ db, bucket, receiptId: "replaced" });
  assert.equal(await pendingCount(ref), 0);
  const gone = await seed("gone");
  await gone.delete();
  assert.equal((await store.storePendingPhotos({ db, bucket, receiptId: "gone" })).status, "receipt_gone");
  assert.equal(await pendingCount(gone), 0);
  assert.equal(bucket.files.size, 0);
});

test("the sweep picks up what the trigger left", async () => {
  const ref = await seed("swept");
  const totals = await store.sweepPendingPhotos({ db, bucket });
  assert.ok(totals.stored >= 1);
  assert.match((await ref.get()).data().image_url, /^https/);
});

test("old embedded photos: dry-run writes nothing, apply moves them, restore undoes it", async () => {
  const bytes = crypto.randomBytes(200_000);
  const embedded = `data:image/jpeg;base64,${bytes.toString("base64")}`;
  const before = { campaignId: "old", companySlug: "acme", submittedByUid: "rep1", storage_path: "receipts/acme/old/9.jpg", image_url: embedded, prize_won: "x" };
  const two = { ...before, parts_count: 2, image_url: "https://x/1", image_urls: ["https://x/1", embedded], storage_paths: ["receipts/acme/old/8_part1.jpg", "receipts/acme/old/8_part2.jpg"] };
  await receiptRef("old1").set(before);
  await receiptRef("old2").set(two);
  await receiptRef("old3").set({ ...before, image_url: "https://x/fine" });

  const dry = await script.run({ db, bucket, campaign: "old", apply: false });
  assert.deepEqual([dry.receipts, dry.withPhoto, dry.photoBytes, bucket.files.size], [3, 2, 400_000, 0]);
  assert.deepEqual((await receiptRef("old1").get()).data(), before);

  const dir = fs.mkdtempSync(path.join(os.tmpdir(), "tag221-"));
  const done = await script.run({ db, bucket, campaign: "old", apply: true, backupDir: dir });
  assert.deepEqual([done.moved, done.failed], [2, 0]);
  const d1 = (await receiptRef("old1").get()).data();
  assert.match(d1.image_url, /^https:\/\/firebasestorage/);
  assert.equal(d1.prize_won, "x");
  assert.ok(bucket.files.get("receipts/acme/old/9.jpg").bytes.equals(bytes));
  const d2 = (await receiptRef("old2").get()).data();
  assert.equal(d2.image_urls[0], "https://x/1");
  assert.match(d2.image_urls[1], /8_part2/);
  assert.equal((await script.run({ db, bucket, campaign: "old", apply: true, backupDir: dir })).withPhoto, 0);

  await script.restore({ db, backupDir: dir });
  assert.deepEqual((await receiptRef("old1").get()).data(), before);
  assert.deepEqual((await receiptRef("old2").get()).data(), two);
  fs.rmSync(dir, { recursive: true });
});

test("the script for old photos moves only as many receipts as --limit", async () => {
  const bucket = fakeBucket();
  for (const id of ["lim1", "lim2", "lim3"]) {
    await receiptRef(id).set({ companySlug: "acme", submittedByUid: "rep1", campaignId: "lim", storage_path: `receipts/acme/lim/${id}.jpg`, image_url: `data:image/jpeg;base64,${photo(1000).toString("base64")}` });
  }
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), "tag221-"));
  assert.equal((await script.run({ db, bucket, campaign: "lim", apply: true, backupDir: dir, limit: 2 })).moved, 2);
  assert.equal((await script.run({ db, bucket, campaign: "lim", apply: true, backupDir: dir })).moved, 1);
  fs.rmSync(dir, { recursive: true });
});

test("the script for old photos asks for a campaign and an approval on production", () => {
  for (const p of ["tashil-gift-dev", "tashil-gift", "demo-x"]) assert.equal(script.checkProject(p), p);
  for (const p of ["tashil-gift-dev-2", "tashil", "", undefined]) assert.throws(() => script.checkProject(p));
  const prod = { project: "tashil-gift", campaign: "c", writes: true, restoring: false, approvedBy: "M" };
  script.checkProduction(prod);
  script.checkProduction({ ...prod, writes: false, approvedBy: undefined });
  script.checkProduction({ ...prod, campaign: undefined, restoring: true });
  assert.throws(() => script.checkProduction({ ...prod, campaign: undefined, writes: false }));
  assert.throws(() => script.checkProduction({ ...prod, approvedBy: undefined }));
  assert.throws(() => script.checkProduction({ ...prod, restoring: true, approvedBy: undefined }));
  script.checkProduction({ project: "tashil-gift-dev", writes: true });
});
