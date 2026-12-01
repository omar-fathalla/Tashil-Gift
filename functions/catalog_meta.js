/**
 * TAG-99 (phase 1A): catalog version per company.
 *
 * Every write to company_products/{id} bumps company_products_meta/{slug}
 * .version (both slugs when a product moves between companies). The receipt
 * page reads this small doc once per receipt and re-reads the whole catalog
 * only when the version changed (lib/core/services/company_catalog_cache.dart).
 *
 * Only the server writes the meta doc (firestore.rules). The increment is
 * not exact (a retried trigger can count twice); the client only compares
 * versions for equality, so an extra bump only costs one more catalog read.
 */
const { FieldValue } = require("firebase-admin/firestore");

const slugOf = (data) =>
  data && typeof data.companySlug === "string" ? data.companySlug.trim().toLowerCase() : "";

/** Slugs whose catalog changed, from the before/after data of one product write. */
function changedSlugs(before, after) {
  const out = new Set();
  for (const d of [before, after]) {
    const slug = slugOf(d);
    if (slug && !slug.includes("/") && slug.length <= 128) out.add(slug);
  }
  return [...out];
}

async function bumpCatalogVersions(db, slugs) {
  await Promise.all(slugs.map((slug) =>
    db.collection("company_products_meta").doc(slug).set({
      version: FieldValue.increment(1),
      updatedAt: FieldValue.serverTimestamp(),
    }, { merge: true })));
}

module.exports = { changedSlugs, bumpCatalogVersions };
