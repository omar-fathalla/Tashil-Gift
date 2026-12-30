"use strict";
/**
 * branchGiftSpend (callable, read only, TAG-220): gifts handed out in one
 * campaign, for one branch or all of them, on one Cairo day or since the
 * start. The rep's «الرصيد» window shows it. Reps can only read their own
 * receipts under firestore.rules, so the server counts and returns totals per
 * gift: no receipt numbers, no customer data.
 *
 * TAG-237: production Firestore is in me-central1 and this function in
 * us-central1, so every round trip costs far more than the query itself.
 * A call makes two: the counters with the campaign, then the receipts.
 */
const { FieldPath, Timestamp } = require("firebase-admin/firestore");
const { HttpsError } = require("firebase-functions/v2/https");
const { softRateLimit, clientKey, RateLimitError } = require("./rate_limit");
const { assertPartnerCampaign, resolveEventBranch, setOf } = require("./list_branch_receipts");
const { cairoMidnightMs, nextDayParts, dayKey, toMillis } = require("./campaign_eligibility");

/** One page is one round trip: a busy day of all branches fits in one. */
const PAGE_SIZE = 5000;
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

/** All that is read of the campaign: the whole document is hundreds of KB. */
const EVENT_FIELDS = ["isActive", "isPromoterActive", "companySlug", "branchNames", "branchIds", "isAllBranches"];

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
    assertPartnerCampaign(t, campaignId, ev);
    return;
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

/** Adds up receipts. [range] null means every day, no [branchIds] every branch. */
class SpendCounter {
  constructor(range, branchIds = []) {
    this.range = range;
    this.branchIds = new Set([...branchIds].map((id) => s(id).toLowerCase()).filter(Boolean));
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
    if (this.branchIds.size && own && !this.branchIds.has(own)) return;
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

async function readAll(query, counter, pageSize) {
  let page = query.limit(pageSize);
  for (;;) {
    const snap = await page.get();
    for (const doc of snap.docs) counter.add(doc.id, doc.data() || {});
    if (counter.seen.size > MAX_RECEIPTS) {
      throw new HttpsError("out-of-range", "Too many receipts to count.");
    }
    if (snap.docs.length < pageSize) return;
    page = query.startAfter(snap.docs[snap.docs.length - 1]).limit(pageSize);
  }
}

/** Calls being answered now, by caller and question. */
const running = new Map();

/** The same question from the same caller while it is being answered is not asked again. */
function once(key, run) {
  let answer = running.get(key);
  if (!answer) {
    answer = run().finally(() => running.delete(key));
    running.set(key, answer);
  }
  return answer;
}

async function branchGiftSpendHandler(db, request, { pageSize = PAGE_SIZE, log = console } = {}) {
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

  const t = request.auth.token || {};
  const key = JSON.stringify([
    request.auth.uid, s(t.role), s(t.companySlug), s(t.lockedEventId), campaignId, branchName, day,
  ]);
  return once(key, () => countSpend({ db, request, campaignId, branchName, range, pageSize, log }));
}

async function countSpend({ db, request, campaignId, branchName, range, pageSize, log }) {
  const startedMs = Date.now();
  const limit = softRateLimit({
    db,
    scope: "branchSpend",
    key: clientKey({ uid: request.auth.uid, rawRequest: request.rawRequest }),
  });
  let snaps;
  try {
    snaps = await db.getAll(
      db.collection("events").doc(campaignId), ...limit.refs, { fieldMask: [...EVENT_FIELDS, "count"] },
    );
  } catch (err) {
    log.error("branch_gift_spend_failed", JSON.stringify({ step: "campaign", code: err.code, message: err.message }));
    throw new HttpsError("unavailable", "Campaign could not be read.");
  }
  const campaignMs = Date.now() - startedMs;
  const [evSnap, ...counters] = snaps;
  try {
    limit.check(counters);
  } catch (err) {
    if (err instanceof RateLimitError) throw new HttpsError("resource-exhausted", err.message);
    throw err;
  }
  // Counted next to the receipts, not before them. A refused call counts too.
  const counted = limit.add().catch((err) =>
    log.error("branch_gift_spend_failed", JSON.stringify({ step: "count", code: err.code, message: err.message })));
  try {
    if (!evSnap.exists) throw new HttpsError("not-found", "Campaign not found.");
    const ev = evSnap.data() || {};
    assertCanRead(request.auth, campaignId, ev);
    const counter = await readSpend({ db, ev, campaignId, branchName, range, pageSize });
    log.info("branch_gift_spend_timing", JSON.stringify({
      campaignMs,
      receiptsMs: Date.now() - startedMs - campaignMs,
      receipts: counter.seen.size,
      allBranches: !branchName,
      oneDay: !!range,
    }));
    return counter.result();
  } finally {
    await counted;
  }
}

/** The caller may read [ev]: checked before this. */
function readSpend({ db, ev, campaignId, branchName, range, pageSize }) {
  if (!branchName) return readBranchSpend({ db, campaignId, branch: null, range, pageSize });
  const branch = resolveEventBranch(ev, branchName, "");
  if (!branch) throw new HttpsError("permission-denied", "Branch is not part of this campaign.");
  return readBranchSpend({
    db, campaignId, range, pageSize, branch: { ids: setOf(branch.branchId), names: setOf(branch.branchName) },
  });
}

/**
 * The gifts of one campaign in one branch, { ids: Set, names: Set }, or in all
 * of them (null). The caller's right to the branch is checked before this.
 */
async function readBranchSpend({ db, campaignId, branch, range, pageSize = PAGE_SIZE }) {
  const base = db.collection("receipts_transactions").where("campaignId", "==", campaignId);
  // Every branch on one day: (campaignId, status, timestamp) is live on
  // production, (campaignId, timestamp) alone is not.
  let queries = [range ? base.where("status", "==", "accepted") : base];
  if (branch) {
    // By name as well, for receipts saved without a branch id. `status` is
    // there because that is the index that exists with branch_detected.
    queries = [
      ...[...branch.names].map((name) => base.where("branch_detected", "==", name).where("status", "==", "accepted")),
      ...[...branch.ids].map((id) => base.where("branch_id", "==", id)),
    ];
  }

  const counter = new SpendCounter(range, branch ? branch.ids : []);
  await Promise.all(queries.map((q) => {
    const scoped = range
      ? q.where("timestamp", ">=", Timestamp.fromMillis(range.fromMs - LATE_CLAIM_DAYS * DAY_MS))
        .where("timestamp", "<", Timestamp.fromMillis(range.toMs))
        .orderBy("timestamp", "desc")
      : q.orderBy(FieldPath.documentId());
    return readAll(scoped.select(...RECEIPT_FIELDS), counter, pageSize);
  }));
  return counter;
}

module.exports = { branchGiftSpendHandler, readBranchSpend, cairoDayRange, giftsOf, _test: { cairoDayRange, SpendCounter, giftsOf } };
