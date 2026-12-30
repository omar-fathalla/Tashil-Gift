/**
 * TAG-315: a company's whole catalog in a few documents, so a new instance
 * does not read one document per item (8000 reads) for its first receipt.
 *
 * company_catalog_packed/{slugs}_{part}: {catalog, key, part, parts, builtAtMs,
 * items} where `items` is a JSON string (a list field would be indexed item by
 * item). `key` is `slug@version` of company_products_meta for every slug, read
 * BEFORE the items were, so a copy built while items were being edited never
 * matches the version that follows. A copy is used only when its key is the
 * current one and every part is there; anything else is a normal read.
 *
 * Built by loadCatalog after a full read, not by the product trigger: an
 * import of 8000 items would build it 8000 times. Prices are in it, so the
 * rules refuse every client.
 */
const COLLECTION = "company_catalog_packed";
/** Smaller catalogs are read fast enough as they are. */
const MIN_ITEMS = 500;
const MAX_PART_BYTES = 900 * 1000;
/** A version bump can be lost (onCompanyProductWritten): rebuilt once a day. */
const MAX_AGE_MS = 24 * 60 * 60 * 1000;

const catalogId = (slugs) => slugs.map(encodeURIComponent).join("+");

/** [items] as JSON lists of at most [maxBytes] each, in order. */
function split(items, maxBytes = MAX_PART_BYTES) {
  const parts = [];
  let part = [];
  let size = 2;
  for (const item of items) {
    const json = JSON.stringify(item);
    const bytes = Buffer.byteLength(json) + 1;
    if (part.length && size + bytes > maxBytes) {
      parts.push(`[${part.join(",")}]`);
      part = [];
      size = 2;
    }
    part.push(json);
    size += bytes;
  }
  if (part.length) parts.push(`[${part.join(",")}]`);
  return parts;
}

/** The items of the copy built at [key], or null when it cannot be used. */
async function readPacked(db, slugs, key, nowMs) {
  try {
    const snap = await db.collection(COLLECTION).where("catalog", "==", catalogId(slugs)).get();
    const docs = snap.docs.map((d) => d.data()).filter((d) => d.key === key).sort((a, b) => a.part - b.part);
    if (!docs.length || docs.length !== docs[0].parts) return null;
    const { builtAtMs } = docs[0];
    if (docs.some((d, i) => d.part !== i || d.parts !== docs.length || d.builtAtMs !== builtAtMs)) return null;
    if (!(nowMs - builtAtMs < MAX_AGE_MS)) return null;
    return docs.flatMap((d) => JSON.parse(d.items));
  } catch (_) {
    return null;
  }
}

/** Replaces the copy in one batch. A failure only means the next read is a full one. */
async function writePacked(db, slugs, key, items, nowMs, { maxBytes } = {}) {
  if (items.length < MIN_ITEMS) return 0;
  try {
    const col = db.collection(COLLECTION);
    const catalog = catalogId(slugs);
    const parts = split(items, maxBytes);
    const old = await col.where("catalog", "==", catalog).select("part").get();
    const batch = db.batch();
    const ids = parts.map((_, i) => `${catalog}_${i}`);
    for (const d of old.docs) if (!ids.includes(d.id)) batch.delete(col.doc(d.id));
    parts.forEach((json, i) => batch.set(col.doc(ids[i]), {
      catalog, key, part: i, parts: parts.length, builtAtMs: nowMs, items: json,
    }));
    await batch.commit();
    return parts.length;
  } catch (e) {
    console.warn(JSON.stringify({ severity: "WARNING", fn: "packedCatalog", failed: String((e && e.code) || (e && e.name) || "error") }));
    return 0;
  }
}

module.exports = { COLLECTION, MIN_ITEMS, MAX_AGE_MS, readPacked, writePacked, split };
