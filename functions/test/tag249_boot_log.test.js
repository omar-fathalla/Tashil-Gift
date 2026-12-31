/** TAG-249: the page-open time report, page side and server side. */
const test = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const vm = require("node:vm");
const { handleBootLog, parseBootReport, networkOf } = require("../boot_log");
const { handleSharePreview, setIndexHtmlFetcherForTest } = require("../share_preview");

const cut = (text, name) => {
  const start = text.indexOf("// tashil-boot-log:start");
  const end = text.indexOf("// tashil-boot-log:end");
  assert.ok(start > 0 && end > start, name);
  return text.slice(start, end);
};
const script = cut(fs.readFileSync(path.join(__dirname, "../../web/index.html"), "utf8"), "index.html");

function response() {
  return {
    code: 200, headers: {}, body: "",
    set(k, v) { this.headers[k.toLowerCase()] = v; return this; },
    status(c) { this.code = c; return this; },
    send(b) { this.body = b; return this; },
    end() { return this; },
  };
}

function page({ host = "gift.sw-point.com", pathname = "/c/2027", noBeacon = false, files = { __tashilFiles: "cdn" } } = {}) {
  const sent = [];
  const on = {};
  let now = 0;
  const add = (type, fn) => { (on[type] ||= []).push(fn); };
  const document = { visibilityState: "visible", addEventListener: add };
  vm.runInNewContext(script, {
    window: { location: { hostname: host, pathname }, performance: {}, addEventListener: add, ...files },
    document,
    navigator: { sendBeacon: noBeacon ? undefined : (url, body) => sent.push({ url, ...JSON.parse(body) }) },
    performance: {
      now: () => now,
      getEntriesByType: (t) => (t === "navigation" ? [{ responseEnd: 300 }] : [
        { name: "https://x/main.dart.js", startTime: 500, responseEnd: 8900, transferSize: 2335075, decodedBodySize: 11498812 },
        // TAG-249: Flutter asks for it again, answered from the browser cache.
        { name: "https://x/main.dart.js", startTime: 8950, responseEnd: 9000, transferSize: 300, decodedBodySize: 11498812 },
        { name: "https://x/canvaskit.wasm", responseEnd: 9900 },
      ]),
    },
  });
  return { sent, document, fire: (type, at) => { now = at; (on[type] || []).forEach((f) => f()); } };
}

test("the served fallback page carries the same script as index.html", async () => {
  setIndexHtmlFetcherForTest(async () => "");
  const res = response();
  const db = { collection: () => { throw new Error("no db"); } };
  await handleSharePreview({ method: "GET", path: "/c/2027", query: {}, headers: {} }, res, db);
  setIndexHtmlFetcherForTest(null);
  assert.equal(cut(res.body, "fallback"), script);
});

test("first frame sends one finished report, without the slug", () => {
  const p = page();
  p.fire("flutter-first-frame", 11000.4);
  p.fire("flutter-first-frame", 12000);
  p.fire("pagehide", 60000);
  assert.equal(p.sent.length, 1);
  assert.equal(p.sent[0].url, "https://us-central1-tashil-gift.cloudfunctions.net/logBootTime");
  assert.equal(p.sent[0].done, true);
  assert.equal(p.sent[0].page, "c");
  assert.equal(JSON.stringify(p.sent[0]).includes("2027"), false);
  const logged = parseBootReport(JSON.stringify(p.sent[0]));
  assert.equal(logged.ms, 11000);
  assert.equal(logged.jsEndMs, 9000);
  assert.equal(logged.jsSize, 11498812);
  assert.equal(logged.jsStartMs, 500);
  assert.equal(logged.jsSentBytes, 2335375);
  assert.equal(logged.files, "cdn");
  assert.equal(logged.wasmEndMs, 9900);
});

test("TAG-276: why Cloudflare was given up, only for a page that did", () => {
  const p = page({ files: { __tashilFiles: "fallback", __tashilFilesFail: "stalled", __tashilFirstByteMs: 812 } });
  p.fire("flutter-first-frame", 11000);
  const logged = parseBootReport(JSON.stringify(p.sent[0]));
  assert.deepEqual([logged.files, logged.failKind, logged.firstByteMs], ["fallback", "stalled", 812]);

  const parse = (d) => parseBootReport(JSON.stringify({ done: true, ms: 1, ...d }));
  for (const kind of ["no_answer", "stalled", "http", "network", "script"]) {
    assert.equal(parse({ files: "fallback", fail: kind }).failKind, kind);
  }
  for (const d of [{ files: "fallback", fail: "drop table" }, { files: "fallback", fail: ["http"] }, { files: "cdn", fail: "http" }, {}]) {
    assert.equal(parse(d).failKind, null, "unknown, or a page from before this field: the line is still logged");
  }
  assert.equal(parse({ first: "812" }).firstByteMs, null);
});

test("a page closed before the first frame is counted once", () => {
  const p = page();
  p.document.visibilityState = "hidden";
  p.fire("visibilitychange", 40000);
  p.fire("pagehide", 40001);
  assert.equal(p.sent.length, 1);
  assert.equal(p.sent[0].done, false);
});

test("hidden, then back and painted: the same id finishes, marked hidden", () => {
  const p = page();
  p.document.visibilityState = "hidden";
  p.fire("visibilitychange", 5000);
  p.document.visibilityState = "visible";
  p.fire("visibilitychange", 9000);
  p.fire("flutter-first-frame", 15000);
  assert.deepEqual(p.sent.map((s) => s.done), [false, true]);
  assert.equal(p.sent[0].id, p.sent[1].id);
  assert.equal(p.sent[1].hid, true);
});

test("dev hosts report to dev only, unknown hosts report nowhere", () => {
  for (const host of ["tashil-gift-dev.web.app", "tashil-gift-dev--pr-9-abc.web.app", "gift-dev.sw-point.com"]) {
    const p = page({ host });
    p.fire("flutter-first-frame", 1);
    assert.equal(p.sent[0].url, "https://us-central1-tashil-gift-dev.cloudfunctions.net/logBootTime", host);
  }
  for (const host of ["localhost", "127.0.0.1", "tashil-gift.web.app.evil.com", "giftXsw-point.com"]) {
    const p = page({ host });
    p.fire("flutter-first-frame", 1);
    assert.equal(p.sent.length, 0, host);
  }
  const old = page({ noBeacon: true });
  old.fire("flutter-first-frame", 1);
  assert.equal(old.sent.length, 0);
});

test("only the first half of the address is kept", () => {
  assert.equal(networkOf("197.34.10.7"), "197.34");
  assert.equal(networkOf("2C0F:fc88:5::1"), "2c0f:fc88");
  assert.equal(networkOf("nonsense"), null);
});

test("server logs a clean line and refuses anything else", () => {
  const lines = [];
  const call = (body, method = "POST") => {
    const res = response();
    handleBootLog({ method, rawBody: Buffer.from(body), headers: { "x-forwarded-for": "197.34.10.7, 1.1.1.1", origin: "https://gift.sw-point.com" } }, res, (l) => lines.push(l));
    return res.code;
  };
  assert.equal(call(JSON.stringify({ done: true, ms: 5, page: "c", id: "abc1234567", name: "someone", net: "x\ny" })), 204);
  const line = JSON.parse(lines[0]);
  assert.equal(line.message, "page_boot");
  assert.equal(line.ipNet, "197.34");
  assert.equal(line.host, "gift.sw-point.com");
  assert.equal(line.net, null);
  assert.equal(lines[0].includes("someone") || lines[0].includes("10.7"), false);
  for (const bad of ["", "x", "null", "{}", JSON.stringify({ done: true, ms: -1 }), JSON.stringify({ done: true, ms: 1, pad: "x".repeat(2000) })]) {
    assert.equal(call(bad), 400, bad.slice(0, 20));
  }
  assert.equal(call("{}", "GET"), 405);
  assert.equal(lines.length, 1);
});
