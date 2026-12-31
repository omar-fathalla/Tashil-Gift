#!/usr/bin/env node
/**
 * TAG-366: the switch of the 12-month customer data cleanup, the hold for an
 * open complaint, and one customer's own request.
 *
 *   node scripts/customer_data_cleanup.js --project <id>              # show the switch and the last count (read only)
 *   node scripts/customer_data_cleanup.js --project <id> --count      # every night: only count what would go
 *   node scripts/customer_data_cleanup.js --project <id> --delete-on  # every night: really remove it
 *   node scripts/customer_data_cleanup.js --project <id> --off        # stop
 *   node scripts/customer_data_cleanup.js --project <id> --hold <receiptId>      # complaint: keep this receipt whole
 *   node scripts/customer_data_cleanup.js --project <id> --release <receiptId>   # complaint closed
 *   node scripts/customer_data_cleanup.js --project <id> --customer [--apply]    # one customer; asks for the phone
 *
 * Removed data does not come back. --delete-on therefore needs a count made in
 * the last 7 days and --backup "<where the backup is>"; every production write
 * needs --approved-by "<name>" (Mohamed's own approval for that step).
 * --customer only counts unless --apply is given. The phone is asked for, so it
 * does not stay in the shell history, and it is never printed. The privacy page
 * promises an answer within 6 working days.
 *
 * Only the dev, production and demo-* projects are accepted.
 */
const { checkProject } = require("./migrate_campaign_content");
const { STATE, SWITCH_DOC, REPORT_DOC, removeOneCustomer } = require("../customer_data_cleanup");

const DEV_PROJECT = "tashil-gift-dev";
const COUNT_VALID_MS = 7 * 24 * 60 * 60 * 1000;

function arg(name, argv) {
  const i = argv.indexOf(`--${name}`);
  const v = i >= 0 ? argv[i + 1] : null;
  return v && !v.startsWith("--") ? v : null;
}

/** Pure: what the command line asks for (exported for tests). */
function plan(argv, project) {
  const modes = ["count", "delete-on", "off", "hold", "release", "customer"].filter((m) => argv.includes(`--${m}`));
  if (modes.length > 1) throw new Error("use one of --count, --delete-on, --off, --hold, --release, --customer");
  const mode = modes[0] || "show";
  const out = {
    mode, apply: argv.includes("--apply"), approvedBy: arg("approved-by", argv), backup: arg("backup", argv),
    receiptId: arg("hold", argv) || arg("release", argv),
  };
  if ((mode === "hold" || mode === "release") && !out.receiptId) throw new Error(`--${mode} needs a receipt id`);
  const writes = mode === "customer" ? out.apply : mode !== "show";
  if (writes && project !== DEV_PROJECT && !project.startsWith("demo-") && !out.approvedBy) {
    throw new Error("writing to production needs --approved-by \"<name>\" (Mohamed's own approval for this step)");
  }
  if (mode === "delete-on" && !out.backup) throw new Error("--delete-on needs --backup \"<where the backup is>\"");
  return out;
}

async function run(db, wanted, { bucket, phone, nowMs = Date.now() } = {}) {
  const { mode } = wanted;
  const state = db.collection(STATE);
  const report = async () => (await state.doc(REPORT_DOC).get()).data() || null;
  if (mode === "customer") return removeOneCustomer({ db, bucket, phone, apply: wanted.apply });
  if (mode === "hold" || mode === "release") {
    await db.collection("receipts_transactions").doc(wanted.receiptId).update({ privacy_hold: mode === "hold" });
    return { receiptId: wanted.receiptId, hold: mode === "hold" };
  }
  if (mode === "delete-on") {
    const last = await report();
    if (!last || !(nowMs - last.at.toMillis() < COUNT_VALID_MS)) {
      throw new Error("no count from the last 7 days: use --count first, and read its numbers the next day");
    }
  }
  if (mode !== "show") {
    await state.doc(SWITCH_DOC).set({
      mode: { count: "count", "delete-on": "delete", off: "off" }[mode],
      approvedBy: wanted.approvedBy || null, backup: wanted.backup || null, at: new Date(nowMs),
    });
  }
  const sw = (await state.doc(SWITCH_DOC).get()).data();
  return { mode: (sw && sw.mode) || "off", lastCount: await report() };
}

function askPhone() {
  const rl = require("node:readline").createInterface({ input: process.stdin, output: process.stderr });
  return new Promise((resolve) => rl.question("Phone: ", (answer) => { rl.close(); resolve(answer); }));
}

async function main() {
  const project = checkProject(arg("project", process.argv));
  const wanted = plan(process.argv, project);
  const phone = wanted.mode === "customer" ? await askPhone() : null;
  const admin = require("../admin_sdk");
  admin.initializeApp({ projectId: project, storageBucket: `${project}.firebasestorage.app` });
  const out = await run(admin.firestore(), wanted, { bucket: admin.storage().bucket(), phone });
  console.log(JSON.stringify({ project, asked: wanted.mode, ...out }, null, 2));
}

if (require.main === module) {
  main().catch((e) => {
    console.error(e.message || e);
    process.exit(1);
  });
}

module.exports = { plan, run };
