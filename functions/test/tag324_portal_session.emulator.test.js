/**
 * TAG-324 over HTTP against the local emulators (demo- projects only): phone
 * and password -> the person's companies -> one company -> another one.
 * Run from functions/: npm run test:emulator
 */
const test = require("node:test");
const assert = require("node:assert");
const admin = require("../admin_sdk");
const { hashPassword } = require("../portal_secrets");

const PROJECT = process.env.GCLOUD_PROJECT || "";
const RUN = !!process.env.FIRESTORE_EMULATOR_HOST && PROJECT.startsWith("demo-");
const AUTH = `http://${process.env.FIREBASE_AUTH_EMULATOR_HOST || "127.0.0.1:9099"}`;
const opts = { skip: !RUN };
const PASS = "gift-pass-2027";

let db;
let seq = 0;
const freshIp = () => `198.52.${(++seq >> 8) & 255}.${seq & 255}`;
const b64 = (o) => Buffer.from(JSON.stringify(o)).toString("base64url");
const now = () => Math.floor(Date.now() / 1000);
const appCheck = `${b64({ alg: "none", typ: "JWT" })}.${b64({
  iss: "https://firebaseappcheck.googleapis.com/1", aud: [`projects/${PROJECT}`], sub: "1:1:web:1", exp: now() + 3600,
})}.sig`;

async function call(name, data, { token, ip = freshIp(), check = true } = {}) {
  const res = await fetch(`http://127.0.0.1:5001/${PROJECT}/us-central1/${name}`, {
    method: "POST",
    headers: {
      "Content-Type": "application/json", "X-Forwarded-For": `10.0.0.1, ${ip}`,
      ...(token ? { Authorization: `Bearer ${token}` } : {}),
      ...(check ? { "X-Firebase-AppCheck": appCheck } : {}),
    },
    body: JSON.stringify({ data }),
  });
  const body = await res.json();
  return { status: res.status, result: body.result, error: body.error };
}
/** The app's step after every answer with a custom token. */
async function signIn(customToken) {
  const res = await fetch(`${AUTH}/identitytoolkit.googleapis.com/v1/accounts:signInWithCustomToken?key=fake`, {
    method: "POST", headers: { "Content-Type": "application/json" }, body: JSON.stringify({ token: customToken, returnSecureToken: true }),
  });
  const { idToken } = await res.json();
  return { idToken, claims: JSON.parse(Buffer.from(idToken.split(".")[1], "base64url")) };
}
async function addPerson(uid, phone, more) {
  await admin.auth().createUser({ uid, phoneNumber: phone });
  await db.collection("portal_people").doc(uid).set({ name: "هاني علي", phone, status: "approved", credVersion: 1, companies: {}, ...more });
  await db.collection("portal_people_secrets").doc(uid).set(await hashPassword(PASS));
}
const login = (phone, password = PASS, o) => call("portalSession", { action: "login", phone, password }, o);

test.before(async () => {
  if (!RUN) return;
  admin.initializeApp({ projectId: PROJECT });
  db = admin.firestore();
  for (const n of ["a", "b"]) await db.collection("companies").doc(`t324-${n}`).set({ name: `شركة ${n}` });
  await addPerson("t324-ops", "+201032400001", { companies: { "t324-a": { role: "agency_ops", access: "ops" }, "t324-b": { role: "agency_ops", access: "read" } } });
  await addPerson("t324-mkt", "+201032400002", { kind: "marketing", branchIds: ["t324-b1"] });
  await addPerson("t324-wait", "+201032400003", { status: "pending", companies: { "t324-a": { role: "brand_manager", access: "read" } } });
});

test("phone and password, two companies, a switch, then stopped", opts, async () => {
  const first = await login("01032400001");
  assert.strictEqual(first.status, 200, JSON.stringify(first));
  assert.deepStrictEqual(first.result.companies.map((c) => [c.slug, c.access]), [["t324-a", "ops"], ["t324-b", "read"]]);
  const bare = await signIn(first.result.customToken);
  assert.deepStrictEqual([bare.claims.user_id, bare.claims.personId, bare.claims.credVersion, bare.claims.role, bare.claims.companySlug],
    ["t324-ops", "t324-ops", 1, undefined, undefined]);
  // The reps' callables refuse it.
  for (const name of ["repAccess", "listBranchReceipts", "geminiGenerate"]) {
    assert.strictEqual((await call(name, { action: "status" }, { token: bare.idToken })).status, 403, name);
  }

  const open = async (token, companySlug) => signIn((await call("portalSession", { action: "open", companySlug }, { token })).result.customToken);
  const a = await open(bare.idToken, "t324-a");
  assert.deepStrictEqual([a.claims.role, a.claims.companySlug, a.claims.partnerAccess], ["partner", "t324-a", "ops"]);
  const b = await open(a.idToken, "t324-b");
  assert.deepStrictEqual([b.claims.companySlug, b.claims.partnerAccess], ["t324-b", "read"]);
  // A web portal check of the same session agrees.
  assert.deepStrictEqual((await call("partnerPortalInfo", { companySlug: "t324-b" }, { token: b.idToken })).result.person, { active: true, credentialVersion: 1 });

  await db.collection("portal_people").doc("t324-ops").update({ status: "disabled" });
  for (const action of ["companies", "open"]) {
    assert.deepStrictEqual((await call("portalSession", { action, companySlug: "t324-a" }, { token: b.idToken })).result, { ok: false, reason: "person_stopped" });
  }
  assert.deepStrictEqual((await login("01032400001")).result, { ok: false, reason: "person_stopped" });
});

test("branch marketing opens marketingView and nothing else", opts, async () => {
  const first = (await login("+201032400002")).result;
  assert.strictEqual(first.kind, "marketing");
  const bare = await signIn(first.customToken);
  assert.strictEqual((await call("marketingView", { action: "campaigns" }, { token: bare.idToken })).status, 403);
  const token = (await signIn((await call("portalSession", { action: "open" }, { token: bare.idToken })).result.customToken)).idToken;
  await db.collection("branches").doc("t324-b1").set({ branchName: "فرع تجربة 324", retailChainId: "t324-chain", isActive: true });
  const seen = await call("marketingView", { action: "campaigns", branchId: "t324-b1" }, { token });
  assert.strictEqual(seen.status, 200, JSON.stringify(seen));
});

test("a reason only after the right password; one answer for everything else", opts, async () => {
  assert.deepStrictEqual((await login("01032400003")).result, { ok: false, reason: "person_pending" });
  for (const r of [await login("01032400003", "wrong-pass-1"), await login("01032400009")]) {
    assert.deepStrictEqual(r.result, { ok: false, reason: "bad_login" });
  }
  assert.deepStrictEqual((await login("0123")).result, { ok: false, reason: "bad_phone" });
});

test("password tries lock the phone here and on the web portal", opts, async () => {
  const ip = freshIp();
  for (let i = 0; i < 5; i++) assert.strictEqual((await login("01032400008", "bad-pass-1", { ip })).status, 200, String(i));
  const locked = await login("01032400008", "bad-pass-1", { ip });
  assert.strictEqual(locked.status, 429);
  assert.ok(locked.error.details.retryAfterSec > 0);
  const web = { username: "+201032400008", password: "bad-pass-1", companySlug: "t324-a", role: "brand_manager", personSessions: true };
  assert.strictEqual((await call("partnerPortalLogin", web, { ip })).status, 429);
});

test("App Check is needed, and calls are counted", opts, async () => {
  assert.strictEqual((await login("01032400002", PASS, { check: false })).status, 401);
  assert.strictEqual((await call("portalSession", { action: "companies" })).status, 401);
  const { idToken } = await signIn((await login("01032400002")).result.customToken);
  // The 30 calls are counted per clock minute: a minute that ends on the way
  // starts the count again, so 61 calls always hold 31 of one minute.
  let last;
  let sent = 0;
  do last = await call("portalSession", { action: "companies" }, { token: idToken });
  while (++sent < 61 && last.status === 200);
  assert.ok(sent > 30, `refused after ${sent} calls`);
  assert.strictEqual(last.status, 429);
  assert.strictEqual(last.error.details.reason, "throttled");
});
