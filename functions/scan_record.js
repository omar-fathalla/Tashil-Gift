"use strict";

/**
 * TAG-273: what the server itself read on a receipt's photo
 * (receipt_scans/{id}, written by scan_receipt.js). A receipt names its scan in
 * `server_scan_id`; the claim and the recount then count from those lines, not
 * from the ones the phone saved.
 */
const { normalizeReceiptNumber } = require("./receipt_duplicate_check");

const SCANS = "receipt_scans";
const str = (v) => (v == null ? "" : String(v)).trim();

/**
 * The lines and company total of scan [id], or null when there is none for
 * this rep, campaign and receipt number: the receipt then counts as it was
 * saved. A failed read throws, so a claim is retried rather than counted from
 * the phone's lines.
 */
async function scannedLines(db, id, { uid, campaignId, receiptNumber }, { tx } = {}) {
  const scanId = str(id);
  if (!scanId || scanId.length > 128 || scanId.includes("/")) return null;
  const ref = db.collection(SCANS).doc(scanId);
  const snap = await (tx ? tx.get(ref) : ref.get());
  const scan = snap.exists ? snap.data() || {} : null;
  const read = scan && normalizeReceiptNumber(scan.receiptNumber);
  const saved = normalizeReceiptNumber(receiptNumber);
  const why = !scan ? "missing"
    : scan.uid !== uid ? "uid"
      : !(scan.campaignIds || []).includes(campaignId) ? "campaign"
        : read && saved && read !== saved ? "number"
          : !Array.isArray(scan.products) ? "lines" : "";
  if (why) {
    console.warn(JSON.stringify({ severity: "WARNING", fn: "scannedLines", scanId, campaignId, why }));
    return null;
  }
  return { extracted_products: scan.products, target_company_total: scan.targetCompanyTotal };
}

/**
 * [receipt] as the claim counts it. Staff who read the photo again
 * (`rechecked_at`) wrote the lines themselves. In a consuming campaign the
 * saved total is the eligible net, which no scan holds.
 */
async function withScannedLines(db, receipt, event, eventId, { tx } = {}) {
  if (!receipt.server_scan_id || receipt.rechecked_at) return receipt;
  const read = await scannedLines(db, receipt.server_scan_id,
    { uid: receipt.submittedByUid, campaignId: eventId, receiptNumber: receipt.receipt_number }, { tx });
  if (!read) return receipt;
  const { extracted_products, target_company_total } = read;
  const keepsTotal = event.spendLadderMode === "consuming" || receipt.target_company_total == null;
  return { ...receipt, extracted_products, ...(keepsTotal ? {} : { target_company_total }) };
}

module.exports = { SCANS, scannedLines, withScannedLines };
