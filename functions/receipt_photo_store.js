/**
 * TAG-221: receipt photos whose Storage upload failed on the rep's phone.
 *
 * The receipt page saves such a photo as raw bytes next to the receipt, in
 * receipts_transactions/{id}/pending_photos/{uploadId}_p{part}_{chunk}, in the
 * same batch as the receipt. The receipt itself only carries the small
 * `photo_upload` field. This module moves the photo to Storage, writes its
 * link on the receipt, and only then deletes the bytes.
 *
 * Everything on the receipt was written by the rep's browser, so
 * `storage_path` is a wish, not a fact: it must sit under the receipt's own
 * company folder, and a file already there is used only when it has the same
 * bytes and the same uploader. Otherwise anyone could point a receipt at
 * someone else's picture and get a link to it.
 */
const crypto = require("crypto");
const { FieldValue } = require("firebase-admin/firestore");

const RECEIPTS = "receipts_transactions";
const PENDING_PHOTOS = "pending_photos";
const MAX_PARTS = 20;

const str = (v) => (v == null ? "" : String(v).trim());
const isPreconditionFailed = (e) => Number(e && e.code) === 412;

function pathAllowed(path, companySlug) {
  const slug = str(companySlug);
  return Boolean(slug) && !slug.includes("/")
    && path.startsWith(`receipts/${slug}/`)
    && path.length <= 700
    && !path.split("/").includes("..");
}

/** The receipt's own path for [part] (1-based), or "" when there is none. */
function wantedPath(receipt, part) {
  const list = Array.isArray(receipt.storage_paths) ? receipt.storage_paths : [];
  return str(list[part - 1]) || (part === 1 ? str(receipt.storage_path) : "");
}

function serverPath(receipt, receiptId, part, md5Hex) {
  const slug = str(receipt.companySlug).replace(/\//g, "_") || "unknown";
  const folder = str(receipt.campaignId).replace(/\//g, "_") || "unknown";
  return `receipts/${slug}/${folder}/${receiptId}_srv_${md5Hex.slice(0, 12)}_part${part}.jpg`;
}

function downloadUrl(bucketName, path, token) {
  return `https://firebasestorage.googleapis.com/v0/b/${bucketName}/o/${encodeURIComponent(path)}?alt=media&token=${token}`;
}

/** The link of the file at [path] when it is this very photo by this uploader, else null. */
async function reuseExisting(bucket, path, md5, uploaderUid) {
  const file = bucket.file(path);
  const [meta] = await file.getMetadata();
  const custom = meta.metadata || {};
  if (meta.md5Hash !== md5 || str(custom.uploaderUid) !== uploaderUid) return null;
  let token = str(custom.firebaseStorageDownloadTokens).split(",")[0];
  if (!token) {
    token = crypto.randomUUID();
    await file.setMetadata({ metadata: { ...custom, firebaseStorageDownloadTokens: token } });
  }
  return { path, url: downloadUrl(bucket.name, path, token) };
}

/** Puts one photo in Storage without ever overwriting a file. Returns {path, url}. */
async function storePhoto(bucket, { receipt, receiptId, part, bytes, contentType = "image/jpeg" }) {
  const hash = crypto.createHash("md5").update(bytes).digest();
  const md5 = hash.toString("base64");
  const uploaderUid = str(receipt.submittedByUid);
  const wanted = wantedPath(receipt, part);
  const paths = [serverPath(receipt, receiptId, part, hash.toString("hex"))];
  if (pathAllowed(wanted, receipt.companySlug)) paths.unshift(wanted);
  for (const path of paths) {
    const token = crypto.randomUUID();
    try {
      await bucket.file(path).save(bytes, {
        resumable: false,
        validation: "md5",
        contentType,
        preconditionOpts: { ifGenerationMatch: 0 },
        metadata: {
          metadata: {
            firebaseStorageDownloadTokens: token,
            uploaderUid,
            receiptId,
            partIndex: String(part),
            storedBy: "server",
          },
        },
      });
      return { path, url: downloadUrl(bucket.name, path, token) };
    } catch (e) {
      if (!isPreconditionFailed(e)) throw e;
      const same = await reuseExisting(bucket, path, md5, uploaderUid);
      if (same) return same;
    }
  }
  throw new Error("no free Storage path for the receipt photo");
}

/** The receipt fields once the photo of [part] is at [stored]. */
function receiptPatch(receipt, part, stored) {
  const patch = {};
  const total = Math.min(MAX_PARTS, Math.max(
    part,
    Number(receipt.parts_count) || 1,
    Number((receipt.photo_upload || {}).total) || 1,
    Array.isArray(receipt.image_urls) ? receipt.image_urls.length : 1,
  ));
  if (total > 1) {
    const urls = Array.isArray(receipt.image_urls) ? receipt.image_urls.map(str) : [];
    const paths = Array.isArray(receipt.storage_paths) ? receipt.storage_paths.map(str) : [];
    while (urls.length < total) urls.push("");
    while (paths.length < total) paths.push("");
    urls[part - 1] = stored.url;
    paths[part - 1] = stored.path;
    patch.image_urls = urls;
    patch.storage_paths = paths;
    patch.image_url = urls.find((u) => u) || "";
    patch.storage_path = paths.find((p) => p) || "";
  } else {
    patch.image_url = stored.url;
    patch.storage_path = stored.path;
  }
  return patch;
}

const pendingParts = (receipt) => {
  const upload = receipt.photo_upload || {};
  return Array.isArray(upload.parts) ? upload.parts.map(Number) : [];
};

/** Joins the chunk documents of one part; null while a chunk is missing. */
function joinChunks(docs) {
  const chunks = docs.map((d) => d.data()).sort((a, b) => a.chunk - b.chunk);
  if (!chunks.length || chunks.length !== chunks[0].chunks) return null;
  if (chunks.some((c, i) => c.chunk !== i || !Buffer.isBuffer(c.bytes))) return null;
  const bytes = Buffer.concat(chunks.map((c) => c.bytes));
  return bytes.length > 0 && bytes.length === chunks[0].size ? bytes : null;
}

async function deleteDocs(db, docs) {
  if (!docs.length) return;
  const batch = db.batch();
  for (const d of docs) batch.delete(d.ref);
  await batch.commit();
}

/**
 * Moves every pending photo of one receipt to Storage. Safe to run twice and
 * by two callers at once. Returns {status, stored, kept}.
 */
async function storePendingPhotos({ db, bucket, receiptId, now = () => new Date() }) {
  const ref = db.collection(RECEIPTS).doc(receiptId);
  const [receiptSnap, photosSnap] = await Promise.all([ref.get(), ref.collection(PENDING_PHOTOS).get()]);
  if (photosSnap.empty) return { status: "nothing", stored: 0, kept: 0 };
  if (!receiptSnap.exists) {
    // The receipt was deleted, and its photos go with it.
    await deleteDocs(db, photosSnap.docs);
    return { status: "receipt_gone", stored: 0, kept: 0 };
  }
  const receipt = receiptSnap.data();
  const uploadId = str((receipt.photo_upload || {}).id);
  const byPart = new Map();
  const stale = [];
  for (const doc of photosSnap.docs) {
    const d = doc.data();
    if (str(d.uploadId) !== uploadId) {
      // Photos of an earlier scan that a re-upload has replaced.
      stale.push(doc);
      continue;
    }
    if (!byPart.has(d.part)) byPart.set(d.part, []);
    byPart.get(d.part).push(doc);
  }
  await deleteDocs(db, uploadId ? stale : []);

  let stored = 0;
  let kept = 0;
  for (const [part, docs] of [...byPart].sort((a, b) => a[0] - b[0])) {
    if (!pendingParts(receipt).includes(part)) {
      // Already on the receipt: an earlier run stopped before this delete.
      const urls = Array.isArray(receipt.image_urls) ? receipt.image_urls : [receipt.image_url];
      if (str(urls[part - 1]).startsWith("http")) await deleteDocs(db, docs);
      else kept++;
      continue;
    }
    const bytes = joinChunks(docs);
    if (!bytes) {
      kept++;
      continue;
    }
    const photo = await storePhoto(bucket, { receipt, receiptId, part, bytes });
    const linked = await db.runTransaction(async (tx) => {
      const snap = await tx.get(ref);
      const fresh = snap.exists ? snap.data() : null;
      if (!fresh || str((fresh.photo_upload || {}).id) !== uploadId) return false;
      const left = pendingParts(fresh).filter((p) => p !== part);
      tx.update(ref, {
        ...receiptPatch(fresh, part, photo),
        "photo_upload.parts": left,
        "photo_upload.pending": left.length > 0,
        "photo_upload.stored_at": FieldValue.serverTimestamp(),
        "photo_upload.stored_after_ms": Math.max(0, now().getTime() - receiptSnap.createTime.toMillis()),
      });
      return true;
    });
    if (!linked) {
      kept++;
      continue;
    }
    await deleteDocs(db, docs);
    stored++;
  }
  return { status: "done", stored, kept };
}

/** Retries here: a platform retry policy would need `firebase deploy --force`. */
async function storePendingPhotosWithRetry(args, { attempts = 4, wait } = {}) {
  const pause = wait || ((ms) => new Promise((r) => setTimeout(r, ms)));
  for (let attempt = 1; ; attempt++) {
    try {
      return await storePendingPhotos(args);
    } catch (e) {
      if (attempt >= attempts) throw e;
      await pause(1000 * 2 ** attempt);
    }
  }
}

/** Photos the trigger could not move (Storage was down): one more try each run. */
async function sweepPendingPhotos({ db, bucket, limit = 100, log = console }) {
  // Ids only, so a backlog never loads its photos all at once.
  const snap = await db.collectionGroup(PENDING_PHOTOS).select().limit(limit).get();
  const ids = [...new Set(snap.docs.map((d) => d.ref.parent.parent.id))];
  const totals = { receipts: ids.length, stored: 0, kept: 0, failed: 0 };
  for (const receiptId of ids) {
    try {
      const r = await storePendingPhotos({ db, bucket, receiptId });
      totals.stored += r.stored;
      totals.kept += r.kept;
    } catch (e) {
      totals.failed++;
      log.error("receipt photo still pending", { receiptId, error: String((e && e.message) || e) });
    }
  }
  return totals;
}

module.exports = {
  RECEIPTS,
  PENDING_PHOTOS,
  pathAllowed,
  storePhoto,
  receiptPatch,
  joinChunks,
  storePendingPhotos,
  storePendingPhotosWithRetry,
  sweepPendingPhotos,
};
