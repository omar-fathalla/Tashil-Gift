#!/usr/bin/env node
/**
 * TAG-135: turns the /ep/ campaign-user lock in firestore.rules on or off.
 *
 *   node scripts/ep_lock_switch.js --project <id>          # show the state (read only)
 *   node scripts/ep_lock_switch.js --project <id> --on     # write rules_switches/ep_lock
 *   node scripts/ep_lock_switch.js --project <id> --off    # delete it (rollback, instant)
 *
 * With the switch on, a campaign user (token lockedEventId) reaches only its
 * own campaign in Firestore. Turn it on only after the Hosting build that
 * scopes the /ep/ queries is live. Only the dev, production and demo-*
 * projects are accepted; a production write needs --approved-by "<name>"
 * (Mohamed's own approval for that step).
 */
const { checkProject } = require("./migrate_campaign_content");

const DEV_PROJECT = "tashil-gift-dev";
const SWITCH = "rules_switches/ep_lock";

function arg(name, argv = process.argv) {
  const i = argv.indexOf(`--${name}`);
  return i >= 0 && argv[i + 1] ? argv[i + 1] : null;
}

/** Pure: what the command line asks for (exported for tests). */
function plan(argv, project) {
  const on = argv.includes("--on");
  const off = argv.includes("--off");
  if (on && off) throw new Error("use --on or --off, not both");
  const write = on || off;
  if (write && project !== DEV_PROJECT && !project.startsWith("demo-")) {
    const i = argv.indexOf("--approved-by");
    if (i < 0 || !argv[i + 1]) {
      throw new Error("writing to production needs --approved-by \"<name>\" (Mohamed's own approval for this step)");
    }
  }
  return on ? "on" : off ? "off" : "show";
}

async function run(db, mode, { by = "", now = new Date() } = {}) {
  const ref = db.doc(SWITCH);
  if (mode === "on") await ref.set({ on: true, setAt: now, setBy: by || "script", ticket: "TAG-135" });
  if (mode === "off") await ref.delete();
  const snap = await ref.get();
  return snap.exists ? "ON" : "OFF";
}

/**
 * TAG-144: uses the ../admin_sdk wrapper (firebase-admin@14 has no
 * admin.firestore()). argv and sdk are parameters so tests can run main.
 */
async function main(argv = process.argv, sdk = require("../admin_sdk")) {
  const project = checkProject(arg("project", argv));
  const mode = plan(argv, project);
  sdk.initializeApp({ projectId: project });
  const state = await run(sdk.firestore(), mode, { by: arg("approved-by", argv) || "" });
  console.log(`[ep_lock] project=${project} action=${mode} switch=${state}`);
  return { project, mode, state };
}

if (require.main === module) {
  main().catch((e) => {
    console.error(e.message || e);
    process.exit(1);
  });
}

module.exports = { plan, run, main, SWITCH };
