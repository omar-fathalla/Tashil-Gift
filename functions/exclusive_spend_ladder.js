"use strict";

const { explicitMember, listOnlyMatching } = require("./consuming_spend_ladder");
const {
  brandFallbackMember, hasBrandFallback, hasProductScope, productScopeKey, productScopeMember,
} = require("./product_scope");

/**
 * Server bound for exclusive spend ladders (spendLadderMode unset/"exclusive").
 * Mirrors PromotionalRuleMatcher in lib/core/services/ai_receipt_service.dart:
 * rules sharing one barcode set form a ladder; the receipt gets the highest
 * tier it reaches (multiplied only for the top tier when Smart Multipliers is
 * ON). The spend left after that tier's threshold buys the highest strictly
 * lower tier it reaches, once, whether or not Smart Multipliers is on. With
 * it off the top tier counts once, so a ladder is at most two offers.
 *
 * Membership is a barcode/name/brand match OR the stored company flag, and the
 * line is the gross line the client uses, so the bound is never below a count
 * the client could legitimately compute. It only stops chances_earned from
 * exceeding what the stored lines can pay for.
 *
 * Returns null (no opinion) unless every rule is a non-combo spend rule with a
 * barcode set, because only then is the client grouping reproducible here.
 */
function isExclusiveSpendRule(rule) {
  return !!rule && rule.conditionType !== "by_quantity" && Number(rule.minSpend) > 0;
}

function barcodeKey(rule) {
  // TAG-128: productScope decides the pool before any list: the rules that
  // exclude the same rules (Unilever 200 / 400 / 700) form one ladder.
  if (hasProductScope(rule)) return productScopeKey(rule);
  // TAG-101: set-backed rule (lists hydrated per receipt): the summary hash.
  if (typeof rule.productSetVersion === "string" && rule.productSetVersion) {
    return Number(rule.productSetBarcodeCount) > 0 && rule.productSetHash ? `#${rule.productSetHash}` : "";
  }
  const codes = (Array.isArray(rule.selectedBarcodes) ? rule.selectedBarcodes : [])
    .map((code) => String(code).trim())
    .filter(Boolean);
  return codes.length ? [...new Set(codes)].sort().join(",") : "";
}

function isCombo(rule) {
  const brands = Array.isArray(rule.requiredBrands) ? rule.requiredBrands : [];
  return rule.conditionType === "combo_spend" || (rule.matchMode === "AND" && brands.length > 1);
}

function grossLine(product) {
  const rawQty = Number(product && product.quantity);
  const price = Number(product && product.price) || 0;
  const total = price * (Number.isFinite(rawQty) ? rawQty : 0);
  if (total > 0) return total;
  const qty = rawQty > 0 ? rawQty : 1;
  const unit = price > 0 ? price : (Number(product && product.originalPrice) || 0);
  return unit * qty;
}

function tolerance(rule) {
  return Number(rule.discountTolerance) || 0;
}

function reaches(rule, spend) {
  const min = Number(rule.minSpend);
  const effective = Math.max(0, min - tolerance(rule));
  return effective > 0 && spend >= effective;
}

function withinMax(rule, spend) {
  const min = Number(rule.minSpend);
  const max = rule.maxSpend == null ? null : Number(rule.maxSpend);
  if (max == null || !Number.isFinite(max) || max <= 0 || max <= min) return true;
  return spend <= max + tolerance(rule);
}

/**
 * TAG-183: the rule behind every chance of one ladder, highest tier first:
 * the reached tier (once per multiple), then the lower tier the remainder
 * buys. 1200 EGP on 1000/200 tiers gives [1000, 200].
 */
function poolSlots(tiers, spend, allowMultiple) {
  const ladder = tiers.length > 1;
  for (let i = 0; i < tiers.length; i++) {
    const rule = tiers[i];
    const top = i === 0;
    if (!reaches(rule, spend) || (!top && !withinMax(rule, spend))) continue;
    const min = Number(rule.minSpend);
    let count = 1;
    if (top && allowMultiple) {
      count = Math.max(1, Math.floor((spend + Math.max(0, tolerance(rule))) / min));
    }
    const slots = Array(count).fill(rule);
    if (!ladder) return slots;
    const remainder = Math.max(0, spend - min * count);
    const lower = tiers.slice(i + 1).find((r) => Number(r.minSpend) < min && reaches(r, remainder));
    return lower ? slots.concat([lower]) : slots;
  }
  return [];
}

function poolUnits(tiers, spend, allowMultiple) {
  return poolSlots(tiers, spend, allowMultiple).length;
}

function exclusiveLadderUnits(event, receipt, outsideBrand) {
  const slots = exclusiveLadderSlots(event, receipt, outsideBrand);
  return slots ? slots.length : null;
}

/**
 * The ladders of this receipt: the tiers of each one, highest first, and the
 * spend they are counted on. Null as in exclusiveLadderUnits.
 */
function ladderPools(event, receipt, outsideBrand) {
  if (!event || event.spendLadderMode === "consuming") return null;
  const rules = Array.isArray(event.promotionalRules) ? event.promotionalRules : [];
  if (!rules.length) return null;
  if (!rules.every((rule) => isExclusiveSpendRule(rule) && !isCombo(rule) && barcodeKey(rule))) return null;
  const products = receipt && receipt.extracted_products;
  if (!Array.isArray(products) || products.length === 0) return null;

  const pools = new Map();
  for (const rule of rules) {
    const key = barcodeKey(rule);
    if (!pools.has(key)) pools.set(key, []);
    pools.get(key).push(rule);
  }
  const companyTotal = Number(receipt.target_company_total);
  // TAG-128/TAG-159: a productScope or brand-fallback rule needs the campaign's brand check; loaded
  // lazily (campaign_eligibility requires this module).
  let brandCheck = outsideBrand;
  if (!brandCheck && rules.some((rule) => hasProductScope(rule) || hasBrandFallback(rule))) {
    const { scopeOf } = require("./campaign_eligibility");
    const { namesBrandOutsideCampaign } = require("./known_brands");
    const texts = scopeOf(event).texts;
    brandCheck = (name) => namesBrandOutsideCampaign(name, texts);
  }
  const out = [];
  for (const tiers of pools.values()) {
    tiers.sort((a, b) => Number(b.minSpend) - Number(a.minSpend));
    let spend = 0;
    for (const product of products) {
      if (!product || typeof product !== "object") continue;
      // TAG-102: the company flag does not stand in for a list-only tier.
      const member = tiers.some((rule) => (hasProductScope(rule)
        ? productScopeMember(product, rule, rules, brandCheck)
        : explicitMember(product, rule) ||
          brandFallbackMember(product, rule, brandCheck) || // TAG-159: brand as the third step
          (product.isTargetCompany === true && !listOnlyMatching(rule))));
      if (member) spend += grossLine(product);
    }
    if (Number.isFinite(companyTotal) && companyTotal > 0 && spend > companyTotal) spend = companyTotal;
    out.push({ tiers, spend });
  }
  return out;
}

/** TAG-183: the rule behind every chance, or null (see exclusiveLadderUnits). */
function exclusiveLadderSlots(event, receipt, outsideBrand) {
  const pools = ladderPools(event, receipt, outsideBrand);
  if (!pools) return null;
  const allowMultiple = event.allowMultipleChances === true;
  return pools.flatMap(({ tiers, spend }) => poolSlots(tiers, spend, allowMultiple));
}

module.exports = { ladderPools, exclusiveLadderUnits, exclusiveLadderSlots, poolUnits, grossLine, reaches, withinMax };
