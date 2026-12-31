/**
 * TAG-306: a receipts sample read as if it were Firestore, so the replay runs
 * the functions' own readers. Reads only: it has no write method.
 *
 * `sample.spellings` ([{spelling, barcode}], replay.js --spellings) stands for
 * the company's list of spellings, with the campaign's switch on (TAG-308).
 */
"use strict";

/** [docs]: data by document path. Only the filters those readers use. */
function sampleDb(docs) {
  const byCollection = new Map();
  for (const [path, data] of Object.entries(docs)) {
    const at = path.lastIndexOf("/");
    const base = path.slice(0, at);
    if (!byCollection.has(base)) byCollection.set(base, []);
    byCollection.get(base).push({ id: path.slice(at + 1), data: () => data });
  }
  const matches = (value, op, want) => {
    if (op === "==") return value === want;
    if (op === "in") return want.includes(value);
    if (op === "array-contains-any") return (value || []).some((v) => want.includes(v));
    throw new Error(`sampleDb: filter ${op}`);
  };
  const query = (base, filters) => ({
    where: (field, op, want) => query(base, [...filters, [field, op, want]]),
    get: async () => ({
      docs: (byCollection.get(base) || []).filter((d) => filters.every(([f, op, want]) => matches(d.data()[f], op, want))),
    }),
  });
  const collection = (base) => ({
    ...query(base, []),
    doc: (id) => ({
      get: async () => ({ exists: `${base}/${id}` in docs, data: () => docs[`${base}/${id}`] }),
      collection: (name) => collection(`${base}/${id}/${name}`),
    }),
  });
  return { collection, getAll: (...refs) => Promise.all(refs.map((r) => r.get())) };
}

/** The documents a sample stands for (tool/dev/tag101_fetch_prod_sample.js). */
function sampleDocs(sample, switches = []) {
  const docs = { [`events/${sample.eventId}`]: sample.event };
  for (const p of sample.catalog || []) docs[`company_products/${p.id}`] = p;
  for (const p of sample.productSet || []) docs[`events/${sample.eventId}/products/${p.id}`] = p.data;
  if (sample.spellings) {
    const { SPELLINGS, SPELLINGS_META, spellingDocId, spellingSlug } = require("../../functions/company_spellings");
    docs[`events/${sample.eventId}`] = { ...sample.event, companySpellings: true };
    const slug = spellingSlug(sample.event.companySlug);
    for (const s of sample.spellings) docs[`${SPELLINGS}/${spellingDocId(slug, s.spelling)}`] = { ...s, companySlug: slug, active: true };
    docs[`${SPELLINGS_META}/${slug}`] = { version: 1 };
  }
  docs["system_settings/scan_server"] = Object.fromEntries(switches.map((s) => [s, true]));
  return docs;
}

module.exports = { sampleDb, sampleDocs };
