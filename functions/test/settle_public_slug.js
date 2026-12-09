/**
 * TAG-71: writing an events/{id} doc fires onEventWrittenPublicSlugs in the
 * functions emulator, which reads all events and writes
 * public_company_slugs/{slug}. In the emulator that concurrent read can make
 * a claim transaction started right after the seed retry. Emulator tests that
 * seed a running campaign and then claim call this to let the trigger finish
 * first. Gives up quietly after `maxMs` (trigger not loaded).
 */
async function settlePublicSlug(db, slug, { eventIds = [], maxMs = 8000, quietMs = 800 } = {}) {
  // Review ed5078c6 (note 1): when several campaigns share one slug the doc
  // already exists from the first seed, so "exists" returned before the
  // trigger for a new campaign had run. Wait for every given event id.
  const ref = db.collection("public_company_slugs").doc(String(slug).trim().toLowerCase());
  const wanted = eventIds.map(String);
  const start = Date.now();
  while (Date.now() - start < maxMs) {
    const snap = await ref.get();
    const ids = (snap.exists && Array.isArray(snap.get("eventIds"))) ? snap.get("eventIds").map(String) : [];
    if (snap.exists && wanted.every((id) => ids.includes(id))) break;
    await new Promise((r) => setTimeout(r, 200));
  }
  await new Promise((r) => setTimeout(r, quietMs));
}

module.exports = { settlePublicSlug };
