/**
 * Auth claims and server-side gift stock mutations.
 *
 * setUserRole: super_admin only. Grants or clears role claims.
 * decrementCampaignPrize: staff, partner ops, or the anonymous receipt owner.
 * Inventory remainingQuantity is changed here with the Admin SDK so clients
 * cannot write stock counters directly.
 */
const { onCall, HttpsError } = require("firebase-functions/v2/https");
const { assertActivePerson } = require("./portal_people");
const { planConsumingClaim } = require("./consuming_spend_ladder");
const { exclusiveLadderUnits } = require("./exclusive_spend_ladder");
const { evaluateClaimEligibility, metRules, ELIGIBILITY_REASONS, REASONS } = require("./campaign_eligibility");
const { withScannedLines } = require("./scan_record");
const { withCampaignContent, CampaignContentUnavailable } = require("./campaign_content");
const { hydrateEventProductSets, ProductSetUnavailable } = require("./product_set");
const { guardClaim } = require("./receipt_identity");
const { guardCapture } = require("./receipt_inbox");
const { ClaimStock, LIVE_STALE_MS, stockLiveOn, stockQueueOn } = require("./stock_used");
const admin = require("./admin_sdk");
const { refusePeople } = require("./caller_guard");
const crypto = require("crypto");

const callableOptions = {
  region: "us-central1",
  memory: "256MiB",
  enforceAppCheck: true,
};

const ALLOWED_ROLES = new Set(["super_admin", "admin", "partner"]);
const CLAIM_PATCH_KEYS = new Set([
  "game_played",
  "game_type",
  "prize_won",
  "prizes_won",
  "claimed_gifts",
  "voucher_serials",
  "voucher_serial",
  "event_id",
  "branch_id",
  "remaining_chances",
  "claim_status",
  "claimed_at",
  "matched_reward_value",
  "linked_gifts",
  "unit_value",
  "is_voucher",
  "chosen_reward_option",
  "chosen_reward_options",
  "handed_over_confirmed",
]);

// 2.0.163: claiming is automatic; the rep's handover tap only confirms. A
// confirm-only patch (no decrements) may touch these keys after the claim.
const CONFIRM_PATCH_KEYS = new Set(["handed_over_confirmed", "voucher_serials", "voucher_serial"]);

// The claim state of a receipt is written only by the claim transaction.
// The client still sends remaining_chances and claimed_gifts; they are taken
// out of the patch and only used as hints (gift labels, an earlier close).
const CLAIM_STATE_KEYS = ["remaining_chances", "claimed_gifts"];
const ALREADY_CLAIMED = "already_claimed";

function assertAppCheck(request) {
  if (!request || request.app == null) {
    throw new HttpsError(
      "failed-precondition",
      "App Check token is required.",
    );
  }
}

function assertSignedIn(request) {
  if (!request.auth || !request.auth.uid) {
    throw new HttpsError("unauthenticated", "Sign-in is required.");
  }
}

function callerRole(request) {
  return (request.auth && request.auth.token && request.auth.token.role) || "";
}

function isStaffRole(role) {
  return role === "super_admin" || role === "admin";
}

function normalizePrizeText(text) {
  return String(text || "")
    .toLowerCase()
    .replace(/[\u064B-\u065F\u0670]/g, "")
    .replace(/[أإآ]/g, "ا")
    .replace(/ة/g, "ه")
    .replace(/ى/g, "ي")
    .replace(/[٠-٩]/g, (d) => String("٠١٢٣٤٥٦٧٨٩".indexOf(d)))
    .replace(/[^\w\s\d\u0600-\u06FF]/g, " ")
    .replace(/\s+/g, " ")
    .trim();
}

/**
 * TAG-156: a branch name reduced for comparison: no city in brackets, no
 * leading "فرع". Two names are the same branch only when these are equal;
 * a part of a name never matches («سموحة» is not «سموحة ميني»).
 */
function branchToken(text) {
  return normalizePrizeText(String(text || "").replace(/\([^)]*\)|\[[^\]]*\]/g, " "))
    .replace(/^فرع\s+/, "")
    .trim();
}

function extractNumbers(text) {
  const matches = String(text || "").match(/\d+/g) || [];
  return matches.map((n) => parseInt(n, 10)).filter((n) => n > 0);
}

/** What stock left adds to the score of a matching row. */
const STOCK_SCORE = 15;

function findBestPrizeMatchIndex(prizes, prizeIdentifier, options) {
  const branchId = options.branchId || "";
  const unitValue = options.unitValue;
  const isVoucher = options.isVoucher;
  if (!Array.isArray(prizes) || !prizeIdentifier || !String(prizeIdentifier).trim()) {
    return -1;
  }
  const cleanTarget = normalizePrizeText(prizeIdentifier);
  const targetNums = extractNumbers(prizeIdentifier);
  const targetVal = typeof unitValue === "number"
    ? unitValue
    : (extractNumbers(prizeIdentifier)[0] || 0);
  let bestIndex = -1;
  let highestScore = -1;
  const scored = [];
  // TAG-48: the requested gift id, when some row carries it, pins the gift.
  const targetId = String(prizeIdentifier).trim();
  const giftIdKnown = prizes.some((p) => String((p && p.giftId) || "").trim() === targetId);

  prizes.forEach((p, i) => {
    const pGiftId = String(p.giftId || "").trim();
    const pName = String(p.name || "").trim();
    const pBranchId = String(p.branchId || "").trim();
    const pBranchName = String(p.branchName || "").trim();
    const pUnitVal = Number(p.unitValue || 0);
    const pType = String(p.giftType || "");
    const cleanPName = normalizePrizeText(pName);
    const nameLower = pName.toLowerCase();
    const pIsVoucher = pType === "voucher" ||
      (pType !== "product" && pUnitVal > 0 && /فواتشر|فوتشر|قسيمة|قسائم|voucher|coupon/i.test(nameLower));
    let score = 0;

    const branchTok = branchToken(branchId);
    const pBranchTok = branchToken(pBranchName);
    const isExactBranch = branchId &&
      (pBranchId === branchId ||
        pBranchName === branchId ||
        (branchTok && pBranchTok && pBranchTok === branchTok));
    const isGeneralBranch = !pBranchId && !pBranchName;
    if (isExactBranch) score += 120;
    else if (isGeneralBranch) score += 60;
    else if (branchId && (pBranchId || pBranchName)) score -= 80;

    // TAG-48: a row of another gift must never win on branch + stock alone
    // (a «فواتشر 25» claim took a spice-bag row of the same branch).
    if (giftIdKnown && pGiftId && pGiftId !== targetId) return;
    if (isVoucher === true && pType === "product") return;
    if (isVoucher === true && pIsVoucher && targetVal > 0 && pUnitVal > 0 &&
        Math.abs(targetVal - pUnitVal) >= 0.01) return;

    let giftScore = 0;
    if (pGiftId && (pGiftId === prizeIdentifier || pGiftId === cleanTarget)) giftScore += 200;
    else if (pName === prizeIdentifier) giftScore += 160;

    if (cleanPName && cleanPName === cleanTarget) giftScore += 140;
    else if (cleanTarget && cleanPName && (cleanPName.includes(cleanTarget) || cleanTarget.includes(cleanPName))) giftScore += 95;

    if ((isVoucher === true || pIsVoucher) && targetVal > 0 && pUnitVal > 0 && Math.abs(targetVal - pUnitVal) < 0.01) {
      giftScore += 110;
    }

    // A shared number alone («25 جرام» vs «فواتشر 25») is not the same gift.
    if (giftScore === 0) return;
    const pNums = extractNumbers(pName);
    if (targetNums.length && pNums.some((n) => targetNums.includes(n))) giftScore += 50;
    score += giftScore;
    scored.push([i, score]);
  });

  // TAG-218: stock only adds STOCK_SCORE, so it is looked at just for the rows
  // it can still make the best one. Same result, and a claim does not depend
  // on the stock of branches that cannot win.
  const top = scored.reduce((best, [, score]) => Math.max(best, score), -Infinity);
  for (const [i, base] of scored) {
    if (base + STOCK_SCORE < top || base + STOCK_SCORE <= 30) continue;
    const score = base + (Number(prizes[i].remainingQuantity || 0) > 0 ? STOCK_SCORE : 0);
    if (score > highestScore && score > 30) {
      highestScore = score;
      bestIndex = i;
    }
  }

  return bestIndex;
}

/**
 * Picks the stock row for one decrement. When the client sent no branch, the
 * receipt's branch_id / branch_detected is used. If the gift is still held by
 * several branch-specific rows and no general row exists, refuse instead of
 * silently taking the first branch's stock.
 */
/**
 * 2.0.153+214: store code printed in the receipt number (segment before a
 * trailing 6-8 digit date, e.g. Fathalla 145/10/224/301026 -> 224).
 */
function storeCodeFromReceiptNumber(raw) {
  const ar = "٠١٢٣٤٥٦٧٨٩";
  const s = String(raw || "").replace(/[٠-٩]/g, (d) => String(ar.indexOf(d))).trim();
  const segs = s.split(/[\/\-\\\s]+/).filter(Boolean);
  if (segs.length < 3 || !/^\d{6,8}$/.test(segs[segs.length - 1])) return "";
  const code = segs[segs.length - 2];
  return /^\d{1,6}$/.test(code) ? code : "";
}

/** Unique stock-row branch id owning the store code (`<chain>_<code>`), or "". */
function branchIdFromStoreCode(prizes, receipt, extraIds) {
  const rec = receipt || {};
  const code = storeCodeFromReceiptNumber(rec.receipt_number || rec.receiptNumber);
  if (!code) return "";
  const ids = new Set();
  const all = (prizes || []).map((p) => (p && p.branchId)).concat(extraIds || []);
  for (const raw of all) {
    const id = String(raw || "").trim();
    if (id && (id === code || id.endsWith("_" + code))) ids.add(id);
  }
  return ids.size === 1 ? [...ids][0] : "";
}

const NO_BRANCH_STOCK_MESSAGE = "مفيش رصيد للهدية دي في فرع الفاتورة، كلّم المشرف";

/** A stock row with no branch id and no branch name ("all branches"). */
function isGeneralPrizeRow(p) {
  return !String((p && p.branchId) || "").trim() && !String((p && p.branchName) || "").trim();
}

/**
 * TAG-152: a campaign is in strict branch-stock mode as soon as ANY of its
 * stock rows belongs to a branch. Then every branch draws only from its own
 * rows: general (branchless) rows never back a claim, and a row of another
 * branch is never taken. Campaigns whose rows are all general (the
 * "all branches" pool) and legacy campaigns with no rows keep working.
 */
function strictBranchStock(prizes) {
  return Array.isArray(prizes) && prizes.some((p) => p && !isGeneralPrizeRow(p));
}

/** True when [row] is the stock row of the receipt branch [branchId]. */
function rowIsReceiptBranch(row, branchId, giftRows) {
  const b = String(branchId || "").trim();
  if (!b || !row) return false;
  const bNorm = normalizePrizeText(b);
  const exact = (p) => String(p.branchId || "").trim() === b ||
    String(p.branchName || "").trim() === b ||
    (!!bNorm && normalizePrizeText(p.branchName) === bNorm);
  if (exact(row)) return true;
  // "فرع X (القاهرة)" is branch X: same name without the city and "فرع",
  // and only when it is the one row of this gift with that name (TAG-156:
  // never a part of the name).
  const bTok = branchToken(b);
  const loose = (p) => {
    const n = branchToken(p.branchName);
    return !!bTok && !!n && n === bTok;
  };
  if (!loose(row)) return false;
  return (giftRows || [row]).filter(loose).length === 1;
}

function resolvePrizeIndexForDecrement(prizes, decrement, receipt, strictOverride) {
  const rec = receipt || {};
  // Store code in the receipt number wins over client / AI branch hints.
  const codeBranch = branchIdFromStoreCode(prizes, rec);
  let branchId = codeBranch;
  if (!branchId) branchId = String(decrement.branchId || "").trim();
  if (!branchId) branchId = String(rec.branch_id || "").trim();
  if (!branchId) branchId = String(rec.branch_detected || rec.branch || "").trim();
  const strict = typeof strictOverride === "boolean" ? strictOverride : strictBranchStock(prizes);
  if (strict) return resolveStrictPrizeIndex(prizes, decrement, branchId, !!codeBranch);
  const options = Object.assign({}, decrement, { branchId });
  const index = findBestPrizeMatchIndex(prizes, decrement.prizeIdentifier, options);
  if (index === -1) return { index, branchId, fromStoreCode: !!codeBranch };
  const picked = prizes[index] || {};
  const pickedBranchKey = String(picked.branchId || picked.branchName || "").trim();
  const sameGift = (p) => {
    const gid = String(p.giftId || "").trim();
    if (gid && gid === String(picked.giftId || "").trim()) return true;
    return !gid && normalizePrizeText(p.name) === normalizePrizeText(picked.name);
  };
  const giftRows = prizes.filter(sameGift);
  const hasGeneral = giftRows.some((p) => !String(p.branchId || p.branchName || "").trim());
  const branchKeys = new Set(giftRows
    .map((p) => String(p.branchId || p.branchName || "").trim())
    .filter(Boolean));
  if (pickedBranchKey && !hasGeneral && branchKeys.size > 1) {
    const branchNorm = normalizePrizeText(branchId);
    const pickedIsBranch = branchId && (
      String(picked.branchId || "").trim() === branchId ||
      String(picked.branchName || "").trim() === branchId ||
      (branchNorm && normalizePrizeText(picked.branchName) === branchNorm));
    if (!pickedIsBranch && branchId) {
      // 2.0.154: the receipt branch is known but holds no row for this gift.
      // Not an ambiguity: let the caller try the shared company pool for this
      // exact branch, then report "no stock for this branch".
      return { index: -1, branchId, fromStoreCode: !!codeBranch, noBranchStock: true };
    }
    if (!pickedIsBranch) {
      throw new HttpsError(
        "failed-precondition",
        "تعذر تحديد فرع الفاتورة لخصم الهدية (أكثر من فرع يحمل نفس الهدية). يرجى اختيار الفرع ثم إعادة المحاولة.",
      );
    }
  }
  return { index, branchId, fromStoreCode: !!codeBranch };
}

/**
 * TAG-152 strict mode: only rows of the receipt branch are candidates. With
 * the branch known and no row of this gift there, the result is
 * noBranchStock (the caller may still try the same branch in the company
 * pool). With no branch known, only a gift held by exactly one branch passes.
 */
function resolveStrictPrizeIndex(prizes, decrement, branchId, fromStoreCode) {
  const idx = [];
  prizes.forEach((p, i) => { if (p && !isGeneralPrizeRow(p)) idx.push(i); });
  const sub = idx.map((i) => prizes[i]);
  const options = Object.assign({}, decrement, { branchId });
  const local = findBestPrizeMatchIndex(sub, decrement.prizeIdentifier, options);
  if (local === -1) {
    return { index: -1, branchId, fromStoreCode, noBranchStock: !!branchId };
  }
  const picked = sub[local];
  const pickedGid = String(picked.giftId || "").trim();
  const giftRows = sub.filter((p) => {
    const gid = String(p.giftId || "").trim();
    if (gid || pickedGid) return gid === pickedGid;
    return normalizePrizeText(p.name) === normalizePrizeText(picked.name);
  });
  if (branchId) {
    if (rowIsReceiptBranch(picked, branchId, giftRows)) {
      return { index: idx[local], branchId, fromStoreCode };
    }
    // Another branch's row is never taken (even when it is the only row).
    const own = giftRows.find((p) => rowIsReceiptBranch(p, branchId, giftRows));
    if (own) return { index: prizes.indexOf(own), branchId, fromStoreCode };
    return { index: -1, branchId, fromStoreCode, noBranchStock: true };
  }
  const branchKeys = new Set(giftRows
    .map((p) => String(p.branchId || p.branchName || "").trim())
    .filter(Boolean));
  if (branchKeys.size > 1) {
    throw new HttpsError(
      "failed-precondition",
      "تعذر تحديد فرع الفاتورة لخصم الهدية (أكثر من فرع يحمل نفس الهدية). يرجى اختيار الفرع ثم إعادة المحاولة.",
    );
  }
  return { index: idx[local], branchId, fromStoreCode };
}

const VOUCHER_NAME_RE = /فواتشر|فوتشر|فاوتشر|قسيمة|قسائم|voucher|coupon/i;

function branchLabelOf(row, fallback) {
  const r = row || {};
  return String(r.branchName || r.branchId || fallback || "").trim() || "عام";
}

/** Face value a stock row represents (unitValue, else the number in a voucher name). */
function rowVoucherValue(row) {
  const r = row || {};
  const v = Number(r.unitValue || 0);
  if (v > 0) return v;
  const name = String(r.name || "");
  if (String(r.giftType || "") === "voucher" || VOUCHER_NAME_RE.test(name)) {
    return extractNumbers(normalizePrizeText(name))[0] || 0;
  }
  return 0;
}

/**
 * True when the stock row clearly is a different gift than the ladder option
 * asked for (e.g. tier option "voucher 150" bound to the "voucher 25" giftId).
 * Only voucher face values are compared; a product row is never flagged.
 */
function ladderRowConflicts(row, decrement) {
  const rowVal = rowVoucherValue(row);
  if (!(rowVal > 0)) return false;
  let reqVal = Number(decrement.unitValue || 0);
  if (!(reqVal > 0)) {
    const label = String(decrement.giftName || "");
    if (VOUCHER_NAME_RE.test(label)) reqVal = extractNumbers(normalizePrizeText(label))[0] || 0;
  }
  return reqVal > 0 && Math.abs(reqVal - rowVal) >= 0.01;
}

function misconfiguredError(row, decrement, branchId) {
  const r = row || {};
  const giftName = String(decrement.giftName || decrement.prizeIdentifier || "").trim();
  const reqVal = Number(decrement.unitValue || 0);
  const rowVal = rowVoucherValue(r);
  const branch = branchLabelOf(r, branchId);
  return new HttpsError(
    "failed-precondition",
    `إعداد الحملة غير صحيح: الهدية "${giftName}"${reqVal > 0 ? ` (${reqVal} جنيه)` : ""} مربوطة برصيد "${String(r.name || "").trim()}"${rowVal > 0 ? ` (${rowVal} جنيه)` : ""} في فرع "${branch}". صحّح ربط الهدية في قواعد الحملة ثم أعد المحاولة، ولم يُصرف أي مخزون.`,
    {
      reason: "campaign_misconfigured",
      giftId: String(decrement.prizeIdentifier || ""),
      giftName,
      requestedValue: reqVal,
      stockRowName: String(r.name || ""),
      stockRowValue: rowVal,
      branch,
    },
  );
}

function insufficientStockError(row, decrement, branchId, remaining) {
  const r = row || {};
  const giftName = String(r.name || decrement.giftName || decrement.prizeIdentifier || "").trim();
  const branch = branchLabelOf(r, branchId || decrement.branchId);
  return new HttpsError(
    "failed-precondition",
    `Not enough prize stock remaining for "${giftName}" at branch "${branch}" (stored remaining ${remaining}, requested ${decrement.count}).`,
    { reason: "insufficient_stock", giftName, branch, remaining, requested: decrement.count },
  );
}

/**
 * Stock row for one consuming-ladder decrement. The tier option's giftId is
 * the authority: only rows with that same giftId are candidates, and the row
 * must be the receipt branch's row (or a general, branchless row). Scoring by
 * name / value is never allowed to pick a different gift, and a giftId row
 * whose voucher value contradicts the option is a misconfiguration, not an
 * empty stock. Rows stored without any giftId keep the legacy matcher.
 */
function resolveLadderStockRow(prizes, decrement, receipt) {
  const rec = receipt || {};
  const rows = Array.isArray(prizes) ? prizes : [];
  const gid = String(decrement.prizeIdentifier || "").trim();
  const codeBranch = branchIdFromStoreCode(rows, rec);
  let branchId = codeBranch;
  if (!branchId) branchId = String(decrement.branchId || "").trim();
  if (!branchId) branchId = String(rec.branch_id || "").trim();
  if (!branchId) branchId = String(rec.branch_detected || rec.branch || "").trim();
  const fromStoreCode = !!codeBranch;

  const same = [];
  rows.forEach((p, i) => {
    if (gid && String((p && p.giftId) || "").trim() === gid) same.push(i);
  });
  if (same.length === 0) {
    // No row carries this giftId. Only legacy rows without a giftId may still
    // match by name/value; rows of other gifts are never candidates.
    const legacyIdx = [];
    rows.forEach((p, i) => { if (p && !String(p.giftId || "").trim()) legacyIdx.push(i); });
    if (legacyIdx.length === 0) return { index: -1, branchId, fromStoreCode };
    const res = resolvePrizeIndexForDecrement(legacyIdx.map((i) => rows[i]), decrement, rec, strictBranchStock(rows));
    if (res.index === -1) return res;
    const index = legacyIdx[res.index];
    if (ladderRowConflicts(rows[index], decrement)) throw misconfiguredError(rows[index], decrement, res.branchId);
    return Object.assign({}, res, { index });
  }

  const branchNorm = normalizePrizeText(branchId);
  const isExact = (p) => !!branchId && (
    String(p.branchId || "").trim() === branchId ||
    String(p.branchName || "").trim() === branchId ||
    (!!branchNorm && normalizePrizeText(p.branchName) === branchNorm));
  // TAG-152: in strict mode a general row never backs a branch.
  const strict = strictBranchStock(rows);
  const isGeneral = (p) => !strict && isGeneralPrizeRow(p);
  // A row whose value agrees with the option wins over a contradicting one,
  // then the row with more stock (duplicate rows of one gift + branch).
  const byStock = (a, b) => (ladderRowConflicts(rows[a], decrement) ? 1 : 0) - (ladderRowConflicts(rows[b], decrement) ? 1 : 0) ||
    Number(rows[b].remainingQuantity || 0) - Number(rows[a].remainingQuantity || 0);

  let index = -1;
  if (branchId) {
    const exact = same.filter((i) => isExact(rows[i])).sort(byStock);
    // "فرع X (القاهرة)" is branch X (TAG-156: same name, never a part of it).
    const branchTok = branchToken(branchId);
    const loose = same.filter((i) => {
      const n = branchToken(rows[i].branchName);
      return !!branchTok && !!n && n === branchTok;
    }).sort(byStock);
    const general = same.filter((i) => isGeneral(rows[i])).sort(byStock);
    if (exact.length) index = exact[0];
    else if (loose.length === 1) index = loose[0];
    else if (general.length) index = general[0];
  } else {
    const general = same.filter((i) => isGeneral(rows[i])).sort(byStock);
    const branchKeys = new Set(same.map((i) => String(rows[i].branchId || rows[i].branchName || "").trim()).filter(Boolean));
    if (general.length) index = general[0];
    else if (branchKeys.size === 1) index = same.filter((i) => !isGeneralPrizeRow(rows[i])).sort(byStock)[0];
    else {
      throw new HttpsError(
        "failed-precondition",
        "تعذر تحديد فرع الفاتورة لخصم الهدية (أكثر من فرع يحمل نفس الهدية). يرجى اختيار الفرع ثم إعادة المحاولة.",
      );
    }
  }

  if (index === -1) {
    // The receipt branch has no row of this gift. If the gift's rows elsewhere
    // already contradict the option, say so instead of "no branch stock".
    if (same.every((i) => ladderRowConflicts(rows[i], decrement))) {
      throw misconfiguredError(rows[same[0]], decrement, branchId);
    }
    return { index: -1, branchId, fromStoreCode, noBranchStock: true };
  }
  if (ladderRowConflicts(rows[index], decrement)) {
    throw misconfiguredError(rows[index], decrement, branchId);
  }
  return { index, branchId, fromStoreCode };
}

/**
 * Company-shared stock pool (2.0.148+206).
 * When a campaign has no stock row for a gift, the claim draws from a row of
 * the SAME gift in a sibling active campaign of the SAME company (same
 * events.allocatedPrizes rows the balances screen feeds), so a new campaign
 * shares the company+branch balance. Strict matching only: same giftId (or
 * exact normalized name when the row has no giftId), and the row's branch is
 * the receipt branch or a general (no-branch) row. One row is decremented,
 * so nothing is counted twice. events.balanceMode === "campaign_only" opts
 * a campaign out of the pool.
 */
function sharedPoolEnabled(event) {
  return String((event && event.balanceMode) || "").trim() !== "campaign_only";
}

function findSharedPoolRow(siblings, decrement, branchId, opts) {
  // TAG-152: when the claiming campaign is strict, or the sibling campaign
  // has branch rows, a general row of the pool never backs a branch.
  const strict = !!(opts && opts.strict);
  const target = String(decrement.prizeIdentifier || "").trim();
  const targetNorm = normalizePrizeText(target);
  const branch = String(branchId || "").trim();
  const branchNorm = normalizePrizeText(branch);
  let best = null;
  for (const sib of siblings || []) {
    const prizes = Array.isArray(sib.prizes) ? sib.prizes : [];
    const generalAllowed = !strict && !strictBranchStock(prizes);
    prizes.forEach((p, index) => {
      const gid = String(p.giftId || "").trim();
      const sameGift = gid ? gid === target : (targetNorm && normalizePrizeText(p.name) === targetNorm);
      if (!sameGift) return;
      const pBranchId = String(p.branchId || "").trim();
      const pBranchName = String(p.branchName || "").trim();
      const general = generalAllowed && !pBranchId && !pBranchName;
      const exact = !!branch && (pBranchId === branch || pBranchName === branch ||
        (!!branchNorm && normalizePrizeText(pBranchName) === branchNorm));
      if (!exact && !general) return;
      const remaining = Number(p.remainingQuantity || 0);
      const score = (exact ? 1000 : 0) + (remaining >= decrement.count ? 500 : 0) + Math.min(remaining, 499);
      if (!best || score > best.score || (score === best.score && sib.eventId < best.eventId)) {
        best = { eventId: sib.eventId, index, score };
      }
    });
  }
  return best ? { eventId: best.eventId, index: best.index } : null;
}

/**
 * What a stock row holds: "voucher", "product", or null when the row does not
 * say. Same test as AllocatedPrize.isVoucher in event_model.dart.
 */
function rowKind(row) {
  const r = row || {};
  if (r.giftType === "voucher" || r.giftType === "product") return r.giftType;
  return Number(r.unitValue || 0) > 0 && VOUCHER_NAME_RE.test(String(r.name || "").toLowerCase()) ? "voucher" : null;
}

/** Wheel label of a stock row, the same text the client shows (voucher value added). */
function wheelLabelOfRow(row) {
  const r = row || {};
  let name = String(r.name || "").trim();
  const value = Number(r.unitValue || 0);
  if (name && rowKind(r) === "voucher" && value > 0 && !name.includes(String(value))) {
    name = `${name} (${value} ج.م)`;
  }
  return name;
}

/** Gift ids and names the campaign rules hand out (linked gifts and reward options). */
function ruleGiftKeys(event) {
  const ids = new Set();
  const names = new Set();
  const rules = Array.isArray(event && event.promotionalRules) ? event.promotionalRules : [];
  for (const rule of rules) {
    const lists = [].concat(
      Array.isArray(rule && rule.linkedGifts) ? rule.linkedGifts : [],
      Array.isArray(rule && rule.rewardOptions) ? rule.rewardOptions : []);
    for (const g of lists) {
      if (!g || typeof g !== "object") continue;
      const id = String(g.giftId || "").trim();
      const name = normalizePrizeText(g.giftName || g.name || "");
      if (id) ids.add(id);
      if (name) names.add(name);
    }
  }
  return { ids, names, empty: ids.size === 0 && names.size === 0 };
}

function rowInRuleGifts(row, keys) {
  if (!row || !keys || keys.empty) return true;
  const id = String(row.giftId || "").trim();
  if (id && keys.ids.has(id)) return true;
  const name = normalizePrizeText(row.name);
  if (!name) return false;
  for (const n of keys.names) {
    if (n === name || n.includes(name) || name.includes(n)) return true;
  }
  return false;
}

/** Gifts one rule hands out, with the old single linkedGiftId as a fallback. */
function giftsOfRule(rule) {
  const gifts = [].concat(
    Array.isArray(rule && rule.linkedGifts) ? rule.linkedGifts : [],
    Array.isArray(rule && rule.rewardOptions) ? rule.rewardOptions : [])
    .filter((g) => g && typeof g === "object");
  if (gifts.length === 0 && rule && String(rule.linkedGiftId || "").trim()) {
    gifts.push({ giftId: rule.linkedGiftId, giftName: rule.linkedGiftName });
  }
  return gifts
    .map((g) => ({ id: String(g.giftId || "").trim(), name: normalizePrizeText(g.giftName || g.name || g.label || "") }))
    .filter((g) => g.id || g.name);
}

/**
 * TAG-183: which gifts belong to which rule, for a campaign where the rule
 * decides the gift: more than one rule, and at least one links gifts. Null
 * for every other campaign, which keeps the TAG-154 pick as it is.
 *
 * A stock row belongs to a rule by gift id, else by the full name when no
 * rule links the row's own id. Names are never matched in part.
 */
function ruleGiftBook(event) {
  const rules = Array.isArray(event && event.promotionalRules) ? event.promotionalRules.filter(Boolean) : [];
  if (rules.length < 2) return null;
  const gifts = new Map(rules.map((rule) => [rule, giftsOfRule(rule)]));
  if (![...gifts.values()].some((list) => list.length > 0)) return null;
  const linkedIds = new Set([...gifts.values()].flat().map((g) => g.id).filter(Boolean));
  const ids = rules.map((rule) => String(rule.id || "").trim());
  const key = (rule) => {
    const i = rules.indexOf(rule);
    return ids[i] && ids.indexOf(ids[i]) === ids.lastIndexOf(ids[i]) ? ids[i] : `#${i}`;
  };
  const links = (rule, row) => {
    const id = String((row && row.giftId) || "").trim();
    const name = normalizePrizeText(row && (row.name || row.giftName));
    return gifts.get(rule).some((g) => (id && g.id === id) ||
      (!!name && g.name === name && !(id && linkedIds.has(id))));
  };
  // A rule that links no gift draws from the rows no rule links.
  const holds = (rule, row) => (gifts.get(rule).length > 0
    ? links(rule, row)
    : !rules.some((other) => links(other, row)));
  return { rules, key, holds };
}

/**
 * TAG-183: the chances of this receipt that no gift was given for yet, as
 * rules, highest tier first. Each gift on the receipt uses up one chance:
 * the one the server recorded (ruleId), else the first one that links the
 * gift, else simply the first one.
 */
function openRuleSlots(book, slots, gifts) {
  const open = slots.slice();
  for (const gift of Array.isArray(gifts) ? gifts : []) {
    const units = exclusiveCapUnits(gift);
    for (let i = 0; i < units && open.length > 0; i++) {
      const recorded = String((gift && gift.ruleId) || "").trim();
      let at = recorded ? open.findIndex((rule) => book.key(rule) === recorded) : -1;
      if (at === -1) at = open.findIndex((rule) => book.holds(rule, gift));
      open.splice(Math.max(0, at), 1);
    }
  }
  return open;
}

/**
 * TAG-185: how many of these chances can each get a gift. [slots] holds the
 * stock row keys every chance may draw from and [units] what is left in each
 * row, so a row that two tiers share is counted once. A chance moves to
 * another of its rows when that leaves room for the next one. Same as
 * playableChances in lib/features/admin/domain/playable_chances.dart.
 */
function playableChances(slots, units) {
  const held = new Map();
  const place = (slot, tried) => {
    for (const key of slots[slot]) {
      if (tried.has(key)) continue;
      tried.add(key);
      const holders = held.get(key) || [];
      if (holders.length < Math.floor(units.get(key) || 0)) {
        held.set(key, holders.concat(slot));
        return true;
      }
      const at = holders.findIndex((other) => place(other, tried));
      if (at !== -1) {
        holders[at] = slot;
        return true;
      }
    }
    return false;
  };
  return slots.filter((_, i) => place(i, new Set())).length;
}

/**
 * TAG-154: the server picks the wheel gift. Every option is one stock row
 * (one gift type) of the receipt branch that still has stock; the pick is
 * uniform over those rows, whatever the remaining counts.
 *
 * Candidates: the wheel labels the client shows, limited to gifts the
 * campaign rules hand out. In strict branch mode with rules that link no
 * gifts, the wheel is "every gift of this branch", so every branch row joins
 * and the device cannot narrow the pool. When no candidate has stock, every
 * row the branch may draw from is used (the client did the same before).
 *
 * TAG-183: with [holdsRow] only the rows it accepts take part, whatever the
 * device sent, and there is no fallback to the other rows of the branch.
 * TAG-185: the won label is then the row's own, not the text the device sent.
 */
async function pickWheelPrize({ prizes, decrement, hint, event, loadSiblings, randomIndex, holdsRow }) {
  const { options, noBranchStock, strict } = await wheelOptions({ prizes, decrement, hint, event, loadSiblings, holdsRow });
  if (options.length === 0) return { option: null, noBranchStock: noBranchStock || strict || !!holdsRow };
  const pickAt = typeof randomIndex === "function"
    ? randomIndex(options.length)
    : crypto.randomInt(options.length);
  const i = Math.min(options.length - 1, Math.max(0, Math.floor(Number(pickAt) || 0)));
  return { option: options[i], noBranchStock: false, poolSize: options.length };
}

/** The stock rows a wheel spin may land on (see pickWheelPrize). */
async function wheelOptions({ prizes, decrement, hint, event, loadSiblings, holdsRow }) {
  const strict = strictBranchStock(prizes);
  const keys = ruleGiftKeys(event);
  const pool = sharedPoolEnabled(event);
  const options = [];
  const seen = new Set();
  let noBranchStock = false;

  const consider = async (identifier, label, ruleCheck) => {
    const d = Object.assign({}, decrement, { prizeIdentifier: identifier, count: 1 });
    delete d.wheelPick;
    delete d.candidates;
    let resolved;
    try {
      resolved = resolvePrizeIndexForDecrement(prizes, d, hint);
    } catch (_) {
      return;
    }
    if (resolved.noBranchStock) noBranchStock = true;
    if ((!d.branchId || resolved.fromStoreCode) && resolved.branchId) d.branchId = resolved.branchId;
    let key = null;
    let row = null;
    if (resolved.index !== -1) {
      row = prizes[resolved.index];
      key = `own:${resolved.index}`;
    } else if (pool) {
      const sibs = await loadSiblings();
      const hit = findSharedPoolRow(sibs, d, resolved.branchId, { strict });
      if (hit) {
        const sib = sibs.find((x) => x.eventId === hit.eventId);
        row = sib && sib.prizes[hit.index];
        key = `pool:${hit.eventId}:${hit.index}`;
      }
    }
    if (!key || !row || seen.has(key)) return;
    if (holdsRow ? !holdsRow(row) : (ruleCheck && !rowInRuleGifts(row, keys))) return;
    if (Number(row.remainingQuantity || 0) < 1) return;
    seen.add(key);
    options.push({ key, identifier, label: (!holdsRow && label) || wheelLabelOfRow(row), row });
  };

  const rowIdentifiers = () => prizes
    .filter((p) => p && !(strict && isGeneralPrizeRow(p)))
    .map((p) => ({ identifier: String(p.giftId || "").trim() || String(p.name || "").trim(), label: wheelLabelOfRow(p) }))
    .filter((x) => x.identifier);

  for (const label of decrement.candidates || []) {
    await consider(label, label, true);
  }
  if (holdsRow || (strict && keys.empty)) {
    for (const r of rowIdentifiers()) await consider(r.identifier, r.label, false);
  }
  if (options.length === 0) {
    for (const r of rowIdentifiers()) await consider(r.identifier, r.label, false);
  }
  return { options, noBranchStock, strict };
}

function sanitizePatch(patch) {
  if (!patch || typeof patch !== "object" || Array.isArray(patch)) return {};
  const out = {};
  for (const [key, value] of Object.entries(patch)) {
    if (!CLAIM_PATCH_KEYS.has(key)) continue;
    if (typeof value === "string" && value.length > 2000) continue;
    if (Array.isArray(value) && value.length > 40) continue;
    out[key] = value;
  }
  return out;
}

function sanitizeClaimSlot(item) {
  if (!item || item.claimSlot == null || item.claimSlot === "") return null;
  const slot = Number(item.claimSlot);
  if (!Number.isInteger(slot) || slot < 0 || slot > 100) return null;
  return slot;
}

// TAG-154: a wheel spin asks the server to pick the gift. The client sends
// this sentinel as prizeIdentifier so an older server (that ignores
// wheelPick) fails with "no stock row" instead of claiming nothing.
const WHEEL_PICK_SENTINEL = "__wheel_pick__";

function sanitizeWheelCandidates(raw) {
  if (!Array.isArray(raw)) return [];
  const out = [];
  const seen = new Set();
  for (const item of raw.slice(0, 40)) {
    const label = String(item == null ? "" : item).trim().slice(0, 200);
    if (!label || label === WHEEL_PICK_SENTINEL || seen.has(label)) continue;
    seen.add(label);
    out.push(label);
  }
  return out;
}

/** TAG-190: how many gifts the screen already showed, or null (old clients). */
function sanitizeSpinIndex(raw) {
  return Number.isInteger(raw) && raw >= 0 && raw <= 100 ? raw : null;
}

/**
 * TAG-190: the gift this spin already won, when its answer was lost on the way
 * to the screen. Null means a new spin. The chances left also count recorded
 * gifts the screen has not shown yet.
 */
function recordedSpin(receipt, spinIndex) {
  if (spinIndex == null || !claimStarted(receipt) || !Array.isArray(receipt.prizes_won)) return null;
  const won = receipt.prizes_won.map((x) => String(x || "")).filter(Boolean);
  if (won.length <= spinIndex) return null;
  const gifts = Array.isArray(receipt.claimed_gifts) ? receipt.claimed_gifts : [];
  const gift = (gifts.length === won.length && gifts[spinIndex]) || {};
  return {
    label: won[spinIndex],
    giftName: String(gift.giftName || won[spinIndex]),
    giftId: String(gift.giftId || ""),
    remainingChances: Math.max(0, storedRemaining(receipt) || 0) + won.length - spinIndex - 1,
  };
}

function sanitizeDecrements(raw) {
  if (!Array.isArray(raw)) return [];
  return raw.slice(0, 20).map((item) => {
    if (item && item.wheelPick === true) {
      return {
        prizeIdentifier: WHEEL_PICK_SENTINEL,
        branchId: String((item && item.branchId) || "").trim().slice(0, 160),
        count: 1,
        claimSlot: null,
        unitValue: null,
        isVoucher: false,
        gameType: "wheel",
        wheelPick: true,
        candidates: sanitizeWheelCandidates(item.candidates),
        spinIndex: sanitizeSpinIndex(item.spinIndex),
      };
    }
    const count = Number(item && item.count);
    return {
      prizeIdentifier: String((item && item.prizeIdentifier) || "").trim().slice(0, 200),
      branchId: String((item && item.branchId) || "").trim().slice(0, 160),
      count: Number.isFinite(count) ? Math.floor(count) : 0,
      claimSlot: sanitizeClaimSlot(item),
      unitValue: item && typeof item.unitValue === "number" ? item.unitValue : null,
      isVoucher: item ? item.isVoucher === true : false,
      gameType: String((item && item.gameType) || "claim").slice(0, 40),
    };
  }).filter((item) => item.prizeIdentifier && item.count > 0 && item.count <= 100);
}

/**
 * TAG-175: a wheel claim where the device picked the gift (pages older than
 * TAG-154, or one that could not read the campaign). The test is on the
 * request, not on event.gameType: "all offers" and WhatsApp claim in wheel
 * campaigns with "claim" and "whatsapp", and a rule may use another game.
 */
function isLegacyWheelClaim(decrement) {
  return !!decrement && decrement.gameType === "wheel" && decrement.wheelPick !== true;
}

const LEGACY_WHEEL_REJECTED = "legacy_wheel_rejected";

/**
 * TAG-175: system_settings/claims.rejectLegacyWheel. Off by default, and off
 * when it cannot be read.
 */
async function rejectsLegacyWheel(db) {
  try {
    const snap = await db.collection("system_settings").doc("claims").get();
    return snap.exists && (snap.data() || {}).rejectLegacyWheel === true;
  } catch (_) {
    return false;
  }
}

/**
 * One claimed gift as its stock row says (TAG-305). The device guesses the
 * kind from words in the name and the scratch card sends no value, so the row
 * the gift was taken from decides. What the row does not say stays as sent.
 */
function describedByRow(entry, row) {
  const out = Object.assign({}, entry);
  const giftId = String((row && row.giftId) || "").trim();
  if (!String(out.giftId || "").trim() && giftId) out.giftId = giftId;
  const kind = rowKind(row);
  if (!kind) return out;
  if (kind === "product") {
    if (out.isVoucher) out.isVoucher = false;
    return out;
  }
  out.isVoucher = true;
  const value = Number(row.unitValue || 0);
  if (value > 0) out.unitValue = value;
  return out;
}

async function recordShards(db, eventId, decrement) {
  const shardId = String(Math.floor(Math.random() * 10));
  const keys = [
    "claims_total",
    `game_${decrement.gameType || "claim"}_claims`.replace(/[^\w\-]+/g, "_").slice(0, 120),
    `prize_${decrement.prizeIdentifier}`.replace(/[^\w\-]+/g, "_").slice(0, 120),
  ];
  if (decrement.branchId) {
    keys.push(`branch_${decrement.branchId}`.replace(/[^\w\-]+/g, "_").slice(0, 120));
  }
  await Promise.all(keys.map((counterName) => {
    const ref = db.collection("events").doc(eventId)
      .collection("sharded_counters").doc(counterName)
      .collection("shards").doc(shardId);
    return ref.set({
      count: admin.firestore.FieldValue.increment(decrement.count),
      counterName,
      eventId,
      lastUpdated: admin.firestore.FieldValue.serverTimestamp(),
    }, { merge: true });
  }));
}

exports.setUserRole = onCall(callableOptions, async (request) => {
  assertAppCheck(request);
  assertSignedIn(request);
  const data = request.data || {};
  if (callerRole(request) !== "super_admin") {
    throw new HttpsError(
      "permission-denied",
      "Only a super_admin can grant or remove roles.",
    );
  }

  const email = String((data && data.email) || "").trim().toLowerCase();
  const requestedRole = data && data.role != null ? String(data.role).trim() : "";
  const remove = requestedRole === "" || requestedRole === "none" || data.remove === true;
  if (!email || !email.includes("@")) {
    throw new HttpsError("invalid-argument", "A valid email is required.");
  }
  if (!remove && !ALLOWED_ROLES.has(requestedRole)) {
    throw new HttpsError(
      "invalid-argument",
      "role must be super_admin, admin, partner, or empty to remove.",
    );
  }

  const companySlug = String((data && data.companySlug) || "").trim().toLowerCase();
  const partnerAccess = String((data && data.partnerAccess) || "read").trim();
  if (!remove && requestedRole === "partner" && !companySlug) {
    throw new HttpsError(
      "invalid-argument",
      "companySlug is required when role is partner.",
    );
  }
  if (!remove && requestedRole === "partner" && partnerAccess !== "read" && partnerAccess !== "ops") {
    throw new HttpsError(
      "invalid-argument",
      "partnerAccess must be read or ops.",
    );
  }

  let user;
  try {
    user = await admin.auth().getUserByEmail(email);
  } catch (err) {
    throw new HttpsError(
      "not-found",
      "No Firebase Auth user exists for that email. Create the email/password user first.",
    );
  }

  if (user.uid === request.auth.uid && (remove || requestedRole !== "super_admin")) {
    throw new HttpsError(
      "failed-precondition",
      "A super_admin cannot remove their own role.",
    );
  }

  const nextClaims = Object.assign({}, user.customClaims || {});
  if (remove) {
    delete nextClaims.role;
    delete nextClaims.companySlug;
    delete nextClaims.partnerAccess;
  } else {
    nextClaims.role = requestedRole;
    if (requestedRole === "partner") {
      nextClaims.companySlug = companySlug;
      nextClaims.partnerAccess = partnerAccess;
    } else {
      delete nextClaims.companySlug;
      delete nextClaims.partnerAccess;
    }
  }

  await admin.auth().setCustomUserClaims(user.uid, nextClaims);
  await admin.firestore().collection("admins").doc(email).set({
    uid: user.uid,
    email,
    role: remove ? admin.firestore.FieldValue.delete() : requestedRole,
    companySlug: requestedRole === "partner" ? companySlug : admin.firestore.FieldValue.delete(),
    partnerAccess: requestedRole === "partner" ? partnerAccess : admin.firestore.FieldValue.delete(),
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    updatedBy: request.auth.token.email || request.auth.uid,
  }, { merge: true });

  return {
    ok: true,
    uid: user.uid,
    email,
    role: remove ? null : requestedRole,
    companySlug: requestedRole === "partner" ? companySlug : null,
    partnerAccess: requestedRole === "partner" ? partnerAccess : null,
  };
});

/**
 * Same Firestore transaction the callable uses: events.allocatedPrizes and
 * receipts_transactions, then sharded counters. `actor.allowCreateReceipt`
 * lets the WhatsApp webhook insert the receipt inside that transaction.
 */
/**
 * Units already stored, for the exclusive receipt cap.
 * A missing quantity still counts as one. A positive quantity keeps its
 * numeric value, including a fraction, so this cap does not become looser.
 * Blank, zero, negative, and non-numeric quantities used to add nothing and
 * could slip past the cap; those now count as one. The consuming ledger uses
 * claimedEntryUnits instead and floors positive values.
 */
function claimedUnits(gifts) {
  if (!Array.isArray(gifts)) return 0;
  return gifts.reduce((sum, gift) => sum + exclusiveCapUnits(gift), 0);
}

function exclusiveCapUnits(gift) {
  if (!gift || typeof gift !== "object") return 1;
  const raw = gift.quantity;
  if (raw == null) return 1;
  if (typeof raw === "string" && raw.trim() === "") return 1;
  const count = Number(raw);
  if (Number.isFinite(count) && count > 0) return count;
  return 1;
}

/**
 * Max gift units one receipt may receive: Smart Multipliers OFF => 1,
 * ON => maxChancesPerReceipt (0 = no cap); further bounded by the receipt's
 * chances_earned when it is a positive number.
 */
// Pieces handed over per ONE offer (max over the event's rules, >= 1). An
// offer such as "6 bags" counts as one award unit, so the piece limit is
// units * piecesPerOffer.
function piecesPerOffer(event) {
  const rules = Array.isArray(event && event.promotionalRules) ? event.promotionalRules : [];
  let best = 1;
  for (const r of rules) {
    const gifts = Array.isArray(r && r.linkedGifts) ? r.linkedGifts : [];
    const sum = gifts.reduce((s, g) => s + Math.max(0, Math.floor(Number(g && g.quantity) || 0)), 0);
    if (sum > best) best = sum;
  }
  return best;
}

// Max gift PIECES this receipt may claim. A cap above 1 trims, switch on or
// off. A cap of 1 does not apply to an exclusive ladder: that ladder is the
// top tier plus one remainder tier, and the count is recomputed from the
// stored lines so chances_earned cannot raise it. Other campaigns keep
// today's cap.
// serverUnits is the gift count the stored invoice lines earn (campaign_eligibility.js);
// it only ever lowers the limit.
function receiptUnitLimit(event, receipt, patch, serverUnits) {
  const allow = event && event.allowMultipleChances === true;
  const cap = Number(event && event.maxChancesPerReceipt);
  const ladder = exclusiveLadderUnits(event, receipt);
  // A cap of 1 is the old one-gift clamp. It does not apply to an exclusive
  // ladder, so the top tier and one remainder tier both stand. A cap set
  // above 1 still binds, switch on or off. Other campaigns keep today's cap.
  let units = Infinity;
  if (ladder != null && Number.isFinite(cap) && cap > 1) units = Math.floor(cap);
  else if (ladder == null && allow && Number.isFinite(cap) && cap > 0) units = Math.floor(cap);
  const src = patch && patch.chances_earned != null ? patch.chances_earned : (receipt && receipt.chances_earned);
  const chances = Number(src);
  if (Number.isFinite(chances) && chances > 0) units = Math.min(units, Math.floor(chances));
  // 0 means the stored lines could not be read as a ladder at all; that is
  // left to chances_earned rather than blocking the claim outright.
  if (ladder != null && ladder > 0) units = Math.min(units, ladder);
  if (Number.isFinite(serverUnits) && serverUnits > 0) units = Math.min(units, Math.floor(serverUnits));
  return Number.isFinite(units) ? units * piecesPerOffer(event) : Infinity;
}


// 2.0.164: an over-limit request is trimmed (highest unit value first) instead
// of rejected, so stale clients still hand over exactly the allowed units.
function decrementUnitValue(d, prizes) {
  if (typeof d.unitValue === "number" && Number.isFinite(d.unitValue)) return d.unitValue;
  const id = String(d.prizeIdentifier || "");
  const row = (prizes || []).find((p) => p && (p.giftId === id || p.name === id || p.giftName === id));
  const v = Number(row && (row.unitValue != null ? row.unitValue : row.value));
  return Number.isFinite(v) ? v : 0;
}

function trimDecrementsToLimit(decrements, allowed, prizes) {
  const order = decrements.map((d, i) => ({ d, i, v: decrementUnitValue(d, prizes) }))
    .sort((a, b) => (b.v - a.v) || (a.i - b.i));
  let left = Math.max(0, Math.floor(allowed));
  const kept = new Map();
  for (const { d, i } of order) {
    const take = Math.min(d.count, left);
    left -= take;
    if (take > 0) kept.set(i, Object.assign({}, d, { count: take }));
  }
  return decrements.map((_, i) => kept.get(i)).filter(Boolean);
}

function giftKey(g) {
  return String((g && (g.giftId || g.giftName || g.name)) || "");
}

/**
 * Client gift entries that match what this call granted, each quantity capped
 * at the grant. `left` holds the granted units no client entry described, and
 * `keys` the prizeIdentifier each entry matched.
 */
function grantedGiftEntries(clientGifts, granted) {
  const left = new Map();
  for (const d of granted) left.set(d.prizeIdentifier, (left.get(d.prizeIdentifier) || 0) + d.count);
  const entries = [];
  const keys = [];
  for (const g of Array.isArray(clientGifts) ? clientGifts : []) {
    if (!g || typeof g !== "object") continue;
    const key = [g.giftId, g.giftName].find((k) => k && left.has(String(k)));
    if (!key) continue;
    const q = Math.min(Number(g.quantity || 1), left.get(String(key)));
    left.set(String(key), left.get(String(key)) - q);
    if (q > 0) {
      const entry = Object.assign({}, g, { quantity: q });
      delete entry.ruleId; // TAG-183: only the server says which rule paid
      entries.push(entry);
      keys.push(String(key));
    }
  }
  return { entries, left, keys };
}

/** Rewrites the client summary fields so the receipt records only what was granted. */
function trimPatchToDecrements(patch, granted, clientGifts = patch.claimed_gifts) {
  const total = granted.reduce((s, d) => s + d.count, 0);
  const gifts = Array.isArray(clientGifts) ? grantedGiftEntries(clientGifts, granted).entries : [];
  const names = (gifts.length ? gifts : granted.map((d) => ({ giftName: d.prizeIdentifier, quantity: d.count })))
    .map((g) => {
      const n = String(g.giftName || g.name || giftKey(g));
      const q = Number(g.quantity || 1);
      return q > 1 ? `${q} × ${n}` : n;
    });
  const summary = names.join(" + ");
  patch.matched_reward_value = summary;
  if (typeof patch.prize_won === "string") patch.prize_won = summary;
  if (Array.isArray(patch.prizes_won)) patch.prizes_won = patch.prizes_won.slice(0, total);
  patch.claim_trimmed_to_limit = true;
  return patch;
}

/** Removes the claim-state fields from the client patch and returns them. */
function takeClientClaimState(patch) {
  const hints = {};
  for (const key of CLAIM_STATE_KEYS) {
    if (key in patch) hints[key] = patch[key];
    delete patch[key];
  }
  return hints;
}

function storedRemaining(receipt) {
  const raw = receipt && receipt.remaining_chances;
  if (raw == null || raw === "") return null;
  const n = Number(raw);
  return Number.isFinite(n) ? n : null;
}

/** The receipt has been through a claim. A stored chance count above 0 keeps a multi-chance receipt open. */
function claimStarted(receipt) {
  return !!receipt && (receipt.claimedAt != null || receipt.game_played === true);
}

function receiptAlreadyClaimed(receipt) {
  if (!claimStarted(receipt)) return false;
  const left = storedRemaining(receipt);
  return !(left != null && left > 0);
}

/**
 * Chances left after this call. A claim call uses one chance, and the receipt
 * never stays open past its unit limit. The client's own count can only close
 * the receipt earlier, never keep it open.
 */
function remainingAfterClaim({ event, receipt, createdReceipt, limit, claimedPieces, clientRemaining }) {
  let prev = createdReceipt || !claimStarted(receipt) ? null : storedRemaining(receipt);
  if (prev == null) {
    const earned = Number(receipt && receipt.chances_earned);
    prev = Number.isFinite(earned) && earned > 0 ? Math.floor(earned) : 1;
  }
  let next = Math.max(0, Math.floor(prev) - 1);
  if (Number.isFinite(limit)) {
    next = Math.min(next, Math.ceil(Math.max(0, limit - claimedPieces) / piecesPerOffer(event)));
  }
  const hint = clientRemaining == null || clientRemaining === "" ? NaN : Number(clientRemaining);
  if (Number.isFinite(hint)) next = Math.min(next, Math.max(0, Math.floor(hint)));
  return next;
}

/**
 * claimed_gifts after this call: the gifts already on the receipt plus what
 * this call granted. Labels come from the client entries that match a grant;
 * any granted unit without one is described from its stock row.
 */
function claimedGiftsAfterClaim(receipt, createdReceipt, clientGifts, granted, stockRows) {
  const prior = !createdReceipt && claimStarted(receipt) && Array.isArray(receipt.claimed_gifts)
    ? receipt.claimed_gifts : [];
  const described = grantedGiftEntries(clientGifts, granted);
  const left = described.left;
  const rowOf = (key) => stockRows[granted.findIndex((d) => d.prizeIdentifier === key)];
  const entries = described.entries.map((entry, i) => describedByRow(entry, rowOf(described.keys[i])));
  granted.forEach((d, i) => {
    const n = left.get(d.prizeIdentifier) || 0;
    if (n <= 0) return;
    left.set(d.prizeIdentifier, 0);
    const row = stockRows[i] || {};
    entries.push(describedByRow({
      giftId: "",
      giftName: String(row.name || d.prizeIdentifier),
      quantity: n,
      unitValue: Number(d.unitValue != null ? d.unitValue : row.unitValue) || 0,
      isVoucher: d.isVoucher === true,
    }, row));
  });
  return prior.concat(entries);
}

async function applyCampaignPrizeClaim(db, input) {
  const eventId = String((input && input.eventId) || "").trim();
  const receiptId = String((input && input.receiptId) || "").trim();
  let decrements = sanitizeDecrements((input && input.decrements) || []);
  const patch = sanitizePatch(input && input.receiptPatch);
  const clientClaim = takeClientClaimState(patch);
  const actor = input.actor || {};
  const staff = actor.staff === true;
  const partner = actor.partner === true;
  const anonymous = actor.anonymous === true;
  const system = actor.system === true;
  const nowMs = Number.isFinite(input && input.nowMs) ? input.nowMs : Date.now();

  if (!eventId || eventId.length > 128) {
    throw new HttpsError("invalid-argument", "eventId is required.");
  }
  if (decrements.length === 0 && Object.keys(patch).length === 0 && Object.keys(clientClaim).length === 0 &&
      !input.receiptCreate) {
    throw new HttpsError("invalid-argument", "Nothing to claim.");
  }
  if (!staff && !partner && !anonymous && !system) {
    throw new HttpsError("permission-denied", "This account cannot dispense gifts.");
  }
  if ((anonymous || partner) && !receiptId) {
    throw new HttpsError(
      "permission-denied",
      "A receipt id is required to dispense a gift.",
    );
  }

  const patchKeys = Object.keys(patch);
  const confirmOnly = decrements.length === 0 && !input.receiptCreate && patchKeys.length > 0 &&
    Object.keys(clientClaim).length === 0 && patchKeys.every((k) => CONFIRM_PATCH_KEYS.has(k));
  if (confirmOnly) {
    if (!receiptId) throw new HttpsError("invalid-argument", "A receipt id is required.");
    if ("handed_over_confirmed" in patch) patch.handed_over_confirmed = true;
  }

  const wheelPick = decrements.some((d) => d.wheelPick === true);
  if (wheelPick && decrements.length !== 1) {
    throw new HttpsError("invalid-argument", "A wheel spin claims one gift at a time.");
  }

  // One extra read, and only for a request shaped like the old wheel.
  const legacyWheel = decrements.find(isLegacyWheelClaim) || null;
  const rejectLegacy = !!legacyWheel && !staff && await rejectsLegacyWheel(db);

  const eventRef = db.collection("events").doc(eventId);
  const receiptRef = receiptId ? db.collection("receipts_transactions").doc(receiptId) : null;

  // TAG-218: with the queue on, the stock goes to the branch's own doc.
  const queue = decrements.length > 0 && await stockQueueOn(db);
  // TAG-266: counts may wait for the 10-minute sweep (same cached settings read).
  const staleMs = queue && await stockLiveOn(db) ? LIVE_STALE_MS : undefined;
  const startedMs = Date.now();
  let attempts = 0;
  // The transaction fills in and trims the list, so a retry starts from the request.
  const asked = decrements;
  const result = await db.runTransaction(async (tx) => {
    attempts++;
    decrements = asked.map((d) => Object.assign({}, d));
    const eventSnap = await tx.get(eventRef);
    if (!eventSnap.exists) {
      throw new HttpsError("not-found", "Campaign not found.");
    }
    let event = eventSnap.data() || {};
    const requireActive = () => {
      if (event.isActive !== true && !staff) {
        throw new HttpsError("failed-precondition", "Campaign is not active.", { reason: REASONS.CAMPAIGN_INACTIVE });
      }
    };
    // TAG-190: a repeated spin is answered even if the campaign closed since.
    const spinIndex = wheelPick && receiptRef ? decrements[0].spinIndex : null;
    if (spinIndex == null) requireActive();
    if (partner) {
      const slug = String((actor.token && actor.token.companySlug) || "");
      const access = String((actor.token && actor.token.partnerAccess) || "read");
      if (!slug || event.companySlug !== slug || access !== "ops") {
        throw new HttpsError("permission-denied", "Partner cannot dispense this campaign.");
      }
      // TAG-135: a campaign user (/ep/ custom login) dispenses its own campaign only.
      const locked = String((actor.token && actor.token.lockedEventId) || "");
      if (locked && locked !== eventId) {
        throw new HttpsError("permission-denied", "Partner session is locked to another campaign.");
      }
    }

    let receipt = null;
    let createdReceipt = false;
    if (receiptRef) {
      const receiptSnap = await tx.get(receiptRef);
      if (!receiptSnap.exists) {
        if (!(actor.allowCreateReceipt && input.receiptCreate)) {
          throw new HttpsError("not-found", "Receipt not found.");
        }
        receipt = input.receiptCreate;
        createdReceipt = true;
      } else {
        receipt = receiptSnap.data() || {};
        const receiptCampaign = String(receipt.campaignId || receipt.event_id || "");
        if (!staff && receiptCampaign && receiptCampaign !== eventId) {
          throw new HttpsError("permission-denied", "Receipt is for a different campaign.");
        }
        if (anonymous || partner) {
          if (receipt.submittedByUid !== actor.uid) {
            throw new HttpsError("permission-denied", "You can only claim your own receipt.");
          }
        }
        const recorded = recordedSpin(receipt, spinIndex);
        if (recorded) return { applied: [], hadReceipt: true, trim: null, wheel: recorded, replayed: true };
        if (confirmOnly) {
          if (receipt.game_played !== true) {
            throw new HttpsError("failed-precondition", "لم يتم صرف هدية هذه الفاتورة بعد.");
          }
        } else if (!staff && receiptAlreadyClaimed(receipt)) {
          throw new HttpsError("failed-precondition", "This receipt was already claimed.", { reason: ALREADY_CLAIMED });
        }
      }
    }

    if (spinIndex != null) requireActive();

    const tracksStock = Array.isArray(event.allocatedPrizes) && event.allocatedPrizes.length > 0;
    if (rejectLegacy && tracksStock) {
      throw new HttpsError("failed-precondition", "حدّث التطبيق أو الصفحة وجرّب تاني.", { reason: LEGACY_WHEEL_REJECTED });
    }

    // TAG-273: a receipt the server read itself counts from that reading.
    if (receipt && !createdReceipt && decrements.length > 0) {
      receipt = await withScannedLines(db, receipt, event, eventId, { tx });
    }

    // TAG-101: set-backed rules keep their product lists in
    // events/{id}/products. Rebuild them from this receipt's lines only (a
    // few indexed queries, read in this transaction before any write). A
    // missing or partial set fails closed: no gift without the product check.
    if (receipt) {
      try {
        event = await hydrateEventProductSets(db, eventId, event,
          Array.isArray(receipt.extracted_products) ? receipt.extracted_products : [], { tx });
      } catch (e) {
        if (e instanceof ProductSetUnavailable) {
          throw new HttpsError("failed-precondition", "تعذر قراءة منتجات الحملة حالياً. حاول تاني بعد شوية.",
            { reason: "campaign_product_set_unavailable" });
        }
        throw e;
      }
    }

    // Staff keep their manual override; every other actor is re-verified from
    // the stored campaign and receipt before any stock is touched.
    let serverUnits = null;
    let checkedEvent = null;
    if (receipt && decrements.length > 0 && !confirmOnly && !staff) {
      // TAG-62: a large campaign's product list is in events/{id}/content
      // (read in this transaction, before any write). Missing content fails
      // closed: no gift without the product check.
      try {
        checkedEvent = await withCampaignContent(db, eventId, event, { tx, prompt: false });
      } catch (e) {
        if (e instanceof CampaignContentUnavailable) {
          throw new HttpsError("failed-precondition", "تعذر قراءة منتجات الحملة حالياً. حاول تاني بعد شوية.",
            { reason: "campaign_content_unavailable" });
        }
        throw e;
      }
      const verdict = evaluateClaimEligibility({ event: checkedEvent, receipt, nowMs, system });
      if (!verdict.ok) {
        throw new HttpsError("failed-precondition", verdict.message, Object.assign({ reason: verdict.code }, verdict.details));
      }
      serverUnits = verdict.serverUnits;
    }

    // TAG-183: a wheel gift comes from the rules this receipt met. Staff keep
    // the manual override only for a receipt that met no rule at all.
    let book = wheelPick && receipt ? ruleGiftBook(event) : null;
    let ruleSlots = null; // the open chances, one rule each
    let ruleChoices = null; // no exact chances: any of these rules
    if (book) {
      let met = null;
      try {
        const full = checkedEvent || await withCampaignContent(db, eventId, event, { tx, prompt: false });
        met = metRules({ event: full, receipt });
        book = ruleGiftBook(full);
      } catch (e) {
        if (!(staff && e instanceof CampaignContentUnavailable)) throw e;
      }
      const given = !createdReceipt && claimStarted(receipt) ? receipt.claimed_gifts : [];
      if (met && met.slots && met.slots.length > 0) {
        ruleSlots = openRuleSlots(book, met.slots, given);
        // Staff may spin past the counted chances: the last tier stands.
        if (ruleSlots.length === 0) {
          if (!staff) {
            throw new HttpsError("failed-precondition", "This receipt was already claimed.", { reason: ALREADY_CLAIMED });
          }
          ruleSlots = met.slots.slice(-1);
        }
      } else if (met && !met.slots && met.rules.length > 0) {
        ruleChoices = met.rules;
      } else if (staff) {
        ruleChoices = book.rules;
      } else {
        throw new HttpsError("failed-precondition", "الفاتورة لا تستوفي شروط أي عرض في الحملة، لذلك لا تُصرف هدية.",
          { reason: REASONS.NO_ELIGIBLE_GIFT });
      }
    }

    // TAG-165: the same paper already paid under its other number (short
    // trans vs trans/pos/store/ddmmyy). Reads here, writes with the claim.
    let paperLocks = [];
    if (receipt && decrements.length > 0 && !confirmOnly && (createdReceipt || !claimStarted(receipt))) {
      paperLocks = await guardClaim({
        db, tx, event, eventId, receiptId, receipt, staff, claimed: claimStarted,
      });
    }

    // TAG-271: one photo taken by the app, read twice under two numbers.
    const capture = receipt && decrements.length > 0 && !confirmOnly
      ? await guardCapture({ db, tx, eventId, receiptId, receipt }) : null;

    if (wheelPick && event.spendLadderMode === "consuming") {
      throw new HttpsError("failed-precondition", "العجلة مش متاحة لحملة شرائح الإنفاق.", { reason: "wheel_pick_unsupported" });
    }

    let consumingLedger = false;
    if (receipt && decrements.length > 0 && event.spendLadderMode === "consuming") {
      const plan = planConsumingClaim(event, receipt, decrements);
      const reason = plan && plan.reason;
      if (reason === "already_claimed") {
        throw new HttpsError("failed-precondition", "This receipt was already claimed.", { reason });
      }
      if (reason === "missing_lines") {
        throw new HttpsError("failed-precondition", "لا يمكن إعادة حساب شرائح الإنفاق من هذه الفاتورة.", { reason });
      }
      if (reason === "tier_mismatch") {
        throw new HttpsError("failed-precondition", "الهدية لا تطابق شريحة هذه الجولة.", { reason });
      }
      if (reason === "extra_quantity") {
        throw new HttpsError("failed-precondition", "الكمية أكبر من الجولات المستحقة.", { reason });
      }
      if (reason === "missing_spend_rules") {
        throw new HttpsError("failed-precondition", "حملة شرائح الإنفاق لا تحتوي على قاعدة إنفاق، لذلك لا تُصرف هدية.", { reason });
      }
      if (reason === "round_unbound") {
        throw new HttpsError("failed-precondition", "تعذر تحديد الجولة المطلوبة، ولم يُصرف مخزون إضافي.", { reason });
      }
      if (reason === "round_conflict" || reason === "stale_round" || reason === "round_gap") {
        throw new HttpsError("failed-precondition", "هذه الجولة لم تَعُد مطابقة للسجل المحفوظ، ولم يُصرف مخزون إضافي.", { reason });
      }
      if (reason) {
        throw new HttpsError("failed-precondition", "تعذر اعتماد هذه الجولة.", { reason });
      }
      if (plan && !plan.skip && !reason) {
        // The stored ledger is the previous transaction snapshot plus this
        // round's canonical gift. The client array is discarded, and the
        // generic trimmer must not rebuild that array from the request.
        consumingLedger = true;
        decrements = plan.decrements;
        patch.claimed_gifts = plan.claimed_gifts;
        patch.prizes_won = plan.prizes_won;
        patch.prize_won = plan.prizes_won.join(" + ");
        patch.remaining_chances = plan.remaining_chances;
      }
    }

    // 2.0.163: max gift UNITS per receipt = min(campaign cap, receipt chances).
    // 2.0.164: over-limit requests are trimmed, highest value first, no error.
    // A consuming ladder already accepted an exact round list, so this trim
    // does not run for it and cannot replace claimed_gifts.
    let trim = null;
    let limit = Infinity;
    let already = 0;
    if (receipt && decrements.length > 0 && !consumingLedger) {
      limit = receiptUnitLimit(event, receipt, patch, serverUnits);
      already = createdReceipt ? 0 : claimedUnits(receipt.claimed_gifts);
      const requested = decrements.reduce((s, d) => s + Number(d.count || 0), 0);
      if (Number.isFinite(limit) && already + requested > limit) {
        const allowed = Math.max(0, limit - already);
        if (allowed <= 0) {
          throw new HttpsError("failed-precondition", "This receipt was already claimed.",
            { reason: "unit_cap_exhausted", limit, requested, already });
        }
        decrements = trimDecrementsToLimit(decrements, allowed, event.allocatedPrizes);
        trimPatchToDecrements(patch, decrements, clientClaim.claimed_gifts);
        trim = { limit, requested, granted: allowed, already };
      }
    }

    const eventRows = Array.isArray(event.allocatedPrizes) ? event.allocatedPrizes : [];
    const stock = new ClaimStock(db, tx, { queue, nowMs, staleMs });
    // Other active campaigns of the company (shared company pool), read once.
    let siblingDocs = null;
    const readSiblings = async () => {
      if (siblingDocs) return siblingDocs;
      siblingDocs = [];
      const slug = String(event.companySlug || "").trim();
      if (!slug) return siblingDocs;
      const snap = await tx.get(db.collection("events")
        .where("companySlug", "==", event.companySlug)
        .where("isActive", "==", true));
      siblingDocs = snap.docs.filter((doc) => doc.id !== eventId && sharedPoolEnabled(doc.data() || {}));
      return siblingDocs;
    };
    // 2.0.153: the store code in the receipt number decides the branch id the
    // client writes (only when the client already writes branch_id).
    if (typeof patch.branch_id === "string") {
      const codeBranch = branchIdFromStoreCode(eventRows, Object.assign({}, receipt || {}, patch),
        Array.isArray(event.branchIds) ? event.branchIds : []);
      if (codeBranch) patch.branch_id = codeBranch;
    }
    // One throw per number of choices: running the draw again keeps the gift.
    const thrown = new Map();
    const pickOnce = (n) => {
      if (!thrown.has(n)) {
        thrown.set(n, input && typeof input.randomIndex === "function" ? input.randomIndex(n) : crypto.randomInt(n));
      }
      return thrown.get(n);
    };
    // Picks the rows and takes the units. Runs again once the branches it
    // looked at are read (ClaimStock.resolve), so it starts from clean copies.
    const draw = async () => {
      const round = decrements.map((d) => Object.assign({}, d));
      const prizes = stock.rowsOf(eventId, eventRef, eventRows);
      let siblings = null;
      const loadSiblings = async () => {
        if (!siblings) {
          siblings = (await readSiblings()).map((doc) => {
            const rows = (doc.data() || {}).allocatedPrizes;
            return { eventId: doc.id, prizes: stock.rowsOf(doc.id, doc.ref, Array.isArray(rows) ? rows : []) };
          });
        }
        return siblings;
      };
      const applied = [];
      const stockRows = [];
      let wheelResult = null;
      let wheelRule = null;
      let wheelSource = null;
      for (const decrement of round) {
        const hint = Object.assign({}, receipt || {});
        for (const k of ["branch_id", "branch_detected"]) {
          if (typeof patch[k] === "string" && patch[k].trim()) hint[k] = patch[k];
        }
        if (decrement.wheelPick === true) {
          const source = {
            prizes, decrement: Object.assign({}, decrement), hint, event, loadSiblings,
            randomIndex: pickOnce,
          };
          let pick;
          if (ruleSlots) {
            // The first open chance whose gifts have stock in this branch.
            for (const rule of new Set(ruleSlots)) {
              pick = await pickWheelPrize(Object.assign({ holdsRow: (row) => book.holds(rule, row) }, source));
              if (!pick.option) continue;
              wheelRule = rule;
              wheelSource = source;
              break;
            }
          } else if (ruleChoices) {
            pick = await pickWheelPrize(Object.assign(
              { holdsRow: (row) => ruleChoices.some((rule) => book.holds(rule, row)) }, source));
          } else {
            pick = await pickWheelPrize(source);
          }
          if (!pick || !pick.option) {
            if (pick && pick.noBranchStock) {
              throw new HttpsError("failed-precondition", NO_BRANCH_STOCK_MESSAGE, { reason: "no_branch_stock" });
            }
            throw new HttpsError("failed-precondition", "مفيش هدايا ليها رصيد في الحملة دي حاليًا.", { reason: "no_wheel_stock" });
          }
          decrement.prizeIdentifier = pick.option.identifier;
          decrement.wheelLabel = pick.option.label;
          delete decrement.candidates;
          wheelResult = {
            label: pick.option.label,
            giftName: String(pick.option.row.name || pick.option.label),
            giftId: String(pick.option.row.giftId || ""),
          };
        }
        const resolved = decrement.ladder === true
          ? resolveLadderStockRow(prizes, decrement, hint)
          : resolvePrizeIndexForDecrement(prizes, decrement, hint);
        let index = resolved.index;
        let rows = prizes;
        let sourceEventId = eventId;
        if ((!decrement.branchId || resolved.fromStoreCode) && resolved.branchId) decrement.branchId = resolved.branchId;
        if (index === -1 && sharedPoolEnabled(event)) {
          const sibs = await loadSiblings();
          const hit = findSharedPoolRow(sibs, decrement, resolved.branchId, { strict: strictBranchStock(prizes) });
          if (hit) {
            const sib = sibs.find((x) => x.eventId === hit.eventId);
            if (decrement.ladder === true && ladderRowConflicts(sib.prizes[hit.index], decrement)) {
              throw misconfiguredError(sib.prizes[hit.index], decrement, resolved.branchId);
            }
            rows = sib.prizes;
            index = hit.index;
            sourceEventId = sib.eventId;
          }
        }
        if (index === -1 && resolved.noBranchStock) {
          throw new HttpsError("failed-precondition", NO_BRANCH_STOCK_MESSAGE, { reason: "no_branch_stock" });
        }
        if (index === -1) {
          // failed-precondition (not not-found): the campaign exists but has no
          // stock row for this gift, so the client must not treat it as a
          // missing function / missing document.
          throw new HttpsError(
            "failed-precondition",
            `لا يوجد رصيد مخصص لهدية (${decrement.prizeIdentifier}) في هذه الحملة/الفرع. يرجى تغذية أرصدة الفروع من شاشة الأرصدة ثم إعادة المحاولة.`,
          );
        }
        const remaining = Number(rows[index].remainingQuantity || 0);
        if (remaining < decrement.count) {
          throw insufficientStockError(rows[index], decrement, resolved.branchId, remaining);
        }
        rows[index].remainingQuantity = remaining - decrement.count;
        stockRows.push(rows[index]);
        applied.push({
          prizeIdentifier: decrement.prizeIdentifier,
          count: decrement.count,
          remainingQuantity: rows[index].remainingQuantity,
          stockEventId: sourceEventId,
        });
      }

      // TAG-183: chances whose gifts are all out of stock in this branch are
      // closed with this spin.
      let playableSlots = Infinity;
      if (wheelRule) {
        const left = ruleSlots.slice();
        left.splice(left.indexOf(wheelRule), 1);
        const rowsOf = new Map();
        const units = new Map();
        for (const rule of new Set(left)) {
          const { options } = await wheelOptions(Object.assign({ holdsRow: (row) => book.holds(rule, row) }, wheelSource));
          rowsOf.set(rule, options.map((o) => o.key));
          for (const o of options) units.set(o.key, Number(o.row.remainingQuantity || 0));
        }
        playableSlots = playableChances(left.map((rule) => rowsOf.get(rule)), units);
      }
      return { round, applied, stockRows, wheelResult, wheelRule, playableSlots };
    };
    const { round, applied, stockRows, wheelResult, wheelRule, playableSlots } = await stock.resolve(draw);
    decrements = round;

    stock.write();
    for (const lock of paperLocks) {
      tx.set(lock.ref, Object.assign({ updatedAt: admin.firestore.FieldValue.serverTimestamp() }, lock.data));
    }
    if (capture) tx.set(capture.ref, capture.data, { merge: true });
    const pooledSources = applied.filter((a) => a.stockEventId !== eventId)
      .map((a) => ({ prizeIdentifier: a.prizeIdentifier, count: a.count, stockEventId: a.stockEventId }));
    if (receipt && decrements.length > 0) {
      if (!consumingLedger) {
        const grantedPieces = decrements.reduce((s, d) => s + d.count, 0);
        patch.claimed_gifts = claimedGiftsAfterClaim(receipt, createdReceipt, clientClaim.claimed_gifts, decrements, stockRows);
        patch.remaining_chances = remainingAfterClaim({
          event, receipt, createdReceipt, limit,
          claimedPieces: already + grantedPieces,
          clientRemaining: clientClaim.remaining_chances,
        });
        patch.remaining_chances = Math.min(patch.remaining_chances, playableSlots);
        if (wheelRule) {
          const last = patch.claimed_gifts.length - 1;
          patch.claimed_gifts[last] = Object.assign({}, patch.claimed_gifts[last], { ruleId: book.key(wheelRule) });
        }
      }
      if (wheelResult) {
        // TAG-154: the server picked the gift, so it writes the won list too.
        const prior = !createdReceipt && claimStarted(receipt) && Array.isArray(receipt.prizes_won)
          ? receipt.prizes_won.map((x) => String(x || "")).filter(Boolean)
          : [];
        patch.prizes_won = prior.concat([wheelResult.label]);
        patch.prize_won = patch.prizes_won.join(" + ");
        wheelResult.remainingChances = patch.remaining_chances;
      }
      patch.game_played = true;
      if (createdReceipt || receipt.claimedAt == null) {
        patch.claimedAt = admin.firestore.FieldValue.serverTimestamp();
        patch.claimedBy = String(actor.uid || (staff ? "staff" : "unknown")).slice(0, 128);
      }
    }
    if (receiptRef && (createdReceipt || Object.keys(patch).length > 0)) {
      const payload = createdReceipt
        ? Object.assign({}, receipt, patch)
        : Object.assign({}, patch);
      if (confirmOnly) {
        if (payload.handed_over_confirmed) payload.handed_over_confirmed_at = admin.firestore.FieldValue.serverTimestamp();
      } else {
        payload.claim_processed_at = admin.firestore.FieldValue.serverTimestamp();
      }
      // Lets a later restock/refund return stock to the campaign it came from.
      if (pooledSources.length > 0) payload.claim_stock_sources = pooledSources;
      tx.set(receiptRef, payload, { merge: true });
    }
    return {
      applied, hadReceipt: !!receipt, trim, wheel: wheelResult,
      legacyWheel: legacyWheel && tracksStock ? { strictBranchStock: strictBranchStock(eventRows) } : null,
    };
  });

  if (result.legacyWheel) {
    // Read before the switch is turned on. No customer data here.
    console.warn(JSON.stringify({
      severity: "WARNING",
      fn: "decrementCampaignPrize",
      event: "legacy_wheel_claim",
      eventId,
      receiptId: receiptId || null,
      uid: actor.uid || null,
      gameType: legacyWheel.gameType,
      strictBranchStock: result.legacyWheel.strictBranchStock,
      role: actor.role || (staff ? "staff" : partner ? "partner" : system ? "system" : "anonymous"),
    }));
  }

  if (decrements.length > 0 && !result.replayed) {
    // TAG-218: how long claims wait on each other at rush hour. No customer data.
    console.log(JSON.stringify({
      severity: "INFO", fn: "decrementCampaignPrize", event: "claim_tx", eventId,
      ms: Date.now() - startedMs, attempts, stockQueue: queue,
    }));
  }

  // A replayed spin was counted the first time.
  if (!result.replayed) await Promise.all(decrements.map((decrement) => recordShards(db, eventId, decrement).catch((err) => {
    console.error("Shard increment failed", err);
  })));

  return {
    ok: true, eventId, receiptId: receiptId || null, applied: result.applied,
    trimmed: !!result.trim, limit: result.trim ? result.trim.limit : null,
    grantedUnits: result.trim ? result.trim.granted : null,
    matchedRewardValue: result.trim ? patch.matched_reward_value : null,
    claimedGifts: result.trim ? (patch.claimed_gifts || null) : null,
    wheelPick: result.wheel || null,
    replayed: result.replayed === true,
  };
}

exports.applyCampaignPrizeClaim = applyCampaignPrizeClaim;

/** Structured log + receipt marker for a failed claim (no secrets). */
async function recordClaimFailure(db, data, uid, err) {
  const code = (err && err.code) || "internal";
  const message = String((err && err.message) || "").slice(0, 500);
  const details = err && err.details && typeof err.details === "object" ? err.details : null;
  console.warn(JSON.stringify({
    severity: "WARNING",
    fn: "decrementCampaignPrize",
    code,
    message,
    reason: details && details.reason ? String(details.reason) : null,
    eventId: String((data && data.eventId) || "").slice(0, 128),
    receiptId: String((data && data.receiptId) || "").slice(0, 200),
    uid: uid || null,
  }));
  const receiptId = String((data && data.receiptId) || "").trim();
  if (!db || !receiptId || receiptId.includes("/") || receiptId.length > 200) return;
  try {
    // update() never creates a missing receipt.
    await db.collection("receipts_transactions").doc(receiptId).update({
      claim_last_error: message,
      claim_last_error_code: code,
      claim_last_error_at: admin.firestore.FieldValue.serverTimestamp(),
    });
  } catch (_) {
    // best effort
  }
}

exports.decrementCampaignPrize = onCall(callableOptions, async (request) => {
  const data = (request && request.data) || {};
  try {
    return await decrementCampaignPrizeImpl(request);
  } catch (err) {
    const isHttps = err instanceof HttpsError;
    // Only touch the receipt once the caller passed auth checks.
    const reason = isHttps && err.details && err.details.reason;
    // An eligibility rejection writes nothing at all, not even the failure marker.
    const authed = isHttps && err.code !== "unauthenticated" && err.code !== "permission-denied" &&
      !(err.message || "").includes("App Check") && !ELIGIBILITY_REASONS.has(reason);
    await recordClaimFailure(authed ? admin.firestore() : null, data,
      request && request.auth ? request.auth.uid : null, err);
    throw err;
  }
});

async function decrementCampaignPrizeImpl(request) {
  assertAppCheck(request);
  assertSignedIn(request);
  refusePeople(request.auth);
  const data = request.data || {};
  const token = request.auth.token || {};
  const role = callerRole(request);
  // TAG-322: a stopped person hands out nothing with a token that is still valid.
  if (role === "partner") await assertActivePerson(admin.firestore(), request.auth, String(token.companySlug || ""));
  return applyCampaignPrizeClaim(admin.firestore(), {
    eventId: data.eventId,
    receiptId: data.receiptId,
    decrements: data.decrements,
    receiptPatch: data.receiptPatch,
    actor: {
      staff: isStaffRole(role),
      partner: role === "partner",
      anonymous: !!(token.firebase && token.firebase.sign_in_provider === "anonymous"),
      system: false,
      allowCreateReceipt: false,
      uid: request.auth.uid,
      role,
      token,
    },
  });
}

// Non-enumerable so index.js Object.assign does not expose it as a function group.
Object.defineProperty(exports, "_testing", {
  value: { NO_BRANCH_STOCK_MESSAGE, normalizePrizeText, claimStarted, recordShards, WHEEL_PICK_SENTINEL, pickWheelPrize, ruleGiftKeys, ruleGiftBook, openRuleSlots, playableChances, wheelLabelOfRow, strictBranchStock, isGeneralPrizeRow, findBestPrizeMatchIndex, resolvePrizeIndexForDecrement, resolveLadderStockRow, ladderRowConflicts, storeCodeFromReceiptNumber, branchIdFromStoreCode, findSharedPoolRow, sharedPoolEnabled, applyCampaignPrizeClaim, receiptUnitLimit,
    piecesPerOffer, claimedUnits, recordClaimFailure, trimDecrementsToLimit, trimPatchToDecrements, planConsumingClaim },
  enumerable: false,
});
