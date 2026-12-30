"use strict";

/**
 * TAG-271: receipts photographed by the rep app, some of them with no network.
 *
 * `receipt_inbox/{captureId}` is the proof that one photo reached the server
 * while its campaign was running. The app writes it once (firestore.rules:
 * create only, server time) after the photos are at
 * receipts/{companySlug}/inbox/{captureId}_part{n}.jpg.
 *
 * The receipt made from it carries `capture_id`. Two readings of one photo can
 * give two receipt numbers, so two documents: the claim writes
 * `paid.{campaignId} = receiptId` here, inside its transaction, and a second
 * receipt of the same photo in the same campaign is refused. A receipt with no
 * `capture_id` (the web link, WhatsApp) is not touched by any of this.
 */
const { HttpsError } = require("firebase-functions/v2/https");
const { campaignWindow } = require("./campaign_eligibility");

const INBOX = "receipt_inbox";
const CAPTURE_MISMATCH = "capture_mismatch";
const DUPLICATE_RECEIPT = "duplicate_receipt";
const DAY_MS = 24 * 60 * 60 * 1000;
/** Photos and customer data are kept this long after the campaign's last day. */
const KEEP_DAYS_AFTER_END = 7;
/** A stopped campaign with no end date. */
const KEEP_DAYS_NO_END = 60;
/** On a photo that a receipt uses. */
const KEPT = "usedByReceipt";
const CAPTURE_ID = /^[A-Za-z0-9-]{8,64}$/;

const str = (v) => (typeof v === "string" ? v.trim() : "");

const mismatch = () => new HttpsError("failed-precondition",
  "بيانات الصورة المحفوظة مش مطابقة للفاتورة. صوّر الفاتورة تاني.", { reason: CAPTURE_MISMATCH });

/**
 * Reads the inbox record of a receipt in the claim transaction. Returns the
 * write to make with the claim, or null when there is nothing to write.
 */
async function guardCapture({ db, tx, eventId, receiptId, receipt }) {
  const raw = receipt && receipt.capture_id;
  if (raw == null || raw === "") return null;
  const captureId = str(raw);
  if (!CAPTURE_ID.test(captureId) || !receiptId) throw mismatch();
  const ref = db.collection(INBOX).doc(captureId);
  const snap = await tx.get(ref);
  const inbox = snap.exists ? snap.data() || {} : null;
  if (!inbox
      || !str(inbox.submittedByUid) || inbox.submittedByUid !== receipt.submittedByUid
      || !str(inbox.companySlug) || inbox.companySlug !== receipt.companySlug) {
    throw mismatch();
  }
  const paid = inbox.paid && typeof inbox.paid === "object" ? inbox.paid : {};
  if (paid[eventId] === receiptId) return null;
  if (paid[eventId]) {
    throw new HttpsError("failed-precondition",
      "صورة الفاتورة دي اتصرفت عليها هدية قبل كده.", { reason: DUPLICATE_RECEIPT, certain: true });
  }
  return { ref, data: { paid: { ...paid, [eventId]: receiptId } } };
}

/** When this record may go: null while its campaign can still use it. */
function expiresAtMs(inbox, event) {
  if (!event) return 0;
  const { cutoffMs } = campaignWindow(event);
  if (cutoffMs != null) return cutoffMs + KEEP_DAYS_AFTER_END * DAY_MS;
  if (event.isActive === true) return null;
  const at = inbox.timestamp && typeof inbox.timestamp.toMillis === "function" ? inbox.timestamp.toMillis() : 0;
  return at + KEEP_DAYS_NO_END * DAY_MS;
}

const photoPrefix = (slug) => `receipts/${slug}/inbox/`;
const captureIdOfPath = (path) => {
  const m = /\/inbox\/([A-Za-z0-9-]{8,64})_part\d+\.jpg$/.exec(path);
  return m ? m[1] : "";
};

/**
 * Deletes the records of finished campaigns with their photos, then photos
 * that never got a record. A receipt uses the photo of its record (it is not
 * uploaded twice), so a photo that any receipt points to stays, marked so the
 * next runs do not ask again. It goes when that receipt is deleted.
 */
async function cleanupReceiptInbox({ db, bucket, nowMs = Date.now(), pageSize = 300, log = console }) {
  const totals = { scanned: 0, deleted: 0, photos: 0, kept: 0, orphans: 0, failed: 0 };
  const events = new Map();
  const eventOf = async (id) => {
    if (!id) return null;
    if (!events.has(id)) {
      const snap = await db.collection("events").doc(id).get();
      events.set(id, snap.exists ? snap.data() : null);
    }
    return events.get(id);
  };
  const receipts = db.collection("receipts_transactions");
  const remove = async (file) => {
    const custom = (file.metadata && file.metadata.metadata) || {};
    if (custom[KEPT] === "true") return;
    const [first, many] = await Promise.all([
      receipts.where("storage_path", "==", file.name).limit(1).select().get(),
      receipts.where("storage_paths", "array-contains", file.name).limit(1).select().get(),
    ]);
    if (!first.empty || !many.empty) {
      await bucket.file(file.name).setMetadata({ metadata: { [KEPT]: "true" } });
      totals.kept++;
      return;
    }
    await bucket.file(file.name).delete({ ignoreNotFound: true });
    totals.photos++;
  };

  let last = null;
  for (;;) {
    let q = db.collection(INBOX).orderBy("__name__").limit(pageSize);
    if (last) q = q.startAfter(last);
    const page = await q.get();
    for (const doc of page.docs) {
      totals.scanned++;
      const inbox = doc.data() || {};
      try {
        const expires = expiresAtMs(inbox, await eventOf(str(inbox.campaignId)));
        if (expires == null || nowMs < expires) continue;
        const slug = str(inbox.companySlug);
        if (slug && !slug.includes("/")) {
          const [files] = await bucket.getFiles({ prefix: `${photoPrefix(slug)}${doc.id}_part` });
          for (const f of files) await remove(f);
        }
        // Last: while a photo is still there, the next run finds it again.
        await doc.ref.delete();
        totals.deleted++;
      } catch (e) {
        totals.failed++;
        log.error("receipt inbox cleanup failed", { captureId: doc.id, error: String((e && e.message) || e) });
      }
    }
    if (page.size < pageSize) break;
    last = page.docs[page.docs.length - 1];
  }

  // A photo whose record was refused or never sent. The phone uploads it
  // again if it still wants it, so a week is enough.
  const companies = await db.collection("companies").select().get();
  for (const company of companies.docs) {
    const [files] = await bucket.getFiles({ prefix: photoPrefix(company.id) });
    for (const f of files) {
      const created = Date.parse((f.metadata && f.metadata.timeCreated) || "");
      if (!Number.isFinite(created) || nowMs - created < KEEP_DAYS_AFTER_END * DAY_MS) continue;
      const id = captureIdOfPath(f.name);
      if (!id) continue;
      try {
        if ((await db.collection(INBOX).doc(id).get()).exists) continue;
        await remove(f);
        totals.orphans++;
      } catch (e) {
        totals.failed++;
        log.error("receipt inbox photo cleanup failed", { error: String((e && e.message) || e) });
      }
    }
  }
  return totals;
}

module.exports = {
  INBOX, CAPTURE_MISMATCH, KEEP_DAYS_AFTER_END, KEEP_DAYS_NO_END,
  guardCapture, expiresAtMs, captureIdOfPath, cleanupReceiptInbox,
};
