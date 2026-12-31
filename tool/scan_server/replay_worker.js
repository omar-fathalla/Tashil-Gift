/**
 * TAG-306: one version's answers, in a process of its own.
 *   node replay_worker.js <functions dir of that version> <input.json> <output.json>
 */
"use strict";
const crypto = require("node:crypto");
const fs = require("node:fs");
const path = require("node:path");
const { sampleDb, sampleDocs } = require("./sample_db");

async function main([dir, input, output]) {
  const load = (name) => require(path.join(path.resolve(dir), name));
  const { rulesFor, catalogFor } = load("scan_compare");
  const { unitsOf } = load("receipt_recount");
  const { setLookupLines } = load("campaign_product_set");
  const { hydrateEventProductSets } = load("product_set");
  if (!rulesFor || !catalogFor || !unitsOf) throw new Error("This version is older than the replay (TAG-306)");

  const { sample, switches, receipts } = JSON.parse(fs.readFileSync(input, "utf8"));
  const { eventId } = sample;
  const docs = sampleDocs(sample, switches);
  const db = sampleDb(docs);
  // TAG-308: the claim gets the campaign as it is stored, the scan with the
  // company's spellings already in its rules (scan_receipt.js).
  const stored = docs[`events/${eventId}`];
  const event = stored.companySpellings ? await load("company_spellings").withCompanySpellings(db, stored) : stored;
  const scan = rulesFor(db);
  const campaign = {
    eventId,
    rules: event.promotionalRules,
    allowMultipleChances: event.allowMultipleChances === true,
    maxChancesPerReceipt: Number(event.maxChancesPerReceipt) || 0,
    spendLadderMode: event.spendLadderMode,
    setLookupLines: await setLookupLines(db),
  };

  const answers = [];
  for (const r of receipts) {
    const { catalog, vocabulary } = await catalogFor(db, scan, event, r.lines);
    const page = await scan.judgeReceipt({ ...campaign, lines: r.lines, catalog, vocabulary });
    // The page shows its own count, and the claim pays its own: a customer
    // gets the smaller one. The total is left out: it was read, not judged.
    const claimEvent = await hydrateEventProductSets(db, eventId, stored, page.lines);
    const claim = page.chances > 0
      ? unitsOf(claimEvent, { extracted_products: page.lines, receipt_date: r.date }, Date.now()) : 0;
    answers.push({
      chances: claim == null ? page.chances : Math.min(page.chances, claim),
      page: page.chances,
      claim,
      rules: page.rules,
      lines: page.lines.map((l) => ({ barcode: l.barcode || "", source: l.barcodeSource || "" })),
    });
  }
  const instructions = scan.buildInstructions({ imageCount: 1, campaign: event });
  fs.writeFileSync(output, JSON.stringify({
    version: scan.version,
    instructions: crypto.createHash("sha256").update(instructions).digest("hex").slice(0, 12),
    answers,
  }));
}

main(process.argv.slice(2)).catch((e) => { console.error(e.stack || e); process.exit(1); });
