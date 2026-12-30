// TAG-273: the app's scan rules, compiled from Dart by tool/scan_server/build.sh.
// Used by onReceiptCreatedScanCompare (scan_compare.js), which only logs.
const crypto = require("node:crypto");
const fs = require("node:fs");
const path = require("node:path");
const vm = require("node:vm");

/**
 * Loads one compiled bundle. The Dart output wants a browser-like `self` and
 * hangs its functions on globalThis; it gets an object of its own, so nothing
 * leaks into the process and two versions can be loaded side by side.
 *
 * [loadMembers] (eventId, lines) resolves to the `rules` of
 * resolveReceiptProductSets. Without it a set-backed campaign is refused with
 * the code `product_set_unavailable`, never judged on empty lists.
 */
function loadScanRules({ file = path.join(__dirname, "scan_rules.js"), loadMembers } = {}) {
  const scope = Object.create(globalThis);
  scope.self = scope;
  scope.globalThis = scope;
  const code = fs.readFileSync(file, "utf8");
  vm.compileFunction(code, ["self", "globalThis"], { filename: file }).call(scope, scope, scope);
  const api = scope.tashilScan;
  if (loadMembers) {
    api.setMemberLoader(async (eventId, lines) => JSON.stringify(await loadMembers(eventId, JSON.parse(lines))));
  }
  const answer = (name) => async (input) => {
    const result = JSON.parse(await api[name](JSON.stringify(input)));
    if (result.error) throw Object.assign(new Error(result.error), { code: result.error });
    return result;
  };
  // Inputs and answers: the functions of the same name in tool/scan_server/scan_core.dart.
  return {
    judgeReceipt: answer("judgeReceipt"),
    judgeReading: answer("judgeReading"),
    buildInstructions: (input) => api.buildInstructions(JSON.stringify(input)),
    ruleCatalog: (input) => JSON.parse(api.ruleCatalog(JSON.stringify(input))),
    linesForCatalog: (input) => JSON.parse(api.linesForCatalog(JSON.stringify(input))),
    originalLines: (input) => JSON.parse(api.originalLines(JSON.stringify(input))),
    /** Which rules answered: the start of the bundle's SHA-256. */
    version: crypto.createHash("sha256").update(code).digest("hex").slice(0, 12),
  };
}

module.exports = { loadScanRules };
