/**
 * TAG-320: the invitation page end to end on the local emulators, in a real
 * browser: invitation -> form -> SMS code -> request -> approval -> sign in.
 *
 * The real page, the real Firebase SDK (from npm), the real portalJoin and the
 * real Auth and Firestore emulators. Only Google's reCAPTCHA and the App Check
 * exchange are replaced: they do not answer an automated browser. Those two
 * are checked by hand on tashil-gift-dev.
 *
 *   npm i --prefix /tmp/fb firebase@13.5.1
 *   node tool/e2e/join_page.mjs --run [--shots DIR]     # starts the emulators itself
 */
import { spawnSync } from "node:child_process";
import { createRequire } from "node:module";
import fs from "node:fs";
import http from "node:http";
import os from "node:os";
import path from "node:path";
import { fileURLToPath } from "node:url";
import assert from "node:assert/strict";

const require = createRequire(import.meta.url);
const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../..");
const SDK_DIR = process.env.FIREBASE_SDK_DIR || "/tmp/fb/node_modules/firebase";
const PROJECT = "demo-tashil";
const HOSTING_PORT = 5055;
const args = process.argv.slice(2);
const SHOTS = args.includes("--shots") ? args[args.indexOf("--shots") + 1] : "";

if (args.includes("--run")) {
  // A hosting folder with only this page, served with the rules of firebase.json.
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), "join-e2e-"));
  const site = path.join(dir, "site");
  fs.mkdirSync(path.join(site, "icons"), { recursive: true });
  for (const f of ["join.html", "join.js", "icons/tashil-gift-512.png"]) fs.copyFileSync(path.join(root, "web", f), path.join(site, f));
  fs.writeFileSync(path.join(site, "index.html"), "<title>index</title>");
  for (const f of ["firestore.rules", "firestore.indexes.json"]) fs.copyFileSync(path.join(root, f), path.join(dir, f));
  fs.symlinkSync(path.join(root, "functions"), path.join(dir, "functions"));
  const cfg = JSON.parse(fs.readFileSync(path.join(root, "firebase.json"), "utf8"));
  cfg.hosting.public = "site";
  delete cfg.storage;
  cfg.emulators = {
    auth: { port: 9099 }, firestore: { port: 8080 }, functions: { port: 5001 },
    hosting: { port: HOSTING_PORT }, ui: { enabled: false }, singleProjectMode: true,
  };
  fs.writeFileSync(path.join(dir, "firebase.json"), JSON.stringify(cfg));
  const self = `node ${JSON.stringify(fileURLToPath(import.meta.url))}${SHOTS ? ` --shots ${JSON.stringify(path.resolve(SHOTS))}` : ""}`;
  const run = spawnSync("npx", ["-y", `firebase-tools@${process.env.FIREBASE_TOOLS_VERSION || "15.37.0"}`, "emulators:exec",
    ...(process.env.DEBUG_EMULATORS ? ["--debug"] : []), "--project", PROJECT, "--only", "functions,firestore,auth,hosting", self], {
    cwd: dir, stdio: "inherit",
    env: { ...process.env, FIREBASE_DEBUG_MODE: "true", FIREBASE_DEBUG_FEATURES: '{"skipTokenVerification":true}' },
  });
  fs.rmSync(dir, { recursive: true, force: true });
  process.exit(run.status ?? 1);
}

process.env.FIRESTORE_EMULATOR_HOST ||= "127.0.0.1:8080";
process.env.FIREBASE_AUTH_EMULATOR_HOST ||= "127.0.0.1:9099";
const admin = require(path.join(root, "functions/admin_sdk"));
const { chromium, devices } = require("playwright");
admin.initializeApp({ projectId: PROJECT });
const db = admin.firestore();
const SITE = `http://127.0.0.1:${HOSTING_PORT}`;
const FUNCTIONS = `http://127.0.0.1:5001/${PROJECT}/us-central1`;
const AUTH = "http://127.0.0.1:9099";
const b64 = (o) => Buffer.from(JSON.stringify(o)).toString("base64url");
const sec = () => Math.floor(Date.now() / 1000);
const boss = `${b64({ alg: "none", typ: "JWT" })}.${b64({
  iss: `https://securetoken.google.com/${PROJECT}`, aud: PROJECT, sub: "boss", user_id: "boss", uid: "boss",
  iat: sec(), exp: sec() + 3600, auth_time: sec(), role: "super_admin", firebase: { sign_in_provider: "password" },
})}.`;
const appCheck = `${b64({ alg: "none", typ: "JWT" })}.${b64({
  iss: "https://firebaseappcheck.googleapis.com/1", aud: [`projects/${PROJECT}`], sub: "1:1:web:1", iat: sec(), exp: sec() + 3600,
})}.sig`;

async function asBoss(name, data) {
  const res = await fetch(`${FUNCTIONS}/${name}`, {
    method: "POST", headers: { "Content-Type": "application/json", Authorization: `Bearer ${boss}` }, body: JSON.stringify({ data }),
  });
  const body = await res.json();
  assert.equal(res.status, 200, JSON.stringify(body));
  return body.result;
}
const invite = async (role = "brand_manager") => {
  const r = await asBoss("portalInvite", { action: "create", companySlug: "nour", role });
  return { id: r.id, path: new URL(r.url).pathname };
};
const lastCode = async (phone) => {
  const all = await (await fetch(`${AUTH}/emulator/v1/projects/${PROJECT}/verificationCodes`)).json();
  return all.verificationCodes.filter((c) => c.phoneNumber === phone).pop().code;
};
const requestOf = async (phone) => (await db.collection("portal_join_requests").where("phone", "==", phone).get()).docs;

// Each widget answers through its own callback, before execute() resolves.
const GRECAPTCHA = `(() => {
  const widgets = window.widgets = window.widgets || [];
  const api = {
    ready: (f) => f(), reset() {}, getResponse: () => 'tok',
    render: (el, p) => widgets.push(p) - 1,
    execute: (id) => { const p = widgets[id || 0]; if (p && p.callback) p.callback('tok'); return Promise.resolve('tok'); },
  };
  window.grecaptcha = Object.assign(window.grecaptcha || {}, api, { enterprise: api });
  const cb = new URL(document.currentScript.src).searchParams.get('onload');
  if (cb && window[cb]) window[cb]();
})();`;

const browser = await chromium.launch();
let seq = 0;
/** A phone with its own storage. `calls` is what reached the server; `down` cuts one host. */
async function phone({ locale = "ar-EG", viewport, ...more } = {}) {
  const context = await browser.newContext({ ...devices["Pixel 5"], locale, ...(viewport ? { viewport } : {}), ...more });
  const state = { calls: [], down: new Set(), errors: [], context, noAppCheck: false };
  const ip = `203.0.113.${++seq}`;
  await context.route((u) => !u.href.startsWith(SITE), async (route) => {
    const req = route.request();
    const u = new URL(req.url());
    if (state.down.has(u.hostname) || state.down.has("*")) return route.abort("internetdisconnected");
    if (u.hostname === "www.gstatic.com") {
      const m = /^\/firebasejs\/13\.5\.1\/(firebase-[a-z-]+\.js)$/.exec(u.pathname);
      return route.fulfill({ path: path.join(SDK_DIR, m[1]), contentType: "text/javascript", headers: { "access-control-allow-origin": "*" } });
    }
    if (u.hostname === "www.google.com") return route.fulfill({ body: GRECAPTCHA, contentType: "text/javascript" });
    const cors = { "access-control-allow-origin": "*", "access-control-allow-headers": "*", "access-control-allow-methods": "*" };
    if (req.method() === "OPTIONS") return route.fulfill({ status: 204, headers: cors });
    if (u.hostname === "content-firebaseappcheck.googleapis.com") {
      if (state.noAppCheck) return route.fulfill({ status: 403, headers: cors, json: { error: { code: 403 } } });
      return route.fulfill({ headers: cors, json: { token: appCheck, ttl: "3600s" } });
    }
    if (u.hostname === "fonts.googleapis.com") {
      return route.fulfill({
        contentType: "text/css",
        body: [["400", "Regular"], ["600", "SemiBold"], ["700", "Bold"]].map(([w, n]) => `@font-face{font-family:Cairo;font-weight:${w};src:url(https://fonts.gstatic.com/${n})}`).join(""),
      });
    }
    if (u.hostname === "fonts.gstatic.com") {
      return route.fulfill({ path: `${root}/assets/fonts/cairo_static/Cairo${u.pathname.replace("/", "-")}.ttf`, contentType: "font/ttf", headers: cors });
    }
    let target;
    if (u.hostname.endsWith(".cloudfunctions.net")) {
      state.calls.push(JSON.parse(req.postData()).data.action);
      target = `${FUNCTIONS}${u.pathname}`;
    } else if (u.hostname === "identitytoolkit.googleapis.com") target = `${AUTH}/${u.hostname}${u.pathname}${u.search}`;
    if (!target) {
      if (process.env.VERBOSE) console.log("not served:", u.href);
      return route.abort();
    }
    const h = req.headers();
    const res = await fetch(target, {
      method: req.method(), body: req.postData() ?? undefined,
      headers: {
        "content-type": h["content-type"] || "application/json", "x-forwarded-for": `10.0.0.1, ${ip}`,
        ...(h.authorization ? { authorization: h.authorization } : {}),
        ...(h["x-firebase-appcheck"] ? { "x-firebase-appcheck": h["x-firebase-appcheck"] } : {}),
      },
    });
    if (state.loseAnswer) { state.loseAnswer = false; return route.abort("connectionreset"); }
    return route.fulfill({ status: res.status, headers: { ...cors, "content-type": "application/json" }, body: await res.text() });
  });
  await context.route(`${SITE}/__/firebase/init.json`, (route) => route.fulfill({
    json: { apiKey: "AIza-fake", appId: "1:1:web:1", projectId: "tashil-gift-dev", authDomain: "x" },
  }));
  const page = await context.newPage();
  page.on("pageerror", (e) => state.errors.push(String(e)));
  page.setDefaultTimeout(8000);
  page.on("console", (m) => {
    if (process.env.VERBOSE) console.log("console:", m.text()); if (/Content Security Policy/i.test(m.text())) state.errors.push(m.text()); });
  return Object.assign(state, { page, open: (p) => page.goto(SITE + p, { waitUntil: "domcontentloaded" }) });
}
const seen = (page, id) => page.locator(`#s-${id}`).waitFor({ state: "visible", timeout: 8000 });
async function fillForm(page, number, { name = "عمر فؤاد", password = "gift-pass-2027" } = {}) {
  await seen(page, "form");
  await page.fill("#name", name);
  await page.fill("#phone", number);
  await page.fill("#password", password);
}
const next = (page) => page.click("#s-form .btn");
const shot = (page, name) => SHOTS && page.screenshot({ path: path.join(SHOTS, `${name}.png`), fullPage: true });
const noSideScroll = async (page) =>
  assert.ok(await page.evaluate(() => document.documentElement.scrollWidth <= window.innerWidth), "the page scrolls sideways");

const cases = {
  "real hosting headers": async () => {
    const res = await fetch(`${SITE}/join/x`);
    assert.match(await res.text(), /id="s-form"/);
    assert.equal(res.headers.get("referrer-policy"), "no-referrer");
    assert.equal(res.headers.get("x-robots-tag"), "noindex");
    assert.equal(res.headers.get("content-security-policy").split("default-src").length, 2);
    for (const p of ["/join/x", "/join.js", "/join.html"]) {
      assert.match((await fetch(SITE + p)).headers.get("cache-control"), /no-store/, p);
    }
    assert.match(await (await fetch(`${SITE}/other`)).text(), /<title>index/);
    // fetch joins repeated headers; the raw answer shows them apart.
    const raw = await new Promise((yes) => http.get(`${SITE}/join/x`, (r) => { r.resume(); yes(r.rawHeaders); }));
    for (const h of ["referrer-policy", "content-security-policy"]) {
      assert.equal(raw.filter((v, k) => k % 2 === 0 && v.toLowerCase() === h).length, 1, h);
    }
  },

  "full trip, then the same link shows the request": async () => {
    const inv = await invite();
    const p = await phone();
    await p.open(inv.path);
    await seen(p.page, "form");
    assert.equal(await p.page.innerText("#s-form [data-company]"), "شركة النور");
    await next(p.page);
    for (const id of ["name", "phone", "password"]) {
      assert.equal(await p.page.getAttribute(`#${id}`, "aria-invalid"), "true");
      assert.notEqual(await p.page.innerText(`#${id}-err`), "");
    }
    await shot(p.page, "form-errors");
    await fillForm(p.page, "٠١٠٠٠٠٠٠٠٠٢");
    await shot(p.page, "form");
    await next(p.page);
    await seen(p.page, "code");
    assert.equal(await p.page.innerText("#sent-to"), "01000000002");
    assert.ok(await p.page.isDisabled("#resend"));
    const code = await lastCode("+201000000002");
    await p.page.fill("#otp", code === "111111" ? "222222" : "111111");
    await p.page.click("#confirm");
    await p.page.locator("#otp-err", { hasText: "الكود غلط" }).waitFor();
    assert.equal((await requestOf("+201000000002")).length, 0);
    await shot(p.page, "code-wrong");
    await p.page.fill("#otp", code.replace(/\d/g, (d) => "٠١٢٣٤٥٦٧٨٩"[d]));
    assert.equal(await p.page.innerText("#otp-err"), "", "typing again clears the wrong code error");
    await shot(p.page, "code");
    await p.page.click("#confirm");
    await seen(p.page, "done");
    await shot(p.page, "waiting");
    const [doc] = await requestOf("+201000000002");
    assert.equal(doc.data().name, "عمر فؤاد");
    const stored = await p.page.evaluate(() => JSON.stringify([{ ...localStorage }, { ...sessionStorage }]));
    assert.ok(!stored.includes("gift-pass-2027") && !stored.includes("1000000002"), stored);
    assert.ok(!stored.includes("firebase:authUser"), stored);
    await p.page.click("#refresh");
    await p.page.locator("#done-note", { hasText: "لسه مستني" }).waitFor();
    await asBoss("portalApprovals", { action: "approve", requestId: doc.id });
    await p.open(inv.path); // closed and opened again
    await seen(p.page, "done");
    assert.equal(await p.page.getAttribute("#enter", "href"), "/portal/nour");
    assert.equal(await p.page.innerText("#done-title"), "تمت الموافقة");
    await shot(p.page, "approved");
    assert.deepEqual(p.errors, []);
  },

  "refused, for an agency, in English": async () => {
    const inv = await invite("agency_ops");
    const p = await phone({ locale: "en-US" });
    await p.open(inv.path);
    await fillForm(p.page, "+20 100 000 0003", { name: "Omar Fouad" });
    assert.equal(await p.page.evaluate(() => document.documentElement.dir), "ltr");
    await shot(p.page, "en-form");
    await next(p.page);
    await seen(p.page, "code");
    await p.page.fill("#otp", await lastCode("+201000000003"));
    await p.page.click("#confirm");
    await seen(p.page, "done");
    const [doc] = await requestOf("+201000000003");
    await asBoss("portalApprovals", { action: "reject", requestId: doc.id });
    await p.page.click("#refresh");
    await p.page.locator("#done-title", { hasText: "Request declined" }).waitFor();
    await shot(p.page, "en-declined");
    assert.deepEqual(p.errors, []);
  },

  "a number that already waits is told so": async () => {
    const inv = await invite();
    for (const again of [false, true]) {
      const p = await phone();
      await p.open(inv.path);
      await fillForm(p.page, "01000000004");
      await next(p.page);
      await seen(p.page, "code");
      await p.page.fill("#otp", await lastCode("+201000000004"));
      await p.page.click("#confirm");
      if (again) await p.page.locator("#otp-err", { hasText: "طلب مستني" }).waitFor();
      else await seen(p.page, "done");
    }
  },

  "a shared phone: the next person makes their own request": async () => {
    const inv = await invite();
    const p = await phone();
    await p.open(inv.path);
    await fillForm(p.page, "01000000021");
    await p.page.click("#eye");
    await next(p.page);
    await seen(p.page, "code");
    await p.page.fill("#otp", await lastCode("+201000000021"));
    await p.page.click("#confirm");
    await seen(p.page, "done");
    await p.open(inv.path); // the next person opens the same link
    await seen(p.page, "done");
    await p.page.click("#other");
    await seen(p.page, "form");
    for (const id of ["name", "phone", "password", "otp"]) assert.equal(await p.page.inputValue(`#${id}`), "", id);
    assert.equal(await p.page.getAttribute("#password", "type"), "password");
    assert.ok(!(await p.page.evaluate(() => JSON.stringify({ ...localStorage }))).includes("عمر"));
    await fillForm(p.page, "01000000022", { name: "سارة أحمد" });
    await next(p.page);
    await seen(p.page, "code");
    await p.page.fill("#otp", await lastCode("+201000000022"));
    await p.page.click("#confirm");
    await seen(p.page, "done");
    assert.equal(await p.page.innerText("#done-name"), "سارة أحمد");
    // Straight after sending, without a reload, the fields are empty too.
    await p.page.click("#other");
    await seen(p.page, "form");
    for (const id of ["name", "phone", "password", "otp"]) assert.equal(await p.page.inputValue(`#${id}`), "", id);
    assert.equal((await requestOf("+201000000021")).length, 1);
    assert.equal((await requestOf("+201000000022")).length, 1);
    assert.deepEqual(p.errors, []);
  },

  "a wrong, stopped or stopped-while-typing invitation": async () => {
    const wrong = await phone();
    await wrong.open("/join/AbCdEfGhIjKlMnOpQrStUv");
    await seen(wrong.page, "notice");
    assert.equal(await wrong.page.innerText("#notice-title"), "الدعوة مش شغالة");
    assert.ok(await wrong.page.isHidden("#retry"));
    await shot(wrong.page, "stopped");
    const inv = await invite();
    const p = await phone();
    await p.open(inv.path);
    await fillForm(p.page, "01000000005");
    await next(p.page);
    await seen(p.page, "code");
    await asBoss("portalInvite", { action: "stop", id: inv.id });
    await p.page.fill("#otp", await lastCode("+201000000005"));
    await p.page.click("#confirm");
    await seen(p.page, "notice");
    assert.equal(await p.page.innerText("#notice-title"), "الدعوة مش شغالة");
    assert.equal((await requestOf("+201000000005")).length, 0);
  },

  "no internet at each step, and a lost answer does not ask twice": async () => {
    const inv = await invite();
    const p = await phone();
    p.down.add("www.gstatic.com");
    await p.open(inv.path);
    await seen(p.page, "notice");
    assert.equal(await p.page.innerText("#notice-title"), "مفيش اتصال");
    await shot(p.page, "offline");
    p.down.clear();
    await p.page.click("#retry");
    await fillForm(p.page, "01000000006");
    p.down.add("identitytoolkit.googleapis.com");
    await next(p.page);
    await p.page.locator("#form-err", { hasText: "مفيش اتصال" }).waitFor();
    p.down.clear();
    await next(p.page);
    await seen(p.page, "code");
    await p.page.fill("#otp", await lastCode("+201000000006"));
    p.calls.length = 0;
    // The request reaches the server and the account is locked; only the answer is lost.
    await p.context.route("**/portalJoin", async (route) => { p.loseAnswer = true; await route.fallback(); }, { times: 1 });
    await p.page.click("#confirm");
    await p.page.locator("#otp-err", { hasText: "حاول تاني" }).waitFor();
    assert.equal((await requestOf("+201000000006")).length, 1);
    await p.page.click("#confirm");
    await seen(p.page, "done");
    assert.deepEqual(p.calls, ["submit", "submit"]);
    assert.equal((await requestOf("+201000000006")).length, 1);
    await p.open(inv.path);
    await seen(p.page, "done");
  },

  "the check does not work inside another app: copy the link": async () => {
    const inv = await invite();
    const p = await phone({ permissions: ["clipboard-read", "clipboard-write"] });
    p.noAppCheck = true;
    await p.context.route("**/portalJoin", (route) => route.fulfill({
      status: 401, headers: { "access-control-allow-origin": "*" }, json: { error: { status: "UNAUTHENTICATED", message: "Unauthenticated" } },
    }));
    await p.open(inv.path);
    await seen(p.page, "notice");
    assert.equal(await p.page.innerText("#notice-title"), "افتح اللينك في المتصفح");
    await p.page.click("#copy");
    await p.page.locator("#copy", { hasText: "اتنسخ" }).waitFor();
    assert.equal(await p.page.evaluate(() => navigator.clipboard.readText()), SITE + inv.path);
    await shot(p.page, "other-app");
  },

  "change the number, send again after 45 seconds": async () => {
    const inv = await invite();
    const p = await phone();
    await p.page.clock.install();
    await p.open(inv.path);
    await fillForm(p.page, "01000000007");
    await next(p.page);
    await seen(p.page, "code");
    await p.page.click("#change");
    assert.equal(await p.page.inputValue("#name"), "عمر فؤاد");
    await p.page.fill("#phone", "01000000008");
    await next(p.page);
    await p.page.locator("#sent-to", { hasText: "01000000008" }).waitFor();
    const first = await lastCode("+201000000008");
    await p.page.clock.fastForward(46000);
    assert.equal(await p.page.innerText("#resend"), "إعادة الإرسال");
    await p.page.click("#resend");
    await p.page.locator("#resend", { hasText: "بعد" }).waitFor();
    const second = await lastCode("+201000000008");
    assert.ok(first && second);
    await p.page.fill("#otp", second);
    await p.page.click("#confirm");
    await seen(p.page, "done");
    assert.deepEqual(p.errors, []);
  },

  "320 wide, large text, keyboard only": async () => {
    const inv = await invite();
    const p = await phone({ viewport: { width: 320, height: 568 } });
    await p.open(inv.path);
    await seen(p.page, "form");
    await noSideScroll(p.page);
    await p.page.addStyleTag({ content: "html{font-size:200%}" });
    await noSideScroll(p.page);
    await shot(p.page, "320-large-text");
    // The heading has the focus; everything after it is reached with Tab.
    await p.page.keyboard.press("Tab");
    await p.page.keyboard.type("عمر فؤاد");
    await p.page.keyboard.press("Tab");
    await p.page.keyboard.type("01000000009");
    await p.page.keyboard.press("Tab");
    await p.page.keyboard.type("gift-pass-2027");
    await p.page.keyboard.press("Tab");
    assert.equal(await p.page.evaluate(() => document.activeElement.id), "eye");
    await p.page.keyboard.press("Space");
    assert.equal(await p.page.getAttribute("#password", "type"), "text");
    await p.page.keyboard.press("Tab");
    await p.page.keyboard.press("Enter");
    await seen(p.page, "code");
    await noSideScroll(p.page);
    await shot(p.page, "320-large-code");
    await p.page.keyboard.type(await lastCode("+201000000009"));
    await p.page.keyboard.press("Enter");
    await seen(p.page, "done");
    await noSideScroll(p.page);
  },

  "a screen reader finds every field, button and heading": async () => {
    const inv = await invite();
    const p = await phone();
    await p.open(inv.path);
    await fillForm(p.page, "01000000010");
    for (const label of ["الاسم الثنائي", "رقم الموبايل", "كلمة السر"]) {
      await p.page.getByRole("textbox", { name: label, exact: true }).waitFor();
    }
    await p.page.getByRole("button", { name: "إظهار كلمة السر" }).waitFor();
    await p.page.fill("#phone", "123");
    await next(p.page);
    const described = await p.page.getAttribute("#phone", "aria-describedby");
    assert.match(await p.page.innerText(`#${described}`), /رقم موبايل/);
    await p.page.fill("#phone", "01000000010");
    await next(p.page);
    await p.page.getByRole("heading", { name: "كود التأكيد" }).waitFor();
    await p.page.getByRole("textbox", { name: "كود التأكيد، 6 أرقام" }).waitFor();
  },

  "TAG-328: a new password by code, then the account is deleted": async () => {
    const inv = await invite();
    const first = await phone();
    await first.open(inv.path);
    await fillForm(first.page, "01000000012");
    await next(first.page);
    await seen(first.page, "code");
    await first.page.fill("#otp", await lastCode("+201000000012"));
    await first.page.click("#confirm");
    await seen(first.page, "done");
    const [doc] = await requestOf("+201000000012");
    const uid = doc.data().personId;
    const withCode = async (p) => {
      await next(p.page);
      await seen(p.page, "code");
      await p.page.fill("#otp", await lastCode("+201000000012"));
      await p.page.click("#confirm");
    };
    await asBoss("portalApprovals", { action: "approve", requestId: doc.id });

    const p = await phone();
    await p.open("/account/password?to=/portal/nour");
    await seen(p.page, "form");
    assert.ok(await p.page.isHidden("#name") && await p.page.isHidden("#form-company"));
    assert.equal(await p.page.title(), "Tashil Gift | كلمة سر جديدة");
    await p.page.fill("#phone", "01000000012");
    await p.page.fill("#password", "new-pass-2028");
    await noSideScroll(p.page);
    await shot(p.page, "reset-form");
    await withCode(p);
    await seen(p.page, "done");
    assert.equal(await p.page.innerText("#done-title"), "كلمة السر اتغيّرت");
    assert.equal(await p.page.getAttribute("#enter", "href"), "/portal/nour");
    assert.ok(await p.page.isHidden("#done-company"));
    assert.ok(await p.page.isHidden("#other"), "a new request belongs to an invitation only");
    await shot(p.page, "reset-done");
    assert.equal((await db.collection("portal_people").doc(uid).get()).data().credVersion, 2);

    await p.open("/account/delete");
    await seen(p.page, "form");
    assert.ok(await p.page.isHidden("#password"));
    await p.page.fill("#phone", "01000000012");
    await shot(p.page, "delete-form");
    p.calls.length = 0;
    await withCode(p);
    await seen(p.page, "sure");
    await noSideScroll(p.page);
    await shot(p.page, "delete-sure");
    assert.deepEqual(p.calls, ["deleteCheck"], "only the check before the confirmation");
    await p.page.click("#keep");
    await seen(p.page, "done");
    assert.ok((await db.collection("portal_people").doc(uid).get()).exists);
    await p.open("/account/delete");
    await seen(p.page, "form");
    await p.page.fill("#phone", "01000000012");
    await withCode(p);
    await seen(p.page, "sure");
    p.down.add("*");
    await p.page.click("#delete");
    await p.page.locator("#sure-err:not(:empty)").waitFor();
    p.down.clear();
    await p.page.click("#delete");
    await p.page.locator("#done-title", { hasText: "الحساب اتمسح" }).waitFor();
    assert.ok(await p.page.isHidden("#other"));
    await shot(p.page, "delete-done");
    assert.ok(!(await db.collection("portal_people").doc(uid).get()).exists);
    assert.equal((await requestOf("+201000000012")).length, 0);
    await assert.rejects(admin.auth().getUser(uid));

    await p.open("/account/delete");
    await seen(p.page, "form");
    await p.page.fill("#phone", "01000000012");
    await withCode(p);
    await p.page.locator("#phone-err", { hasText: "مفيش حساب" }).waitFor();
    assert.ok(await p.page.isHidden("#s-sure"), "no confirmation for a number with no account");
    await assert.rejects(admin.auth().getUserByPhoneNumber("+201000000012"));
    assert.deepEqual(p.errors, []);
  },

  "TAG-328: no code is sent from a browser that fails the device check": async () => {
    const p = await phone();
    p.noAppCheck = true;
    await p.open("/account/delete");
    await p.page.locator("#notice-title", { hasText: "افتح اللينك في المتصفح" }).waitFor();
  },

  "an admin's or rep's session in the same browser stays": async () => {
    const inv = await invite();
    const p = await phone();
    await p.open("/other");
    await p.page.evaluate(() => localStorage.setItem("firebase:authUser:AIza-fake:[DEFAULT]", "keep"));
    await p.open(inv.path);
    await fillForm(p.page, "01000000011");
    await next(p.page);
    await seen(p.page, "code");
    await p.page.fill("#otp", await lastCode("+201000000011"));
    await p.page.click("#confirm");
    await seen(p.page, "done");
    assert.equal(await p.page.evaluate(() => localStorage.getItem("firebase:authUser:AIza-fake:[DEFAULT]")), "keep");
  },
};

if (SHOTS) fs.mkdirSync(SHOTS, { recursive: true });
await db.collection("companies").doc("nour").set({ name: "شركة النور" });
const only = process.env.ONLY;
let failed = 0;
const queue = Object.entries(cases).filter(([name]) => !only || name.includes(only));
await Promise.all([1, 2, 3, 4].map(async () => {
  for (let next = queue.shift(); next; next = queue.shift()) {
    try {
      await next[1]();
      console.log(`PASS  ${next[0]}`);
    } catch (e) {
      failed += 1;
      console.log(`FAIL  ${next[0]}\n${e.stack}`);
    }
  }
}));
await browser.close();
process.exit(failed ? 1 : 0);
