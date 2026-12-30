#!/usr/bin/env node
/**
 * TAG-273: the switch of the silent comparison (scan_compare.js).
 *
 *   node scripts/scan_compare_switch.js --project <id>          # show (read only)
 *   node scripts/scan_compare_switch.js --project <id> --on
 *   node scripts/scan_compare_switch.js --project <id> --off    # stops within 30 seconds, no release needed
 *
 * The results are in the logs of onReceiptCreatedScanCompare: jsonPayload.fn="scanCompare".
 * Projects and --approved-by: as recount_switch.js.
 */
const { checkProject } = require("./migrate_campaign_content");
const { plan } = require("./recount_switch");
const { SWITCH_DOC } = require("../scan_compare");

async function main() {
  const at = process.argv.indexOf("--project");
  const project = checkProject(at >= 0 ? process.argv[at + 1] : null);
  const mode = plan(process.argv, project);
  const admin = require("../admin_sdk");
  admin.initializeApp({ projectId: project });
  const doc = admin.firestore().doc(SWITCH_DOC);
  if (mode !== "show") await doc.set({ compare: mode === "on" }, { merge: true });
  const snap = await doc.get();
  console.log(JSON.stringify({ project, mode, compare: snap.exists && snap.data().compare === true }));
}

if (require.main === module) {
  main().catch((e) => {
    console.error(e.message || e);
    process.exit(1);
  });
}
