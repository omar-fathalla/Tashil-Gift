// TAG-181: when the preview fails, the link still serves the app page with
// generic tags. A redirect to /index.html lost the path, and the app then
// opened the admin login.
const test = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const { handleSharePreview, clearSharePreviewCache, setIndexHtmlFetcherForTest } = require("../share_preview");

const indexHtml = fs
  .readFileSync(path.join(__dirname, "../../web/index.html"), "utf8")
  .replace("$FLUTTER_BASE_HREF", "/");

const BROWSER = "Mozilla/5.0 (Linux; Android 12; SM-M315F) Chrome/143 Mobile";
const CRAWLER = "WhatsApp/2.23";

const failingDb = {
  collection() {
    throw new Error("firestore down");
  },
};

function mockRes() {
  const res = {
    statusCode: 200,
    headers: {},
    headersSent: false,
    sends: 0,
    set(name, value) {
      res.headers[name.toLowerCase()] = value;
      return res;
    },
    status(code) {
      res.statusCode = code;
      return res;
    },
    send(body) {
      res.body = body;
      res.sends += 1;
      return res;
    },
    redirect(url) {
      res.redirected = url;
      return res;
    },
  };
  return res;
}

async function invokeFailing(t, { reqPath = "/c/almarai", userAgent = BROWSER, query = {}, fetcher, res = mockRes() } = {}) {
  const errors = t.mock.method(console, "error", () => {});
  t.mock.method(console, "warn", () => {});
  setIndexHtmlFetcherForTest(fetcher || (async () => indexHtml));
  clearSharePreviewCache();
  await handleSharePreview({ method: "GET", path: reqPath, query, headers: { "user-agent": userAgent } }, res, failingDb);
  return { res, logged: errors.mock.calls.map((call) => call.arguments[0]) };
}

function assertErrorPage({ res, logged }, shell) {
  assert.equal(res.redirected, undefined);
  assert.equal(res.statusCode, 200);
  assert.equal(res.sends, 1);
  assert.equal(res.headers["cache-control"], "no-store");
  assert.equal(res.headers["content-type"], "text/html; charset=utf-8");
  assert.equal(res.headers["x-share-preview-shell"], shell);
  assert.ok(res.body.includes("flutter_bootstrap.js"));
  assert.equal(/rel=["']?manifest/i.test(res.body), false, "no manifest (TAG-180)");
  assert.ok(logged.includes("Error generating share preview:"));
}

test.after(() => setIndexHtmlFetcherForTest(null));

for (const [who, userAgent] of [["browser", BROWSER], ["crawler", CRAWLER]]) {
  for (const reqPath of ["/c/almarai", "/portal/almarai"]) {
    test(`${who} ${reqPath}: a failed lookup serves index.html, not a redirect`, async (t) => {
      assertErrorPage(await invokeFailing(t, { reqPath, userAgent }), "index");
    });

    test(`${who} ${reqPath}: a failed lookup without index.html serves the fallback page`, async (t) => {
      assertErrorPage(await invokeFailing(t, { reqPath, userAgent, fetcher: async () => "" }), "fallback");
    });
  }
}

test("the error page ignores the query's company name and logo", async (t) => {
  const query = { companyName: "QueryCo", logo: "https://x.test/logo.png" };
  for (const fetcher of [async () => indexHtml, async () => ""]) {
    const { res } = await invokeFailing(t, { query, fetcher });
    assert.equal(res.body.includes("QueryCo"), false);
    assert.equal(res.body.includes("x.test/logo.png"), false);
    assert.match(res.body, /<title>[^<]*Tashil Gift<\/title>/);
  }
});

test("nothing more is sent when the response already started", async (t) => {
  const res = mockRes();
  res.headersSent = true;
  await invokeFailing(t, { res });
  assert.equal(res.sends, 0);
  assert.equal(res.redirected, undefined);
});
