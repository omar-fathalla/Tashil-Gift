#!/usr/bin/env node
/**
 * TAG-218: the switch of the stock queue, and what is still waiting in it.
 *
 *   node scripts/stock_used_status.js --project <id>           # show (read only)
 *   node scripts/stock_used_status.js --project <id> --on      # claims write their branch's stock_used doc
 *   node scripts/stock_used_status.js --project <id> --off     # claims write the campaign directly, as before
 *   node scripts/stock_used_status.js --project <id> --fold    # move what is waiting onto the campaigns now
 *
 * Turn it on only after the functions of TAG-218 are live. Claims read the
 * switch at most every 30 seconds. Before going back to functions older than
 * TAG-218: --off, wait a minute, --fold, and check that nothing is waiting;
 * the old code does not know these counts.
 *
 * Only the dev, production and demo-* projects are accepted; a production
 * write needs --approved-by "<name>" (Mohamed's own approval for that step).
 */
const { checkProject } = require("./migrate_campaign_content");
const { SUBCOLLECTION, foldStockUsed } = require("../stock_used");

const DEV_PROJECT = "tashil-gift-dev";
const SWITCH = "system_settings/claims";

function arg(name, argv) {
  const i = argv.indexOf(`--${name}`);
  return i >= 0 && argv[i + 1] ? argv[i + 1] : null;
}

/** Pure: what the command line asks for (exported for tests). */
function plan(argv, project) {
  const modes = ["on", "off", "fold"].filter((m) => argv.includes(`--${m}`));
  if (modes.length > 1) throw new Error("use one of --on, --off, --fold");
  if (modes.length && project !== DEV_PROJECT && !project.startsWith("demo-") && !arg("approved-by", argv)) {
    throw new Error("writing to production needs --approved-by \"<name>\" (Mohamed's own approval for this step)");
  }
  return modes[0] || "show";
}

/** Campaign id -> units waiting. Active and closed campaigns alike. */
async function waiting(db) {
  const out = {};
  for (const event of (await db.collection("events").select().get()).docs) {
    const docs = (await event.ref.collection(SUBCOLLECTION).where("units", ">", 0).get()).docs;
    const units = docs.reduce((sum, d) => sum + Number(d.data().units), 0);
    if (units > 0) out[event.id] = units;
  }
  return out;
}

async function run(db, mode) {
  if (mode === "on" || mode === "off") {
    await db.doc(SWITCH).set({ branchStockQueue: mode === "on" }, { merge: true });
  }
  if (mode === "fold") for (const id of Object.keys(await waiting(db))) await foldStockUsed(db, id);
  const snap = await db.doc(SWITCH).get();
  return { on: snap.exists && snap.data().branchStockQueue === true, waiting: await waiting(db) };
}

async function main() {
  const project = checkProject(arg("project", process.argv));
  const mode = plan(process.argv, project);
  const admin = require("../admin_sdk");
  admin.initializeApp({ projectId: project });
  console.log(JSON.stringify(Object.assign({ project, mode }, await run(admin.firestore(), mode)), null, 2));
}

if (require.main === module) {
  main().catch((e) => {
    console.error(e.message || e);
    process.exit(1);
  });
}

module.exports = { plan, run };
