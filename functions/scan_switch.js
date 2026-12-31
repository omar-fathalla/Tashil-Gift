/**
 * The switches of the server side of the scan, in system_settings/scan_server.
 * Each is off when it is missing or the document cannot be read:
 *
 *  * compare        TAG-273: the silent comparison (scan_compare.js).
 *  * wideSetLookup  TAG-315: a big campaign's items are asked for up to 320
 *                   lines at once instead of 80 (campaign_product_set.js).
 *  * packedCatalog  TAG-315: a company's catalog is read from its packed copy
 *                   (packed_catalog.js).
 *  * serverScan     TAG-273: whose receipts are read and judged on the server
 *                   (scan_receipt.js), `{on, campaigns, branches, rulesVersion}`.
 *                   campaigns: event ids, or "*" for all; an empty list is
 *                   nobody. branches: the reps' own branches (a phone that did
 *                   not pick one is out), empty = every branch.
 *                   rulesVersion: "current" or "previous".
 */
const SWITCH_DOC = "system_settings/scan_server";
const SWITCH_NAMES = ["compare", "wideSetLookup", "packedCatalog"];
const SWITCH_TTL_MS = 30 * 1000;

const switches = new WeakMap();

/** The document, remembered for 30 seconds. */
async function switchData(db) {
  const hit = switches.get(db);
  if (hit && Date.now() - hit.at < SWITCH_TTL_MS) return hit.data;
  let data = {};
  try {
    const snap = await db.doc(SWITCH_DOC).get();
    data = (snap.exists && snap.data()) || {};
  } catch (_) {
    data = {};
  }
  switches.set(db, { data, at: Date.now() });
  return data;
}

/** {compare, wideSetLookup, packedCatalog} */
async function scanSwitches(db) {
  const data = await switchData(db);
  return Object.fromEntries(SWITCH_NAMES.map((name) => [name, data[name] === true]));
}

const texts = (v) => (Array.isArray(v) ? v.filter((t) => typeof t === "string" && t.trim()).map((t) => t.trim()) : []);

/** Pure: the stored `serverScan` with nothing left to guess. */
function parseServerScan(raw) {
  const s = raw && typeof raw === "object" ? raw : {};
  return {
    on: s.on === true,
    campaigns: texts(s.campaigns),
    branches: texts(s.branches),
    rulesVersion: s.rulesVersion === "previous" ? "previous" : "current",
  };
}

/** `{rulesVersion}` when the server scans for all of [eventIds] and this branch, else null. */
async function serverScanFor(db, eventIds, branchId) {
  const s = parseServerScan((await switchData(db)).serverScan);
  if (!s.on || !eventIds.length) return null;
  if (!s.campaigns.includes("*") && !eventIds.every((id) => s.campaigns.includes(id))) return null;
  if (s.branches.length && !s.branches.includes(branchId)) return null;
  return { rulesVersion: s.rulesVersion };
}

module.exports = { SWITCH_DOC, SWITCH_NAMES, scanSwitches, parseServerScan, serverScanFor };
