#!/usr/bin/env node
/**
 * TAG-221: moves the photos older app versions saved inside receipt documents
 * (base64 in image_url / image_urls) to Storage. DRY-RUN by default: it only
 * reads and prints counts and sizes, never a customer's data.
 *
 *   # report only
 *   node scripts/move_embedded_receipt_photos.js --project <id> [--campaign <eventId>]
 *   # write; every receipt is first saved to <dir>/<receiptId>.json
 *   node scripts/move_embedded_receipt_photos.js --project <id> --apply --backup <dir>
 *   # put the photos of a backup back inside the receipts
 *   node scripts/move_embedded_receipt_photos.js --project <id> --restore <dir>
 *
 * --limit <n> stops after n receipts were moved, to check a few first.
 *
 * Runs on tashil-gift-dev, demo-* and tashil-gift. On production every run
 * needs --campaign (except --restore), and a run that writes also needs
 * --approved-by "<name>": Mohamed approves each campaign. The backup holds
 * receipt photos: keep it off the repo and off shared folders.
 *
 * Node may print MaxListenersExceededWarning for a PassThrough. It comes from
 * reading each stored photo back (teeny-request adds listeners to that one
 * file's stream, which is dropped after the read) and changes nothing.
 *
 * Per receipt: back it up, store the photo, download it again and compare it
 * byte for byte, then replace the embedded copy with the link. The receipt is
 * written only if nobody changed it meanwhile, and only its photo fields.
 * A failure on one receipt never stops the run; running it again continues.
 */
const fs = require("fs");
const path = require("path");
const admin = require("../admin_sdk");
const { FieldPath, FieldValue } = require("firebase-admin/firestore");
const { RECEIPTS, storePhoto, receiptPatch } = require("../receipt_photo_store");

const PHOTO_FIELDS = ["image_url", "image_urls", "storage_path", "storage_paths"];
const PAGE = 25;
const ALLOWED_PROJECTS = ["tashil-gift-dev", "tashil-gift"];
const EMBEDDED = /^data:(image\/[a-z0-9.+-]+);base64,/i;

function checkProject(project) {
  if (!ALLOWED_PROJECTS.includes(project) && !/^demo-[a-z0-9-]+$/.test(project || "")) {
    throw new Error(`--project must be ${ALLOWED_PROJECTS.join(", ")} or a demo-* project`);
  }
  return project;
}

/** What a production run must name before anything is read (pure). */
function checkProduction({ project, campaign, writes, restoring, approvedBy }) {
  if (project.endsWith("-dev") || project.startsWith("demo-")) return;
  if (!restoring && !campaign) throw new Error("production needs --campaign <eventId>");
  if (writes && !approvedBy) throw new Error('writing to production needs --approved-by "<name>"');
}

function decode(value) {
  const text = typeof value === "string" ? value : "";
  const m = EMBEDDED.exec(text);
  if (!m) return null;
  const bytes = Buffer.from(text.slice(m[0].length), "base64");
  return bytes.length ? { contentType: m[1].toLowerCase(), bytes } : null;
}

/** The embedded photos of one receipt: [{part, bytes, contentType}] (pure). */
function embeddedPhotos(receipt) {
  const urls = Array.isArray(receipt.image_urls) && receipt.image_urls.length
    ? receipt.image_urls
    : [receipt.image_url];
  return urls.map((u, i) => ({ part: i + 1, ...decode(u) })).filter((p) => p.bytes);
}

const photoFields = (data) => Object.fromEntries(PHOTO_FIELDS.filter((k) => k in data).map((k) => [k, data[k]]));

async function moveOne({ bucket, doc, backupDir }) {
  const data = doc.data();
  const file = path.join(backupDir, `${encodeURIComponent(doc.id)}.json`);
  // An earlier backup is the older state: never replace it.
  if (!fs.existsSync(file)) {
    fs.writeFileSync(file, JSON.stringify({ id: doc.id, savedAt: new Date().toISOString(), fields: photoFields(data) }), { mode: 0o600 });
  }
  let next = data;
  for (const photo of embeddedPhotos(data)) {
    const stored = await storePhoto(bucket, { receipt: next, receiptId: doc.id, ...photo });
    const [back] = await bucket.file(stored.path).download();
    if (!back.equals(photo.bytes)) throw new Error("the stored photo differs from the receipt's");
    next = { ...next, ...receiptPatch(next, photo.part, stored) };
  }
  if (embeddedPhotos(next).length || decode(next.image_url)) throw new Error("a photo is still embedded");
  await doc.ref.update(photoFields(next), { lastUpdateTime: doc.updateTime });
}

async function run({ db, bucket, campaign, apply, backupDir, limit = Infinity, log = console.log }) {
  const totals = { receipts: 0, withPhoto: 0, photos: 0, photoBytes: 0, moved: 0, failed: 0 };
  let last = null;
  for (;;) {
    let q = db.collection(RECEIPTS);
    if (campaign) q = q.where("campaignId", "==", campaign);
    q = q.orderBy(FieldPath.documentId()).limit(PAGE);
    if (last) q = q.startAfter(last);
    // Only the photo fields and what the Storage path is made of.
    const snap = await q.select(...PHOTO_FIELDS, "companySlug", "campaignId", "submittedByUid", "parts_count").get();
    if (snap.empty) break;
    for (const doc of snap.docs) {
      totals.receipts++;
      const photos = embeddedPhotos(doc.data());
      if (!photos.length) continue;
      totals.withPhoto++;
      totals.photos += photos.length;
      totals.photoBytes += photos.reduce((n, p) => n + p.bytes.length, 0);
      if (!apply) continue;
      try {
        await moveOne({ bucket, doc, backupDir });
        totals.moved++;
      } catch (e) {
        totals.failed++;
        log(`FAILED ${doc.id}: ${(e && e.message) || e}`);
      }
      if (totals.moved >= limit) return totals;
    }
    last = snap.docs[snap.docs.length - 1].id;
  }
  return totals;
}

async function restore({ db, backupDir, log = console.log }) {
  const totals = { restored: 0, missing: 0 };
  for (const name of fs.readdirSync(backupDir).filter((n) => n.endsWith(".json"))) {
    const saved = JSON.parse(fs.readFileSync(path.join(backupDir, name), "utf8"));
    const patch = Object.fromEntries(PHOTO_FIELDS.map((k) => [k, k in saved.fields ? saved.fields[k] : FieldValue.delete()]));
    const ref = db.collection(RECEIPTS).doc(saved.id);
    if (!(await ref.get()).exists) {
      totals.missing++;
      log(`skipped ${saved.id}: the receipt is gone`);
      continue;
    }
    await ref.update(patch);
    totals.restored++;
  }
  return totals;
}

async function main() {
  const arg = (name) => {
    const i = process.argv.indexOf(`--${name}`);
    const v = i >= 0 ? process.argv[i + 1] : undefined;
    return v && !v.startsWith("--") ? v : undefined;
  };
  const project = checkProject(arg("project"));
  const apply = process.argv.includes("--apply");
  const restoreDir = arg("restore");
  const restoring = process.argv.includes("--restore");
  const campaign = arg("campaign");
  const limit = process.argv.includes("--limit") ? Number(arg("limit")) : Infinity;
  if (!(limit > 0)) throw new Error("--limit needs a number above 0");
  checkProduction({ project, campaign, writes: apply || restoring, restoring, approvedBy: arg("approved-by") });
  admin.initializeApp({ projectId: project, storageBucket: `${project}.firebasestorage.app` });
  const db = admin.firestore();
  if (restoring) {
    if (!restoreDir) throw new Error("--restore needs the backup folder");
    console.log(JSON.stringify({ project, mode: "restore", ...(await restore({ db, backupDir: restoreDir })) }));
    return;
  }
  const backupDir = arg("backup");
  if (apply) {
    if (!backupDir) throw new Error("--apply needs --backup <dir>");
    fs.mkdirSync(backupDir, { recursive: true, mode: 0o700 });
  }
  const totals = await run({ db, bucket: admin.storage().bucket(), campaign, apply, backupDir, limit });
  console.log(JSON.stringify({ project, mode: apply ? "apply" : "dry-run", ...totals }));
  if (totals.failed) process.exitCode = 1;
}

module.exports = { checkProject, checkProduction, embeddedPhotos, moveOne, run, restore };

if (require.main === module) {
  main().catch((e) => {
    console.error(String((e && e.message) || e));
    process.exitCode = 1;
  });
}
