/** TAG-249: big boot files from Cloudflare, with Firebase as the fallback. */
const test = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const vm = require("node:vm");

const root = path.join(__dirname, "../..");
const read = (p) => fs.readFileSync(path.join(root, p), "utf8");
const bootstrap = read("web/flutter_bootstrap.js")
  .replace("{{flutter_js}}", "").replace("{{flutter_build_config}}", "")
  .replace("{{flutter_service_worker_version}}", "null");

/** Runs the page side; `answer(url)` is what Cloudflare does. [speed] = page ms per test ms. */
async function open(hostname, answer, saved = {}, { speed = 400, importKit = "null", wait = 80 } = {}) {
  const loads = [];
  const asked = [];
  const errors = [];
  const window = { location: { hostname }, AbortController, ReadableStream, addEventListener: (_, fn) => errors.push(fn) };
  vm.runInNewContext(bootstrap.replaceAll("import(kit + 'canvaskit.js')", `Promise.resolve(${importKit})`), {
    window, AbortController, Intl, Promise, Date, console: { warn() {} },
    navigator: { vendor: "Apple", userAgent: "Safari" },
    localStorage: { getItem: (k) => saved[k] ?? null, setItem: (k, v) => { saved[k] = v; } },
    setTimeout: (fn, ms) => setTimeout(fn, ms / speed), clearTimeout,
    fetch: (url) => { asked.push(url); return answer(url); },
    _flutter: { loader: { load: (options) => loads.push(options) } },
  });
  await new Promise((r) => setTimeout(r, wait));
  return { loads, asked, saved, fail: (src) => errors.forEach((fn) => fn({ target: { tagName: "SCRIPT", src } })), source: window.__tashilFiles, why: window.__tashilFilesFail, firstByteMs: window.__tashilFirstByteMs, skipFileCopy: window.tashilSkipFileCopy };
}

test("no answer, an error or a stall opens from Firebase once, and the next open skips Cloudflare", async () => {
  const half = () => new Response(new ReadableStream({ start(c) { c.enqueue(new Uint8Array(9)); } }));
  for (const [why, answer] of [
    ["network", () => Promise.reject(new TypeError("blocked"))],
    ["http", () => Promise.resolve(new Response("", { status: 502 }))],
    ["no_answer", () => new Promise(() => {})],
    ["stalled", () => Promise.resolve(half())],
  ]) {
    const first = await open("gift.sw-point.com", answer);
    assert.equal(first.source, "fallback");
    assert.equal(first.why, why);
    assert.equal(first.loads.length, 1);
    assert.equal(first.loads[0].config, undefined);
    const second = await open("gift.sw-point.com", answer, first.saved);
    assert.equal(second.source, "skipped");
    assert.equal(second.why, undefined);
    assert.equal(second.asked.length, 0);
    assert.equal(second.loads.length, 1);
  }
});

/** One test ms = 20 page ms: 4 seconds are 200 ms here, 8 seconds 400. */
const SLOW = 20;
const pageMs = (ms) => new Promise((resolve) => setTimeout(resolve, ms / SLOW));
const at = (ms) => ({ speed: SLOW, wait: ms / SLOW });

test("TAG-276: not one answer in 4 seconds opens from Firebase; one answer gives the others the full 8", async () => {
  const silent = () => new Promise(() => {});
  assert.equal((await open("gift.sw-point.com", silent, {}, at(3000))).source, undefined, "still waiting at 3 seconds");
  const none = await open("gift.sw-point.com", silent, {}, at(5000));
  assert.deepEqual([none.source, none.why, none.firstByteMs], ["fallback", "no_answer", undefined]);

  const oneOnly = (url) => (url.endsWith(".wasm") ? Promise.resolve(new Response("x")) : silent());
  assert.equal((await open("gift.sw-point.com", oneOnly, {}, at(6500))).source, undefined, "Cloudflare is reachable");
  const stalled = await open("gift.sw-point.com", oneOnly, {}, at(10000));
  assert.deepEqual([stalled.source, stalled.why], ["fallback", "stalled"]);
  assert.ok(stalled.firstByteMs >= 0);
});

test("TAG-276: a slow network that answers and keeps sending is left to finish", async () => {
  const slow = async () => {
    await pageMs(3000);
    let left = 4;
    return new Response(new ReadableStream({
      async pull(c) {
        await pageMs(3000);
        if (left-- > 0) c.enqueue(new Uint8Array(9));
        else c.close();
      },
    }));
  };
  const done = await open("gift.sw-point.com", slow, {}, at(24000));
  assert.equal(done.source, "cdn");
  assert.equal(done.why, undefined);
  assert.equal(done.loads.length, 1);
});

test("TAG-276: a file the browser refuses to run says script, before and after the start", async () => {
  const ok = () => Promise.resolve(new Response("x"));
  const refused = await open("gift.sw-point.com", ok, {}, { importKit: "Promise.reject(new Error('blocked'))" });
  assert.deepEqual([refused.source, refused.why, refused.loads.length], ["fallback", "script", 1]);
});

test("all files arrived: Flutter starts from Cloudflare; a part the page needs sends the reload to Firebase, a failed sound does not", async () => {
  const ok = () => Promise.resolve(new Response("x"));
  const files = "https://gift-files.sw-point.com";
  const page = await open("gift.sw-point.com", ok);
  assert.equal(page.source, "cdn");
  assert.equal(page.loads.length, 1);
  assert.equal(page.loads[0].config.entrypointBaseUrl, `${files}/`);
  assert.equal(page.loads[0].config.canvasKitBaseUrl, `${files}/canvaskit/`);
  page.fail("https://www.gstatic.com/other.js");
  assert.deepEqual(page.saved, {});
  page.fail(`${files}/main.dart.js_1.part.js`);
  assert.deepEqual(page.saved, {});
  page.skipFileCopy();
  assert.equal(page.loads.length, 1);
  assert.equal((await open("gift.sw-point.com", ok, page.saved)).source, "skipped");

  const broken = await open("gift.sw-point.com", ok);
  broken.fail(`${files}/main.dart.js`);
  assert.equal(broken.loads.length, 2);
  assert.equal(broken.loads[1].config, undefined);
  assert.equal(broken.saved.tashil_files_failed_at > 0, true);
});

test("previews and unknown hosts never ask Cloudflare", async () => {
  for (const host of ["tashil-gift-dev--pr-9-abc.web.app", "localhost", "gift-dev.sw-point.com"]) {
    const page = await open(host, () => assert.fail("asked"));
    assert.equal(page.source, "site");
    assert.equal(page.loads.length, 1);
  }
});

test("every file host is allowed by the CSP", () => {
  const csp = /"value": "(default-src[^"]*)"/.exec(read("firebase.json"))[1];
  const hosts = new Set(bootstrap.match(/https:\/\/gift-[a-z]+\.sw-point\.com/g));
  assert.equal(hosts.size, 2);
  for (const host of hosts) {
    for (const rule of ["script-src", "connect-src"]) {
      const list = csp.split(";").find((part) => part.trim().startsWith(`${rule} `));
      assert.ok(list.split(" ").includes(host), `${rule} ${host}`);
    }
  }
});
