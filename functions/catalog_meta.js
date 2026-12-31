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

const wait = (ms) => new Promise((r) => setTimeout(r, ms));

/**
 * TAG-393: one bump for all the product writes that arrive together. An
 * import of 8000 products used to write the same doc 8000 times, and the
 * calls waiting on it used up every instance.
 *
 * bump(slugs) resolves after a write that STARTED after the call, so no
 * product change is left without a new version, and rejects when that write
 * failed 4 times. One instance writes a slug at most once per [gapMs].
 */
function createCatalogBumper(db, { gapMs = 1000, retryMs = 500, write = bumpCatalogVersions } = {}) {
  const lanes = new Map();
  const writeWithRetry = async (slug) => {
    for (let attempt = 1; ; attempt++) {
      try {
        return await write(db, [slug]);
      } catch (e) {
        if (attempt >= 4) throw e;
        await wait(retryMs * 2 ** attempt);
      }
    }
  };
  const bumpOne = (slug) => {
    if (!lanes.has(slug)) lanes.set(slug, { running: null, next: null, startedAt: 0 });
    const lane = lanes.get(slug);
    if (!lane.next) {
      lane.next = (async () => {
        await lane.running?.catch(() => {});
        await wait(Math.max(0, lane.startedAt + gapMs - Date.now()));
        // From here on a new call needs a write of its own.
        lane.next = null;
        lane.startedAt = Date.now();
        lane.running = writeWithRetry(slug);
        return lane.running;
      })();
    }
    return lane.next;
  };
  return (slugs) => Promise.all(slugs.map(bumpOne));
}

module.exports = { changedSlugs, bumpCatalogVersions, createCatalogBumper };
