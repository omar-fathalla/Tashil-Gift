#!/usr/bin/env node
/**
 * TAG-101: READ-ONLY sample of one campaign from production for the
 * inline vs set-backed comparison. It reads the campaign's rules and the
 * product lines of its latest receipts, and writes them to a local JSON file
 * outside the repo. No customer field is read (Firestore select()), and this
 * script has no write call at all.
 *
 * TAG-306: also the input of tool/scan_server/replay.js, so it takes how each
 * line was filled, the branch, and the names and barcodes the scan matches on
 * (the company's catalog, and the product set of a large campaign).
 *
 *   node tool/dev/tag101_fetch_prod_sample.js <project> <eventId> <out.json> [limit=300]
 *
 * Needs Application Default Credentials that can read <project>.
 */
"use strict";
const fs = require("node:fs");
const path = require("node:path");
const { createRequire } = require("node:module");
const fnRequire = createRequire(path.join(__dirname, "..", "..", "functions", "package.json"));

const RECEIPT_FIELDS = ["extracted_products", "status", "receipt_date", "chances_earned", "matched_rule_id",
  "target_company_total", "campaignId", "receipt_number", "branch_id", "chances_cancelled_no_stock"];
const LINE_FIELDS = ["name", "barcode", "price", "quantity", "isTargetCompany", "originalPrice",
  "barcodeSource", "barcodeRead", "nameRead"];
const PRODUCT_FIELDS = ["productName", "barcode", "companySlug"];

async function main() {
  const [project, eventId, out, limitArg] = process.argv.slice(2);
  if (!project || !eventId || !out) {
    console.error("Usage: tag101_fetch_prod_sample.js <project> <eventId> <out.json> [limit]");
    process.exit(2);
  }
  if (!path.relative(path.join(__dirname, "..", ".."), path.resolve(out)).startsWith("..")) {
    throw new Error("The sample stays outside the repo");
  }
  const limit = Math.min(Number(limitArg) || 300, 2000);
  const { initializeApp } = fnRequire("firebase-admin/app");
  const { getFirestore } = fnRequire("firebase-admin/firestore");
  const db = getFirestore(initializeApp({ projectId: project }, "tag101-read"));

  const ev = await db.collection("events").doc(eventId).get();
  if (!ev.exists) throw new Error(`events/${eventId} not found`);
  const e = ev.data();
  const { catalogSlugs } = fnRequire("./receipt_catalog");
  const { isSetBacked, setVersionOf } = fnRequire("./product_set");
  const event = {
    promotionalRules: e.promotionalRules || [],
    allowMultipleChances: e.allowMultipleChances === true,
    maxChancesPerReceipt: e.maxChancesPerReceipt,
    spendLadderMode: e.spendLadderMode || "exclusive",
    multiplierBasis: e.multiplierBasis,
    minimumSpend: e.minimumSpend,
    requiredProducts: Array.isArray(e.requiredProducts) ? e.requiredProducts : [],
    companySlug: e.companySlug || "",
    targetCompany: e.targetCompany || "",
    customPrompt: e.customPrompt || "",
    isActive: true,
  };
  const slugs = catalogSlugs(event.companySlug);
  const products = slugs.length ? await db.collection("company_products").where("companySlug", "in", slugs).select(...PRODUCT_FIELDS).get() : { docs: [] };
  const catalog = products.docs.map((d) => ({ ...d.data(), id: d.id }));
  const versions = [...new Set(event.promotionalRules.filter(isSetBacked).map(setVersionOf))];
  const set = versions.length ? await ev.ref.collection("products").where("setVersion", "in", versions).get() : { docs: [] };
  const productSet = set.docs.map((d) => ({ id: d.id, data: d.data() }));
  const snap = await db.collection("receipts_transactions")
    .where("campaignId", "==", eventId)
    .orderBy("timestamp", "desc")
    .limit(limit)
    .select(...RECEIPT_FIELDS)
    .get();
  const receipts = snap.docs.map((d) => {
    const r = d.data();
    return {
      id: d.id,
      receipt_number: r.receipt_number || "",
      branch_id: r.branch_id || "",
      chances_cancelled_no_stock: r.chances_cancelled_no_stock ?? null,
      status: r.status || "",
      receipt_date: r.receipt_date || "",
      chances_earned: r.chances_earned ?? null,
      matched_rule_id: r.matched_rule_id || "",
      target_company_total: r.target_company_total ?? null,
      products: (Array.isArray(r.extracted_products) ? r.extracted_products : []).map((l) => {
        const o = {};
        for (const f of LINE_FIELDS) if (l && l[f] !== undefined) o[f] = l[f];
        return o;
      }),
    };
  }).filter((r) => r.products.length);
  fs.writeFileSync(out, JSON.stringify({ project, eventId, fetchedAt: new Date().toISOString(), event, catalog, productSet, receipts }), { mode: 0o600 });
  console.log(`${receipts.length} receipts with lines, ${event.promotionalRules.length} rules -> ${out}`);
}
main().catch((err) => { console.error(err.message || err); process.exit(1); });
