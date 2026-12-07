#!/usr/bin/env node
/**
 * TAG-71: backfill / reconcile public_company_slugs/{slug} from the running
 * campaigns (same condition as the onEventWrittenPublicSlugs trigger).
 *
 *   node scripts/reconcile_public_company_slugs.js --project <projectId>          # dry-run (default)
 *   node scripts/reconcile_public_company_slugs.js --project <projectId> --apply  # write
 *   node scripts/reconcile_public_company_slugs.js --project <projectId> --enable-rules
 *       # write public_company_slugs/_ready: turns ON the narrowed anonymous
 *       # reads in firestore.rules. Refused while a reconcile is still pending.
 *       # Run only after --apply and after the new Hosting is live.
 *   node scripts/reconcile_public_company_slugs.js --project <projectId> --disable-rules
 *       # delete _ready: anonymous reads back to pre-TAG-71 (rollback).
 *
 * Dry-run only reads events and public_company_slugs. It prints, per slug,
 * the running campaign ids and whether the doc would be set, deleted or kept.
 * Production: every write (--apply, --enable-rules, --disable-rules) only
 * with Mohamed's explicit approval.
 */
const admin = require("../admin_sdk");
const {
  reconcilePublicSlugs,
  setRulesSentinel,
  isRulesSentinelSet,
} = require("../public_company_slugs");

function arg(name, fallback) {
  const i = process.argv.indexOf(`--${name}`);
  return i >= 0 && process.argv[i + 1] ? process.argv[i + 1] : fallback;
}

async function main() {
  const projectId = arg("project", process.env.GCLOUD_PROJECT || "");
  if (!projectId) throw new Error("--project is required");
  const apply = process.argv.includes("--apply");
  const enable = process.argv.includes("--enable-rules");
  const disable = process.argv.includes("--disable-rules");
  if (enable && disable) throw new Error("use --enable-rules or --disable-rules, not both");
  admin.initializeApp({ projectId });
  const db = admin.firestore();
  if (disable) {
    await setRulesSentinel(db, false);
    console.log(`[RULES OFF] project=${projectId} public_company_slugs/_ready deleted`);
    return;
  }
  if (enable) {
    const pending = await reconcilePublicSlugs(db, { apply: false });
    if (pending.set.length + pending.delete.length) {
      throw new Error(`reconcile pending (set=${pending.set.length} delete=${pending.delete.length}); run --apply first`);
    }
    await setRulesSentinel(db, true);
    console.log(`[RULES ON] project=${projectId} public_company_slugs/_ready written; running slugs=${pending.skip.filter((r) => r.eventIds.length).length}`);
    return;
  }
  const plan = await reconcilePublicSlugs(db, { apply });
  const mode = apply ? "APPLIED" : "DRY-RUN";
  console.log(`[${mode}] project=${projectId}`);
  for (const r of plan.set) console.log(`set     ${r.slug}  events=${r.eventIds.join(",")}`);
  for (const r of plan.delete) console.log(`delete  ${r.slug}`);
  for (const r of plan.skip) console.log(`ok      ${r.slug}  events=${r.eventIds.join(",")}`);
  console.log(`rules switch (_ready): ${(await isRulesSentinelSet(db)) ? "ON" : "OFF"}`);
  console.log(`summary set=${plan.set.length} delete=${plan.delete.length} unchanged=${plan.skip.length}`);
}

main().catch((e) => { console.error(e && e.message ? e.message : e); process.exit(1); });
