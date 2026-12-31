"use strict";

/**
 * TAG-227: a receipt whose first photo was misread (an item missed, a lower
 * price) was saved with fewer chances than it earned. When the same device
 * uploads it again and reads more, the server counts again and opens only the
 * missing chances. TAG-211 then plays them; stock and gifts stay with the
 * claim transaction.
 *
 * Rules that keep it safe:
 *   - off unless system_settings/claims.recountMisreadReceipts is true;
 *   - the same campaign, device and paper: a full number (trans/pos/store/
 *     ddmmyy), its day and branch, and two thirds of the lines read before;
 *   - the server counts with the same functions as the claim, and compares
 *     with the old lines under today's rules, so an item added to the campaign
 *     later, or a chance cancelled for lack of stock, opens nothing;
 *   - chances only go up, by the difference, once per receipt;
 *   - what was stored before stays in `recount`, with the new photo.
 *
 * Not covered: another device, a combined receipt, a short number, «كل
 * العروض», a direct gift, a consuming campaign.
 */
const { HttpsError } = require("firebase-functions/v2/https");
const { FieldValue } = require("firebase-admin/firestore");
const { consumeRateLimit, clientKey, RateLimitError } = require("./rate_limit");
const {
  normalizeReceiptNumber, partialResumeInfo, resumeInfo, storedComponents,
} = require("./receipt_duplicate_check");
const { scannedLines } = require("./scan_record");
const { dayOfPrintedDate, linesOf, parseReceiptNumber, resolvePaperDoc, sharedLines } = require("./receipt_identity");
const { evaluateClaimEligibility } = require("./campaign_eligibility");
const { exclusiveLadderUnits } = require("./exclusive_spend_ladder");
const { withCampaignContent } = require("./campaign_content");
const { hydrateEventProductSets } = require("./product_set");
const { pathAllowed } = require("./receipt_photo_store");

const SWITCH = "recountMisreadReceipts";
const SWITCH_TTL_MS = 30000;
/** Refused tries per receipt: nobody photographs until a price reads high. */
const MAX_REFUSED = 5;
const MAX_LINES = 80;
const MAX_PHOTOS = 10;
const LINE_TEXT = ["name", "barcode", "barcodeRead", "barcodeSource", "nameRead"];
const LINE_NUMBERS = ["price", "quantity", "originalPrice", "discountAmount", "discountPercent", "totalPrice"];

const switches = new WeakMap();
/** Off when it is missing or cannot be read. */
async function recountOn(db) {
  const hit = switches.get(db);
  if (hit && Date.now() - hit.at < SWITCH_TTL_MS) return hit.on;
  let on = false;
  try {
    const snap = await db.collection("system_settings").doc("claims").get();
    on = snap.exists && (snap.data() || {})[SWITCH] === true;
  } catch (_) {
    on = false;
  }
  switches.set(db, { on, at: Date.now() });
  return on;
}

const whole = (v) => {
  const n = Number(v);
  return v == null || v === "" || !Number.isFinite(n) ? null : Math.max(0, Math.floor(n));
};

const isDirectGift = (game) => /^direct_?gift$/i.test(String(game || ""));

/** The receipt with [units] chances: only the difference is added. */
function raised(receipt, units) {
  const by = units - (whole(receipt.chances_earned) || 0);
  const left = whole(receipt.remaining_chances);
  return { ...receipt, chances_earned: units, ...(left == null ? {} : { remaining_chances: left + by }) };
}

/** What the rep page needs to go on with this receipt, or null (TAG-163 / TAG-211). */
function resumeAnswer(receipt, { uid, event, nowMs }) {
  const partial = partialResumeInfo(receipt, { uid, isMultiScan: false, event });
  if (partial) return { partialResume: partial };
  const resume = resumeInfo(receipt, { uid, isMultiScan: false, nowMs });
  return resume ? { resumable: true, resume } : null;
}

/**
 * The chances stored now when this receipt may be counted again, or null.
 * Whether one more chance could be played at all is asked from the same
 * functions that let the page go on.
 */
function recountableChances(receipt, { uid, event, nowMs }) {
  const earned = whole(receipt && receipt.chances_earned);
  if (!event || !earned || receipt.recount || (whole(receipt.recount_refused) || 0) >= MAX_REFUSED) return null;
  if (event.isActive !== true || event.isPromoterActive === false || event.spendLadderMode === "consuming") return null;
  // A maximum of 1 does not bind an exclusive ladder (receiptUnitLimit).
  const cap = whole(event.maxChancesPerReceipt);
  if (cap > 1 && earned >= cap) return null;
  const rules = Array.isArray(event.promotionalRules) ? event.promotionalRules : [];
  if (!rules.length || isDirectGift(event.gameType) || rules.some((r) => r && isDirectGift(r.gameType))) return null;
  const numbers = storedComponents(receipt);
  const number = numbers.length === 1 ? parseReceiptNumber(numbers[0]) : null;
  if (!number || number.kind !== "full" || !linesOf(receipt).length) return null;
  return resumeAnswer(raised(receipt, earned + 1), { uid, event, nowMs }) ? earned : null;
}

/** Offers of these lines, counted as the claim does; null when the server cannot count them. */
function unitsOf(event, receipt, nowMs) {
  const verdict = evaluateClaimEligibility({ event, receipt, nowMs });
  if (!verdict.ok) return 0;
  const ladder = exclusiveLadderUnits(event, receipt);
  const cap = whole(event.maxChancesPerReceipt);
  let units = whole(verdict.serverUnits);
  if (!units) return null;
  if (ladder != null) {
    units = Math.min(units, ladder > 0 ? ladder : units, cap > 1 ? cap : units);
  } else {
    units = event.allowMultipleChances === true ? Math.min(units, cap > 0 ? cap : units) : 1;
  }
  return units;
}

/** The stored receipt with the new lines. Its day and branch stay: the claim reads them. */
function withRead(stored, read) {
  return {
    ...stored,
    extracted_products: read.extracted_products,
    target_company_total: read.target_company_total,
    total_value: read.total_value,
  };
}

/** The new reading shows the day, the branch and two thirds of the stored lines. */
function samePaper(event, stored, read) {
  const number = parseReceiptNumber(storedComponents(stored)[0]);
  if (dayOfPrintedDate(read.receipt_date, event) !== number.day) return false;
  const branch = String(stored.branch_id || "").trim();
  if (branch && branch !== read.branch_id) return false;
  const before = linesOf(stored);
  return sharedLines(before, linesOf(read)) * 3 >= before.length * 2;
}

/**
 * Pure: {units} to raise the receipt to, or {refused: reason}.
 * [events] is the campaign prepared for the stored and for the new lines.
 */
function decideRecount({ stored, read, chances, events, uid, nowMs }) {
  const earned = recountableChances(stored, { uid, event: events.stored, nowMs });
  if (earned == null) return { refused: "not_recountable" };
  if (!samePaper(events.stored, stored, read)) return { refused: "not_same_paper" };
  // Without the stored total: it was summed under the campaign's items of that day.
  const before = unitsOf(events.stored, { ...stored, target_company_total: null, total_value: null }, nowMs);
  const counted = unitsOf(events.read, withRead(stored, read), nowMs);
  if (before == null || counted == null) return { refused: "not_countable" };
  const floor = Math.max(earned + (whole(stored.chances_cancelled_no_stock) || 0), before);
  const units = Math.min(counted, chances);
  if (units <= floor) return { refused: "no_more_chances" };
  // Only the misread part: chances cancelled for lack of stock stay cancelled.
  return { units: earned + units - floor };
}

function cleanLines(raw) {
  if (!Array.isArray(raw)) return [];
  return raw.slice(0, MAX_LINES).filter((l) => l && typeof l === "object").map((l) => {
    const out = { isTargetCompany: l.isTargetCompany === true, isUnitNormalized: true };
    for (const k of LINE_TEXT) if (typeof l[k] === "string") out[k] = l[k].trim().slice(0, 300);
    for (const k of LINE_NUMBERS) {
      if (typeof l[k] === "number" && Number.isFinite(l[k]) && l[k] >= 0 && l[k] < 1e6) out[k] = l[k];
    }
    return out;
  });
}

function parseInput(data) {
  const text = (v, max) => (typeof v === "string" && v.length <= max ? v.trim() : "");
  const campaignId = text(data.campaignId, 128);
  const receiptNumber = normalizeReceiptNumber(text(data.receiptNumber, 80));
  const chances = whole(data.chances);
  const lines = cleanLines(data.lines);
  const photoPaths = (Array.isArray(data.photoPaths) ? data.photoPaths : []).slice(0, MAX_PHOTOS).map((p) => text(p, 700));
  if (!campaignId || campaignId.includes("/") || !receiptNumber || !chances || !lines.length
      || !photoPaths.length || photoPaths.includes("")) {
    throw new HttpsError("invalid-argument", "Invalid recount request.");
  }
  // Never above what the lines add up to.
  const sum = lines.reduce((s, l) => s + (l.isTargetCompany ? (l.price || 0) * (l.quantity || 1) : 0), 0);
  const total = Math.round(Math.min(sum, Number.isFinite(data.companyTotal) ? data.companyTotal : sum) * 100) / 100;
  return {
    campaignId, receiptNumber, chances, photoPaths, serverScanId: text(data.serverScanId, 128),
    read: {
      receipt_number: receiptNumber,
      receipt_time: text(data.receiptTime, 10),
      receipt_date: text(data.receiptDate, 40),
      branch_id: text(data.branchId, 128),
      target_company_total: total,
      total_value: total,
      extracted_products: lines,
    },
  };
}

/** The new photo is the evidence: it must be in Storage, sent by this device. */
async function photosStored(bucket, paths, { companySlug, uid }) {
  for (const path of paths) {
    if (!pathAllowed(path, companySlug)) return false;
    try {
      const [meta] = await bucket.file(path).getMetadata();
      if (String(((meta && meta.metadata) || {}).uploaderUid || "") !== uid) return false;
    } catch (e) {
      if (Number(e && e.code) === 404) return false;
      throw e;
    }
  }
  return true;
}

async function recountReceiptHandler(db, request, { bucket, now = Date.now } = {}) {
  if (!request.app) throw new HttpsError("failed-precondition", "App Check token is required.");
  const uid = request.auth && request.auth.uid;
  if (!uid) throw new HttpsError("unauthenticated", "Sign-in is required.");
  const { campaignId, receiptNumber, chances, photoPaths, serverScanId, read } = parseInput(request.data || {});
  try {
    await consumeRateLimit({ db, scope: "receiptCheck", key: clientKey({ uid, rawRequest: request.rawRequest }) });
  } catch (err) {
    if (err instanceof RateLimitError) throw new HttpsError("resource-exhausted", err.message);
    throw new HttpsError("unavailable", "Rate limit check unavailable.");
  }
  if (!(await recountOn(db))) return { raised: false, reason: "off" };

  // TAG-234: the second paper of a number printed twice has its own document.
  const [{ ref, snap: receiptSnap }, eventSnap] = await Promise.all([
    resolvePaperDoc({ db, campaignId, receiptNumber, paper: read }), db.collection("events").doc(campaignId).get(),
  ]);
  const first = receiptSnap.exists ? receiptSnap.data() || {} : null;
  const event = eventSnap.exists ? eventSnap.data() || {} : null;
  const nowMs = now();
  if (!first || !event || String(first.campaignId || "") !== campaignId
      || recountableChances(first, { uid, event, nowMs }) == null) {
    return { raised: false, reason: "not_recountable" };
  }
  if (!(await photosStored(bucket, photoPaths, { companySlug: event.companySlug, uid }))) {
    return { raised: false, reason: "no_photo" };
  }

  // TAG-273: the server's own reading of the new photo, when it made one.
  const scanned = await scannedLines(db, serverScanId, { uid, campaignId, receiptNumber });
  if (scanned) {
    const total = scanned.target_company_total;
    Object.assign(read, { extracted_products: scanned.extracted_products, target_company_total: total, total_value: total });
  }

  // The campaign is read outside the transaction on purpose: locking it here
  // would make every spin of the campaign wait. The claim checks it again.
  const full = await withCampaignContent(db, campaignId, event, { prompt: false });
  const events = {
    stored: await hydrateEventProductSets(db, campaignId, full, first.extracted_products || []),
    read: await hydrateEventProductSets(db, campaignId, full, read.extracted_products),
  };

  const out = await db.runTransaction(async (tx) => {
    const snap = await tx.get(ref);
    const stored = snap.exists ? snap.data() || {} : {};
    if (JSON.stringify(stored.extracted_products) !== JSON.stringify(first.extracted_products)) {
      return { raised: false, reason: "changed" };
    }
    const verdict = decideRecount({ stored, read, chances, events, uid, nowMs });
    if (verdict.refused) {
      if (verdict.refused !== "not_recountable") {
        tx.update(ref, { recount_refused: FieldValue.increment(1), recount_refused_reason: verdict.refused });
      }
      return { raised: false, reason: verdict.refused };
    }
    const next = raised(withRead(stored, read), verdict.units);
    const answer = resumeAnswer(next, { uid, event, nowMs });
    if (!answer) return { raised: false, reason: "not_recountable" };
    tx.update(ref, {
      extracted_products: next.extracted_products,
      server_scan_id: scanned ? serverScanId : FieldValue.delete(),
      target_company_total: next.target_company_total,
      total_value: next.total_value,
      chances_earned: next.chances_earned,
      ...(next.remaining_chances == null ? {} : { remaining_chances: next.remaining_chances }),
      recount: {
        at: FieldValue.serverTimestamp(),
        byUid: uid,
        photoPaths,
        chancesBefore: stored.chances_earned,
        chancesAfter: next.chances_earned,
        totalBefore: stored.target_company_total == null ? null : stored.target_company_total,
        totalAfter: next.target_company_total,
        productsBefore: stored.extracted_products,
      },
    });
    return {
      raised: true, receiptId: ref.id, ...answer,
      from: { chances: stored.chances_earned }, to: { chances: next.chances_earned },
    };
  });
  console.log(JSON.stringify({
    severity: "INFO", fn: "recountReceipt", receiptId: ref.id, raised: out.raised, reason: out.reason || null,
  }));
  return out;
}

module.exports = { SWITCH, MAX_REFUSED, recountOn, recountableChances, decideRecount, unitsOf, recountReceiptHandler };
