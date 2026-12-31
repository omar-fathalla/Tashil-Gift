const { HttpsError } = require("firebase-functions/v2/https");
const { consumeRateLimit, clientKey, RateLimitError } = require("./rate_limit");

/**
 * Server-side receipt duplicate check (Admin SDK). Clients (anonymous reps)
 * cannot read other users' receipts under firestore.rules, so the cross-user
 * lookup happens here. Mirrors ReceiptDeduplicationHelper (Dart):
 * deterministic id rcpt_{campaignId}_{sanitizedReceipt} plus receipt_number
 * query, then every component of a combined " + " upload against single
 * receipts and earlier combined receipts. Returns only {duplicate,
 * existingStatus} - never other users' data.
 */
const UNSAFE = /[/\\?%*:|"<>\s]/g;

/**
 * TAG-398: the word printed before the number ("Trans:203", "Trans No. 203").
 * Read with it, one paper had a second number that no check linked to 203.
 * Same pattern as ReceiptNumbers.withoutLabel (test/fixtures/receipt_number_labels.json).
 */
const NUMBER_LABEL = /(^|\+)(\s*)trans(?:action)?\s*(?:no|num|number|id)?[\s.:#-]*(?=[\d\u0660-\u0669\u06F0-\u06F9])/gi;

function withoutLabel(raw) {
  return String(raw == null ? "" : raw).replace(NUMBER_LABEL, "$1$2");
}

function normalizeReceiptNumber(raw) {
  return withoutLabel(raw).trim().replace(/\s+/g, "");
}

const MAX_COMPONENTS = 10;
const LEGACY_COMBINED_SCAN_LIMIT = 300;

/**
 * Physical receipt numbers inside one upload. Combined uploads
 * (allowComplementaryReceipts) store them joined with " + ".
 */
function componentReceiptNumbers(raw) {
  const out = [];
  for (const part of normalizeReceiptNumber(raw).split("+")) {
    if (part && !out.includes(part)) out.push(part);
  }
  return out.slice(0, MAX_COMPONENTS);
}

/** Stored components; records without the array split their joined receipt_number. */
function storedComponents(d) {
  const arr = d && d.component_receipt_numbers;
  if (Array.isArray(arr) && arr.length) {
    const out = [];
    for (const v of arr) {
      const n = normalizeReceiptNumber(v);
      if (n && !out.includes(n)) out.push(n);
    }
    if (out.length) return out;
  }
  return componentReceiptNumbers(d && d.receipt_number);
}

function sharedComponent(components, d) {
  const existing = storedComponents(d);
  return components.find((c) => existing.includes(c)) || null;
}

function deterministicDocId(campaignId, receiptNumber) {
  return docIdOf(campaignId, normalizeReceiptNumber(receiptNumber));
}

/** TAG-398: where app versions that kept the label save this number. */
function labelledDocId(campaignId, receiptNumber) {
  return docIdOf(campaignId, String(receiptNumber == null ? "" : receiptNumber).trim().replace(/\s+/g, ""));
}

function docIdOf(campaignId, clean) {
  const safe = clean ? clean.replace(UNSAFE, "_") : "UNKNOWN";
  return `rcpt_${String(campaignId).trim().replace(UNSAFE, "_")}_${safe}`;
}

function isTransactionClaimed(d) {
  if (!d) return false;
  if (d.status === "rejected" || d.is_valid === false) return false;
  const claim = String(d.claim_status || "").toLowerCase();
  const handed = claim === "handed_over";
  const prize = d.prize_won == null ? "" : String(d.prize_won).trim();
  const hasPrize = prize !== "" && prize !== "null";
  const hasClaimed = Array.isArray(d.claimed_gifts) && d.claimed_gifts.length > 0;
  const hasLinked = Array.isArray(d.linked_gifts) && d.linked_gifts.length > 0 && handed;
  return d.game_played === true || handed || hasPrize || hasClaimed || hasLinked;
}

/** Accepted/stored (or gift claimed) receipts may not be re-used; rejected ones may be re-uploaded. */
function isRedeemed(d) {
  if (!d) return false;
  if (d.status === "rejected" || d.is_valid === false) return false;
  return d.status === "accepted" || d.is_valid === true || isTransactionClaimed(d);
}

function toIso(v) {
  if (!v) return null;
  if (typeof v.toDate === "function") return v.toDate().toISOString();
  if (v instanceof Date) return v.toISOString();
  if (typeof v === "string") return v.slice(0, 40);
  return null;
}

function str(v, max) {
  if (v == null) return null;
  const s = String(v).trim();
  return s && s !== "null" ? s.slice(0, max) : null;
}

/**
 * TAG-163: an accepted receipt the same rep saved but never played (the
 * save reached the server and the reply was lost, then a retry hit this
 * check). Only for the same campaign doc, the same anonymous/rep uid,
 * within 24h, with no claim of any kind started.
 */
const RESUME_MAX_AGE_MS = 24 * 60 * 60 * 1000;

function toMillis(v) {
  if (!v) return null;
  if (typeof v.toMillis === "function") return v.toMillis();
  if (typeof v.toDate === "function") return v.toDate().getTime();
  if (v instanceof Date) return v.getTime();
  return null;
}

function resumeInfo(d, { uid, isMultiScan, nowMs }) {
  if (!d || isMultiScan || !uid) return null;
  if (d.status !== "accepted" || d.is_valid === false) return null;
  if (String(d.submittedByUid || "") !== String(uid)) return null;
  if (isTransactionClaimed(d) || d.claimedAt != null || d.claimed_at != null) {
    return null;
  }
  if (String(d.claim_status || "").trim() !== "") return null;
  const chances = Number(d.chances_earned);
  if (!Number.isFinite(chances) || chances <= 0) return null;
  const at = toMillis(d.timestamp);
  if (at == null || nowMs - at > RESUME_MAX_AGE_MS || nowMs - at < -60000) return null;
  return {
    chancesEarned: Math.floor(chances),
    branchId: str(d.branch_id, 128),
    branchName: str(d.canonical_branch, 120) || str(d.branch_detected, 120),
  };
}

/**
 * TAG-211: an accepted receipt the same device played only in part (it earned
 * two gifts and the customer left after the first). Open until the campaign
 * closes. The claim transaction still decides every gift; this only reports
 * what is left, never more than earned minus given.
 */
function partialResumeInfo(d, { uid, isMultiScan, event }) {
  if (!d || isMultiScan || !uid || !event) return null;
  if (event.isActive !== true || event.isPromoterActive === false) return null;
  if (d.status !== "accepted" || d.is_valid === false) return null;
  if (String(d.submittedByUid || "") !== String(uid)) return null;
  if (d.game_played !== true || String(d.claim_status || "").trim() !== "") return null;
  // A direct gift hands out its whole award at once.
  if (!["wheel", "scratch", "chooseGift"].includes(String(d.game_type || ""))) return null;
  const gifts = Array.isArray(d.claimed_gifts) ? d.claimed_gifts : [];
  const given = gifts.reduce((sum, g) => sum + Math.max(1, Number(g && g.quantity) || 1), 0);
  const left = Math.min(Number(d.remaining_chances), Number(d.chances_earned) - given);
  if (given <= 0 || !Number.isFinite(left) || left < 1) return null;
  // The wheel counts its spins from prizes_won (TAG-190), so the page must
  // start from exactly that list.
  const won = (Array.isArray(d.prizes_won) ? d.prizes_won : []).map((x) => str(x, 200)).filter(Boolean);
  if (won.length !== given) return null;
  const phone = String(d.customerPhone || "").replace(/\D/g, "");
  return {
    chancesLeft: Math.floor(left),
    giftsWon: won,
    branchId: str(d.branch_id, 128),
    branchName: str(d.canonical_branch, 120) || str(d.branch_detected, 120),
    phoneTail: phone.length >= 8 ? phone.slice(-3) : null,
  };
}

/** Gift/voucher label for a redeemed receipt (no personal data). */
function giftLabel(d, ev) {
  const direct = str(d.prize_won, 120);
  if (direct) return direct;
  // TAG-163: accepted but not played yet: the chances actually saved, not
  // the rule title («4 × ...» when the receipt was capped at 2).
  const chances = Number(d.chances_earned);
  if (!isTransactionClaimed(d) && d.game_played !== true && Number.isFinite(chances) && chances > 0) {
    return `${Math.floor(chances)} فرصة`;
  }
  const reward = str(d.matched_reward_value, 120);
  if (reward) return reward;
  const rules = Array.isArray(ev && ev.promotionalRules) ? ev.promotionalRules : [];
  let rule = null;
  if (d.matched_rule_id) rule = rules.find((r) => r && r.id === d.matched_rule_id) || null;
  if (!rule) {
    // Older docs: highest spend tier reached by the stored company total.
    const total = Number(d.target_company_total != null ? d.target_company_total : d.total_value) || 0;
    rules.filter((r) => r && r.conditionType !== "by_quantity" && Number(r.minSpend) > 0)
      .forEach((r) => {
        const need = Number(r.minSpend) - (Number(r.discountTolerance) || 0);
        if (total >= need && (!rule || Number(r.minSpend) > Number(rule.minSpend))) rule = r;
      });
  }
  if (!rule) return null;
  const amount = Number(rule.rewardAmount) || 0;
  return str(rule.rewardValue, 120) || str(rule.linkedGiftName, 120)
    || (amount > 0 ? `${amount}` : null) || str(rule.ruleTitle, 120);
}

async function redeemedSummary(db, d, cache) {
  let ev = null;
  if (d.campaignId) {
    if (!cache.has(d.campaignId)) {
      const s = await db.collection("events").doc(String(d.campaignId)).get();
      cache.set(d.campaignId, s.exists ? s.data() : null);
    }
    ev = cache.get(d.campaignId);
  }
  return {
    redeemedAt: toIso(d.claimedAt) || toIso(d.claimed_at) || toIso(d.timestamp),
    campaignName: str(ev && ev.eventName, 120) || str(d.targetCompany, 120),
    giftValue: giftLabel(d, ev),
    branch: str(d.branch_detected, 120),
    receiptDate: str(d.receipt_date, 40),
    uploadedAt: toIso(d.timestamp),
    status: statusOf(d),
    approvedAt: toIso(d.approved_at) || toIso(d.timestamp),
    total: totalOf(d),
    ...await giftFigures(db, d, ev),
  };
}

/** Gifts already handed out, or null when the receipt does not say. */
function giftsGivenOf(d) {
  const listed = (Array.isArray(d.claimed_gifts) ? d.claimed_gifts : [])
    .reduce((sum, g) => sum + Math.max(1, Number(g && g.quantity) || 1), 0);
  if (listed > 0) return listed;
  const claimed = isTransactionClaimed(d);
  if (d.chances_earned == null || d.remaining_chances == null) return claimed ? null : 0;
  const used = Number(d.chances_earned) - Number(d.remaining_chances);
  if (!Number.isInteger(used) || used < 0) return claimed ? null : 0;
  return claimed && used === 0 ? null : used;
}

/**
 * TAG-226: what the message needs to explain the result: the amount the
 * campaign counted, the gifts earned and the gifts given. Display only, and
 * only what is certain: a missing figure is left out, and an error here
 * never stops the duplicate check.
 */
async function giftFigures(db, d, ev) {
  const out = {};
  try {
    if (statusOf(d) === "rejected") return out;
    const earned = Number(d.chances_earned);
    if (d.chances_earned == null || !Number.isInteger(earned) || earned <= 0) return out;
    const given = giftsGivenOf(d);
    if (given != null) Object.assign(out, { giftsEarned: earned, giftsGiven: given });
    if (!ev || !d.campaignId) return out;
    const { withCampaignContent } = require("./campaign_content");
    const { countedAmount } = require("./campaign_eligibility");
    const event = await withCampaignContent(db, String(d.campaignId), ev, { prompt: false });
    const counted = countedAmount({ event, receipt: d });
    if (counted != null) out.countedTotal = counted;
  } catch (e) {
    console.warn("duplicate summary figures unavailable", e && e.message);
  }
  return out;
}

/**
 * TAG-226: chances another device still holds on this receipt. Only the
 * device that uploaded it can go on (TAG-163 / TAG-211), so the page tells
 * the rep to use that one. Null when that device could not go on either.
 */
function otherDeviceInfo(d, { uid, isMultiScan, event, nowMs }) {
  const owner = String((d && d.submittedByUid) || "");
  if (!owner || !uid || owner === String(uid)) return null;
  if (!event || event.isActive !== true || event.isPromoterActive === false) return null;
  if (resumeInfo(d, { uid: owner, isMultiScan, nowMs })) return { started: false };
  if (partialResumeInfo(d, { uid: owner, isMultiScan, event })) return { started: true };
  return null;
}

function totalOf(d) {
  const v = d.target_company_total != null ? d.target_company_total : d.total_value;
  const n = Number(v);
  return Number.isFinite(n) && n >= 0 ? n : null;
}

/** 2.0.152: only admin/super_admin (server-verified custom claim, non-anonymous) may replace an approved receipt. */
function isAdminCaller(auth) {
  const token = (auth && auth.token) || {};
  const provider = token.firebase && token.firebase.sign_in_provider;
  if (provider === "anonymous") return false;
  return token.role === "admin" || token.role === "super_admin";
}

/** Approved (or ever claimed) receipts are locked for normal uploads. */
function isLockedForUpload(d) {
  if (!d) return false;
  const rejected = d.status === "rejected" || d.is_valid === false;
  if (!rejected) return isRedeemed(d);
  return d.game_played === true || String(d.claim_status || "").trim() !== ""
    || (d.prize_won != null && String(d.prize_won).trim() !== "" && String(d.prize_won).trim() !== "null")
    || (Array.isArray(d.claimed_gifts) && d.claimed_gifts.length > 0);
}

const LOCKED_MESSAGE_AR = "الفاتورة دي اتعمدت قبل كده";

function statusOf(d) {
  if (!d) return null;
  if (isTransactionClaimed(d)) return "claimed";
  if (d.status === "rejected" || d.is_valid === false) return "rejected";
  return typeof d.status === "string" ? d.status.slice(0, 32) : "pending";
}

function boundedString(v, max) {
  return typeof v === "string" && v.length > 0 && v.length <= max;
}

/**
 * TAG-165: optional hints from the page (older app versions send none):
 * the resolved branch, the printed date and time, the company total and the lines
 * ({barcode, price, quantity}). Anything malformed is dropped, not refused.
 */
function paperHints(data) {
  const text = (v, max) => (boundedString(v, max) ? v : "");
  return {
    branchId: text(data.branchId, 128),
    receiptDate: text(data.receiptDate, 40),
    receiptTime: text(data.receiptTime, 10),
    total: Number.isFinite(data.companyTotal) ? data.companyTotal : null,
    lines: Array.isArray(data.lines) ? data.lines.slice(0, 80).filter((l) => l && typeof l === "object") : [],
  };
}

const MAX_TWIN_CAMPAIGNS = 10;
/** Receipt reads shared by all campaigns of one «كل العروض» check. */
const MAX_TWIN_READS = 600;

async function checkReceiptDuplicateHandler(db, request) {
  if (!request.app) {
    throw new HttpsError("failed-precondition", "App Check token is required.");
  }
  if (!request.auth || !request.auth.uid) {
    throw new HttpsError("unauthenticated", "Sign-in is required.");
  }
  const data = request.data || {};
  const receiptNumber = normalizeReceiptNumber(data.receiptNumber);
  const companySlug = data.companySlug;
  const campaignId = data.campaignId == null || data.campaignId === "" ? null : data.campaignId;
  const isMultiScan = data.isMultiScan === true;
  if (!receiptNumber) return { duplicate: false, existingStatus: null };
  if (receiptNumber.length > 80 || !boundedString(companySlug, 128)
      || (campaignId !== null && !boundedString(campaignId, 128))) {
    throw new HttpsError("invalid-argument", "Invalid receipt check arguments.");
  }

  try {
    await consumeRateLimit({
      db,
      scope: "receiptCheck",
      key: clientKey({ uid: request.auth.uid, rawRequest: request.rawRequest }),
    });
  } catch (err) {
    if (err instanceof RateLimitError) throw new HttpsError("resource-exhausted", err.message);
    throw new HttpsError("unavailable", "Rate limit check unavailable.");
  }

  // Campaign must exist and belong to the claimed company (no probing other companies).
  const eventId = campaignId;
  let eventData = null;
  if (eventId) {
    const ev = await db.collection("events").doc(eventId).get();
    eventData = ev.exists ? (ev.data() || {}) : null;
    if (!eventData || eventData.companySlug !== companySlug) {
      throw new HttpsError("permission-denied", "Campaign/company mismatch.");
    }
  }

  let existingStatus = null;
  const evCache = new Map();
  // 2.0.152: approved receipts are locked for everyone, admins included.
  const hit = async (d) => ({
    duplicate: true,
    locked: isLockedForUpload(d),
    ...(isLockedForUpload(d) ? { message: LOCKED_MESSAGE_AR } : {}),
    existingStatus: statusOf(d),
    summary: await redeemedSummary(db, d, evCache),
  });
  const { anotherPrint, findAcceptedTwin, resolvePaperDoc } = require("./receipt_identity");
  const hints = paperHints(data);
  // TAG-234: the number may be printed twice in one day. Only a page that sends
  // the printed time can be told so; «كل العروض» saves at fixed ids, so never.
  if (isMultiScan) hints.receiptTime = "";
  const paper = {
    receipt_number: receiptNumber, receipt_time: hints.receiptTime,
    target_company_total: hints.total, extracted_products: hints.lines,
  };
  let paperDocId;
  let ownDoc = {};
  if (campaignId) {
    const { ref, snap: direct, reused } = await resolvePaperDoc({
      db, campaignId, receiptNumber, rawNumber: data.receiptNumber, paper: isMultiScan ? null : paper,
    });
    paperDocId = ref.id;
    if (reused) ownDoc = { receiptDocId: ref.id };
    if (direct.exists) {
      const d = direct.data();
      existingStatus = statusOf(d);
      // 2.0.147: any doc at the exact id blocks the rep's create under the
      // rules (create-only), so report it as already uploaded whatever its status.
      if (isRedeemed(d) || isLockedForUpload(d) || data.exactDocId === true) {
        const out = { ...(await hit(d)), exactDocExists: true, ...ownDoc };
        const resume = resumeInfo(d, { uid: request.auth.uid, isMultiScan, nowMs: Date.now() });
        // `locked` stays true so older app versions keep today's message.
        if (resume) Object.assign(out, { resumable: true, receiptId: direct.id, resume });
        // A separate key: an older page would start the wheel from spin 0.
        const partial = partialResumeInfo(d, { uid: request.auth.uid, isMultiScan, event: eventData });
        if (partial) Object.assign(out, { receiptId: direct.id, partialResume: partial });
        const other = otherDeviceInfo(d, { uid: request.auth.uid, isMultiScan, event: eventData, nowMs: Date.now() });
        if (other) out.otherDevice = other;
        // TAG-227: this device may ask to count the receipt again (recountReceipt)
        // when its new reading earns more than this.
        if (!isMultiScan) {
          const { recountableChances, recountOn } = require("./receipt_recount");
          const chancesEarned = recountableChances(d, { uid: request.auth.uid, event: eventData, nowMs: Date.now() });
          if (chancesEarned != null && await recountOn(db)) out.recount = { chancesEarned };
        }
        return out;
      }
    }
  }

  const inScope = (d) => {
    const isBundle = d.is_multi_campaign_bundle === true || d.bundle_group_id != null;
    if (isMultiScan && (d.companySlug === companySlug || isBundle)) return true;
    return !!campaignId && (d.campaignId === campaignId || (isBundle && d.companySlug === companySlug));
  };
  const firstHit = async (docs, components) => {
    for (const doc of docs) {
      const d = doc.data() || {};
      if (!isRedeemed(d) || !inScope(d)) continue;
      if (components && !sharedComponent(components, d)) continue;
      if (!isMultiScan && d.campaignId === campaignId && anotherPrint(paper, d, [null, doc.createTime])) continue;
      return hit(d);
    }
    return null;
  };
  const receipts = db.collection("receipts_transactions");

  const snap = await receipts.where("receipt_number", "==", receiptNumber).limit(20).get();
  const exact = await firstHit(snap.docs, null);
  if (exact) return exact;

  // Each physical receipt of a combined upload may be used once, whether it
  // was stored alone or as part of an earlier combined upload.
  const components = componentReceiptNumbers(receiptNumber);
  if (components.length > 1) {
    const singles = await receipts.where("receipt_number", "in", components).limit(20).get();
    const single = await firstHit(singles.docs, components);
    if (single) return single;
  }
  const tagged = await receipts
    .where("component_receipt_numbers", "array-contains-any", components).limit(20).get();
  const taggedHit = await firstHit(tagged.docs, components);
  if (taggedHit) return taggedHit;

  // Combined receipts saved before component_receipt_numbers existed only
  // carry the joined string; they can exist only where combining is allowed.
  if (isMultiScan || (eventData && eventData.allowComplementaryReceipts === true)) {
    const legacy = await receipts
      .where("companySlug", "==", companySlug)
      .where("parts_count", ">", 1)
      .limit(LEGACY_COMBINED_SCAN_LIMIT)
      .select("receipt_number", "component_receipt_numbers").get();
    const legacyIds = legacy.docs.filter((doc) => {
      const d = doc.data() || {};
      const hasArray = Array.isArray(d.component_receipt_numbers) && d.component_receipt_numbers.length > 0;
      return !hasArray && String(d.receipt_number || "").includes("+") && sharedComponent(components, d);
    }).map((doc) => doc.id);
    // TAG-215: whole receipts can hold their photo; only the matching ones are read in full.
    const legacyDocs = await Promise.all(legacyIds.map((id) => receipts.doc(id).get()));
    const legacyHit = await firstHit(legacyDocs, components);
    if (legacyHit) return legacyHit;
  }

  // TAG-165: the same paper stored under its other number (18 for
  // 18/13/250/211226, or the reverse) in the same campaign, branch and day.
  // Not repeated for the page's second look at one exact document
  // (exactDocId, just before saving): the first check already did it, and the
  // claim transaction refuses whatever was saved in between.
  if (data.exactDocId === true) return { duplicate: false, existingStatus, ...ownDoc };
  let campaigns = eventData ? [{ id: eventId, event: eventData }] : [];
  if (isMultiScan && !eventData) {
    const active = await db.collection("events")
      .where("companySlug", "==", companySlug).where("isActive", "==", true).get();
    campaigns = active.docs.slice(0, MAX_TWIN_CAMPAIGNS).map((doc) => ({ id: doc.id, event: doc.data() || {} }));
  }
  const maxReads = campaigns.length > 1 ? Math.floor(MAX_TWIN_READS / campaigns.length) : undefined;
  const twins = await Promise.all(campaigns.map((c) =>
    findAcceptedTwin({ db, event: c.event, campaignId: c.id, receiptNumber, maxReads, receiptId: paperDocId, ...hints })));
  const twin = twins.find(Boolean);
  if (twin) {
    const out = await hit(twin.data);
    // TAG-163 still applies: the rep's own accepted, unplayed receipt goes on
    // to its game under the number it was saved with.
    const resume = resumeInfo(twin.data, { uid: request.auth.uid, isMultiScan, nowMs: Date.now() });
    if (resume) Object.assign(out, { resumable: true, receiptId: twin.id, resume });
    const partial = partialResumeInfo(twin.data, { uid: request.auth.uid, isMultiScan, event: eventData });
    if (partial) Object.assign(out, { receiptId: twin.id, partialResume: partial });
    const other = otherDeviceInfo(twin.data, { uid: request.auth.uid, isMultiScan, event: eventData, nowMs: Date.now() });
    if (other) out.otherDevice = other;
    return out;
  }
  return { duplicate: false, existingStatus, ...ownDoc };
}

module.exports = {
  checkReceiptDuplicateHandler,
  deterministicDocId,
  isTransactionClaimed,
  isRedeemed,
  giftLabel,
  resumeInfo,
  partialResumeInfo,
  otherDeviceInfo,
  withoutLabel,
  labelledDocId,
  normalizeReceiptNumber,
  componentReceiptNumbers,
  storedComponents,
  sharedComponent,
  isAdminCaller,
  isLockedForUpload,
  redeemedSummary,
  LOCKED_MESSAGE_AR,
};
