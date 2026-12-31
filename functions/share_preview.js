"use strict";

const { publicSiteOrigin } = require("./env_config");

/**
 * OpenGraph preview for campaign links.
 *
 * firebase.json regex rewrites forward only the original path (query string
 * stays on req.query). Direct Cloud Run requests see that same path. Patterns
 * here must stay aligned with those rewrites: one id segment, optional slash.
 */

const PREVIEW_CACHE_CONTROL = "public, max-age=300, s-maxage=3600";
const NOT_FOUND_CACHE_CONTROL = "public, max-age=60, s-maxage=300";
const ERROR_CACHE_CONTROL = "no-store";
const SHARE_PREVIEW_MAX_INSTANCES = 5;
const BROWSER_LOOKUP_TIMEOUT_MS = 250;

// Real preview ids: company slugs (almarai, coca-cola, 7up), numeric codes
// (469, 512), and Firestore ids. Dots, tildes, and extra segments are not ids.
const PREVIEW_ID = "[A-Za-z0-9]+(?:-[A-Za-z0-9]+)*";

/**
 * Hosting regexes, in match order. manager matches the pre-change
 * sharePreview check: portal, p, ep, ops, agency.
 * /c has an explicit numeric rule plus the slug rule (7up, coca-cola, almarai).
 */
const SHARE_PREVIEW_REWRITES = [
  { regex: "^/c/\\d+/?$", manager: false },
  { regex: `^/c/${PREVIEW_ID}/?$`, manager: false },
  { regex: `^/portal/${PREVIEW_ID}/?$`, manager: true },
  { regex: `^/client/${PREVIEW_ID}/?$`, manager: false },
  { regex: `^/promoter/${PREVIEW_ID}/?$`, manager: false },
  { regex: `^/ops/${PREVIEW_ID}/?$`, manager: true },
  { regex: `^/agency/${PREVIEW_ID}/?$`, manager: true },
  { regex: `^/p/${PREVIEW_ID}/?$`, manager: true },
  { regex: `^/ep/${PREVIEW_ID}/?$`, manager: true },
  { regex: `^/event/${PREVIEW_ID}/?$`, manager: false },
  { regex: `^/share/${PREVIEW_ID}/?$`, manager: false },
];

/**
 * Escapes HTML entities to prevent XSS in dynamic meta tags
 */
function escapeHtml(str) {
  if (!str) return "";
  return String(str)
    .replaceAll("&", "&amp;")
    .replaceAll("<", "&lt;")
    .replaceAll(">", "&gt;")
    .replaceAll('"', "&quot;")
    .replaceAll("'", "&#039;");
}

// In-memory TTL cache (5 minutes) to eliminate repeated Firestore round-trips on hot paths
const eventPreviewCache = new Map();
const PREVIEW_CACHE_TTL_MS = 5 * 60 * 1000;

// Equality on companySlug alone uses the automatic single-field index.
// isActive and recency are applied in memory, so this lookup does not need a
// composite index. Recency matches the client: createdAt, otherwise startDate,
// newest first (client_receipt_upload_screen, company_manager_portal_screen).
// A slug with more campaigns than the cap can miss an active one and fall
// back to the generic preview rather than advertise a closed campaign.
const SLUG_CAMPAIGN_LOOKUP_LIMIT = 100;

function timestampToMillis(value) {
  if (value == null || value === "") return null;
  if (typeof value === "number" && Number.isFinite(value)) return value;
  if (value instanceof Date) {
    const ms = value.getTime();
    return Number.isNaN(ms) ? null : ms;
  }
  if (typeof value === "string") {
    const ms = Date.parse(value);
    return Number.isNaN(ms) ? null : ms;
  }
  if (typeof value.toDate === "function") {
    try {
      const date = value.toDate();
      if (date instanceof Date && !Number.isNaN(date.getTime())) return date.getTime();
    } catch {
      // Fall through to seconds/nanoseconds.
    }
  }
  if (typeof value === "object") {
    const seconds = value.seconds ?? value._seconds;
    if (typeof seconds === "number" && Number.isFinite(seconds)) {
      const nanos = value.nanoseconds ?? value._nanoseconds ?? 0;
      const extra = typeof nanos === "number" && Number.isFinite(nanos) ? Math.floor(nanos / 1e6) : 0;
      return seconds * 1000 + extra;
    }
  }
  return null;
}

function campaignRecencyMillis(data) {
  const created = timestampToMillis(data && data.createdAt);
  if (created != null) return created;
  const start = timestampToMillis(data && data.startDate);
  return start == null ? 0 : start;
}

function pickNewestActiveCampaign(docs) {
  const active = [];
  for (const doc of docs || []) {
    const data = doc && typeof doc.data === "function" ? doc.data() : null;
    if (!data || data.isActive !== true) continue;
    active.push(data);
  }
  if (active.length === 0) return null;
  active.sort((a, b) => campaignRecencyMillis(b) - campaignRecencyMillis(a));
  return active[0];
}

/**
 * Resolves event document from Firestore by eventId or companySlug with in-memory caching
 */
async function resolveEvent(db, eventIdParam, routeIdentifier) {
  const cacheKey = `${eventIdParam || ""}:${routeIdentifier || ""}`.toLowerCase();
  const cached = eventPreviewCache.get(cacheKey);
  if (cached && Date.now() - cached.timestamp < PREVIEW_CACHE_TTL_MS) {
    return cached.data;
  }

  let result = null;
  if (eventIdParam) {
    const eventDoc = await db.collection("events").doc(eventIdParam).get();
    if (eventDoc.exists) result = eventDoc.data();
  }

  if (!result && routeIdentifier) {
    const directDoc = await db.collection("events").doc(routeIdentifier).get();
    if (directDoc.exists) {
      result = directDoc.data();
    } else {
      const cleanSlug = routeIdentifier.toLowerCase();
      const slugQuery = await db
        .collection("events")
        .where("companySlug", "==", cleanSlug)
        .limit(SLUG_CAMPAIGN_LOOKUP_LIMIT)
        .get();

      const slugDocs = slugQuery.docs || [];
      if (slugDocs.length >= SLUG_CAMPAIGN_LOOKUP_LIMIT) {
        console.warn(
          `sharePreview slug lookup for ${cleanSlug} hit the ${SLUG_CAMPAIGN_LOOKUP_LIMIT} document cap`,
        );
      }
      // No active campaign: leave result null so the generic preview is served.
      result = pickNewestActiveCampaign(slugDocs);
    }
  }

  eventPreviewCache.set(cacheKey, { data: result, timestamp: Date.now() });
  return result;
}

/**
 * Extracts and formats metadata for social share preview
 */
function extractPreviewMetadata(resolvedEvent, query, isManagerPortal) {
  let companyName = "تسهيل جيفت";
  let eventName = "منظومة إدارة العروض والهدايا الترويجية";
  let companyLogoUrl = `${publicSiteOrigin()}/icons/Icon-512.png`;
  let welcomeDesc = "Tashil Gift - Smart Multi-Company Promotion & Validation Platform by Switch Point";

  if (resolvedEvent) {
    companyName = resolvedEvent.targetCompany || resolvedEvent.companyName || companyName;
    eventName = resolvedEvent.eventName || eventName;
    if (resolvedEvent.companyLogoUrl?.trim()) {
      companyLogoUrl = resolvedEvent.companyLogoUrl.trim();
    }
    const welcome = resolvedEvent.welcomeMessage?.trim() || resolvedEvent.welcomeTitle?.trim();
    if (welcome) {
      welcomeDesc = welcome;
    }
  } else if (query.companyName) {
    companyName = query.companyName;
  }

  if (query.logo) {
    companyLogoUrl = query.logo;
  }

  let pageTitle = "";
  let pageDescription = "";

  if (isManagerPortal) {
    pageTitle = `${companyName} • بوابة الشريك | Tashil Gift`;
    pageDescription = `منظومة إدارة ومتابعة الحملات الترويجية والهدايا لشركة ${companyName}`;
  } else {
    pageTitle = `${eventName} (${companyName}) | Tashil Gift`;
    pageDescription = welcomeDesc;
  }

  return {
    pageTitle,
    pageDescription,
    companyLogoUrl,
  };
}

// TAG-123: the page served on /c/, /portal/, /ops/ ... is the deployed
// index.html with only the block between these markers swapped for the
// campaign tags. That keeps the old-browser check, the boot watchdog, the
// per-environment preconnect, tashilHardReload and the receipt resizer
// (/receipt_resizer.js, TAG-124)
// on these links. buildPreviewHtml below stays as the fallback when the
// index cannot be read.
const SHARE_META_START = "<!-- share-meta:start";
const SHARE_META_END = "<!-- share-meta:end -->";
const INDEX_HTML_TTL_MS = 5 * 60 * 1000;
const INDEX_HTML_FAILURE_TTL_MS = 30 * 1000;
const INDEX_HTML_FETCH_TIMEOUT_MS = 1500;
const INDEX_HTML_MAX_CHARS = 512 * 1024;

let indexHtmlCache = null; // { html, at } for the last good copy
let indexHtmlFailureAt = 0;
let indexHtmlInflight = null;

async function fetchIndexHtml(url, timeoutMs) {
  const controller = new AbortController();
  const timer = setTimeout(() => controller.abort(), timeoutMs);
  try {
    const response = await fetch(url, {
      signal: controller.signal,
      redirect: "error",
      headers: { accept: "text/html" },
    });
    if (!response.ok) throw new Error(`index.html HTTP ${response.status}`);
    return await response.text();
  } finally {
    clearTimeout(timer);
  }
}

let indexHtmlFetcher = fetchIndexHtml;

function isUsableIndexHtml(html) {
  if (typeof html !== "string" || html.length === 0 || html.length > INDEX_HTML_MAX_CHARS) return false;
  const start = html.indexOf(SHARE_META_START);
  const end = html.indexOf(SHARE_META_END);
  if (start < 0 || end < start) return false;
  if (html.indexOf(SHARE_META_START, start + 1) >= 0) return false;
  if (html.indexOf(SHARE_META_END, end + 1) >= 0) return false;
  return html.includes("flutter_bootstrap.js");
}

/**
 * The deployed index.html, from this environment's own Hosting origin
 * (env_config, never the request Host). Cached in memory. Returns null when
 * it cannot be read, so the caller falls back to buildPreviewHtml.
 */
function loadIndexHtml() {
  const now = Date.now();
  if (indexHtmlCache && now - indexHtmlCache.at < INDEX_HTML_TTL_MS) {
    return Promise.resolve(indexHtmlCache.html);
  }
  if (!indexHtmlCache && indexHtmlFailureAt && now - indexHtmlFailureAt < INDEX_HTML_FAILURE_TTL_MS) {
    return Promise.resolve(null);
  }
  if (!indexHtmlInflight) {
    indexHtmlInflight = (async () => {
      try {
        const html = await indexHtmlFetcher(`${publicSiteOrigin()}/index.html`, INDEX_HTML_FETCH_TIMEOUT_MS);
        if (!isUsableIndexHtml(html)) throw new Error("index.html has no share-meta block");
        indexHtmlCache = { html, at: Date.now() };
        indexHtmlFailureAt = 0;
        return html;
      } catch (error) {
        console.warn(`sharePreview could not read index.html: ${error && error.message}`);
        indexHtmlFailureAt = Date.now();
        // A stale copy is still a better page than the old template.
        return indexHtmlCache ? indexHtmlCache.html : null;
      } finally {
        indexHtmlInflight = null;
      }
    })();
  }
  return indexHtmlInflight;
}

function buildShareMetaBlock({ pageTitle, pageDescription, companyLogoUrl }) {
  const escapedTitle = escapeHtml(pageTitle);
  const escapedDesc = escapeHtml(pageDescription);
  const escapedLogo = escapeHtml(companyLogoUrl);
  return `<meta name="description" content="${escapedDesc}">
  <meta property="og:type" content="website">
  <meta property="og:site_name" content="Tashil Gift">
  <meta property="og:title" content="${escapedTitle}">
  <meta property="og:description" content="${escapedDesc}">
  <meta property="og:image" content="${escapedLogo}">
  <meta property="og:image:secure_url" content="${escapedLogo}">
  <meta property="og:image:alt" content="${escapedTitle}">
  <meta property="og:image:width" content="600">
  <meta property="og:image:height" content="600">
  <meta name="twitter:card" content="summary_large_image">
  <meta name="twitter:title" content="${escapedTitle}">
  <meta name="twitter:description" content="${escapedDesc}">
  <meta name="twitter:image" content="${escapedLogo}">
  <title>${escapedTitle}</title>`;
}

// No manifest here or in buildPreviewHtml: its start_url is /, the admin login,
// so a home-screen icon made from a /c/ link would open that (TAG-180).
/** index.html with the share-meta block replaced (slices, so `$` in values is literal). */
function buildPageFromIndex(indexHtml, meta) {
  const start = indexHtml.indexOf(SHARE_META_START);
  const end = indexHtml.indexOf(SHARE_META_END) + SHARE_META_END.length;
  return indexHtml.slice(0, start) + buildShareMetaBlock(meta) + indexHtml.slice(end);
}

/**
 * Builds HTML page template with rich OpenGraph / Twitter meta tags and Instant M3 Splash Loader
 */
function buildPreviewHtml({ pageTitle, pageDescription, companyLogoUrl }) {
  const escapedTitle = escapeHtml(pageTitle);
  const escapedDesc = escapeHtml(pageDescription);
  const escapedLogo = escapeHtml(companyLogoUrl);

  return `<!DOCTYPE html>
<html lang="ar" dir="rtl">
<head>
  <base href="/">
  <meta charset="UTF-8">
  <meta content="IE=Edge" http-equiv="X-UA-Compatible">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>${escapedTitle}</title>
  <meta name="description" content="${escapedDesc}">

  <link rel="preconnect" href="https://fonts.googleapis.com">
  <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
  <link rel="preconnect" href="https://firestore.googleapis.com">

  <!-- iOS meta tags & icons -->
  <meta name="mobile-web-app-capable" content="yes">
  <meta name="apple-mobile-web-app-status-bar-style" content="black">
  <meta name="apple-mobile-web-app-title" content="${escapedTitle}">
  <link rel="apple-touch-icon" href="/icons/Icon-192.png">

  <!-- Favicon -->
  <link rel="icon" type="image/svg+xml" href="/favicon.svg"/>
  <link rel="icon" type="image/png" href="/favicon.png"/>

  <!-- Open Graph / WhatsApp / Facebook -->
  <meta property="og:type" content="website">
  <meta property="og:site_name" content="Tashil Gift">
  <meta property="og:title" content="${escapedTitle}">
  <meta property="og:description" content="${escapedDesc}">
  <meta property="og:image" content="${escapedLogo}">
  <meta property="og:image:secure_url" content="${escapedLogo}">
  <meta property="og:image:alt" content="${escapedTitle}">
  <meta property="og:image:width" content="600">
  <meta property="og:image:height" content="600">

  <!-- Twitter Card -->
  <meta name="twitter:card" content="summary_large_image">
  <meta name="twitter:title" content="${escapedTitle}">
  <meta name="twitter:description" content="${escapedDesc}">
  <meta name="twitter:image" content="${escapedLogo}">

  <style>
    /* TAG-129: boot splash. Colours are ColorScheme.fromSeed(AppTheme.defaultSeedColor)
       (light; the app always opens light). test/tag129_splash_colors_test.dart checks
       these hex values against the Flutter scheme. Keep web/index.html and the
       functions/share_preview.js fallback identical. */
    /* Each var() line has a plain hex line above it for browsers without
       CSS variables (the TAG-122 notice must still be readable there). */
    :root {
      --md-primary: #5C631D;
      --md-on-primary: #FFFFFF;
      --md-surface: #FCFAEC;
      --md-on-surface: #1C1C14;
      --md-on-surface-variant: #47483B;
      --md-secondary-container: #E3E5C1;
      --md-surface-container: #F0EEE1;
    }

    html, body {
      margin: 0;
      padding: 0;
      width: 100%;
      height: 100%;
      background-color: #FCFAEC;
      background-color: var(--md-surface);
      font-family: system-ui, -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, sans-serif;
      overflow: hidden;
    }

    #app-splash-loader {
      position: fixed;
      inset: 0;
      display: flex;
      flex-direction: column;
      align-items: center;
      justify-content: center;
      background-color: #FCFAEC;
      background-color: var(--md-surface);
      z-index: 999999;
      transition: opacity 0.2s cubic-bezier(0.2, 0, 0, 1), visibility 0.2s;
    }

    #app-splash-loader.loaded {
      opacity: 0;
      visibility: hidden;
      pointer-events: none;
    }

    /* Stays in the markup: the old-browser notice and the 20s watchdog
       write into it (TAG-122). Plain until one of them adds .has-notice. */
    .splash-card {
      display: flex;
      flex-direction: column;
      align-items: center;
      max-width: 320px;
      width: 85%;
      text-align: center;
      color: #1C1C14;
      color: var(--md-on-surface);
      border-radius: 24px;
    }

    .splash-card.has-notice {
      padding: 24px;
      background-color: #F0EEE1;
      background-color: var(--md-surface-container);
      box-sizing: border-box;
    }

    #splash-wordmark {
      font-size: 36px;
      line-height: 44px;
      font-weight: 700;
      letter-spacing: 0;
      color: #5C631D;
      color: var(--md-primary);
      margin: 0 0 24px 0;
    }

    .splash-title {
      font-size: 18px;
      font-weight: 700;
      color: #1C1C14;
      color: var(--md-on-surface);
      margin: 0 0 8px 0;
    }

    .splash-subtitle {
      font-size: 14px;
      color: #47483B;
      color: var(--md-on-surface-variant);
      margin: 0 0 8px 0;
    }

    .splash-button {
      display: inline-block;
      margin-top: 16px;
      padding: 10px 24px;
      border: 0;
      border-radius: 20px;
      background-color: #5C631D;
      background-color: var(--md-primary);
      color: #FFFFFF;
      color: var(--md-on-primary);
      font: inherit;
      font-size: 14px;
      font-weight: 500;
      text-decoration: none;
      cursor: pointer;
    }

    /* M3 2024 linear progress (year2023: false): 4dp, rounded ends,
       indicator = primary, track = secondaryContainer, 4dp gap between them. */
    .m3-linear-progress {
      width: 160px;
      height: 4px;
      background-color: #E3E5C1;
      background-color: var(--md-secondary-container);
      border-radius: 2px;
      overflow: hidden;
      position: relative;
    }

    .m3-linear-progress-bar {
      position: absolute;
      top: 0;
      bottom: 0;
      width: 40%;
      background-color: #5C631D;
      background-color: var(--md-primary);
      border-radius: 2px;
      box-shadow: 0 0 0 4px #FCFAEC;
      box-shadow: 0 0 0 4px var(--md-surface);
      animation: m3Indeterminate 1.6s infinite cubic-bezier(0.4, 0, 0.2, 1);
    }

    .splash-card.has-notice .m3-linear-progress {
      margin-bottom: 16px;
    }

    .splash-card.has-notice .m3-linear-progress-bar {
      box-shadow: 0 0 0 4px #F0EEE1;
      box-shadow: 0 0 0 4px var(--md-surface-container);
    }

    @keyframes m3Indeterminate {
      0% { right: -40%; width: 30%; }
      50% { width: 50%; }
      100% { right: 110%; width: 30%; }
    }

    @media (prefers-reduced-motion: reduce) {
      .m3-linear-progress-bar {
        animation: none;
        right: 30%;
        width: 40%;
      }
      #app-splash-loader { transition: none; }
    }
  </style>
</head>
<body>
  <!-- TAG-129: boot splash = the word "Tashil" + an M3 linear progress bar. -->
  <div id="app-splash-loader">
    <div class="splash-card">
      <div id="splash-wordmark" lang="en" dir="ltr">Tashil</div>
      <div class="m3-linear-progress" role="progressbar" aria-label="جاري التحميل">
        <div class="m3-linear-progress-bar"></div>
      </div>
    </div>
  </div>

  <script>
    (function() {
      var hash = window.location.hash;
      if (hash && (hash.startsWith('#/') || hash.startsWith('#!/'))) {
        var cleanPath = hash.replace(/^#[!]?/, '');
        if (cleanPath.startsWith('/')) {
          window.history.replaceState(null, '', cleanPath);
        }
      }
    })();

    function dismissSplashLoader() {
      var loader = document.getElementById('app-splash-loader');
      if (loader && !loader.classList.contains('loaded')) {
        loader.classList.add('loaded');
        setTimeout(function() { loader.remove(); }, 350);
      }
    }

    // TAG-132: dismiss ONLY on flutter-first-frame (same as web/index.html).
    window.addEventListener('flutter-first-frame', dismissSplashLoader);

    window.tashilHardReload = window.tashilHardReload || function() {
      var done = function() { window.location.reload(); };
      try {
        var jobs = [];
        if ('serviceWorker' in navigator) {
          jobs.push(navigator.serviceWorker.getRegistrations().then(function(regs) {
            return Promise.all(regs.map(function(r) { return r.unregister(); }));
          }));
        }
        if (window.caches) {
          jobs.push(caches.keys().then(function(keys) {
            return Promise.all(keys.map(function(k) { return caches.delete(k); }));
          }));
        }
        Promise.all(jobs).then(done, done);
      } catch (e) { done(); }
    };

    // tashil-watchdog:start (the same text in web/index.html and
    // functions/share_preview.js; a test compares them)
    // 2.0.172: no first frame after 20s: offer a one-tap clean reload. Later do
    // it automatically once. TAG-176: a slow download is not a stuck one, so
    // the automatic reload waits until
    //  - 180s while main.dart.js has not arrived, or
    //  - 75s after the last file arrived (main() may spend about 65s on its own
    //    timeouts before the first frame), and never later than 300s.
    (function () {
      function waitingLoader() {
        if (window.__tashilUnsupported) return null;
        var loader = document.getElementById('app-splash-loader');
        return loader && !loader.classList.contains('loaded') ? loader : null;
      }
      setTimeout(function () {
        var loader = waitingLoader();
        var card = loader && loader.querySelector('.splash-card');
        if (!card || document.getElementById('splash-retry')) return;
        card.classList.add('has-notice');
        var p = document.createElement('p');
        p.className = 'splash-subtitle';
        p.textContent = 'التحميل بياخد وقت أطول من المعتاد. سيب الصفحة مفتوحة لحد ما يخلص. لو المشكلة استمرت جرّب تفتح الرابط في Chrome.';
        var b = document.createElement('button');
        b.id = 'splash-retry';
        b.textContent = 'إعادة المحاولة';
        b.className = 'splash-button';
        b.onclick = function () { window.tashilHardReload ? window.tashilHardReload() : window.location.reload(); };
        card.appendChild(p); card.appendChild(b);
      }, 20000);

      function reloadAt() {
        var files = [];
        try { files = performance.getEntriesByType('resource'); } catch (e) { return 40000; }
        var arrived = false;
        var last = 0;
        for (var i = 0; i < files.length; i++) {
          if (files[i].name.indexOf('main.dart.js') !== -1) arrived = true;
          if (files[i].responseEnd > last) last = files[i].responseEnd;
        }
        return arrived ? Math.min(last + 75000, 300000) : 180000;
      }
      function check() {
        if (!waitingLoader()) return;
        if (performance.now() < reloadAt()) { setTimeout(check, 5000); return; }
        try {
          if (sessionStorage.getItem('tashil_splash_autoreload')) return;
          sessionStorage.setItem('tashil_splash_autoreload', '1');
        } catch (e) { return; }
        if (window.tashilHardReload) window.tashilHardReload();
      }
      setTimeout(check, 40000);
    })();
    // tashil-watchdog:end

    // tashil-boot-log:start (the same text in web/index.html and
    // functions/share_preview.js; a test compares them)
    // TAG-249: how long the page took to open, one line in the server log. Sent
    // on the first frame, or once with done=false if the page is hidden or
    // closed before it. No slug and no personal data. Must never break the boot.
    (function () {
      try {
        var host = window.location.hostname;
        var project = /^(tashil-gift-dev|gift-dev)[.-]/.test(host) ? 'tashil-gift-dev'
          : /^(tashil-gift\\.(web|firebaseapp)\\.(app|com)|(www\\.)?gift\\.sw-point\\.com)$/.test(host) ? 'tashil-gift' : '';
        if (!project || !navigator.sendBeacon || !window.performance) return;
        var url = 'https://us-central1-' + project + '.cloudfunctions.net/logBootTime';
        var id = Math.random().toString(36).slice(2, 12);
        var page = (window.location.pathname.split('/')[1] || 'root').toLowerCase();
        var hid = document.visibilityState === 'hidden';
        var finished = false;
        var gaveUp = false;
        var send = function (done) {
          try {
            var r = { id: id, done: done, ms: performance.now(), page: page, hid: hid };
            var nav = performance.getEntriesByType('navigation')[0];
            if (nav) r.html = nav.responseEnd;
            var files = performance.getEntriesByType('resource');
            for (var i = 0; i < files.length; i++) {
              if (files[i].name.indexOf('main.dart.js') !== -1) {
                // TAG-249: fetched once, then asked for again from the cache.
                if (r.jsStart === undefined) r.jsStart = files[i].startTime;
                r.jsEnd = files[i].responseEnd;
                r.jsSent = (r.jsSent || 0) + files[i].transferSize;
                r.jsSize = files[i].decodedBodySize;
              } else if (files[i].name.indexOf('canvaskit.wasm') !== -1) {
                r.wasmEnd = files[i].responseEnd;
              }
            }
            r.files = window.__tashilFiles;
            // TAG-276: why Cloudflare was given up, and how fast it answered.
            r.fail = window.__tashilFilesFail;
            r.first = window.__tashilFirstByteMs;
            if (navigator.connection) r.net = navigator.connection.effectiveType;
            navigator.sendBeacon(url, JSON.stringify(r));
          } catch (e) {}
        };
        var giveUp = function () {
          if (finished || gaveUp) return;
          gaveUp = true;
          send(false);
        };
        window.addEventListener('flutter-first-frame', function () {
          if (finished) return;
          finished = true;
          send(true);
        });
        window.addEventListener('pagehide', giveUp);
        document.addEventListener('visibilitychange', function () {
          if (document.visibilityState !== 'hidden') return;
          if (!finished) hid = true;
          giveUp();
        });
      } catch (e) {}
    })();
    // tashil-boot-log:end
  </script>
  <!-- Flutter Web Bootstrap -->
  <script src="/flutter_bootstrap.js" async></script>
  <!-- TAG-124: browser-native receipt resize. -->
  <script src="/receipt_resizer.js" defer></script>
</body>
</html>`;
}


function clearSharePreviewCache() {
  eventPreviewCache.clear();
  indexHtmlCache = null;
  indexHtmlFailureAt = 0;
  indexHtmlInflight = null;
}

/** Tests only: replace the index.html fetch. Pass null to restore it. */
function setIndexHtmlFetcherForTest(fetcher) {
  indexHtmlFetcher = fetcher || fetchIndexHtml;
  indexHtmlCache = null;
  indexHtmlFailureAt = 0;
  indexHtmlInflight = null;
}

function requestPath(req) {
  if (req && typeof req.path === "string" && req.path.length > 0) return req.path;
  if (req && typeof req.url === "string" && req.url.length > 0) return req.url;
  return "/";
}

/**
 * GET/HEAD on a real preview path. Returns { id, prefix, manager } or null.
 * Null means reject before any Firestore read. Query strings are ignored.
 * Percent-encoded slashes are decoded so /c/469%2Fsubadmin cannot sneak past
 * the single-segment rule. Dot segments are not normalized away.
 */
function matchSharePreviewRoute(method, rawPath) {
  const normalizedMethod = String(method || "").toUpperCase();
  if (normalizedMethod !== "GET" && normalizedMethod !== "HEAD") return null;

  const raw = String(rawPath == null ? "/" : rawPath);
  const withoutQuery = raw.split("#")[0].split("?")[0];
  if (!withoutQuery.startsWith("/")) return null;

  let pathname;
  try {
    pathname = decodeURIComponent(withoutQuery);
  } catch {
    return null;
  }

  const route = SHARE_PREVIEW_REWRITES.find((entry) => new RegExp(entry.regex).test(pathname));
  if (!route) return null;

  const segments = pathname.split("/").filter(Boolean);
  if (segments.length !== 2 || !segments[1]) return null;
  return { id: segments[1], prefix: segments[0], manager: route.manager };
}

function sendNotFound(res) {
  res.set("Cache-Control", NOT_FOUND_CACHE_CONTROL);
  res.set("Content-Type", "text/plain; charset=utf-8");
  res.status(404).send("Not Found");
}

/**
 * The app page on the same link with generic tags, never cached (TAG-181).
 * A redirect to /index.html would lose the path, and the app would open the
 * admin login instead of the rep page.
 */
async function sendErrorPage(res, route, indexHtmlPromise) {
  const meta = extractPreviewMetadata(null, {}, route.manager);
  let page = null;
  try {
    const indexHtml = await indexHtmlPromise;
    if (indexHtml) page = buildPageFromIndex(indexHtml, meta);
  } catch (error) {
    console.error("Error building share preview error page:", error);
  }
  res.set("Cache-Control", ERROR_CACHE_CONTROL);
  res.set("Content-Type", "text/html; charset=utf-8");
  res.set("X-Share-Preview-Shell", page ? "index" : "fallback");
  res.status(200).send(page || buildPreviewHtml(meta));
}

async function handleSharePreview(req, res, db) {
  const route = matchSharePreviewRoute(req && req.method, requestPath(req));
  if (!route) {
    sendNotFound(res);
    return;
  }

  // Runs alongside the Firestore lookup below, not after it.
  const indexHtmlPromise = loadIndexHtml();

  try {
    const query = (req && req.query) || {};
    const eventIdParam = query.event || "";
    const headers = (req && req.headers) || {};
    const userAgent = String(headers["user-agent"] || "").toLowerCase();
    const isSocialCrawler = /whatsapp|facebookexternalhit|facebot|twitterbot|telegrambot|linkedinbot|slackbot|discordbot|pinterest|bot|crawler|spider|preview/i.test(userAgent);

    // Same resolution order as before: ?event= doc, then path id as doc or companySlug.
    // Browsers still race Firestore against 250ms and still receive the shell.
    const cacheKey = `${eventIdParam || ""}:${route.id}`.toLowerCase();
    const cached = eventPreviewCache.get(cacheKey);
    let resolvedEvent = null;

    if (cached && Date.now() - cached.timestamp < PREVIEW_CACHE_TTL_MS) {
      resolvedEvent = cached.data;
    } else if (isSocialCrawler) {
      resolvedEvent = await resolveEvent(db, eventIdParam, route.id);
    } else {
      const timeoutMarker = Symbol("preview-timeout");
      const lookup = resolveEvent(db, eventIdParam, route.id);
      let timer;
      let raced;
      try {
        raced = await Promise.race([
          lookup.then(
            (data) => ({ data }),
            (error) => ({ error }),
          ),
          new Promise((resolve) => {
            timer = setTimeout(() => resolve(timeoutMarker), BROWSER_LOOKUP_TIMEOUT_MS);
          }),
        ]);
      } finally {
        clearTimeout(timer);
      }
      if (raced === timeoutMarker) {
        resolvedEvent = null;
      } else if (raced.error) {
        throw raced.error;
      } else {
        resolvedEvent = raced.data;
      }
    }

    const meta = extractPreviewMetadata(resolvedEvent, query, route.manager);
    res.set("Cache-Control", PREVIEW_CACHE_CONTROL);
    res.set("Content-Type", "text/html; charset=utf-8");
    const indexHtml = await indexHtmlPromise;
    res.set("X-Share-Preview-Shell", indexHtml ? "index" : "fallback");
    res.status(200).send(indexHtml ? buildPageFromIndex(indexHtml, meta) : buildPreviewHtml(meta));
  } catch (error) {
    console.error("Error generating share preview:", error);
    if (res.headersSent) return;
    await sendErrorPage(res, route, indexHtmlPromise);
  }
}

module.exports = {
  matchSharePreviewRoute,
  handleSharePreview,
  clearSharePreviewCache,
  setIndexHtmlFetcherForTest,
  SHARE_META_START,
  SHARE_META_END,
  PREVIEW_CACHE_CONTROL,
  NOT_FOUND_CACHE_CONTROL,
  SHARE_PREVIEW_MAX_INSTANCES,
  SHARE_PREVIEW_REWRITES,
  SLUG_CAMPAIGN_LOOKUP_LIMIT,
};
