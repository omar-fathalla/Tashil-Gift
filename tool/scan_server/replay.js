#!/usr/bin/env node
/**
 * TAG-306: which saved receipts would end differently under a new version of
 * the scan rules, before that version reaches every rep at once.
 *
 *   node tool/scan_server/replay.js --old <sha|dir> --new <sha|dir> \
 *     --sample <sample.json> --out <report.json> [--switch wideSetLookup]
 *     [--spellings <list.json>]
 *
 * --spellings (TAG-308): [{spelling, barcode}], the company's list as it is or
 * would be. The new side then answers with the campaign's companySpellings on;
 * --old and --new may be the same commit. Run it before opening the switch.
 *
 * The sample comes from tool/dev/tag101_fetch_prod_sample.js (reads only, no
 * customer field). Each version runs in its own process, from the functions of
 * its own commit: the compiled rules committed there (CI refuses a stale one)
 * and the claim's own count. Nothing here can write to Firestore.
 *
 * Exit code: 0 nothing changed; 1 some receipt gets less, so STOP until it is
 * explained in the ticket; 3 some get more and none less, which needs
 * Mohamed's approval; 2 bad usage.
 *
 * The report names receipts by number and branch only. A receipt saved by a
 * phone keeps its lines as the fill left them, so they are taken back to what
 * was read first (original_lines.dart); when that is not possible the receipt
 * is `notComparable`, and when the new version leaves out a line the phone had
 * filled it is `unsure`: whose company the line was is not stored.
 */
"use strict";
const { execFile, execFileSync } = require("node:child_process");
const fs = require("node:fs");
const os = require("node:os");
const path = require("node:path");
const { promisify } = require("node:util");
const { sampleDb, sampleDocs } = require("./sample_db");

const ROOT = path.join(__dirname, "..", "..");
const FUNCTIONS = path.join(ROOT, "functions");

/** A folder as it is, or the functions of a commit unpacked under [tmp]. */
function versionDir(ref, tmp, name) {
  if (fs.existsSync(path.join(ref, "scan", "index.js"))) return path.resolve(ref);
  const sha = execFileSync("git", ["rev-parse", "--verify", `${ref}^{commit}`], { cwd: ROOT, encoding: "utf8" }).trim();
  const dir = path.join(tmp, name);
  fs.mkdirSync(dir);
  const tar = execFileSync("git", ["archive", sha, "functions"], { cwd: ROOT, maxBuffer: 1 << 28 });
  execFileSync("tar", ["-x", "-C", dir], { input: tar });
  const out = path.join(dir, "functions");
  fs.symlinkSync(fs.realpathSync(path.join(FUNCTIONS, "node_modules")), path.join(out, "node_modules"));
  return out;
}

/** The sample's receipts with their lines as read, and those whose reading is lost. */
async function comparable(sample) {
  const { rulesFor, catalogFor } = require(path.join(FUNCTIONS, "scan_compare"));
  const db = sampleDb(sampleDocs(sample));
  const scan = rulesFor(db);
  const receipts = [];
  const lost = [];
  for (const r of sample.receipts) {
    const { catalog } = await catalogFor(db, scan, sample.event, r.products);
    const { lines } = scan.originalLines({ lines: r.products, catalog });
    if (lines.some((l) => !l)) lost.push(r);
    else receipts.push({ number: r.receipt_number || r.id, branch: r.branch_id || "", date: r.receipt_date, stored: r.products, lines });
  }
  return { receipts, lost };
}

const times = (rules) => rules.map((r) => `${r.id}x${r.times}`).sort().join(" ");

/** Pure: what changed for the customer between two versions' answers. */
function compareAnswers(receipts, before, after) {
  const out = { accepted: [], refused: [], more: [], less: [], sameButOtherRule: [], unsure: [] };
  receipts.forEach((r, i) => {
    const [a, b] = [before[i], after[i]];
    const lines = r.stored.flatMap((_, n) => (a.lines[n].barcode === b.lines[n].barcode && a.lines[n].source === b.lines[n].source
      ? [] : [{ line: n + 1, old: a.lines[n].barcode, new: b.lines[n].barcode, by: b.lines[n].source || a.lines[n].source }]));
    const row = { number: r.number, branch: r.branch, old: a.chances, new: b.chances, oldRules: times(a.rules), newRules: times(b.rules), lines };
    if (r.stored.some((l, n) => l.barcodeSource && !b.lines[n].source)) out.unsure.push(row);
    else if (a.chances === 0 && b.chances > 0) out.accepted.push(row);
    else if (a.chances > 0 && b.chances === 0) out.refused.push(row);
    else if (b.chances > a.chances) out.more.push(row);
    else if (b.chances < a.chances) out.less.push(row);
    else if (row.oldRules !== row.newRules) out.sameButOtherRule.push(row);
  });
  const extraGifts = [...out.accepted, ...out.more].reduce((s, r) => s + r.new - r.old, 0);
  const lostGifts = [...out.refused, ...out.less].reduce((s, r) => s + r.old - r.new, 0);
  return { ...out, extraGifts, lostGifts, verdict: lostGifts ? "stop" : extraGifts ? "needs_approval" : "same" };
}

async function replay({ oldRef, newRef, sample, switches = [], spellings = null }) {
  const tmp = fs.mkdtempSync(path.join(os.tmpdir(), "replay-"));
  try {
    const { receipts, lost } = await comparable(sample);
    const run = async (ref, name, extra) => {
      const input = path.join(tmp, `${name}_input.json`);
      fs.writeFileSync(input, JSON.stringify({ sample: { ...sample, receipts: [], ...extra }, switches, receipts }), { mode: 0o600 });
      const output = path.join(tmp, `${name}.json`);
      await promisify(execFile)(process.execPath, [path.join(__dirname, "replay_worker.js"), versionDir(ref, tmp, name), input, output],
        { env: { ...process.env, TZ: "Africa/Cairo" }, maxBuffer: 1 << 26 });
      return JSON.parse(fs.readFileSync(output, "utf8"));
    };
    const [before, after] = await Promise.all([run(oldRef, "old"), run(newRef, "new", spellings ? { spellings } : {})]);
    return {
      old: { ref: oldRef, rules: before.version },
      new: { ref: newRef, rules: after.version },
      // A changed reading text cannot be judged from saved lines: it needs photos.
      instructionsChanged: before.instructions !== after.instructions,
      receipts: receipts.length,
      notComparable: lost.length,
      ...compareAnswers(receipts, before.answers, after.answers),
    };
  } finally {
    fs.rmSync(tmp, { recursive: true, force: true });
  }
}

function options(argv) {
  const o = { switches: [] };
  for (let i = 0; i < argv.length; i += 2) {
    const v = argv[i + 1];
    if (argv[i] === "--old") o.oldRef = v;
    else if (argv[i] === "--new") o.newRef = v;
    else if (argv[i] === "--sample") o.sample = v;
    else if (argv[i] === "--out") o.out = v;
    else if (argv[i] === "--switch") o.switches.push(v);
    else if (argv[i] === "--spellings") o.spellings = v;
    else return null;
  }
  return o.oldRef && o.newRef && o.sample && o.out ? o : null;
}

async function main() {
  const o = options(process.argv.slice(2));
  if (!o) {
    console.error("Usage: replay.js --old <sha|dir> --new <sha|dir> --sample <sample.json> --out <report.json> [--switch <name>] [--spellings <list.json>]");
    process.exit(2);
  }
  const started = Date.now();
  const read = (file) => JSON.parse(fs.readFileSync(file, "utf8"));
  const report = await replay({ ...o, sample: read(o.sample), spellings: o.spellings ? read(o.spellings) : null });
  fs.writeFileSync(o.out, `${JSON.stringify(report, null, 1)}\n`);
  const count = (k) => `${k}=${report[k].length}`;
  console.log(`receipts=${report.receipts} notComparable=${report.notComparable} ${["accepted", "refused", "more", "less", "sameButOtherRule", "unsure"].map(count).join(" ")}`);
  console.log(`extraGifts=${report.extraGifts} lostGifts=${report.lostGifts} instructionsChanged=${report.instructionsChanged} verdict=${report.verdict} seconds=${Math.round((Date.now() - started) / 1000)}`);
  process.exitCode = { same: 0, stop: 1, needs_approval: 3 }[report.verdict];
}

if (require.main === module) main().catch((e) => { console.error(e.message || e); process.exit(2); });

module.exports = { replay, compareAnswers };
