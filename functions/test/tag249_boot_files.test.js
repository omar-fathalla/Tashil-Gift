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

/** Runs the page side; `answer(url)` is what Cloudflare does. */
async function open(hostname, answer, saved = {}) {
  const loads = [];
  const asked = [];
  const errors = [];
  const window = { location: { hostname }, AbortController, ReadableStream, addEventListener: (_, fn) => errors.push(fn) };
  vm.runInNewContext(bootstrap.replaceAll("import(kit + 'canvaskit.js')", "null"), {
    window, AbortController, Intl, Promise, Date, console: { warn() {} },
    navigator: { vendor: "Apple", userAgent: "Safari" },
    localStorage: { getItem: (k) => saved[k] ?? null, setItem: (k, v) => { saved[k] = v; } },
    setTimeout: (fn, ms) => setTimeout(fn, ms / 400), clearTimeout,
    fetch: (url) => { asked.push(url); return answer(url); },
    _flutter: { loader: { load: (options) => loads.push(options) } },
  });
  await new Promise((r) => setTimeout(r, 80));
  return { loads, asked, saved, fail: (src) => errors.forEach((fn) => fn({ target: { tagName: "SCRIPT", src } })), source: window.__tashilFiles };
}

test("no answer, an error or a stall opens from Firebase once, and the next open skips Cloudflare", async () => {
  const half = () => new Response(new ReadableStream({ start(c) { c.enqueue(new Uint8Array(9)); } }));
  for (const answer of [
    () => Promise.reject(new TypeError("blocked")),
    () => Promise.resolve(new Response("", { status: 502 })),
    () => new Promise(() => {}),
    () => Promise.resolve(half()),
  ]) {
    const first = await open("gift.sw-point.com", answer);
    assert.equal(first.source, "fallback");
    assert.equal(first.loads.length, 1);
    assert.equal(first.loads[0].config, undefined);
    const second = await open("gift.sw-point.com", answer, first.saved);
    assert.equal(second.source, "skipped");
    assert.equal(second.asked.length, 0);
    assert.equal(second.loads.length, 1);
  }
});

test("all files arrived: Flutter starts from Cloudflare; a part that fails later sends the reload to Firebase", async () => {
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
  assert.equal(page.loads.length, 1);
  assert.equal((await open("gift.sw-point.com", ok, page.saved)).source, "skipped");

  const broken = await open("gift.sw-point.com", ok);
  broken.fail(`${files}/main.dart.js`);
  assert.equal(broken.loads.length, 2);
  assert.equal(broken.loads[1].config, undefined);
});

test("previews and unknown hosts never ask Cloudflare", async () => {
  for (const host of ["tashil-gift-dev--pr-9-abc.web.app", "localhost", "gift-dev.sw-point.com"]) {
    const page = await open(host, () => assert.fail("asked"));
    assert.equal(page.source, "site");
    assert.equal(page.loads.length, 1);
  }
});

test("every file host is allowed by the CSP and known to the Worker", () => {
  const csp = /"value": "(default-src[^"]*)"/.exec(read("firebase.json"))[1];
  const worker = read("tool/cdn/files_worker.js");
  const hosts = new Set(bootstrap.match(/https:\/\/gift-[a-z]+\.sw-point\.com/g));
  assert.equal(hosts.size, 2);
  for (const host of hosts) {
    for (const rule of ["script-src", "connect-src"]) {
      const list = csp.split(";").find((part) => part.trim().startsWith(`${rule} `));
      assert.ok(list.split(" ").includes(host), `${rule} ${host}`);
    }
    assert.ok(worker.includes(`"${new URL(host).hostname}"`), host);
  }
});
