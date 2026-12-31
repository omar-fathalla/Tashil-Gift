#!/usr/bin/env node
/**
 * TAG-308: the company's list of item name spellings and the switch of one
 * campaign. Without --apply, --on or --off nothing is written.
 *
 *   # what the campaign's rules hold, and what copying them to the list would add
 *   node scripts/company_spellings.js --project <id> --campaign <eventId> [--out <report.json>]
 *   node scripts/company_spellings.js --project <id> --campaign <eventId> --apply --backup <file.json>
 *   # whether the campaign reads the list (the claim reads the campaign itself: at once)
 *   node scripts/company_spellings.js --project <id> --campaign <eventId> --on|--off
 *   # undo a copy: its new spellings are deleted, by the backup file
 *   node scripts/company_spellings.js --project <id> --undo <file.json> --apply
 *
 * The copy never takes a spelling out of a rule: the web page and older apps
 * count on the phone and only know the rule's own names. A copied campaign
 * therefore answers the same before and after, switch on or off, except for
 * spellings that came from the company's other campaigns. Which receipts those
 * change: tool/scan_server/replay.js --spellings, before --on.
 *
 * Projects as migrate_campaign_content.js; every write to production also needs
 * --approved-by "<name>", Mohamed's own approval for that campaign.
 */
const fs = require("node:fs");
const { FieldValue } = require("firebase-admin/firestore");
const { checkProject } = require("./migrate_campaign_content");
const { norm } = require("../consuming_spend_ladder");
const { isSetBacked } = require("../product_set");
const { loadCatalog } = require("../receipt_catalog");
const { SPELLINGS, SPELLINGS_META, catalogSlugs, spellingDocId, spellingSlug } = require("../company_spellings");
const { spellingProblem } = require("../company_spellings_admin");

const text = (v) => String(v == null ? "" : v).trim();

/**
 * Pure: the spellings inside [event]'s rules. In a rule an item's first name
 * is its correct one (TAG-256) and the next ones, on the same barcode, are
 * spellings. [stored]: the list's documents by id.
 */
function copyPlan(event, items, stored) {
  const slug = spellingSlug(event.companySlug);
  const add = new Map();
  const skipped = [];
  const taken = new Map();
  let already = 0;
  for (const rule of Array.isArray(event.promotionalRules) ? event.promotionalRules : []) {
    const names = Array.isArray(rule.selectedProductNames) ? rule.selectedProductNames : [];
    const codes = Array.isArray(rule.selectedBarcodes) ? rule.selectedBarcodes : [];
    if (isSetBacked(rule) || names.length !== codes.length) {
      if (isSetBacked(rule) || names.length) skipped.push({ rule: text(rule.id), reason: isSetBacked(rule) ? "names stored without their barcode" : "names and barcodes do not line up" });
      continue;
    }
    const first = new Map();
    names.forEach((raw, i) => {
      const [spelling, barcode] = [text(raw), text(codes[i])];
      if (!barcode || !/\p{L}/u.test(spelling)) return;
      if (!first.has(barcode)) { first.set(barcode, norm(spelling)); return; }
      if (first.get(barcode) === norm(spelling)) return;
      const problem = spellingProblem({ spelling, barcode, items });
      if (problem && problem.reason === "own_name") return;
      const id = spellingDocId(slug, spelling);
      const holder = taken.get(id) || (stored.get(id) && text(stored.get(id).barcode));
      if (problem || (holder && holder !== barcode)) {
        skipped.push({ rule: text(rule.id), spelling, barcode, reason: problem ? problem.reason : "other_item" });
      } else if (stored.has(id)) {
        already++;
      } else {
        taken.set(id, barcode);
        add.set(id, { spelling, barcode });
      }
    });
  }
  return { slug, add, already, skipped };
}

function options(argv) {
  const value = (name) => { const i = argv.indexOf(`--${name}`); return i >= 0 && argv[i + 1] && !argv[i + 1].startsWith("--") ? argv[i + 1] : null; };
  const flag = (name) => argv.includes(`--${name}`);
  const o = {
    project: checkProject(value("project")), campaign: value("campaign"), undo: value("undo"), out: value("out"), backup: value("backup"),
    apply: flag("apply"), on: flag("on"), off: flag("off"),
  };
  if (!o.campaign === !o.undo) throw new Error("--campaign <eventId> or --undo <file> is required");
  if (o.apply + o.on + o.off > 1) throw new Error("one of --apply, --on, --off");
  if (o.undo && (o.on || o.off)) throw new Error("--undo goes with --apply only");
  if (o.apply && o.campaign && !o.backup) throw new Error("--apply needs --backup <file.json>");
  if ((o.apply || o.on || o.off) && o.project !== "tashil-gift-dev" && !value("approved-by")) {
    throw new Error("writing to production needs --approved-by \"<name>\" (Mohamed's own approval for this campaign)");
  }
  return o;
}

const bump = (db, slug) => db.collection(SPELLINGS_META).doc(slug)
  .set({ version: FieldValue.increment(1), updatedAt: FieldValue.serverTimestamp() }, { merge: true });

async function run(db, o) {
  const col = db.collection(SPELLINGS);
  if (o.undo) {
    const { slug, ids } = JSON.parse(fs.readFileSync(o.undo, "utf8"));
    if (o.apply) {
      for (const id of ids) await col.doc(id).delete();
      await bump(db, slug);
    }
    return { undo: ids.length, written: o.apply };
  }
  const ref = db.collection("events").doc(o.campaign);
  const snap = await ref.get();
  if (!snap.exists) throw new Error("no such campaign");
  const event = snap.data();
  if (o.on || o.off) {
    await ref.update({ companySpellings: o.on });
    return { campaign: o.campaign, name: event.eventName, companySpellings: o.on };
  }
  const slug = spellingSlug(event.companySlug);
  const { items } = await loadCatalog(db, catalogSlugs(slug));
  const stored = new Map((await col.where("companySlug", "==", slug).get()).docs.map((d) => [d.id, d.data()]));
  const plan = copyPlan(event, items, stored);
  const report = {
    campaign: o.campaign, name: event.eventName, companySpellings: event.companySpellings === true, listNow: stored.size,
    add: [...plan.add.values()], already: plan.already, skipped: plan.skipped, written: false,
  };
  if (o.apply && plan.add.size) {
    fs.writeFileSync(o.backup, JSON.stringify({ slug, ids: [...plan.add.keys()] }), { mode: 0o600, flag: "wx" });
    for (const [id, s] of plan.add) {
      await col.doc(id).create({
        companySlug: slug, spelling: s.spelling, normSpelling: norm(s.spelling), barcode: s.barcode, chain: "",
        campaignId: o.campaign, addedBy: "copy", addedAt: FieldValue.serverTimestamp(), active: true,
      });
    }
    await bump(db, slug);
    report.written = true;
  }
  return report;
}

async function main() {
  const o = options(process.argv.slice(2));
  const admin = require("../admin_sdk");
  admin.initializeApp({ projectId: o.project });
  const report = await run(admin.firestore(), o);
  if (o.out) fs.writeFileSync(o.out, `${JSON.stringify(report, null, 1)}\n`, { mode: 0o600 });
  const { add, skipped, ...rest } = report;
  console.log(JSON.stringify({ project: o.project, ...rest, ...(add ? { add: add.length, skipped: skipped.length } : {}) }));
}

if (require.main === module) main().catch((e) => { console.error(e.message || e); process.exit(1); });

module.exports = { copyPlan, options, run };
