// TAG-249 trial: Cloudflare Worker "tashil-gift-dev-cdn" on gift-dev.sw-point.com,
// in front of the DEV site only. Rollback: delete the Worker and its custom domain.
// Cloudflare asks Firebase whether a file changed on every request (Firebase sends
// max-age=0). The zone's Browser Cache TTL rewrites that to 4 hours for the phone,
// which would keep an old version after a release, so REVALIDATE puts it back.
const ORIGIN = "tashil-gift-dev.web.app";
const REVALIDATE = "public, max-age=0, must-revalidate";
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
    const out = new Response(answer.body, answer);
    if (isStatic) out.headers.set("Cache-Control", REVALIDATE);
    out.headers.set("X-Robots-Tag", "noindex");
    return out;
  },
};
