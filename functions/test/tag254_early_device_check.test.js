/** TAG-254: the reCAPTCHA script starts early, on rep links only. */
const test = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const vm = require("node:vm");

const root = path.join(__dirname, "../..");
const read = (p) => fs.readFileSync(path.join(root, p), "utf8");
const bootstrap = read("web/flutter_bootstrap.js")
  .replace("{{flutter_js}}", "").replace("{{flutter_build_config}}", "")
  .replace("{{flutter_service_worker_version}}", "null")
  .replaceAll("import(kit + 'canvaskit.js')", "null");
const SCRIPT = "https://www.google.com/recaptcha/enterprise.js?render=explicit";
const ok = () => Promise.resolve(new Response("x"));

/** Opens [url]; `steps` is the order of what the page did. */
async function open(url, { answer = ok, saved = {}, page = {}, appendFails = false } = {}) {
  const at = new URL(url);
  const steps = [];
  const added = [];
  const errors = [];
  const real = { on: {}, addEventListener(name, fn) { this.on[name] = fn; } };
  const window = {
    location: { hostname: at.hostname, pathname: at.pathname, hash: at.hash },
    AbortController, ReadableStream, addEventListener: (_, fn) => errors.push(fn), ...page,
  };
  vm.runInNewContext(bootstrap, {
    window, AbortController, Intl, Promise, Date, console: { warn() {} },
    navigator: { vendor: "Apple", userAgent: "Safari" },
    localStorage: { getItem: (k) => saved[k] ?? null, setItem: (k, v) => { saved[k] = v; } },
    setTimeout: (fn, ms) => setTimeout(fn, ms / 400), clearTimeout,
    fetch: (file) => answer(file).then((r) => { steps.push("file"); return r; }),
    document: {
      createElement: () => ({}),
      querySelector: () => real,
      head: { appendChild(script) {
        if (appendFails) throw new Error("blocked");
        steps.push("device check");
        added.push(script);
      } },
    },
    _flutter: { loader: { load: () => steps.push("app") } },
  });
  await new Promise((r) => setTimeout(r, 80));
  return { steps, added, window, real, saved, fail: (src) => errors.forEach((fn) => fn({ target: { tagName: "SCRIPT", src } })) };
}

const dev = "https://tashil-gift-dev.web.app";

test("rep links: once, after the big files and before the app; also old # links and capitals", async () => {
  for (const link of ["/c/2027", "/C/2027", "/client/x", "/promoter/x", "/submit", "/e/1", "/event/1", "/#/c?company=x", "/#!/c/x"]) {
    const page = await open(dev + link);
    assert.deepEqual(page.steps, ["file", "file", "file", "device check", "app"], link);
    assert.equal(page.added[0].src, SCRIPT);
  }
});

test("admin and portal links never ask for it", async () => {
  for (const link of ["/", "/login", "/admin", "/portal/x", "/ops/x", "/ep/1", "/p/x", "/portal/x#/c/x"]) {
    assert.deepEqual((await open(dev + link)).added, [], link);
  }
});

test("fallback, skipped and unknown hosts leave it to Firebase", async () => {
  const blocked = { answer: () => Promise.reject(new TypeError("blocked")) };
  const first = await open(`${dev}/c/x`, blocked);
  assert.equal(first.window.__tashilFiles, "fallback");
  const second = await open(`${dev}/c/x`, { saved: first.saved });
  assert.equal(second.window.__tashilFiles, "skipped");
  const local = await open("http://localhost/c/x");
  assert.equal(local.window.__tashilFiles, "site");
  for (const page of [first, second, local]) assert.deepEqual(page.steps.filter((s) => s !== "file"), ["app"]);
});

test("main.dart.js breaks after the Cloudflare start: the app starts again, the script does not", async () => {
  const page = await open(`${dev}/c/x`);
  page.fail("https://gift-dev.sw-point.com/main.dart.js");
  assert.equal(page.window.__tashilFiles, "fallback");
  assert.equal(page.steps.filter((s) => s === "app").length, 2);
  assert.equal(page.added.length, 1);
});

test("already loaded, or the page refuses the script: the app still starts from Cloudflare", async () => {
  const loaded = await open(`${dev}/c/x`, { page: { grecaptcha: { enterprise: {} } } });
  const refused = await open(`${dev}/c/x`, { appendFails: true });
  for (const page of [loaded, refused]) {
    assert.deepEqual(page.added, []);
    assert.equal(page.window.__tashilFiles, "cdn");
    assert.equal(page.steps.filter((s) => s === "app").length, 1);
  }
});

test("the second reCAPTCHA file fails: the empty shell goes, so Firebase loads its own", async () => {
  const page = await open(`${dev}/c/x`);
  page.window.grecaptcha = { enterprise: { ready() {} } };
  page.added[0].onload();
  assert.ok(page.window.grecaptcha);
  page.real.on.error();
  assert.equal(page.window.grecaptcha, undefined);
});

test("the rep links are the ones in anonymous_session_policy.dart", () => {
  const list = (text) => [...text.matchAll(/'([a-z]+)'/g)].map((m) => m[1]).sort();
  const dart = /kRepLinkRoots = \{([^}]*)\}/.exec(read("lib/core/services/anonymous_session_policy.dart"))[1];
  const js = /REP_ROOTS = \[([^\]]*)\]/.exec(bootstrap)[1];
  assert.deepEqual(list(js), list(dart));
  assert.ok(list(js).length > 0);
});
