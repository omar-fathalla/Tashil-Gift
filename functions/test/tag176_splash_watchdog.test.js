/** TAG-176: the splash watchdog must not cancel a slow download. */
const test = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const vm = require("node:vm");

const block = (file) => {
  const text = fs.readFileSync(path.join(__dirname, file), "utf8");
  const start = text.indexOf("// tashil-watchdog:start");
  const end = text.indexOf("// tashil-watchdog:end");
  assert.ok(start > 0 && end > start, file);
  return text.slice(start, end);
};
const index = block("../../web/index.html");
const fallback = block("../share_preview.js");

/** Runs the script on a fake clock (ms). files: [{name, at}] arrive at `at`. */
function run({ files = [], paintedAt = Infinity, unsupported = false, storage = new Map(), brokenStorage = false, until = 600000 }) {
  let now = 0;
  const timers = [];
  const reloads = [];
  const card = { classList: { add() {} }, children: [], appendChild(e) { this.children.push(e); } };
  const loader = { classList: { contains: () => now >= paintedAt }, querySelector: () => card };
  const window = { __tashilUnsupported: unsupported, tashilHardReload: () => reloads.push(now) };
  vm.runInNewContext(index, {
    window,
    document: {
      getElementById: (id) => (id === "app-splash-loader" ? loader : card.children.find((c) => c.id === id) || null),
      createElement: () => ({}),
    },
    performance: {
      now: () => now,
      getEntriesByType: () => files.filter((f) => f.at <= now).map((f) => ({ name: f.name, responseEnd: f.at })),
    },
    sessionStorage: {
      getItem: (k) => { if (brokenStorage) throw new Error("blocked"); return storage.get(k) ?? null; },
      setItem: (k, v) => storage.set(k, v),
    },
    setTimeout: (fn, ms) => timers.push({ fn, at: now + ms }),
  });
  while (timers.length) {
    timers.sort((a, b) => a.at - b.at);
    const next = timers.shift();
    if (next.at > until) break;
    now = next.at;
    next.fn();
  }
  return { reloads, card };
}
const main = (at) => ({ name: "https://x/main.dart.js", at });

test("both pages carry the same watchdog", () => assert.equal(index, fallback));

test("a download of 96 seconds followed by a slow start is left alone", () => {
  const r = run({ files: [main(96000), { name: "https://x/canvaskit.wasm", at: 130000 }], paintedAt: 190000 });
  assert.deepEqual(r.reloads, []);
  assert.equal(r.card.children.length, 2, "the manual button is offered");
});

test("a download that never arrives reloads once, at 3 minutes", () => {
  const storage = new Map();
  assert.deepEqual(run({ storage }).reloads, [180000]);
  assert.deepEqual(run({ storage }).reloads, [], "not again in the same session");
});

test("an app that hangs after its files arrived reloads 75 seconds later", () => {
  assert.deepEqual(run({ files: [main(5000)] }).reloads, [80000]);
});

test("files that keep arriving cannot hold the reload past 5 minutes", () => {
  const files = [main(5000), ...Array.from({ length: 60 }, (_, i) => ({ name: `https://x/f${i}`, at: 10000 * (i + 1) }))];
  assert.deepEqual(run({ files }).reloads, [300000]);
});

test("a normal start, an old browser and blocked storage never reload", () => {
  assert.deepEqual(run({ files: [main(3000)], paintedAt: 6000 }).reloads, []);
  const old = run({ unsupported: true });
  assert.deepEqual(old.reloads, []);
  assert.equal(old.card.children.length, 0);
  assert.deepEqual(run({ brokenStorage: true }).reloads, []);
});
