"use strict";

/**
 * TAG-128: a spend rule that covers "every product of the company except the
 * items of other rules" (e.g. the Unilever ladder: any Unilever product except
 * the special offer's own items).
 *
 *   productScope: { type: "all_company_except", excludeRuleIds: ["rule_1"], brandWords: ["Lux", ...] }
 *
 * Mirrors ProductScope in lib/features/admin/domain/event_model.dart and
 * PromotionalRuleMatcher.productScopeMember in ai_receipt_service.dart.
 *
 * When a rule has a productScope it decides the rule's membership everywhere,
 * before listOnlyMatching, barcodeScoped or the rule's own lists. The rule's
 * other fields (lists, matchBrandWords) are kept only for app versions that do
 * not know the field. A campaign with no productScope runs no new path.
 */

const { barcodePrefixVariant, norm } = require("./consuming_spend_ladder");
const { hasWords } = require("./known_brands");

const ALL_COMPANY_EXCEPT = "all_company_except";

function nonEmpty(list) {
  return (Array.isArray(list) ? list : []).map((v) => String(v == null ? "" : v).trim()).filter(Boolean);
}

/** The rule's productScope when it is a usable all_company_except scope, else null. */
function productScopeOf(rule) {
  const scope = rule && rule.productScope;
  if (!scope || typeof scope !== "object" || scope.type !== ALL_COMPANY_EXCEPT) return null;
  return {
    type: ALL_COMPANY_EXCEPT,
    excludeRuleIds: [...new Set(nonEmpty(scope.excludeRuleIds))].sort(),
    brandWords: nonEmpty(scope.brandWords),
  };
}

/** Any rule carrying a productScope field at all (even a malformed one). */
function hasProductScope(rule) {
  return !!(rule && rule.productScope && typeof rule.productScope === "object");
}

/** Ladder pool key of a productScope rule: rules excluding the same set share one ladder. */
function productScopeKey(rule) {
  const scope = productScopeOf(rule);
  return scope ? `scope:${scope.type}:${scope.excludeRuleIds.join(",")}` : "";
}

/**
 * TAG-128 (Mohamed, 7 Dec): a carton of an excluded rule's item belongs to
 * that rule. A 14-digit GTIN carries the item's EAN-13 without its check
 * digit in digits 2-13, so those 12 digits are compared with the first 12
 * digits of the 13-digit code. Used on the exclusion lists only.
 */
function gtin14CartonMatch(a, b) {
  const x = String(a || "").trim();
  const y = String(b || "").trim();
  if (!/^\d+$/.test(x) || !/^\d+$/.test(y)) return false;
  const [carton, unit] = x.length === 14 ? [x, y] : [y, x];
  if (carton.length !== 14 || unit.length !== 13) return false;
  return carton.slice(1, 13) === unit.slice(0, 12);
}

/**
 * The line is one of the rule's own listed items: same barcode (or the
 * 12/13-digit variant, or a 14-digit carton of it), else the exact catalog
 * name. Brand words never count here: "the special offer's items" are its list.
 */
function listedItem(line, rule) {
  const barcode = String((line && line.barcode) || "").trim();
  const barcodes = nonEmpty(rule && rule.selectedBarcodes);
  if (barcode && barcodes.some((b) => b === barcode || barcodePrefixVariant(barcode, b) || gtin14CartonMatch(barcode, b))) {
    return true;
  }
  const name = norm(line && line.name);
  return !!name && nonEmpty(rule && rule.selectedProductNames).some((sel) => norm(sel) === name);
}

/** Own list only (no carton): the rule's explicit list member. */
function ownListMember(line, rule) {
  const barcode = String((line && line.barcode) || "").trim();
  const barcodes = nonEmpty(rule && rule.selectedBarcodes);
  if (barcode && barcodes.some((b) => b === barcode || barcodePrefixVariant(barcode, b))) return true;
  const name = norm(line && line.name);
  return !!name && nonEmpty(rule && rule.selectedProductNames).some((sel) => norm(sel) === name);
}

/**
 * Whether [line] counts for the productScope rule [rule] of [rules].
 * [outsideBrand] (line name) => true when the name names a brand the
 * campaign does not cover (server: namesBrandOutsideCampaign on scope texts).
 * Fails closed: an excluded rule that is missing means no line counts.
 */
function productScopeMember(line, rule, rules, outsideBrand) {
  const scope = productScopeOf(rule);
  if (!scope || !line || typeof line !== "object") return false;
  const all = Array.isArray(rules) ? rules.filter(Boolean) : [];
  const excluded = [];
  for (const id of scope.excludeRuleIds) {
    const other = all.find((r) => String(r.id || "") === id);
    if (!other || other === rule) return false;
    excluded.push(other);
  }
  if (!excluded.length) return false;
  const named = /[\p{L}\p{N}]/u.test(norm(line.name));
  const inScope = ownListMember(line, rule) ||
    (line.isTargetCompany === true && named && !(outsideBrand && outsideBrand(line.name)));
  if (!inScope) return false;
  return !excluded.some((other) => listedItem(line, other));
}

/**
 * TAG-159 (Mohamed, 20 Dec: «الأول الباركود، وبعده الاسم، والبراند حالة تالتة
 * بس»): a spend rule may carry
 *
 *   brandFallback: { brandWords: ["ادكو", "ديفا", "فيبا", ...] }
 *
 * next to its own list (inline or set-backed). The list decides first
 * (barcode, then exact name); only a line the list does not take counts by
 * brand: a company line (isTargetCompany) whose name holds one of the brand
 * words as whole words after norm (hasWords, never a substring) and names no
 * brand the campaign does not cover. App versions that do not know the field
 * keep judging by the list alone, exactly as before. Mirrors
 * PromotionalRuleMatcher.brandFallbackMember in ai_receipt_service.dart.
 */
function brandFallbackOf(rule) {
  const fallback = rule && rule.brandFallback;
  if (!fallback || typeof fallback !== "object") return null;
  const brandWords = [...new Set(nonEmpty(fallback.brandWords).map(norm).filter(Boolean))];
  return brandWords.length ? { brandWords } : null;
}

/** Any rule carrying a brandFallback field at all (even a malformed one). */
function hasBrandFallback(rule) {
  return !!(rule && rule.brandFallback && typeof rule.brandFallback === "object");
}

/** The line counts for [rule] by its brand fallback (step 3 only). */
function brandFallbackMember(line, rule, outsideBrand) {
  const fallback = brandFallbackOf(rule);
  if (!fallback || !line || typeof line !== "object" || line.isTargetCompany !== true) return false;
  const name = norm(line.name);
  if (!name || !fallback.brandWords.some((word) => hasWords(name, word))) return false;
  return !(outsideBrand && outsideBrand(line.name));
}

module.exports = {
  ALL_COMPANY_EXCEPT,
  brandFallbackOf,
  hasBrandFallback,
  brandFallbackMember,
  productScopeOf,
  hasProductScope,
  productScopeKey,
  productScopeMember,
  gtin14CartonMatch,
  listedItem,
};
