// TAG-249 trial: Cloudflare Worker "tashil-gift-dev-cdn" on gift-dev.sw-point.com,
// in front of the DEV site only. Rollback: delete the Worker and its custom domain.
// Cloudflare asks Firebase whether a file changed on every request (Firebase sends
// max-age=0). The zone's Browser Cache TTL rewrites that to 4 hours for the phone,
// which would keep an old version after a release, so REVALIDATE puts it back.
// HTTP/3 (UDP) crawls on the Orange line while HTTP/2 is fast. Cloudflare overwrites an
// Alt-Svc header set here, so HTTP/3 can only be turned off for the whole zone.
const ORIGIN = "tashil-gift-dev.web.app";
const REVALIDATE = "public, max-age=0, must-revalidate";
const BUILD_CONFIG = "_flutter.buildConfig = {";
const STATIC = /^\/(?:main\.dart\.js(?:_\d+\.part\.js)?|(?:canvaskit|assets|icons|fonts)\/.+)$/;

export default {
  async fetch(request) {
    const url = new URL(request.url);
    url.protocol = "https:";
    url.host = ORIGIN;
    const isStatic = (request.method === "GET" || request.method === "HEAD") && STATIC.test(url.pathname);
    const init = { redirect: "manual" };
    if (isStatic) init.cf = { cacheEverything: true };
    const answer = await fetch(new Request(url, request), init);
    let body = answer.body;
    // CanvasKit from this address instead of Google's gstatic (about 20 s on the M31).
    // Only here, not in the build: without the Worker, gstatic is the faster of the two.
    if (request.method === "GET" && answer.status === 200 && url.pathname === "/flutter_bootstrap.js") {
      body = (await answer.text()).replace(BUILD_CONFIG, BUILD_CONFIG + '"useLocalCanvasKit":true,');
    }
    const out = new Response(body, answer);
    if (typeof body === "string") out.headers.delete("ETag");
    if (isStatic) out.headers.set("Cache-Control", REVALIDATE);
    out.headers.set("X-Robots-Tag", "noindex");
    return out;
  },
};
