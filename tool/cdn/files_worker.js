// TAG-249: Cloudflare Worker that serves the big boot files of the site
// (main.dart.js, its parts and CanvasKit), and nothing else. web/flutter_bootstrap.js
// uses it and goes back to Firebase by itself when this does not answer, so
// disabling the Worker's domain is the rollback.
//  - Cloudflare asks Firebase on every request whether the file changed (Firebase
//    sends max-age=0), so a release shows at once.
//  - The zone's Browser Cache TTL would tell the phone to keep the file for 4 hours;
//    REVALIDATE puts Firebase's value back.
//  - HTTP/3 must stay OFF for the zone (Speed > Settings > Protocol Optimization):
//    on the Orange line it crawls while HTTP/2 is fast. A Worker cannot change it.
//  - Deployed by hand in the dashboard: dev = Worker tashil-gift-dev-cdn.
const ORIGINS = {
  "gift-files.sw-point.com": "https://tashil-gift.web.app",
  "gift-dev.sw-point.com": "https://tashil-gift-dev.web.app",
};
const FILES = /^\/(?:main\.dart\.js(?:_\d+\.part\.js)?|canvaskit\/(?:chromium\/)?canvaskit\.(?:js|wasm))$/;
const REVALIDATE = "public, max-age=0, must-revalidate";

function refuse(status) {
  return new Response(null, { status, headers: { "Cache-Control": "no-store", "Access-Control-Allow-Origin": "*" } });
}

export default {
  async fetch(request) {
    const url = new URL(request.url);
    const origin = ORIGINS[url.hostname];
    if (!origin || !FILES.test(url.pathname)) return refuse(404);
    if (request.method !== "GET" && request.method !== "HEAD") return refuse(405);
    const headers = new Headers();
    for (const name of ["Accept-Encoding", "If-None-Match", "If-Modified-Since"]) {
      const value = request.headers.get(name);
      if (value) headers.set(name, value);
    }
    const answer = await fetch(origin + url.pathname, {
      method: request.method, headers, redirect: "manual", cf: { cacheEverything: true },
    });
    // Firebase answers a missing file with index.html and 200.
    const isPage = (answer.headers.get("Content-Type") || "").includes("text/html");
    if ((answer.status !== 200 && answer.status !== 304) || isPage) return refuse(502);
    const out = new Response(answer.body, answer);
    out.headers.set("Cache-Control", REVALIDATE);
    out.headers.set("Access-Control-Allow-Origin", "*");
    out.headers.set("Timing-Allow-Origin", "*");
    out.headers.set("Cross-Origin-Resource-Policy", "cross-origin");
    out.headers.set("X-Robots-Tag", "noindex");
    return out;
  },
};
