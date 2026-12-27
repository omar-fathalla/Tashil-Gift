#!/usr/bin/env node
/**
 * TAG-227: the switch that lets a re-uploaded receipt be counted again.
 *
 *   node scripts/recount_switch.js --project <id>          # show (read only)
 *   node scripts/recount_switch.js --project <id> --on
 *   node scripts/recount_switch.js --project <id> --off    # stops within 30 seconds, no release needed
 *
 * --off never takes back a chance that was already opened. Every run also lists the
 * newest receipts that were counted again, by id only.
 *
 * Only the dev, production and demo-* projects are accepted; a production
 * write needs --approved-by "<name>" (Mohamed's own approval for that step).
 */
const { checkProject } = require("./migrate_campaign_content");
const { SWITCH } = require("../receipt_recount");

const DEV_PROJECT = "tashil-gift-dev";
const DOC = "system_settings/claims";
const SHOWN = 50;

function arg(name, argv) {
  const i = argv.indexOf(`--${name}`);
  return i >= 0 && argv[i + 1] ? argv[i + 1] : null;
}

/** Pure: what the command line asks for (exported for tests). */
function plan(argv, project) {
  const modes = ["on", "off"].filter((m) => argv.includes(`--${m}`));
  if (modes.length > 1) throw new Error("use --on or --off");
  if (modes.length && project !== DEV_PROJECT && !project.startsWith("demo-") && !arg("approved-by", argv)) {
    throw new Error("writing to production needs --approved-by \"<name>\" (Mohamed's own approval for this step)");
  }
  return modes[0] || "show";
}

async function run(db, mode) {
  if (mode !== "show") await db.doc(DOC).set({ [SWITCH]: mode === "on" }, { merge: true });
  const snap = await db.doc(DOC).get();
  const counted = await db.collection("receipts_transactions").orderBy("recount.at", "desc")
    .select("recount.chancesBefore", "recount.chancesAfter", "recount.totalBefore", "recount.totalAfter").limit(SHOWN).get();
  return {
    on: snap.exists && snap.data()[SWITCH] === true,
    recounted: counted.docs.map((d) => ({ id: d.id, ...d.data().recount })),
  };
}

async function main() {
  const project = checkProject(arg("project", process.argv));
  const mode = plan(process.argv, project);
  const admin = require("../admin_sdk");
  admin.initializeApp({ projectId: project });
  console.log(JSON.stringify({ project, mode, ...(await run(admin.firestore(), mode)) }, null, 2));
}

if (require.main === module) {
  main().catch((e) => {
    console.error(e.message || e);
    process.exit(1);
  });
}

module.exports = { plan, run };
