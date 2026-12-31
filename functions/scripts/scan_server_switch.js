#!/usr/bin/env node
/**
 * The switches of the server side of the scan (scan_switch.js): compare
 * (TAG-273), wideSetLookup and packedCatalog (TAG-315), and serverScan
 * (TAG-273), which is for the named campaigns only.
 *
 *   node scripts/scan_server_switch.js --project <id>                        # show (read only)
 *   node scripts/scan_server_switch.js --project <id> --switch compare --on
 *   node scripts/scan_server_switch.js --project <id> --switch compare --off # stops within 30 seconds, no release needed
 *
 *   node scripts/scan_server_switch.js --project <id> --switch serverScan --on --campaign <eventId>[,<eventId>] [--branch <id>,<id>] [--rules previous]
 *   node scripts/scan_server_switch.js --project <id> --switch serverScan --off  # phones scan by themselves again within 30 seconds
 *
 * serverScan --on writes the whole setting: a campaign or branch left out of
 * the line is out. "--campaign *" is every campaign.
 *
 * The comparison's results are in the logs of onReceiptCreatedScanCompare:
 * jsonPayload.fn="scanCompare". Projects and --approved-by: as recount_switch.js.
 */
const { checkProject } = require("./migrate_campaign_content");
const { plan } = require("./recount_switch");
const { SWITCH_DOC, SWITCH_NAMES, parseServerScan } = require("../scan_switch");

const arg = (name) => {
  const at = process.argv.indexOf(`--${name}`);
  return at >= 0 ? process.argv[at + 1] : null;
};

const SERVER_SCAN = "serverScan";
const ids = (name) => (arg(name) || "").split(",").map((s) => s.trim()).filter(Boolean);

/** Pure: what --switch serverScan writes; off keeps the lists. */
function serverScanValue(mode, { campaigns, branches, rules }) {
  if (mode === "off") return { on: false };
  if (!campaigns.length) throw new Error("--switch serverScan --on needs --campaign <eventId>[,<eventId>] or --campaign '*'");
  if (rules && rules !== "previous" && rules !== "current") throw new Error("--rules is current or previous");
  return { on: true, campaigns, branches, rulesVersion: rules || "current" };
}

async function main() {
  const project = checkProject(arg("project"));
  const mode = plan(process.argv, project);
  const name = arg("switch");
  const names = [...SWITCH_NAMES, SERVER_SCAN];
  if (mode !== "show" && !names.includes(name)) throw new Error(`--switch must be one of: ${names.join(", ")}`);
  const value = mode === "show" ? null : name !== SERVER_SCAN ? mode === "on"
    : serverScanValue(mode, { campaigns: ids("campaign"), branches: ids("branch"), rules: arg("rules") });
  const admin = require("../admin_sdk");
  admin.initializeApp({ projectId: project });
  const doc = admin.firestore().doc(SWITCH_DOC);
  if (mode !== "show") await doc.set({ [name]: value }, { merge: true });
  const data = (await doc.get()).data() || {};
  console.log(JSON.stringify({ project, mode, ...Object.fromEntries(SWITCH_NAMES.map((n) => [n, data[n] === true])), serverScan: parseServerScan(data.serverScan) }));
}

if (require.main === module) {
  main().catch((e) => {
    console.error(e.message || e);
    process.exit(1);
  });
}

module.exports = { serverScanValue };
