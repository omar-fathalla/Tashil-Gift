/**
 * TAG-328 end to end over HTTP against the local emulators (demo- projects
 * only): a new password by phone code, and deleting the own account.
 * Run from functions/: npm run test:emulator
 */
const test = require("node:test");
const assert = require("node:assert");
const admin = require("../admin_sdk");

const PROJECT = process.env.GCLOUD_PROJECT || "";
const RUN = !!process.env.FIRESTORE_EMULATOR_HOST && PROJECT.startsWith("demo-");
const AUTH = `http://${process.env.FIREBASE_AUTH_EMULATOR_HOST || "127.0.0.1:9099"}`;
const opts = { skip: !RUN };
const BRAND = "brand_manager";
const AGENCY = "agency_ops";
const PASS = "gift-pass-2027";

let db;
let seq = 0;
const freshIp = () => `198.52.${(++seq >> 8) & 255}.${seq & 255}`;
const freshPhone = () => `+20101328${String(++seq).padStart(4, "0")}`;
const b64 = (o) => Buffer.from(JSON.stringify(o)).toString("base64url");
const now = () => Math.floor(Date.now() / 1000);
/** Unsigned token; the emulator run skips signature checks. */
const idToken = (uid, claims) => `${b64({ alg: "none", typ: "JWT" })}.${b64({
  iss: `https://securetoken.google.com/${PROJECT}`, aud: PROJECT, sub: uid, user_id: uid, uid,
  iat: now(), exp: now() + 3600, auth_time: now(), ...claims,
})}.`;
const appCheck = `${b64({ alg: "none", typ: "JWT" })}.${b64({
  iss: "https://firebaseappcheck.googleapis.com/1", aud: [`projects/${PROJECT}`], sub: "1:1:web:1", exp: now() + 3600,
})}.sig`;
const boss = idToken("tag328-boss", { role: "super_admin", firebase: { sign_in_provider: "password" } });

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
const asBoss = async (name, data) => {
  const r = await call(name, data, { token: boss });
  assert.strictEqual(r.status, 200, JSON.stringify(r));
  return r.result;
};
const join = (data, o) => call("portalJoin", data, o);
const login = async (username, password, companySlug, role, extra = { personSessions: true }) =>
  (await call("partnerPortalLogin", { username, password, companySlug, role, ...extra })).result;

async function authApi(path, body) {
  const res = await fetch(`${AUTH}/identitytoolkit.googleapis.com/v1/accounts:${path}?key=fake`, {
    method: "POST", headers: { "Content-Type": "application/json" }, body: JSON.stringify(body),
  });
  return res.json();
}
/** The real phone sign-in of the Auth emulator. */
async function phoneSignIn(phone) {
  const sent = await authApi("sendVerificationCode", { phoneNumber: phone, recaptchaToken: "x" });
  const all = await (await fetch(`${AUTH}/emulator/v1/projects/${PROJECT}/verificationCodes`)).json();
  const { code } = all.verificationCodes.filter((c) => c.sessionInfo === sent.sessionInfo).pop();
  return authApi("signInWithPhoneNumber", { sessionInfo: sent.sessionInfo, code });
}
const invite = async (companySlug, role) => {
  const r = await asBoss("portalInvite", { action: "create", companySlug, role });
  return { ...r, token: r.url.split("/join/")[1] };
};
async function signUp(inv, { phone = freshPhone(), name = "منى السيد", password = PASS } = {}) {
  const user = await phoneSignIn(phone);
  assert.ok(user.idToken, JSON.stringify(user));
  const r = await join({ action: "submit", token: inv.token, name, password }, { token: user.idToken });
  assert.strictEqual(r.status, 200, JSON.stringify(r));
  return { phone, uid: user.localId, idToken: user.idToken, ...r.result };
}
const person = async (uid) => (await db.collection("portal_people").doc(uid).get()).data();
const approve = (requestId, extra = {}) => asBoss("portalApprovals", { action: "approve", requestId, ...extra });

test.before(async () => {
  if (!RUN) return;
  admin.initializeApp({ projectId: PROJECT });
  db = admin.firestore();
  for (const n of ["a"]) {
    await db.collection("companies").doc(`t328-${n}`).set({
      name: `شركة ${n}`, logoUrl: "https://example.com/l.png",
      brandManagerUsername: `t328brand${n}`, brandManagerPassword: "Shared#319",
    });
  }
});

const session = async (customToken) => (await authApi("signInWithCustomToken", { token: customToken, returnSecureToken: true })).idToken;
const NEW = "gift-pass-2028";
async function member(role) {
  const p = await signUp(await invite("t328-a", role));
  await approve(p.requestId);
  return p;
}

test("reset by code: old password out, new one in, old session closed", opts, async () => {
  const p = await member(BRAND);
  const before = await person(p.uid);
  // Five wrong tries on the same line lock it; the new password opens it again.
  const ip = freshIp();
  const from = (password) => call("partnerPortalLogin",
    { username: p.phone, password, companySlug: "t328-a", role: BRAND, personSessions: true }, { ip });
  let last;
  for (let i = 0; i < 6; i++) last = await from("bad-pass");
  assert.strictEqual(last.status, 429);
  const again = await phoneSignIn(p.phone);
  assert.strictEqual(again.localId, p.uid);
  const r = await call("portalJoin", { action: "resetPassword", password: NEW }, { token: again.idToken, ip });
  assert.deepStrictEqual(r.result, { ok: true }, JSON.stringify(r));
  assert.strictEqual((await person(p.uid)).credVersion, before.credVersion + 1);
  assert.strictEqual((await from(NEW)).result.ok, true);
  assert.strictEqual((await login(p.phone, PASS, "t328-a", BRAND)).ok, false);
});

test("reset is not for editors, sessions or a missing App Check", opts, async () => {
  const p = await member(AGENCY);
  const again = await phoneSignIn(p.phone);
  const reset = (o) => join({ action: "resetPassword", password: NEW }, o);
  assert.deepStrictEqual((await reset({ token: again.idToken })).result, { ok: false, reason: "ask_admin" });
  const mine = await session((await login(p.phone, PASS, "t328-a", AGENCY)).customToken);
  assert.strictEqual((await reset({ token: mine })).status, 401);
  assert.strictEqual((await reset({ token: again.idToken, check: false })).status, 401);
  assert.strictEqual((await login(p.phone, PASS, "t328-a", AGENCY)).ok, true);
});

test("delete from the app: password, then nothing opens, and the number may start again", opts, async () => {
  const p = await member(AGENCY);
  const token = await session((await login(p.phone, PASS, "t328-a", AGENCY)).customToken);
  assert.deepStrictEqual((await join({ action: "deleteSelf", password: "bad-pass" }, { token })).result, { ok: false, reason: "bad_login" });
  assert.deepStrictEqual((await join({ action: "deleteSelf", password: PASS }, { token })).result, { ok: true, finished: true });
  assert.strictEqual(await person(p.uid), undefined);
  await assert.rejects(admin.auth().getUser(p.uid));
  assert.strictEqual((await db.collection("portal_join_requests").where("phone", "==", p.phone).get()).size, 0);
  assert.strictEqual((await login(p.phone, PASS, "t328-a", AGENCY)).ok, false);
  // The answer was lost.
  assert.deepStrictEqual((await join({ action: "deleteSelf", password: PASS }, { token })).result, { ok: true, finished: true });
  const next = await signUp(await invite("t328-a", AGENCY), { phone: p.phone });
  assert.notStrictEqual(next.uid, p.uid);
  // The old account's deletion never reaches the new one.
  const old = await call("portalApprovals", { action: "remove", personId: p.uid }, { token: boss });
  assert.notStrictEqual(old.status, 200);
  assert.strictEqual((await person(next.uid)).phone, p.phone);
});

test("delete from the web: by code, without a password", opts, async () => {
  const p = await member(BRAND);
  const { idToken: byCode } = await phoneSignIn(p.phone);
  assert.deepStrictEqual((await join({ action: "deleteSelf" }, { token: byCode })).result, { ok: true, finished: true });
  assert.strictEqual(await person(p.uid), undefined);
  const { idToken: empty } = await phoneSignIn(p.phone);
  assert.deepStrictEqual((await join({ action: "deleteSelf" }, { token: empty })).result, { ok: false, reason: "no_account" });
  await assert.rejects(admin.auth().getUserByPhoneNumber(p.phone));
});
