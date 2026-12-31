// TAG-273: the app's scan rules, compiled from Dart by tool/scan_server/build.sh.
// Used by onReceiptCreatedScanCompare (scan_compare.js), which only logs, and by
// scanReceipt (scan_receipt.js), off unless its switch is on.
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
    /** [host] is an object of async functions: read, catalog and prices. */
    scanReceipt: async (input, host) => {
      const result = JSON.parse(await api.scanReceipt(JSON.stringify(input), async (what, data) =>
        JSON.stringify((await host[what](JSON.parse(data))) ?? null)));
      if (result.error) throw Object.assign(new Error(result.message || result.error), { code: result.error });
      return result;
    },
    /** Which rules answered: the start of the bundle's SHA-256. */
    version: crypto.createHash("sha256").update(code).digest("hex").slice(0, 12),
  };
}

/**
 * The rules and the reading request (reading_request.json) of one version:
 * "current", or "previous" from functions/scan/previous when a deploy carries
 * the last good pair next to the new one. A missing previous pair answers with
 * the current one.
 */
function loadScanVersion(name, { loadMembers } = {}) {
  let dir = __dirname;
  if (name === "previous") {
    const kept = path.join(__dirname, "previous");
    if (["scan_rules.js", "reading_request.json"].every((f) => fs.existsSync(path.join(kept, f)))) dir = kept;
    else console.warn("scan: no previous rules in this deploy; the current ones answer.");
  }
  return {
    rules: loadScanRules({ file: path.join(dir, "scan_rules.js"), loadMembers }),
    request: JSON.parse(fs.readFileSync(path.join(dir, "reading_request.json"), "utf8")),
  };
}

module.exports = { loadScanRules, loadScanVersion };
