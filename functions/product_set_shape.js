"use strict";

/**
 * TAG-101: the shape helpers every rule reader needs, with no dependencies
 * (consuming_spend_ladder / campaign_eligibility / exclusive_spend_ladder
 * import this, product_set.js imports them).
 *
 * A product-set rule carries productSetVersion and its summary, and no
 * selectedBarcodes / selectedProductNames on the campaign doc. On the claim
 * path it is hydrated with the candidates of the receipt's own lines only,
 * so anything that counts or groups the whole list reads the summary.
 */
const trimList = (list) =>
  (Array.isArray(list) ? list : []).map((v) => String(v == null ? "" : v).trim()).filter(Boolean);

const isProductSetRule = (rule) =>
  !!rule && rule.productSetVersion != null && String(rule.productSetVersion) !== "";

const hasInlineLists = (rule) => !!rule && (trimList(rule.selectedBarcodes).length > 0 ||
  trimList(rule.selectedProductNames).length > 0 || trimList(rule.selectedProductIds).length > 0);

/** Barcode count of a rule in either shape (summary for a product-set rule). */
function scopeBarcodeCount(rule) {
  if (!rule) return 0;
  if (isProductSetRule(rule)) return Number(rule.productSetBarcodeCount) || 0;
  return trimList(rule.selectedBarcodes).length;
}

/** Whether the rule lists items (barcodes or names), in either shape. */
function ruleHasItemList(rule) {
  if (!rule) return false;
  if (isProductSetRule(rule)) return rule.hasItemScope === true;
  return trimList(rule.selectedBarcodes).length > 0 || trimList(rule.selectedProductNames).length > 0;
}

module.exports = { trimList, isProductSetRule, hasInlineLists, scopeBarcodeCount, ruleHasItemList };
