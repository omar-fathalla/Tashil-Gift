#!/usr/bin/env node
/**
 * TAG-71: backfill / reconcile public_company_slugs/{slug} from the running
 * campaigns (same condition as the onEventWrittenPublicSlugs trigger).
 *
 *   node scripts/reconcile_public_company_slugs.js --project <projectId>          # dry-run (default)
 *   node scripts/reconcile_public_company_slugs.js --project <projectId> --apply  # write
 *
 * Dry-run only reads events and public_company_slugs. It prints, per slug,
 * the running campaign ids and whether the doc would be set, deleted or kept.
 * Production: run only with Mohamed's explicit approval, and before the
 * TAG-71 firestore.rules deploy.
 */
const admin = require("../admin_sdk");
const { reconcilePublicSlugs } = require("../public_company_slugs");

function arg(name, fallback) {
  const i = process.argv.indexOf(`--${name}`);
  return i >= 0 && process.argv[i + 1] ? process.argv[i + 1] : fallback;
}

async function main() {
  const projectId = arg("project", process.env.GCLOUD_PROJECT || "");
  if (!projectId) throw new Error("--project is required");
  const apply = process.argv.includes("--apply");
  admin.initializeApp({ projectId });
  const plan = await reconcilePublicSlugs(admin.firestore(), { apply });
  const mode = apply ? "APPLIED" : "DRY-RUN";
  console.log(`[${mode}] project=${projectId}`);
  for (const r of plan.set) console.log(`set     ${r.slug}  events=${r.eventIds.join(",")}`);
  for (const r of plan.delete) console.log(`delete  ${r.slug}`);
  for (const r of plan.skip) console.log(`ok      ${r.slug}  events=${r.eventIds.join(",")}`);
  console.log(`summary set=${plan.set.length} delete=${plan.delete.length} unchanged=${plan.skip.length}`);
}

main().catch((e) => { console.error(e && e.message ? e.message : e); process.exit(1); });
