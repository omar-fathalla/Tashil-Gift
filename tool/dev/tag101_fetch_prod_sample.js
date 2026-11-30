#!/usr/bin/env node
/**
 * TAG-101: READ-ONLY sample of one campaign from production for the
 * inline vs set-backed comparison. It reads the campaign's rules and the
 * product lines of its latest receipts, and writes them to a local JSON file
 * outside the repo. No customer field is read (Firestore select()), and this
 * script has no write call at all.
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
  "target_company_total", "campaignId"];
const LINE_FIELDS = ["name", "barcode", "price", "quantity", "isTargetCompany", "originalPrice"];

async function main() {
  const [project, eventId, out, limitArg] = process.argv.slice(2);
  if (!project || !eventId || !out) {
    console.error("Usage: tag101_fetch_prod_sample.js <project> <eventId> <out.json> [limit]");
    process.exit(2);
  }
  const limit = Math.min(Number(limitArg) || 300, 2000);
  const { initializeApp } = fnRequire("firebase-admin/app");
  const { getFirestore } = fnRequire("firebase-admin/firestore");
  const db = getFirestore(initializeApp({ projectId: project }, "tag101-read"));

  const ev = await db.collection("events").doc(eventId).get();
  if (!ev.exists) throw new Error(`events/${eventId} not found`);
  const e = ev.data();
  const event = {
    promotionalRules: e.promotionalRules || [],
    allowMultipleChances: e.allowMultipleChances === true,
    maxChancesPerReceipt: e.maxChancesPerReceipt,
    spendLadderMode: e.spendLadderMode || "exclusive",
    multiplierBasis: e.multiplierBasis,
    minimumSpend: e.minimumSpend,
    requiredProducts: Array.isArray(e.requiredProducts) ? e.requiredProducts : [],
    isActive: true,
  };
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
  fs.writeFileSync(out, JSON.stringify({ project, eventId, fetchedAt: new Date().toISOString(), event, receipts }));
  console.log(`${receipts.length} receipts with lines, ${event.promotionalRules.length} rules -> ${out}`);
}
main().catch((err) => { console.error(err.message || err); process.exit(1); });
