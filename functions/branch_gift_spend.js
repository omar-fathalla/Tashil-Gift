"use strict";
/**
 * branchGiftSpend (callable, read only, TAG-220): gifts handed out in one
 * campaign, for one branch or all of them, on one Cairo day or since the
 * start. The rep's «الرصيد» window shows it. Reps can only read their own
 * receipts under firestore.rules, so the server counts and returns totals per
 * gift: no receipt numbers, no customer data.
 */
const { FieldPath, Timestamp } = require("firebase-admin/firestore");
const { HttpsError } = require("firebase-functions/v2/https");
const { consumeRateLimit, clientKey, RateLimitError } = require("./rate_limit");
const { resolveEventBranch } = require("./list_branch_receipts");
const { cairoMidnightMs, nextDayParts, dayKey, toMillis } = require("./campaign_eligibility");

const PAGE_SIZE = 1000;
/** Past this the call fails: a partial count must never look like a total. */
const MAX_RECEIPTS = 20000;
/**
 * A receipt can be claimed after the day it was scanned. The query runs on the
 * scan time (`timestamp`, indexed) from this many days earlier, and the claim
 * time then decides the day.
 */
const LATE_CLAIM_DAYS = 3;
const DAY_MS = 24 * 3600 * 1000;
/** TAG-215: never the whole receipt, some hold their photo. */
const RECEIPT_FIELDS = [
  "status", "is_valid", "timestamp", "claimedAt", "branch_id", "game_played", "claimed_gifts", "prizes_won", "prize_won",
];

const s = (v) => (v === undefined || v === null ? "" : String(v)).trim();

/** "2026-12-26" -> { fromMs, toMs } of that Cairo day, or null when it is not a date. */
function cairoDayRange(day) {
  const m = /^(\d{4})-(\d{2})-(\d{2})$/.exec(day);
  if (!m) return null;
  const [y, mo, d] = m.slice(1).map(Number);
  const real = new Date(Date.UTC(y, mo - 1, d));
  if (real.getUTCMonth() !== mo - 1 || real.getUTCDate() !== d) return null;
  const next = nextDayParts(dayKey(y, mo, d));
  return { fromMs: cairoMidnightMs(y, mo, d), toMs: cairoMidnightMs(next.y, next.m, next.d) };
}

/** Staff read any campaign, a portal its own company's, a rep an open one. */
function assertCanRead(auth, campaignId, ev) {
  const t = auth.token || {};
  if (t.role === "admin" || t.role === "super_admin") return;
  if (t.role === "partner") {
    const slug = s(ev.companySlug).toLowerCase();
    const locked = s(t.lockedEventId);
    if (slug && s(t.companySlug).toLowerCase() === slug && (!locked || locked === campaignId)) return;
    throw new HttpsError("permission-denied", "Campaign belongs to another company.");
  }
  if (ev.isActive !== true || ev.isPromoterActive === false) {
    throw new HttpsError("permission-denied", "Campaign is not open to reps.");
  }
}

/** The gifts handed out on one receipt: claimed_gifts, else the older won list. */
function giftsOf(d) {
  const claimed = (Array.isArray(d.claimed_gifts) ? d.claimed_gifts : []).filter((g) => g && typeof g === "object");
  if (claimed.length) {
    return claimed.map((g) => ({
      giftId: s(g.giftId || g.gift_id),
      name: s(g.giftName || g.gift_name || g.name),
      quantity: Math.max(0, Math.trunc(Number(g.quantity ?? g.count ?? 1)) || 0),
      isVoucher: g.isVoucher === true || g.is_voucher === true || s(g.giftType || g.gift_type).toLowerCase() === "voucher",
      unitValue: Number(g.unitValue ?? g.unit_value) || 0,
    }));
  }
  if (d.game_played !== true) return [];
  const won = Array.isArray(d.prizes_won) && d.prizes_won.length ? d.prizes_won : [d.prize_won];
  return won.map(s).filter((n) => n && n !== "null" && n !== "لم يفز")
    .map((name) => ({ giftId: "", name, quantity: 1, isVoucher: false, unitValue: 0 }));
}

/** Adds up receipts. [range] null means every day. */
class SpendCounter {
  constructor(range, branchId) {
    this.range = range;
    this.branchId = s(branchId).toLowerCase();
    this.seen = new Set();
    this.invoices = 0;
    this.gifts = new Map();
  }

  add(id, d) {
    if (this.seen.has(id)) return;
    this.seen.add(id);
    if (d.status === "rejected" || d.is_valid === false) return;
    if (d.status !== "accepted" && d.is_valid !== true) return;
    // Found by its branch name, but its id says another branch (TAG-156).
    const own = s(d.branch_id).toLowerCase();
    if (this.branchId && own && own !== this.branchId) return;
    if (this.range) {
      const at = toMillis(d.claimedAt) ?? toMillis(d.timestamp);
      if (at == null || at < this.range.fromMs || at >= this.range.toMs) return;
    }
    this.invoices++;
    for (const g of giftsOf(d)) {
      const key = JSON.stringify([g.giftId, g.name, g.isVoucher, g.unitValue]);
      const row = this.gifts.get(key);
      if (row) row.quantity += g.quantity;
      else this.gifts.set(key, g);
    }
  }

  result() {
    return { invoices: this.invoices, gifts: [...this.gifts.values()].filter((g) => g.quantity > 0) };
  }
}

async function readAll(query, counter) {
  let page = query.limit(PAGE_SIZE);
  for (;;) {
    const snap = await page.get();
    for (const doc of snap.docs) counter.add(doc.id, doc.data() || {});
    if (counter.seen.size > MAX_RECEIPTS) {
      throw new HttpsError("out-of-range", "Too many receipts to count.");
    }
    if (snap.docs.length < PAGE_SIZE) return;
    page = query.startAfter(snap.docs[snap.docs.length - 1]).limit(PAGE_SIZE);
  }
}

async function branchGiftSpendHandler(db, request) {
  if (!request.app) throw new HttpsError("failed-precondition", "App Check token is required.");
  if (!request.auth || !request.auth.uid) throw new HttpsError("unauthenticated", "Sign-in is required.");
  const data = request.data || {};
  const text = (v) => (typeof v === "string" ? v.trim() : "");
  const campaignId = text(data.campaignId);
  const branchName = text(data.branchName);
  const day = text(data.day);
  const range = day ? cairoDayRange(day) : null;
  if (!campaignId || campaignId.length > 128 || campaignId.includes("/") || branchName.length > 200 || (day && !range)) {
    throw new HttpsError("invalid-argument", "campaignId, branchName or day is invalid.");
  }

  try {
    await consumeRateLimit({
      db,
      scope: "branchSpend",
      key: clientKey({ uid: request.auth.uid, rawRequest: request.rawRequest }),
    });
  } catch (err) {
    if (err instanceof RateLimitError) throw new HttpsError("resource-exhausted", err.message);
    throw new HttpsError("unavailable", "Rate limit check unavailable.");
  }

  const evSnap = await db.collection("events").doc(campaignId).get();
  if (!evSnap.exists) throw new HttpsError("not-found", "Campaign not found.");
  const ev = evSnap.data() || {};
  assertCanRead(request.auth, campaignId, ev);

  const base = db.collection("receipts_transactions").where("campaignId", "==", campaignId);
  // Every branch on one day: (campaignId, status, timestamp) is live on
  // production, (campaignId, timestamp) alone is not.
  let queries = [range ? base.where("status", "==", "accepted") : base];
  let branch = null;
  if (branchName) {
    branch = resolveEventBranch(ev, branchName, "");
    if (!branch) throw new HttpsError("permission-denied", "Branch is not part of this campaign.");
    // By name as well, for receipts saved without a branch id. `status` is
    // there because that is the index that exists with branch_detected.
    queries = [base.where("branch_detected", "==", branch.branchName).where("status", "==", "accepted")];
    if (branch.branchId) queries.push(base.where("branch_id", "==", branch.branchId));
  }

  const counter = new SpendCounter(range, branch && branch.branchId);
  await Promise.all(queries.map((q) => {
    const scoped = range
      ? q.where("timestamp", ">=", Timestamp.fromMillis(range.fromMs - LATE_CLAIM_DAYS * DAY_MS))
        .where("timestamp", "<", Timestamp.fromMillis(range.toMs))
        .orderBy("timestamp", "desc")
      : q.orderBy(FieldPath.documentId());
    return readAll(scoped.select(...RECEIPT_FIELDS), counter);
  }));
  return counter.result();
}

module.exports = { branchGiftSpendHandler, _test: { cairoDayRange, SpendCounter, giftsOf } };
