#!/usr/bin/env node
/**
 * The switches of the server side of the scan (scan_switch.js): compare
 * (TAG-273), wideSetLookup and packedCatalog (TAG-315).
 *
 *   node scripts/scan_server_switch.js --project <id>                        # show (read only)
 *   node scripts/scan_server_switch.js --project <id> --switch compare --on
 *   node scripts/scan_server_switch.js --project <id> --switch compare --off # stops within 30 seconds, no release needed
 *
 * The comparison's results are in the logs of onReceiptCreatedScanCompare:
 * jsonPayload.fn="scanCompare". Projects and --approved-by: as recount_switch.js.
 */
const { checkProject } = require("./migrate_campaign_content");
const { plan } = require("./recount_switch");
const { SWITCH_DOC, SWITCH_NAMES } = require("../scan_switch");

const arg = (name) => {
  const at = process.argv.indexOf(`--${name}`);
  return at >= 0 ? process.argv[at + 1] : null;
};

async function main() {
  const project = checkProject(arg("project"));
  const mode = plan(process.argv, project);
  const name = arg("switch");
  if (mode !== "show" && !SWITCH_NAMES.includes(name)) throw new Error(`--switch must be one of: ${SWITCH_NAMES.join(", ")}`);
  const admin = require("../admin_sdk");
  admin.initializeApp({ projectId: project });
  const doc = admin.firestore().doc(SWITCH_DOC);
  if (mode !== "show") await doc.set({ [name]: mode === "on" }, { merge: true });
  const data = (await doc.get()).data() || {};
  console.log(JSON.stringify({ project, mode, ...Object.fromEntries(SWITCH_NAMES.map((n) => [n, data[n] === true])) }));
}

if (require.main === module) {
  main().catch((e) => {
    console.error(e.message || e);
    process.exit(1);
  });
}
