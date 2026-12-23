// TAG-123: links served by sharePreview are built from the deployed
// index.html, with only the share-meta block swapped for the campaign tags.
const test = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const {
  handleSharePreview,
  clearSharePreviewCache,
  setIndexHtmlFetcherForTest,
} = require("../share_preview");

const repoIndexHtml = fs
  .readFileSync(path.join(__dirname, "../../web/index.html"), "utf8")
  .replace("$FLUTTER_BASE_HREF", "/");

// What tool/ci/stamp_env.py leaves in build/web/index.html for dev.
const devIndexHtml = repoIndexHtml.replace(
  /(<link rel="preconnect" href="https:\/\/)us-central1-[a-z0-9-]+\.cloudfunctions\.net(")/,
  "$1us-central1-tashil-gift-dev.cloudfunctions.net$2",
);

function db(seed = {}) {
  const docs = new Map(Object.entries(seed));
  return {
    collection(name) {
      return {
        doc(id) {
          return {
            async get() {
              const data = docs.get(`${name}/${id}`);
              return { exists: data !== undefined, data: () => (data === undefined ? undefined : { ...data }) };
            },
          };
        },
        where(field, _op, value) {
          const q = {
            limit() {
              return q;
            },
            async get() {
              const found = [];
              for (const [key, data] of docs) {
                if (key.startsWith(`${name}/`) && data[field] === value) found.push({ data: () => ({ ...data }) });
              }
              return { empty: found.length === 0, docs: found, size: found.length };
            },
          };
          return q;
        },
      };
    },
  };
}

function mockRes() {
  const res = {
    statusCode: 200,
    headers: {},
    set(name, value) {
      res.headers[String(name).toLowerCase()] = value;
      return res;
    },
    status(code) {
      res.statusCode = code;
      return res;
    },
    send(body) {
      res.body = body;
      return res;
    },
    redirect(url) {
      res.redirected = url;
      res.statusCode = 302;
      return res;
    },
  };
  return res;
}

const SEED = {
  "events/ev1": {
    eventName: "حملة الشتاء",
    targetCompany: "Almarai",
    companySlug: "almarai",
    isActive: true,
    companyLogoUrl: "https://example.com/logo.png",
  },
};

async function invoke({ reqPath = "/c/almarai", query = {}, fetcher, seed = SEED } = {}) {
  setIndexHtmlFetcherForTest(fetcher || (async () => repoIndexHtml));
  clearSharePreviewCache();
  const res = mockRes();
  await handleSharePreview(
    { method: "GET", path: reqPath, query, headers: { "user-agent": "WhatsApp/2.23" } },
    res,
    db(seed),
  );
  return res;
}

function count(haystack, needle) {
  return haystack.split(needle).length - 1;
}

// TAG-129: the boot splash is the word "Tashil" and an M3 progress bar only.
function assertTashilSplash(body) {
  const loader = body.match(/<div id="app-splash-loader">[\s\S]*?\n  <\/div>\n/);
  assert.ok(loader, "splash markup");
  const splash = loader[0];
  assert.match(splash, /<div id="splash-wordmark" lang="en" dir="ltr">Tashil<\/div>/);
  assert.match(splash, /class="splash-card"/);
  assert.match(splash, /role="progressbar" aria-label="جاري التحميل"/);
  const visibleText = splash.replace(/<[^>]*>/g, " ").replace(/\s+/g, " ").trim();
  assert.equal(visibleText, "Tashil");
  for (const gone of ["splash-logo-badge", "جاري تهيئة", "تسهيل جيفت", "splash-subtitle"]) {
    assert.equal(splash.includes(gone), false, gone);
  }
  assert.equal(body.includes("جاري تهيئة"), false);
  assert.equal(body.includes('class="splash-logo-badge"'), false);
}

// TAG-180: the manifest's start_url is /, the admin login.
function assertNoManifest(body) {
  assert.equal(/rel=["']?manifest/.test(body), false);
}

test.after(() => setIndexHtmlFetcherForTest(null));

test("index.html itself (the admin page) keeps the manifest", () => {
  assert.equal(count(repoIndexHtml, '<link rel="manifest" href="manifest.json">'), 1);
});

for (const reqPath of ["/c/almarai", "/portal/almarai", "/ops/almarai"]) {
  test(`${reqPath} is the index.html shell with the campaign tags`, async () => {
    const res = await invoke({ reqPath });
    assert.equal(res.statusCode, 200);
    assert.equal(res.headers["x-share-preview-shell"], "index");
    for (const marker of [
      "__tashilUnsupported",
      "window.tashilHardReload",
      "/receipt_resizer.js",
      "flutter_bootstrap.js",
    ]) {
      assert.ok(res.body.includes(marker), marker);
    }
    assert.equal(res.body.includes("share-meta:"), false);
    assert.equal(count(res.body, 'property="og:title"'), 1);
    assert.equal(count(res.body, 'property="og:image"'), 1);
    assert.equal(count(res.body, 'name="twitter:title"'), 1);
    assert.equal(count(res.body, 'name="description"'), 1);
    assert.equal(count(res.body, "<title>"), 1);
    assert.match(res.body, /property="og:image" content="https:\/\/example\.com\/logo\.png"/);
    if (reqPath.startsWith("/c/")) {
      assert.match(res.body, /<title>حملة الشتاء \(Almarai\) \| Tashil Gift<\/title>/);
    } else {
      assert.match(res.body, /Almarai • بوابة الشريك/);
    }
    assert.equal(res.body.includes("Tashil Gift - تسهيل جيفت"), false);
    assertNoManifest(res.body);
    assertTashilSplash(res.body);
  });
}

test("dev shell keeps the dev functions preconnect", async () => {
  const res = await invoke({ fetcher: async () => devIndexHtml });
  assert.match(res.body, /preconnect" href="https:\/\/us-central1-tashil-gift-dev\.cloudfunctions\.net"/);
});

test("index fetched from the configured site origin, not the request", async () => {
  const urls = [];
  await invoke({
    fetcher: async (url) => {
      urls.push(url);
      return repoIndexHtml;
    },
  });
  assert.deepEqual(urls, ["https://tashil-gift.web.app/index.html"]);
});

for (const [name, fetcher] of [
  ["fetch error", async () => {
    throw new Error("network");
  }],
  ["timeout", () => new Promise((_, reject) => setTimeout(() => reject(new Error("aborted")), 5))],
  ["no share-meta markers", async () => repoIndexHtml.replace(/<!-- share-meta:(start|end)/g, "<!-- x")],
  ["not html", async () => ""],
]) {
  test(`${name} falls back to the built-in page`, async () => {
    const res = await invoke({ fetcher });
    assert.equal(res.statusCode, 200);
    assert.equal(res.headers["x-share-preview-shell"], "fallback");
    assert.match(res.body, /flutter_bootstrap\.js/);
    // TAG-124: the receipt resizer is on the fallback page too.
    assert.match(res.body, /<script src="\/receipt_resizer\.js" defer><\/script>/);
    assert.match(res.body, /<title>حملة الشتاء \(Almarai\) \| Tashil Gift<\/title>/);
    assert.match(res.body, /property="og:title" content="حملة الشتاء \(Almarai\) \| Tashil Gift"/);
    assertNoManifest(res.body);
    assertTashilSplash(res.body);
  });
}

test("fallback splash CSS matches web/index.html", async () => {
  const res = await invoke({ fetcher: async () => "" });
  const css = (html) => html.match(/<style>[\s\S]*?<\/style>/)[0];
  assert.equal(css(res.body), css(repoIndexHtml));
});

test("index is fetched once and reused from memory", async () => {
  let calls = 0;
  const fetcher = async () => {
    calls += 1;
    return repoIndexHtml;
  };
  setIndexHtmlFetcherForTest(fetcher);
  for (let i = 0; i < 3; i += 1) {
    const res = mockRes();
    await handleSharePreview({ method: "GET", path: "/c/almarai", query: {}, headers: {} }, res, db(SEED));
    assert.equal(res.headers["x-share-preview-shell"], "index");
  }
  assert.equal(calls, 1);
});

test("$ patterns and markup in query values stay literal and escaped", async () => {
  const res = await invoke({
    seed: {},
    query: { companyName: "A$&B$'C<script>alert(1)</script>", logo: "https://x.test/$&.png" },
  });
  assert.equal(res.headers["x-share-preview-shell"], "index");
  assert.ok(res.body.includes("A$&amp;B$&#039;C&lt;script&gt;alert(1)&lt;/script&gt;"));
  assert.ok(res.body.includes('content="https://x.test/$&amp;.png"'));
  assert.equal(res.body.includes("<script>alert(1)"), false);
  assert.equal(count(res.body, "window.tashilHardReload ="), 1);
});

// TAG-132: the splash is dismissed only by flutter-first-frame (no observer
// on <flutter-view>), and both pages carry the splash watchdog (timings: tag176_splash_watchdog.test.js).
function assertSplashDismissAndWatchdog(body) {
  assert.equal(body.includes("MutationObserver"), false, "no dismiss MutationObserver");
  assert.equal(count(body, "addEventListener('flutter-first-frame', dismissSplashLoader)"), 1);
  for (const marker of ["splash-retry", "}, 20000);", "setTimeout(check, 40000);", "tashil_splash_autoreload", "tashilHardReload"]) {
    assert.ok(body.includes(marker), marker);
  }
}

test("web/index.html: splash waits for flutter-first-frame, watchdog present", () => {
  assertSplashDismissAndWatchdog(repoIndexHtml);
});

test("fallback page: splash waits for flutter-first-frame, watchdog present", async () => {
  const res = await invoke({ fetcher: async () => "" });
  assert.equal(res.headers["x-share-preview-shell"], "fallback");
  assertSplashDismissAndWatchdog(res.body);
  // The listener is registered before Flutter's bootstrap script is loaded.
  assert.ok(
    res.body.indexOf("flutter-first-frame") < res.body.indexOf('src="/flutter_bootstrap.js"'),
    "listener before bootstrap",
  );
});
