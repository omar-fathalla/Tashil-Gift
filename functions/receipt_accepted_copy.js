"use strict";

/**
 * TAG-207: before an admin rechecks a receipt, find the accepted record of the
 * same paper (a rep often photographs a paper twice: one attempt is refused,
 * the next one is accepted). Rechecking the refused attempt must not accept
 * the paper again. Staff only, and it NEVER writes. The claim transaction
 * refuses the second payment on its own (receipt_identity.js guardClaim).
 */
const { HttpsError } = require("firebase-functions/v2/https");
const { assertStaff } = require("./campaign_dry_run")._testing;
const { giftLabel, isRedeemed, isTransactionClaimed } = require("./receipt_duplicate_check");
const { findPaperCopies, identitiesOfDoc } = require("./receipt_identity");

const claimStarted = (d) => d.claimedAt != null || d.game_played === true;

/** Chances the receipt earned and has not used. The first claim writes remaining_chances. */
function chancesLeft(d) {
  const whole = (v) => (v == null || v === "" || !Number.isFinite(Number(v)) ? null : Math.max(0, Math.floor(Number(v))));
  if (claimStarted(d)) return whole(d.remaining_chances) || 0;
  // Gifts listed with no claim (an old recheck wrote them): the unit limit counts them.
  if (isTransactionClaimed(d)) return 0;
  return whole(d.chances_earned) || 1;
}

const text = (v, max) => (typeof v === "string" ? v.trim().slice(0, max) : "");

/** What a new read of the photo found, over what the document holds. */
function withFreshRead(d, read) {
  if (!read || typeof read !== "object") return d;
  const number = text(read.receiptNumber, 200);
  const date = text(read.receiptDate, 40);
  const time = text(read.receiptTime, 10);
  const branch = text(read.branchId, 128);
  return {
    ...d,
    ...(number ? { receipt_number: number, component_receipt_numbers: null } : {}),
    ...(date ? { receipt_date: date } : {}),
    ...(time ? { receipt_time: time } : {}),
    ...(branch ? { branch_id: branch } : {}),
    ...(Number.isFinite(read.companyTotal) ? { target_company_total: read.companyTotal } : {}),
    ...(Array.isArray(read.lines)
      ? { extracted_products: read.lines.slice(0, 80).filter((l) => l && typeof l === "object") } : {}),
  };
}

async function findAcceptedCopyHandler(db, request) {
  assertStaff(request.auth);
  const data = request.data || {};
  const receiptId = text(data.receiptId, 300);
  if (!receiptId || receiptId.includes("/")) throw new HttpsError("invalid-argument", "receiptId is required.");
  const snap = await db.collection("receipts_transactions").doc(receiptId).get();
  if (!snap.exists) throw new HttpsError("not-found", "الفاتورة مش موجودة.");
  const stored = snap.data() || {};
  const own = { accepted: isRedeemed(stored), claimed: claimStarted(stored), chancesLeft: chancesLeft(stored), gift: giftLabel(stored, null) };

  const receipt = withFreshRead(stored, data.read);
  const campaignId = text(data.campaignId, 128) || String(stored.campaignId || stored.event_id || "");
  if (!campaignId || campaignId.includes("/")) return { own, copy: null };
  const ev = await db.collection("events").doc(campaignId).get();
  const event = ev.exists ? ev.data() || {} : {};
  const { hits } = await findPaperCopies({
    db, event, campaignId, receiptId, receipt,
    identities: identitiesOfDoc(event, campaignId, receipt),
    // A played receipt counts whatever its status says now.
    accept: (d) => isRedeemed(d) || claimStarted(d),
    getAll: (refs) => db.getAll(...refs),
    getQuery: (q) => q.get(),
  });
  // The one that was played decides; the rest of the chances are its own.
  const hit = hits.find((h) => claimStarted(h.data)) || hits[0];
  if (!hit) return { own, copy: null };
  return {
    own,
    copy: {
      receiptId: hit.id,
      receiptNumber: text(hit.data.receipt_number, 200),
      campaignId,
      claimed: claimStarted(hit.data),
      chancesLeft: chancesLeft(hit.data),
      gift: claimStarted(hit.data) ? giftLabel(hit.data, event) : null,
    },
  };
}

module.exports = { findAcceptedCopyHandler, chancesLeft };
