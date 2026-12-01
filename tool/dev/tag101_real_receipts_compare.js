#!/usr/bin/env node
/**
 * TAG-101: compares, on a real sample (tool/dev/tag101_fetch_prod_sample.js),
 * the campaign as it is (inline lists) with the same campaign converted to
 * product sets. All in memory: nothing is written to any Firestore.
 *
 *   node tool/dev/tag101_real_receipts_compare.js <sample.json> <cases.json>
 *
 * Prints the server verdict inline vs set-backed per receipt (must be equal),
 * and writes <cases.json> in the shape of test/fixtures/tag101_set_backed_cases.json
 * for the page comparison:
 *   TAG101_REAL_CASES=<cases.json> flutter test test/tag101_real_receipts_compare_test.dart
 */
"use strict";
const fs = require("node:fs");
const path = require("node:path");
const F = path.join(__dirname, "..", "..", "functions");
const ps = require(path.join(F, "product_set"));
const { evaluateClaimEligibility } = require(path.join(F, "campaign_eligibility"));
const { exclusiveLadderUnits } = require(path.join(F, "exclusive_spend_ladder"));

const VERSION = "psreal01";
const [input, out] = process.argv.slice(2);
if (!input || !out) {
  console.error("Usage: tag101_real_receipts_compare.js <sample.json> <cases.json>");
  process.exit(2);
}
const sample = JSON.parse(fs.readFileSync(input, "utf8"));
const event = sample.event;
const withLists = event.promotionalRules.filter(ps.hasInlineLists);
const { docs } = ps.buildProductSetDocs(withLists, VERSION);
const summaries = {};
for (const r of withLists) summaries[r.id] = Object.assign({ productSetVersion: VERSION }, ps.productSetSummary(r));
const stored = Object.assign({}, event, {
  promotionalRules: event.promotionalRules.map((r) => (ps.hasInlineLists(r) ? ps.compactRule(r, summaries[r.id]) : r)),
});

const lists = [];
const listRef = new Map();
const ref = (list) => {
  if (!Array.isArray(list) || list.length < 50) return list;
  const key = JSON.stringify(list);
  if (!listRef.has(key)) { listRef.set(key, `@${lists.length}`); lists.push(list); }
  return listRef.get(key);
};
const inlineRules = event.promotionalRules.map((r) => Object.assign({}, r, {
  selectedBarcodes: ref(r.selectedBarcodes), selectedProductNames: ref(r.selectedProductNames),
  selectedProductIds: ref(r.selectedProductIds),
}));

const verdict = (ev, receipt) => {
  const e = evaluateClaimEligibility({ event: ev, receipt, nowMs: Date.parse(`${receipt.receipt_date || "2026-11-30"}T12:00:00Z`) || Date.now() });
  return { ok: e.ok, code: e.ok ? null : e.code, units: e.ok ? e.serverUnits : null, ladder: exclusiveLadderUnits(ev, receipt) };
};

let same = 0;
const serverDiffs = [];
const cases = [];
for (const r of sample.receipts) {
  const lines = r.products;
  const receipt = { extracted_products: lines, receipt_date: r.receipt_date, timestamp: Date.now(),
    target_company_total: r.target_company_total };
  const candidates = ps.candidatesFromDocs(docs, VERSION, lines);
  const hydrated = Object.assign({}, stored, {
    promotionalRules: stored.promotionalRules.map((x) => (ps.isSetBacked(x) ? ps.hydrateRuleFromCandidates(x, candidates) : x)),
  });
  const a = verdict(event, receipt);
  const b = verdict(hydrated, receipt);
  if (JSON.stringify(a) === JSON.stringify(b)) same++; else serverDiffs.push({ id: r.id, inline: a, setBacked: b });
  const members = {};
  for (const x of withLists) {
    const h = ps.hydrateRuleFromCandidates(x, candidates);
    members[x.id] = { selectedBarcodes: h.selectedBarcodes, selectedProductNames: h.selectedProductNames };
  }
  cases.push({
    name: r.id, stored: { status: r.status, chances_earned: r.chances_earned, matched_rule_id: r.matched_rule_id },
    server: a,
    allowMultipleChances: event.allowMultipleChances === true,
    spendLadderMode: event.spendLadderMode || "exclusive",
    summaries, members,
    receipt: lines.map((l) => ({ name: String(l.name || ""), price: Number(l.price) || 0, quantity: Number(l.quantity) || 1,
      isTargetCompany: l.isTargetCompany === true, barcode: String(l.barcode || "") })),
  });
}
fs.writeFileSync(out, JSON.stringify({ lists, inlineRules, cases }));
console.log(JSON.stringify({
  receipts: sample.receipts.length,
  rulesConverted: withLists.length,
  productDocs: docs.size,
  serverSame: same,
  serverDiffs,
}, null, 1));
