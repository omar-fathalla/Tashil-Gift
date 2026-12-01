#!/usr/bin/env node
/**
 * TAG-101 (TAG-99 phase 2): move a campaign's rule product lists into
 * events/{id}/products on tashil-gift-dev or a demo-* emulator project.
 * Never production: any other project id is refused, and so are credentials
 * of another project.
 *
 *   node tool/dev/campaign_product_set.js <project> <eventId> [--apply]
 *
 * Without --apply (dry run) it only prints, per rule, the counts and the two
 * set equalities the plan requires (names before = name docs after, barcodes
 * before = barcode docs after) and the stored rule size; nothing is written.
 * With --apply it writes a new version (meta doc last), then swaps the rules
 * to the compact summary in a transaction that refuses when the rules changed
 * meanwhile, then deletes the versions no longer referenced.
 *
 * --lists <file.json>: {"<ruleId>": {"selectedBarcodes": [...], "selectedProductNames": [...]}}
 * gives the lists for rules that are too large to store inline (a 50,000
 * product rule cannot be saved on the campaign doc at all). Those rules'
 * stored lists, if any, are replaced by the file's.
 *
 * Emulator: FIRESTORE_EMULATOR_HOST=127.0.0.1:8080 node ... demo-tashil <id> --apply
 * Dev:      GOOGLE_APPLICATION_CREDENTIALS=<dev key> node ... tashil-gift-dev <id>
 */
"use strict";

const fs = require("node:fs");
const path = require("node:path");
const { createRequire } = require("node:module");

const DEV_PROJECT = "tashil-gift-dev";
const fnRequire = createRequire(path.join(__dirname, "..", "..", "functions", "package.json"));
const ps = require(path.join(__dirname, "..", "..", "functions", "product_set.js"));

function allowedProject(project) {
  return project === DEV_PROJECT || /^demo-[a-z0-9-]+$/.test(project || "");
}

async function main() {
  const [project, eventId] = process.argv.slice(2);
  const apply = process.argv.includes("--apply");
  if (!allowedProject(project) || !eventId) {
    console.error("Usage: campaign_product_set.js <tashil-gift-dev|demo-*> <eventId> [--apply]");
    process.exit(2);
  }
  if (project.startsWith("demo-") && !process.env.FIRESTORE_EMULATOR_HOST) {
    console.error("Refusing: a demo-* project needs FIRESTORE_EMULATOR_HOST.");
    process.exit(2);
  }
  if (project === DEV_PROJECT && !process.env.FIRESTORE_EMULATOR_HOST) {
    const keyFile = process.env.GOOGLE_APPLICATION_CREDENTIALS || "";
    const keyProject = keyFile ? JSON.parse(fs.readFileSync(keyFile, "utf8")).project_id : "";
    if (keyProject && keyProject !== DEV_PROJECT) {
      console.error(`Refusing: the credentials belong to '${keyProject}', not ${DEV_PROJECT}.`);
      process.exit(2);
    }
  }
  const { initializeApp } = fnRequire("firebase-admin/app");
  const { getFirestore } = fnRequire("firebase-admin/firestore");
  const db = getFirestore(initializeApp({ projectId: project }, "campaign-product-set"));

  const ref = db.collection("events").doc(eventId);
  const snap = await ref.get();
  if (!snap.exists) throw new Error(`events/${eventId} not found on ${project}`);
  const event = snap.data() || {};
  let rules = Array.isArray(event.promotionalRules) ? event.promotionalRules : [];
  const listsAt = process.argv.indexOf("--lists");
  if (listsAt > 0) {
    const lists = JSON.parse(fs.readFileSync(process.argv[listsAt + 1], "utf8"));
    rules = rules.map((r) => {
      const l = r && lists[String(r.id)];
      if (!l) return r;
      const out = Object.assign({}, r, { selectedBarcodes: l.selectedBarcodes || [], selectedProductNames: l.selectedProductNames || [] });
      for (const f of ps.SUMMARY_FIELDS) delete out[f];
      delete out.selectedProductIds;
      return out;
    });
  }
  const toMove = rules.filter((r) => r && !ps.isSetBacked(r) && ps.hasInlineLists(r));
  const bytesBefore = Buffer.byteLength(JSON.stringify(rules), "utf8");
  console.log(`${project} events/${eventId}: ${rules.length} rules, ${toMove.length} with inline lists, rules ~${bytesBefore} bytes`);
  if (!toMove.length) {
    console.log("Nothing to move.");
    return;
  }
  if (rules.some(ps.isSetBacked)) {
    throw new Error("Some rules are already set-backed and others are not: fix the campaign in the editor first.");
  }

  const preview = ps.buildProductSetDocs(toMove, "dryrun");
  let ok = true;
  for (const rule of toMove) {
    const r = ps.setEqualityReport(rule, preview.docs);
    ok = ok && r.ok;
    console.log(`  rule ${r.ruleId}: names ${r.names.before}->${r.names.after}, barcodes ${r.barcodes.before}->${r.barcodes.after}` +
      (r.ok ? "  OK" : `  MISMATCH ${JSON.stringify({ names: r.names, barcodes: r.barcodes })}`));
  }
  const compact = rules.map((r) => (toMove.includes(r) ? ps.compactRule(r, Object.assign({ productSetVersion: "dryrun" }, ps.productSetSummary(r))) : r));
  console.log(`  ${preview.docs.size} product docs; rules after ~${Buffer.byteLength(JSON.stringify(compact), "utf8")} bytes`);
  if (!ok) throw new Error("Set equality failed: nothing written.");
  if (!apply) {
    console.log("Dry run only. Add --apply to write.");
    return;
  }

  const started = Date.now();
  const written = await ps.writeProductSetVersion(db, eventId, toMove);
  console.log(`  wrote version ${written.setVersion}: ${written.docCount} docs in ${Date.now() - started} ms`);
  const before = JSON.stringify(event.promotionalRules || []);
  await db.runTransaction(async (tx) => {
    const cur = await tx.get(ref);
    if (JSON.stringify((cur.data() || {}).promotionalRules || []) !== before) {
      throw new Error("The rules changed while converting; run again.");
    }
    tx.update(ref, {
      promotionalRules: rules.map((r) => (toMove.includes(r) ? ps.compactRule(r, written.summaries[String(r.id)]) : r)),
    });
  });
  const deleted = await ps.pruneProductSetVersions(db, eventId, [written.setVersion]);
  console.log(`  campaign now reads version ${written.setVersion}; pruned ${deleted} old docs. Done in ${Date.now() - started} ms.`);
}

main().catch((e) => {
  console.error(e.message || e);
  process.exit(1);
});
