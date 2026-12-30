// TAG-273: the app's scan rules, compiled from Dart by tool/scan_server/build.sh.
// Not used by any function yet.
const fs = require("node:fs");
const path = require("node:path");
const vm = require("node:vm");

/**
 * Loads one compiled bundle. The Dart output wants a browser-like `self` and
 * hangs its functions on globalThis; it gets an object of its own, so nothing
 * leaks into the process and two versions can be loaded side by side.
 */
function loadScanRules(file = path.join(__dirname, "scan_rules.js")) {
  const scope = Object.create(globalThis);
  scope.self = scope;
  scope.globalThis = scope;
  const code = fs.readFileSync(file, "utf8");
  vm.compileFunction(code, ["self", "globalThis"], { filename: file }).call(scope, scope, scope);
  const api = scope.tashilScan;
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
  };
}

module.exports = { loadScanRules };
