#!/usr/bin/env node
/**
 * TAG-101: converts ONE campaign's listed rules to product-set rules, on
 * tashil-gift-dev or a demo-* emulator only (same guard as the dev seed:
 * tool/seed_dev_lib.js resolveSeedTarget; production is always refused).
 *
 *   node tool/dev/campaign_product_set.js --project demo-tashil --event <id> --dry-run
 *   node tool/dev/campaign_product_set.js --project tashil-gift-dev --confirm tashil-gift-dev \
 *     --event <id> --ack-client-gate
 *
 * --dry-run (always run it first) prints, per rule, the two set equalities
 * (set(norm(selectedProductNames)) before == set(normName) after, and
 * set(trim(selectedBarcodes)) before == set(barcode) after) with the
 * differing elements, and the doc counts. Any difference stops a conversion.
 *
 * A real run writes the version (functions/product_set_callables.writeVersion:
 * incomplete meta, docs, complete meta), then the campaign's rules with the
 * summaries and the productSetRuleIds marker in one transaction that checks
 * the meta. --ack-client-gate is required: the pre-conversion gate in
 * docs/plans/TAG-99/README.md (a hydrate-capable app published, and zero use
 * of older clients for the interval Mohamed agreed) is a human decision; the
 * server additionally refuses claims / edits from clients without the
 * productSets capability on converted campaigns.
 */
const path = require("node:path");
const { resolveSeedTarget, argValue, SeedRefused } = require("../seed_dev_lib");

const FUNCTIONS = path.join(__dirname, "..", "..", "functions");
const ps = require(path.join(FUNCTIONS, "product_set"));

function plan(event) {
  const rules = (Array.isArray(event.promotionalRules) ? event.promotionalRules : []).filter(ps.hasInlineLists);
  const preview = ps.buildProductSetDocs(rules, "psdryrun000000");
  const reports = rules.map((r) => ps.setEqualityReport(r, preview.docs));
  return { rules, reports, docCount: preview.docs.size };
}

async function main(argv = process.argv.slice(2), env = process.env) {
  const target = resolveSeedTarget({ argv, env });
  const eventId = String(argValue(argv, "--event") || "").trim();
  if (!eventId) throw new SeedRefused("Missing --event <campaignId>.");
  const admin = require(path.join(FUNCTIONS, "node_modules", "firebase-admin"));
  admin.initializeApp({ projectId: target.projectId });
  const db = admin.firestore();
  const ref = db.collection("events").doc(eventId);
  const snap = await ref.get();
  if (!snap.exists) throw new SeedRefused(`Campaign ${eventId} not found on ${target.projectId}.`);
  const event = snap.data() || {};
  if ((event.promotionalRules || []).some(ps.isProductSetRule)) throw new SeedRefused("Campaign already has product-set rules.");
  const p = plan(event);
  console.log(JSON.stringify({ project: target.projectId, eventId, dryRun: target.dryRun, docs: p.docCount, reports: p.reports }, null, 2));
  if (!p.rules.length) throw new SeedRefused("No rule lists products; nothing to convert.");
  if (p.reports.some((r) => !r.ok)) throw new SeedRefused("Set equality failed; not converting.");
  if (target.dryRun) return { dryRun: true };
  if (!argv.includes("--ack-client-gate")) {
    throw new SeedRefused("Add --ack-client-gate after confirming the pre-conversion client gate (docs/plans/TAG-99/README.md).");
  }
  const { writeVersion } = require(path.join(FUNCTIONS, "product_set_callables"));
  const res = await writeVersion(db, eventId, p.rules.map((r) => ({
    id: String(r.id), selectedBarcodes: r.selectedBarcodes || [], selectedProductNames: r.selectedProductNames || [] })),
  "tool/dev/campaign_product_set", Date.now());
  await db.runTransaction(async (tx) => {
    const cur = (await tx.get(ref)).data() || {};
    const meta = await ps.readMeta(db, eventId, res.productSetVersion, { tx });
    const rules = (cur.promotionalRules || []).map((r) => {
      if (!ps.hasInlineLists(r)) return r;
      const out = Object.assign({}, r, meta.rules[String(r.id)], { productSetVersion: res.productSetVersion });
      ps.assertMetaMatches(out, meta);
      delete out.selectedBarcodes;
      delete out.selectedProductNames;
      delete out.selectedProductIds;
      return out;
    });
    tx.update(ref, {
      promotionalRules: rules,
      productSetRuleIds: rules.filter(ps.isProductSetRule).map((r) => String(r.id)).sort(),
    });
  });
  console.log(JSON.stringify({ converted: true, productSetVersion: res.productSetVersion, written: res.written }));
  return res;
}

if (require.main === module) {
  main().catch((e) => {
    console.error(e instanceof SeedRefused ? e.message : e);
    process.exit(1);
  });
}

module.exports = { plan, main };
