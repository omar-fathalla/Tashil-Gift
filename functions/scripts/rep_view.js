#!/usr/bin/env node
/**
 * TAG-277: the rep app's small copy of each campaign (events/{id}/rep_view).
 *
 *   node scripts/rep_view.js --project <id>          # dry run: the switch, and what a build would write
 *   node scripts/rep_view.js --project <id> --on     # keep the copies from now on, and build them all
 *   node scripts/rep_view.js --project <id> --off    # stop, and remove every copy
 *
 * Order: the rules and the functions, then --on, then the app. --off is the way
 * back: an app that finds no copy reads the whole campaign, as before. Both are
 * safe to repeat. The functions read the switch at most every 30 seconds, so a
 * write waits 35 seconds in between.
 *
 * It writes system_settings/claims.repBranchView and events/{id}/rep_view only,
 * never a campaign. Only the dev, production and demo-* projects are accepted; a
 * production write needs --approved-by "<name>" (Mohamed's own approval for
 * that step).
 */
const { checkProject } = require("./migrate_campaign_content");
const { syncRepView, removeRepView } = require("../rep_view");

const DEV_PROJECT = "tashil-gift-dev";
const SWITCH = "system_settings/claims";
const FIELD = "repBranchView";
const WAIT_MS = 35000;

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

async function run(db, mode, waitMs = WAIT_MS) {
  if (mode !== "show") {
    await db.doc(SWITCH).set({ [FIELD]: mode === "on" }, { merge: true });
    await new Promise((r) => setTimeout(r, waitMs));
  }
  const events = {};
  let failed = 0;
  for (const { id } of (await db.collection("events").select().get()).docs) {
    try {
      const n = mode === "off" ? await removeRepView(db, id) : await syncRepView(db, id, { dryRun: mode === "show" });
      if (n) events[id] = n;
    } catch (e) {
      failed++;
      console.error("failed", id, e.message || e);
    }
  }
  const snap = await db.doc(SWITCH).get();
  return { on: ((snap.exists && snap.data()) || {})[FIELD] === true, changedDocs: events, failed };
}

async function main() {
  const project = checkProject(arg("project", process.argv));
  const mode = plan(process.argv, project);
  const admin = require("../admin_sdk");
  admin.initializeApp({ projectId: project });
  const result = await run(admin.firestore(), mode);
  console.log(JSON.stringify({ project, mode, ...result }, null, 2));
  if (result.failed) process.exitCode = 1;
}

if (require.main === module) {
  main().catch((e) => {
    console.error(e.message || e);
    process.exit(1);
  });
}

module.exports = { plan, run };
