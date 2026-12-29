#!/usr/bin/env node
/**
 * TAG-263: the ready totals per campaign, branch and day.
 *
 *   # compare the summary with the receipts (read only)
 *   node scripts/daily_summary.js --project <id> --campaign <eventId>
 *   # the server keeps the summary from now on / stops (stopping also hides it from the screens)
 *   node scripts/daily_summary.js --project <id> --write on|off
 *   # count every receipt that is not counted yet, then compare; safe to repeat and beside live traffic
 *   node scripts/daily_summary.js --project <id> --campaign <eventId> --backfill
 *   # the screens read the summary of this campaign / go back to the receipts
 *   node scripts/daily_summary.js --project <id> --campaign <eventId> --show on|off
 *
 *   # start a campaign's summary over (only while writing is off): deletes what was counted, never a receipt
 *   node scripts/daily_summary.js --project <id> --campaign <eventId> --reset
 *
 * Order: --write on, --backfill, compare again until "different" is 0, --show on.
 * --show on compares first and refuses when anything differs.
 * It prints totals and document ids only, never a customer's data.
 *
 * Only the dev, production and demo-* projects are accepted; a production
 * write needs --approved-by "<name>" (Mohamed's own approval for that step).
 */
const { checkProject } = require("./migrate_campaign_content");
const daily = require("../daily_summary");

const DEV_PROJECT = "tashil-gift-dev";

function arg(name, argv) {
  const i = argv.indexOf(`--${name}`);
  return i >= 0 && argv[i + 1] ? argv[i + 1] : null;
}

/** Pure: what the command line asks for (exported for tests). */
function plan(argv, project) {
  const asked = ["write", "backfill", "show", "reset"].filter((m) => argv.includes(`--${m}`));
  if (asked.length > 1) throw new Error("use one of --write, --backfill, --show, --reset");
  const mode = asked[0] || "compare";
  const campaign = arg("campaign", argv);
  if (mode !== "write" && !campaign) throw new Error("--campaign <eventId> is required");
  let on = null;
  if (mode === "write" || mode === "show") {
    const value = arg(mode, argv);
    if (value !== "on" && value !== "off") throw new Error(`--${mode} needs on or off`);
    on = value === "on";
  }
  if (mode !== "compare" && project !== DEV_PROJECT && !project.startsWith("demo-") && !arg("approved-by", argv)) {
    throw new Error("writing to production needs --approved-by \"<name>\" (Mohamed's own approval for this step)");
  }
  return { mode, campaign, on };
}

const report = (r) => ({ ...r, different: r.different.length, sample: r.different.slice(0, 10) });

async function run(db, { mode, campaign, on }) {
  if (mode === "write") {
    let hidden = 0;
    if (!on) {
      const shown = await db.collection(daily.SUMMARIES).where("kind", "==", "state").get();
      for (const d of shown.docs) {
        if (d.data().ready !== true) continue;
        await daily.setReady(db, d.data().campaignId, d.data().companySlug, false, "writing was switched off");
        hidden++;
      }
    }
    await db.doc(daily.SETTINGS).set({ write: on }, { merge: true });
    return { write: on, hidden };
  }
  if (mode === "backfill") {
    const counted = await daily.repairCampaign(db, campaign);
    return { counted, ...report(await daily.compareCampaign(db, campaign)) };
  }
  if (mode === "reset") {
    const settings = await db.doc(daily.SETTINGS).get();
    if (settings.exists && settings.data().write === true) throw new Error("turn --write off first, and wait a minute");
    return { campaignId: campaign, deleted: await daily.resetCampaign(db, campaign) };
  }
  if (mode === "show" && !on) {
    const saved = (await daily.stateRef(db, campaign).get()).data();
    if (saved) await daily.setReady(db, campaign, saved.companySlug, false, "switched off by hand");
    return { campaignId: campaign, ready: false };
  }
  const result = await daily.compareCampaign(db, campaign);
  if (mode === "compare") return report(result);
  const settings = await db.doc(daily.SETTINGS).get();
  if (!settings.exists || settings.data().write !== true) throw new Error("turn --write on first");
  if (result.different.length) throw new Error(`the summary differs from the receipts: ${JSON.stringify(report(result))}`);
  await daily.setReady(db, campaign, result.companySlug, true);
  return { ready: true, ...report(result) };
}

async function main() {
  const project = checkProject(arg("project", process.argv));
  const what = plan(process.argv, project);
  const admin = require("../admin_sdk");
  admin.initializeApp({ projectId: project });
  console.log(JSON.stringify({ project, mode: what.mode, ...(await run(admin.firestore(), what)) }, null, 2));
}

if (require.main === module) {
  main().catch((e) => {
    console.error(e.message || e);
    process.exit(1);
  });
}

module.exports = { plan, run };
