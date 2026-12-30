/**
 * The switches of the server side of the scan, in system_settings/scan_server.
 * Each is off when it is missing or the document cannot be read:
 *
 *  * compare        TAG-273: the silent comparison (scan_compare.js).
 *  * wideSetLookup  TAG-315: a big campaign's items are asked for up to 320
 *                   lines at once instead of 80 (campaign_product_set.js).
 *  * packedCatalog  TAG-315: a company's catalog is read from its packed copy
 *                   (packed_catalog.js).
 */
const SWITCH_DOC = "system_settings/scan_server";
const SWITCH_NAMES = ["compare", "wideSetLookup", "packedCatalog"];
const SWITCH_TTL_MS = 30 * 1000;

const switches = new WeakMap();

/** {compare, wideSetLookup, packedCatalog}, remembered for 30 seconds. */
async function scanSwitches(db) {
  const hit = switches.get(db);
  if (hit && Date.now() - hit.at < SWITCH_TTL_MS) return hit.values;
  let data = {};
  try {
    const snap = await db.doc(SWITCH_DOC).get();
    data = (snap.exists && snap.data()) || {};
  } catch (_) {
    data = {};
  }
  const values = Object.fromEntries(SWITCH_NAMES.map((name) => [name, data[name] === true]));
  switches.set(db, { values, at: Date.now() });
  return values;
}

module.exports = { SWITCH_DOC, SWITCH_NAMES, scanSwitches };
