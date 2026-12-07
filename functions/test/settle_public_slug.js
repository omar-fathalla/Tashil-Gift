/**
 * TAG-71: writing an events/{id} doc fires onEventWrittenPublicSlugs in the
 * functions emulator, which reads all events and writes
 * public_company_slugs/{slug}. In the emulator that concurrent read can make
 * a claim transaction started right after the seed retry. Emulator tests that
 * seed a running campaign and then claim call this to let the trigger finish
 * first. Gives up quietly after `maxMs` (trigger not loaded).
 */
async function settlePublicSlug(db, slug, { maxMs = 8000, quietMs = 600 } = {}) {
  const ref = db.collection("public_company_slugs").doc(String(slug).trim().toLowerCase());
  const start = Date.now();
  while (Date.now() - start < maxMs) {
    if ((await ref.get()).exists) break;
    await new Promise((r) => setTimeout(r, 200));
  }
  await new Promise((r) => setTimeout(r, quietMs));
}

module.exports = { settlePublicSlug };
