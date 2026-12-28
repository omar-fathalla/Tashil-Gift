// TAG-249 trial: Cloudflare Worker "tashil-gift-dev-cdn" on gift-dev.sw-point.com,
// in front of the DEV site only. Rollback: delete the Worker and its custom domain.
// It never sets its own TTL: files keep Firebase's "max-age=0, must-revalidate",
// so Cloudflare asks Firebase whether a file changed on every request.
const ORIGIN = "tashil-gift-dev.web.app";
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
    out.headers.set("X-Robots-Tag", "noindex");
    return out;
  },
};
