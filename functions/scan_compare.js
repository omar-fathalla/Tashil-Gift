/**
 * TAG-273, step 2: the silent comparison. Every new receipt a phone saved is
 * judged again here with the app's own rules (functions/scan), from its lines
 * as they were read, and the difference is logged. Nothing is written and the
 * scan never waits for it.
 *
 * Off until system_settings/scan_server.compare is true.
 *
 * The log names the receipt and its lines by number and barcode only: no
 * customer, no phone, no item name.
 *
 * Not compared (`skipped`): a receipt with no lines or whose lines can no
 * longer be told (TAG-306), and a campaign without rules. Known noise: the
 * phone also refuses for the branch, the date or the photo, which this does
 * not judge (`server_more` with status `rejected`); it caps the spend at the
 * read company total; and "all offers" fills the lines from every campaign.
 */
const { hydrateEventProductSets, isSetBacked, setVersionOf } = require("./product_set");
const { catalogSlugs, loadCatalog, productsForLines } = require("./receipt_catalog");
const { loadScanRules } = require("./scan");

const SWITCH_DOC = "system_settings/scan_server";
const SWITCH_TTL_MS = 30 * 1000;
const MAX_LOGGED_LINES = 20;

const str = (v) => (v == null ? "" : String(v)).trim();
const count = (v) => Math.max(0, Math.floor(Number(v) || 0));

const switches = new WeakMap();
/** Off when it is missing or cannot be read. */
async function compareOn(db) {
  const hit = switches.get(db);
  if (hit && Date.now() - hit.at < SWITCH_TTL_MS) return hit.on;
  let on = false;
  try {
    const snap = await db.doc(SWITCH_DOC).get();
    on = snap.exists && (snap.data() || {}).compare === true;
  } catch (_) {
    on = false;
  }
  switches.set(db, { on, at: Date.now() });
  return on;
}

/** The members of [event]'s set-backed rules these lines hit, as resolveReceiptProductSets answers. */
async function membersOf(db, eventId, event, lines) {
  const hydrated = await hydrateEventProductSets(db, eventId, event, lines);
  const rules = {};
  event.promotionalRules.forEach((rule, i) => {
    if (!isSetBacked(rule)) return;
    const found = hydrated.promotionalRules[i];
    rules[rule.id] = {
      productSetVersion: setVersionOf(rule),
      selectedBarcodes: found.selectedBarcodes || [],
      selectedProductNames: found.selectedProductNames || [],
    };
  });
  return rules;
}

const loaded = new WeakMap();
/** The compiled rules, loaded once per process, reading set members from [db]. */
function rulesFor(db) {
  if (!loaded.has(db)) {
    loaded.set(db, loadScanRules({
      loadMembers: async (eventId, lines) => {
        const snap = await db.collection("events").doc(eventId).get();
        return membersOf(db, eventId, snap.data() || {}, lines);
      },
    }));
  }
  return loaded.get(db);
}

/** The catalog the rep page would match [lines] on (TAG-149 / TAG-157). */
async function catalogFor(db, scan, event, lines) {
  const own = scan.ruleCatalog({ rules: event.promotionalRules });
  if (own.items) return { catalog: own.items, source: "campaign_rules" };
  const slugs = catalogSlugs(event.companySlug);
  if (!slugs.length) return { catalog: [], source: "none" };
  const whole = await loadCatalog(db, slugs);
  const items = productsForLines(whole.index, scan.linesForCatalog({ lines }).lines);
  return {
    catalog: items.filter((p) => p.productName).map((p) => ({ name: p.productName, barcode: p.barcode })),
    vocabulary: whole.vocabulary,
    source: "server_catalog",
  };
}

/** Pure of writes: what the server finds for a stored [receipt], against what the phone saved. */
async function compareReceipt(db, scan, receipt, event) {
  const stored = Array.isArray(receipt.extracted_products) ? receipt.extracted_products : [];
  if (!stored.length) return { skipped: "no_lines" };
  if (!Array.isArray(event.promotionalRules) || !event.promotionalRules.length) return { skipped: "no_rules" };
  const eventId = str(receipt.campaignId);

  const saved = await catalogFor(db, scan, event, stored);
  const { lines } = scan.originalLines({ lines: stored, catalog: saved.catalog });
  if (lines.some((l) => !l)) return { skipped: "lines_not_known" };

  const fill = await catalogFor(db, scan, event, lines);
  const campaign = {
    eventId,
    rules: event.promotionalRules,
    allowMultipleChances: event.allowMultipleChances === true,
    maxChancesPerReceipt: count(event.maxChancesPerReceipt),
    spendLadderMode: event.spendLadderMode,
  };
  const server = await scan.judgeReceipt({ ...campaign, lines, catalog: fill.catalog, vocabulary: fill.vocabulary });

  const accepted = receipt.status === "accepted";
  // Chances cancelled for stock were earned (TAG-152).
  const phone = accepted ? count(receipt.chances_earned) + count(receipt.chances_cancelled_no_stock) : 0;
  const changed = [];
  let unsure = 0;
  server.lines.forEach((line, i) => {
    const was = stored[i];
    if (str(line.barcode) !== str(was.barcode) || str(line.nameRead) !== str(was.nameRead)) {
      changed.push({
        line: i, read: str(lines[i].barcode), phone: str(was.barcode), server: str(line.barcode),
        ...(line.nameRead ? { serverByName: true } : {}),
      });
    }
    // The fill marked the line as the company's; what was read is not stored.
    if (str(was.barcodeSource) && !str(line.barcodeSource)) unsure += 1;
  });
  const result = {
    verdict: server.chances === phone ? "same" : server.chances > phone ? "server_more" : "server_less",
    status: str(receipt.status),
    phone,
    server: server.chances,
    catalog: fill.source,
    phoneCatalog: str((receipt.catalog_load || {}).source),
    changedLines: changed.length,
    ...(changed.length ? { lines: changed.slice(0, MAX_LOGGED_LINES) } : {}),
    ...(unsure ? { unsure } : {}),
  };
  if (result.verdict !== "same") {
    // Same rules on the lines as the phone left them: equal to the server means
    // the lines agree and the count does not.
    const asSaved = await scan.judgeReceipt({ ...campaign, lines: stored });
    result.savedLines = asSaved.chances;
  }
  return result;
}

/** The trigger's body. Never throws: a failure is a log line. */
async function compareNewReceipt(db, receiptId, receipt, { log = console.log } = {}) {
  const started = Date.now();
  const entry = { severity: "INFO", fn: "scanCompare", receiptId };
  try {
    if (!receipt || !str(receipt.campaignId) || !(await compareOn(db))) return null;
    const scan = rulesFor(db);
    const snap = await db.collection("events").doc(str(receipt.campaignId)).get();
    Object.assign(entry, { campaignId: str(receipt.campaignId), appVersion: str(receipt.app_version), rules: scan.version });
    Object.assign(entry, snap.exists ? await compareReceipt(db, scan, receipt, snap.data() || {}) : { skipped: "no_campaign" });
  } catch (e) {
    Object.assign(entry, { severity: "WARNING", failed: str((e && e.code) || (e && e.name) || "error") });
  }
  entry.ms = Date.now() - started;
  log(JSON.stringify(entry));
  return entry;
}

module.exports = { SWITCH_DOC, compareOn, membersOf, compareReceipt, compareNewReceipt };
