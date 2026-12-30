/**
 * TAG-319 end to end over HTTP against the local emulators (demo- projects
 * only): invitation -> phone sign-in -> request -> approval -> portal login.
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
const freshIp = () => `198.51.${(++seq >> 8) & 255}.${seq & 255}`;
const freshPhone = () => `+20101319${String(++seq).padStart(4, "0")}`;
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
const boss = idToken("tag319-boss", { role: "super_admin", firebase: { sign_in_provider: "password" } });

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
const local = (phone) => `0${phone.slice(3)}`;
const person = async (uid) => (await db.collection("portal_people").doc(uid).get()).data();
const approve = (requestId, extra = {}) => asBoss("portalApprovals", { action: "approve", requestId, ...extra });

test.before(async () => {
  if (!RUN) return;
  admin.initializeApp({ projectId: PROJECT });
  db = admin.firestore();
  for (const n of ["a", "b", "c"]) {
    await db.collection("companies").doc(`t319-${n}`).set({
      name: `شركة ${n}`, logoUrl: "https://example.com/l.png",
      brandManagerUsername: `t319brand${n}`, brandManagerPassword: "Shared#319",
    });
  }
});

test("full trip: link, request, approval, login by phone, own session", opts, async () => {
  const inv = await invite("t319-a", BRAND);
  assert.match(inv.url, /\/join\/[A-Za-z0-9_-]{22}$/);
  const stored = JSON.stringify((await db.collection("portal_invites").doc(inv.id).get()).data());
  assert.ok(!stored.includes(inv.token));
  assert.deepStrictEqual((await join({ action: "open", token: inv.token })).result,
    { ok: true, companyName: "شركة a", logoUrl: "https://example.com/l.png", role: BRAND });

  const p = await signUp(inv);
  assert.strictEqual(p.ok, true);
  assert.strictEqual((await admin.auth().getUser(p.uid)).disabled, true);
  assert.ok(!JSON.stringify(await person(p.uid)).includes(PASS));
  assert.strictEqual((await login(local(p.phone), PASS, "t319-a", BRAND)).reason, "person_pending");
  assert.strictEqual((await login(local(p.phone), "wrong-pass-1", "t319-a", BRAND)).reason, "invalid_brand");
  const status = () => join({ action: "status", requestId: p.requestId, track: p.track });
  assert.strictEqual((await status()).result.status, "pending");
  assert.strictEqual((await join({ action: "status", requestId: p.requestId, track: "A".repeat(22) })).result.ok, false);

  const { requests } = await asBoss("portalApprovals", { action: "list" });
  const row = requests.find((r) => r.id === p.requestId);
  assert.deepStrictEqual([row.name, row.phone, row.companySlug, row.role, row.newPerson], ["منى السيد", p.phone, "t319-a", BRAND, true]);
  assert.deepStrictEqual(await approve(p.requestId), { ok: true, accountUpdated: true });
  assert.deepStrictEqual(await approve(p.requestId), { ok: true, accountUpdated: true });
  assert.deepStrictEqual((await status()).result, { ok: true, status: "approved", companySlug: "t319-a", role: BRAND });

  const r = await login(local(p.phone), PASS, "t319-a", BRAND);
  assert.strictEqual(r.ok, true, JSON.stringify(r));
  assert.strictEqual(r.session.personId, p.uid);
  const s = await authApi("signInWithCustomToken", { token: r.customToken, returnSecureToken: true });
  const claims = (await admin.auth().verifyIdToken(s.idToken));
  assert.deepStrictEqual([claims.uid, claims.role, claims.companySlug, claims.partnerAccess, claims.personId],
    [p.uid, "partner", "t319-a", "read", p.uid]);
  assert.deepStrictEqual((await admin.auth().getUser(p.uid)).customClaims || {}, {});

  const info = async (token) => (await call("partnerPortalInfo", { companySlug: "t319-a" }, { token })).result;
  assert.deepStrictEqual((await info(s.idToken)).person, { active: true, credentialVersion: 1 });
  assert.strictEqual((await info()).person, undefined);
  await asBoss("portalApprovals", { action: "disable", personId: p.uid });
  assert.deepStrictEqual((await info(s.idToken)).person, { active: false, credentialVersion: 2 });
  assert.strictEqual((await admin.auth().getUser(p.uid)).disabled, true);
  assert.strictEqual((await login(p.phone, PASS, "t319-a", BRAND)).reason, "person_stopped");
  await asBoss("portalApprovals", { action: "enable", personId: p.uid });
  const reset = await asBoss("portalApprovals", { action: "resetPassword", personId: p.uid });
  assert.notStrictEqual((await login(p.phone, PASS, "t319-a", BRAND)).ok, true);
  assert.strictEqual((await login(p.phone, reset.password, "t319-a", BRAND)).session.credentialVersion, 3);
});

test("a phone login needs personSessions; the shared user is as before", opts, async () => {
  const p = await signUp(await invite("t319-a", BRAND));
  await approve(p.requestId);
  const old = await login(local(p.phone), PASS, "t319-a", BRAND, {});
  assert.deepStrictEqual([old.ok, old.reason], [false, "invalid_brand"]);
  const shared = await login("t319brandA", "Shared#319", "t319-a", BRAND);
  assert.strictEqual(shared.ok, true);
  assert.strictEqual(shared.session.personId, undefined);
});

test("four ways of writing the phone share one lock", opts, async () => {
  const n = freshPhone().slice(3);
  const ip = freshIp();
  const forms = [`0${n}`, `20${n}`, `+20${n}`, `0020${n}`, `0${n}`];
  const send = (username) => call("partnerPortalLogin",
    { username, password: "bad-pass", companySlug: "t319-a", role: BRAND, personSessions: true }, { ip });
  for (const f of forms) assert.strictEqual((await send(f)).status, 200, f);
  for (const f of forms) assert.strictEqual((await send(f)).status, 429, f);
});

test("one agency person, several companies; approval may change them", opts, async () => {
  const p = await signUp(await invite("t319-a", AGENCY));
  await approve(p.requestId, { companySlugs: ["t319-b"] });
  assert.strictEqual((await login(p.phone, PASS, "t319-a", AGENCY)).reason, "invalid_agency");
  assert.strictEqual((await login(p.phone, PASS, "t319-b", BRAND)).reason, "agency_creds_on_brand");
  assert.strictEqual((await login(p.phone, PASS, "t319-b", AGENCY)).ok, true);

  const again = await signUp(await invite("t319-c", AGENCY), { phone: p.phone, name: "اسم تاني", password: "other-pass-2027" });
  assert.strictEqual(again.uid, p.uid);
  assert.strictEqual((await admin.auth().getUser(p.uid)).disabled, false);
  await approve(again.requestId);
  const doc = await person(p.uid);
  assert.deepStrictEqual(Object.keys(doc.companies).sort(), ["t319-b", "t319-c"]);
  assert.strictEqual(doc.name, "منى السيد");
  assert.strictEqual((await login(p.phone, PASS, "t319-c", AGENCY)).ok, true);
  assert.notStrictEqual((await login(p.phone, "other-pass-2027", "t319-c", AGENCY)).ok, true);
  const member = await signUp(await invite("t319-c", AGENCY), { phone: p.phone });
  assert.deepStrictEqual([member.ok, member.reason], [false, "already_member"]);
});

test("a refused stranger leaves no account and may start again", opts, async () => {
  const p = await signUp(await invite("t319-a", BRAND));
  const reject = () => asBoss("portalApprovals", { action: "reject", requestId: p.requestId });
  assert.deepStrictEqual(await reject(), { ok: true, accountUpdated: true });
  await reject();
  assert.strictEqual(await person(p.uid), undefined);
  assert.strictEqual((await db.collection("portal_people_secrets").doc(p.uid).get()).exists, false);
  await assert.rejects(admin.auth().getUser(p.uid), { code: "auth/user-not-found" });
  const row = (await db.collection("portal_join_requests").doc(p.requestId).get()).data();
  assert.deepStrictEqual([row.status, row.phone, row.accountPending], ["rejected", undefined, undefined]);
  assert.strictEqual((await call("portalApprovals", { action: "approve", requestId: p.requestId }, { token: boss })).status, 400);
  const second = await signUp(await invite("t319-a", BRAND), { phone: p.phone });
  assert.strictEqual(second.ok, true);
  await approve(second.requestId);
  assert.strictEqual((await login(p.phone, PASS, "t319-a", BRAND)).ok, true);
});

test("refusing a member's second company keeps the member", opts, async () => {
  const p = await signUp(await invite("t319-a", AGENCY));
  await approve(p.requestId);
  const more = await signUp(await invite("t319-b", AGENCY), { phone: p.phone });
  await asBoss("portalApprovals", { action: "reject", requestId: more.requestId });
  assert.strictEqual((await login(p.phone, PASS, "t319-a", AGENCY)).ok, true);
});

test("sent twice = one request and one place on the invitation", opts, async () => {
  const inv = await invite("t319-a", BRAND);
  const user = await phoneSignIn(freshPhone());
  const send = () => join({ action: "submit", token: inv.token, name: "منى السيد", password: PASS }, { token: user.idToken });
  const both = await Promise.all([send(), send()]);
  assert.strictEqual(both[0].result.requestId, both[1].result.requestId, JSON.stringify(both));
  assert.strictEqual((await db.collection("portal_invites").doc(inv.id).get()).data().requests, 1);
});

test("stopped, expired, full and unknown links look the same", opts, async () => {
  const dead = { ok: false, reason: "invite_inactive" };
  const [stopped, expired, full, old] = await Promise.all([0, 1, 2, 3].map(() => invite("t319-a", BRAND)));
  await asBoss("portalInvite", { action: "stop", id: stopped.id });
  await db.collection("portal_invites").doc(expired.id).update({ expiresAt: admin.firestore.Timestamp.fromMillis(Date.now() - 1) });
  await db.collection("portal_invites").doc(full.id).update({ requests: 20 });
  const fresh = await asBoss("portalInvite", { action: "create", companySlug: "t319-a", role: BRAND, replaceId: old.id });
  assert.strictEqual(fresh.ok, true);
  for (const token of [stopped.token, expired.token, full.token, old.token, "A".repeat(22), "", "a/b"]) {
    const user = await phoneSignIn(freshPhone()); // submit is limited per account
    assert.deepStrictEqual((await join({ action: "open", token })).result, dead);
    assert.deepStrictEqual((await join({ action: "submit", token, name: "منى السيد", password: PASS }, { token: user.idToken })).result, dead);
  }
  const { invites } = await asBoss("portalInvite", { action: "list", companySlug: "t319-a" });
  const state = (i) => invites.find((x) => x.id === i.id).state;
  assert.deepStrictEqual([stopped, expired, full, old].map(state), ["stopped", "expired", "full", "stopped"]);
  assert.ok(!JSON.stringify(invites).includes(fresh.url.split("/join/")[1]));
});

test("submit takes only a fresh phone sign-in without a role", opts, async () => {
  const inv = await invite("t319-a", BRAND);
  const send = (token) => join({ action: "submit", token: inv.token, name: "منى السيد", password: PASS }, { token });
  const phone_number = freshPhone();
  const phone = { sign_in_provider: "phone" };
  assert.strictEqual((await send()).status, 401);
  assert.strictEqual((await send(idToken("t319-an", { firebase: { sign_in_provider: "anonymous" } }))).status, 401);
  assert.strictEqual((await send(idToken("t319-cu", { phone_number, firebase: { sign_in_provider: "custom" } }))).status, 401);
  assert.strictEqual((await send(idToken("t319-old", { phone_number, firebase: phone, auth_time: now() - 700 }))).status, 401);
  assert.strictEqual((await send(idToken("t319-ad", { phone_number, firebase: phone, role: "admin" }))).status, 403);
  assert.strictEqual((await send(idToken("t319-ksa", { phone_number: "+966501234567", firebase: phone }))).status, 400);
  const user = await phoneSignIn(phone_number);
  const bad = async (data) => (await join({ action: "submit", token: inv.token, name: "منى السيد", password: PASS, ...data }, { token: user.idToken })).result.reason;
  assert.strictEqual(await bad({ name: "منى" }), "bad_name");
  assert.strictEqual(await bad({ password: "12345678" }), "weak_password");
  assert.strictEqual(await person(user.localId), undefined);
});

test("App Check is needed on portalJoin only; the admin calls need super_admin", opts, async () => {
  assert.strictEqual((await join({ action: "open", token: "A".repeat(22) }, { check: false })).status, 401);
  assert.strictEqual((await call("portalInvite", { action: "list" }, { token: boss, check: false })).status, 200);
  assert.strictEqual((await call("portalApprovals", { action: "list" }, { token: boss, check: false })).status, 200);
  const others = [undefined, idToken("t319-x", { role: "admin", firebase: { sign_in_provider: "password" } }),
    idToken("t319-y", { role: "super_admin", firebase: { sign_in_provider: "anonymous" } }),
    idToken("t319-z", { role: "partner", companySlug: "t319-a", partnerAccess: "ops", firebase: { sign_in_provider: "custom" } })];
  for (const token of others) {
    for (const name of ["portalInvite", "portalApprovals"]) {
      assert.strictEqual((await call(name, { action: "list" }, { token })).status, 403);
    }
  }
  assert.strictEqual((await call("portalApprovals", { action: "constructor" }, { token: boss })).status, 400);
});
