/**
 * TAG-99 (phase 1A): Firestore storage size of a document, using the
 * documented formula (https://firebase.google.com/docs/firestore/storage-size),
 * not the JSON length. Same numbers as lib/core/utils/firestore_doc_size.dart
 * (parity: test/fixtures/firestore_doc_size_cases.json).
 *
 *  * string: UTF-8 bytes + 1; number, Timestamp, Date, sentinel: 8;
 *    boolean, null: 1; array: sum of its values; map: sum of (key + value).
 *  * document: name (each path segment + 1, plus 16) + fields + 32.
 */
const WARN_BYTES = 800 * 1024;
const BLOCK_BYTES = 1000 * 1024;

const strBytes = (s) => Buffer.byteLength(s, "utf8") + 1;

function valueBytes(v) {
  if (v === null || v === undefined) return 1;
  if (typeof v === "string") return strBytes(v);
  if (typeof v === "boolean") return 1;
  if (typeof v === "number" || typeof v === "bigint") return 8;
  if (Array.isArray(v)) return v.reduce((acc, x) => acc + valueBytes(x), 0);
  if (v instanceof Date) return 8;
  if (Buffer.isBuffer(v)) return v.length;
  if (typeof v === "object") {
    const proto = Object.getPrototypeOf(v);
    // Timestamp, FieldValue sentinels, GeoPoint ... (class instances).
    if (proto && proto !== Object.prototype) {
      if (typeof v.latitude === "number" && typeof v.longitude === "number") return 16;
      if (typeof v.path === "string" && typeof v.id === "string") return strBytes(v.path) + 16;
      return 8;
    }
    return fieldsBytes(v);
  }
  return 8;
}

function fieldsBytes(map) {
  let total = 0;
  for (const [k, v] of Object.entries(map || {})) {
    if (v === undefined) continue;
    total += strBytes(k) + valueBytes(v);
  }
  return total;
}

function docNameBytes(path) {
  return String(path || "").split("/").filter(Boolean).reduce((acc, seg) => acc + strBytes(seg), 0) + 16;
}

function documentBytes(path, data) {
  return docNameBytes(path) + fieldsBytes(data) + 32;
}

module.exports = { WARN_BYTES, BLOCK_BYTES, valueBytes, fieldsBytes, docNameBytes, documentBytes };
