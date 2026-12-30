/** TAG-320: the invitation page (web/join.html + web/join.js) and its hosting rules. */
const test = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const { minimatch } = require("minimatch");
const people = require("../portal_people");
const { SHARE_PREVIEW_REWRITES } = require("../share_preview");

const root = path.join(__dirname, "../..");
const read = (p) => fs.readFileSync(path.join(root, p), "utf8");
const page = require("../../web/join.js");
const html = read("web/join.html");
const { hosting } = JSON.parse(read("firebase.json"));
const LINK = "/join/AbCdEfGhIjKlMnOpQrSt-_";

test("the App Check key follows the project, and an unknown project has none", () => {
  const prod = /'(6L[\w-]{38})'/.exec(read("lib/core/services/app_check_bootstrap.dart"))[1];
  assert.equal(page.appCheckKey("tashil-gift"), prod);
  assert.match(page.appCheckKey("tashil-gift-dev"), /^6L[\w-]{38}$/);
  assert.notEqual(page.appCheckKey("tashil-gift-dev"), prod);
  for (const other of ["demo-tashil", "", undefined, "constructor", "toString"]) {
    assert.equal(page.appCheckKey(other), "", String(other));
  }
});

test("an invitation link opens join.html, before the catch-all and not through sharePreview", () => {
  const first = hosting.rewrites.find((r) =>
    (r.source ? minimatch(LINK, r.source) : new RegExp(r.regex).test(LINK)));
  assert.deepEqual(first, { source: "/join/**", destination: "/join.html" });
  assert.ok(SHARE_PREVIEW_REWRITES.every((r) => !new RegExp(r.regex).test(LINK)));
});

test("an invitation link sends no referrer and stays out of search; other pages are as before", () => {
  const at = (p) => {
    const out = {};
    for (const h of hosting.headers) {
      const hit = h.source
        ? minimatch(p, h.source.startsWith("/") ? h.source : `/${h.source}`) : new RegExp(h.regex).test(p);
      if (hit) for (const x of h.headers) (out[x.key] = out[x.key] || []).push(x.value);
    }
    return out;
  };
  assert.equal(at(LINK)["Referrer-Policy"].at(-1), "no-referrer");
  assert.deepEqual(at(LINK)["X-Robots-Tag"], ["noindex"]);
  assert.equal(at(LINK)["Content-Security-Policy"].length, 1);
  assert.deepEqual(at("/c/512")["Referrer-Policy"], ["strict-origin-when-cross-origin"]);
  assert.equal(at("/c/512")["X-Robots-Tag"], undefined);
});

test("the WhatsApp card is fixed: no company and no token", () => {
  const og = Object.fromEntries([...html.matchAll(/<meta property="og:([\w:]+)" content="([^"]*)"/g)].map((m) => [m[1], m[2]]));
  assert.equal(og.title, "دعوة من Tashil Gift");
  assert.equal(og.description, "اعمل حسابك وتابع حملات شركتك");
  assert.equal(og.image, "https://tashil-gift.web.app/icons/tashil-gift-512.png");
  assert.ok(fs.existsSync(path.join(root, "web/icons/tashil-gift-512.png")));
  assert.equal(og.url, undefined);
});

test("join is not a rep link, on the web or in the rep app", () => {
  const roots = /kRepLinkRoots = \{([^}]*)\}/.exec(read("lib/core/services/anonymous_session_policy.dart"))[1];
  assert.ok(roots.includes("'c'") && !roots.includes("join"));
  for (const f of ["android/app/src/main/AndroidManifest.xml", "android/app/src/dev/AndroidManifest.xml"]) {
    assert.ok(!read(f).includes("/join"), f);
  }
});

test("only the 22 character token of the link is read", () => {
  assert.equal(page.tokenFromPath(LINK), LINK.slice(6));
  assert.equal(page.tokenFromPath(`${LINK}/`), LINK.slice(6));
  for (const p of ["/join/", "/join/short", `${LINK}x`, `${LINK}/more`, "/join/AbCdEfGhIjKlMnOpQrSt.."]) {
    assert.equal(page.tokenFromPath(p), "", p);
  }
});

test("phone, name and password checks agree with the server", () => {
  const phones = ["01000000002", "٠١٠٠٠٠٠٠٠٠٢", "+201000000002", "00201000000002", "010 0000 0002",
    "1000000002", "01300000002", "0100000000", "+966500000000", "", " 01200000000 "];
  for (const p of phones) assert.equal(page.egyptMobile(p), people.egyptMobile(p), p);
  const names = ["عمر فؤاد", "  Omar   Fouad ", "عمر", "عمر 2", "Anne-Marie O’Neil", "", "a ".repeat(50), "مُنى السيّد"];
  for (const n of names) assert.equal(page.personName(n), people.personName(n), n);
  const phone = "+201000000002";
  const passwords = ["abcdefg", "abcdefgh", "12345678", "١٢٣٤٥٦٧٨", " abcdefgh", "abc1000000002", "abc١٠٠٠٠٠٠٠٠٢",
    "سر طويل كفاية", "", "x".repeat(128), "x".repeat(129)];
  for (const p of passwords) {
    assert.equal(page.passwordProblem(p, phone) === "", people.validPersonPassword(p, phone), p.slice(0, 20));
  }
});

test("both languages have the same texts", () => {
  assert.deepEqual(Object.keys(page.TEXT.en).sort(), Object.keys(page.TEXT.ar).sort());
  for (const [, key] of html.matchAll(/data-t="(\w+)"/g)) assert.ok(page.TEXT.ar[key], key);
  for (const [, key] of read("web/join.js").matchAll(/\bT\.(\w+)/g)) assert.ok(page.TEXT.ar[key], key);
  for (const bad of ["ePassShort", "ePassDigits", "ePassPhone", "ePassSpace", "ePass"]) assert.ok(page.TEXT.ar[bad]);
  assert.equal(page.pickLanguage(["en-US", "ar"]), "en");
  assert.equal(page.pickLanguage(["ar-EG", "en"]), "ar");
  assert.equal(page.pickLanguage([undefined]), "ar");
});

test("TAG-328: the account pages open the same file, closed the same way", () => {
  assert.equal(page.modeFromPath("/account/password"), "password");
  assert.equal(page.modeFromPath("/account/delete/"), "delete");
  for (const p of [LINK, "/account", "/account/other", "/account/delete/x", "/x/account/delete"]) assert.equal(page.modeFromPath(p), "join", p);
  for (const p of ["/account/password", "/account/delete"]) {
    const first = hosting.rewrites.find((r) => (r.source ? minimatch(p, r.source) : new RegExp(r.regex).test(p)));
    assert.equal(first.destination, "/join.html");
    const own = hosting.headers.filter((h) => h.source === "/account/**").flatMap((h) => h.headers);
    assert.deepEqual(own, hosting.headers.find((h) => h.source === "/join/**").headers);
  }
});

test("TAG-328: the way back stays on this site's portals", () => {
  // Every way lib/main.dart opens a portal.
  const main = fs.readFileSync(path.join(__dirname, "../../lib/main.dart"), "utf8");
  const parts = main.split(/\n    \/\/ \d+\. /).filter((p) => p.includes("CompanyPortalPage("));
  const byId = new Set(parts.flatMap((p) => p.split("switch (normalizedPath)")[0].match(/pathSegments\[0\] == '[^']+'/g) || []).map((m) => m.split("'")[1]));
  const cases = main.split("switch (normalizedPath)")[1].split(/(?<=;)\n(?=      case )/).filter((p) => p.includes("CompanyPortalPage("));
  const byQuery = new Set(cases.flatMap((p) => p.match(/case '\/[^']+'/g)).map((m) => m.split("'")[1]));
  assert.deepEqual([...byId].sort(), [...page.PORTAL_ROOTS].sort());
  assert.ok(byQuery.size >= 6);
  const links = [...byId].flatMap((r) => [`/${r}/a-1`, `/${r}/a-1/`, `/${r}/a-1?event=E_9`])
    .concat([...byQuery].flatMap((r) => [`${r}?company=512`, `${r}/?slug=x&id=E1`]));
  for (const ok of links) assert.equal(page.backPath(`?to=${encodeURIComponent(ok)}`), ok);
  for (const ok of ["/portal/512", "/ops/coca-cola", "/ep/Ab_9"]) assert.equal(page.backPath(`?to=${encodeURIComponent(ok)}`), ok);
  for (const bad of ["", "//evil.com", "/portal//evil.com", "https://evil.com/portal/5", "/portal/5?x=1", "/admin", "/portal", "/portal?company=", "/portal?company=//evil.com", "/ops/a?event=1#x", "/c/512", "javascript:alert(1)", "/portal/../x", "/portal/5\n"]) {
    assert.equal(page.backPath(`?to=${encodeURIComponent(bad)}`), "", bad);
  }
});

test("a known error has its own message; anything else is try again", () => {
  assert.equal(page.errorKind({ code: "auth/user-disabled" }), "locked");
  assert.equal(page.errorKind({ code: "functions/unauthenticated", details: { reason: "phone_required" } }), "stale");
  assert.equal(page.errorKind({ code: "appCheck/throttled" }), "browser");
  assert.equal(page.errorKind({ code: "appCheck/fetch-network-error" }), "net");
  assert.equal(page.errorKind({ code: "functions/unauthenticated" }), "browser"); // no App Check token
  assert.equal(page.errorKind({ code: "functions/resource-exhausted", details: { reason: "throttled" } }), "busy");
  for (const e of [undefined, {}, { code: "auth/something-new" }, { code: "functions/internal", details: { reason: "new" } }]) {
    assert.equal(page.errorKind(e), "again");
  }
});

test("approval opens the portal of the role", () => {
  assert.equal(page.portalPath("brand_manager", "512"), "/portal/512");
  assert.equal(page.portalPath("agency_ops", "coca-cola"), "/ops/coca-cola");
  assert.equal(page.portalPath("admin", "512"), "");
  assert.equal(page.portalPath("brand_manager", ""), "");
});
