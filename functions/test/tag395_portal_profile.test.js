/** TAG-395: «حسابي»: a branch marketing person's own password, number and email. */
const test = require("node:test");
const assert = require("node:assert/strict");
const { fakeDb } = require("./support/fake_firestore");
const { isSelfAction, portalSelfHandler } = require("../portal_self");
const { portalApprovalsHandler } = require("../portal_approvals");
const { hashPassword, verifyPassword } = require("../portal_secrets");

const PHONE = "+201012345678";
const FRESH = "+201155555555";
const TAKEN = "+201099999999";
const OLD = "old-password-1";
const NEW = "new-password-2";
const NOW = 1_800_000_000_000;
const rawRequest = { headers: {}, ip: "10.0.0.9" };
const P1 = "portal_people/m1";

async function world(person = {}) {
  return fakeDb({
    [P1]: {
      name: "منى السيد", phone: PHONE, status: "approved", credVersion: 3, kind: "marketing", branchIds: ["b1"], companies: {}, ...person,
    },
    "portal_people/u2": { name: "حد تاني", phone: TAKEN, status: "approved", credVersion: 1, companies: {} },
    "portal_people_secrets/m1": await hashPassword(OLD),
    "portal_join_requests/r1": { personId: "m1", phone: PHONE, status: "approved" },
  });
}
/** [users]: number -> account. [proofs]: ID token -> what it decodes to. */
function fakeAuth({ users = {}, proofs = {}, fail = {} } = {}) {
  const calls = [];
  const act = (name) => async (uid, change) => {
    calls.push(`${name} ${uid}${change ? ` ${JSON.stringify(change)}` : ""}`);
    if (fail[name]) throw Object.assign(new Error("no"), { code: "auth/internal-error" });
  };
  return {
    calls, fail, updateUser: act("update"), revokeRefreshTokens: act("revoke"), deleteUser: act("delete"),
    createCustomToken: async (uid, claims) => JSON.stringify({ uid, claims }),
    verifyIdToken: async (t) => {
      if (!proofs[t]) throw Object.assign(new Error("bad"), { code: "auth/argument-error" });
      return proofs[t];
    },
    getUserByPhoneNumber: async (phone) => {
      if (!users[phone]) throw Object.assign(new Error("none"), { code: "auth/user-not-found" });
      return users[phone];
    },
  };
}
const phoneOnly = (uid) => ({ uid, providerData: [{ providerId: "phone" }] });
const proof = (over = {}) => ({
  uid: "temp", phone_number: FRESH, auth_time: NOW / 1000 - 30, firebase: { sign_in_provider: "phone" }, ...over,
});
const session = (over = {}, uid = "m1") => ({
  uid, token: { personId: "m1", role: "marketing", credVersion: 3, firebase: { sign_in_provider: "custom" }, ...over },
});
const call = (db, data, auth = fakeAuth(), who = session()) =>
  portalSelfHandler(db, { auth: who, data, rawRequest }, { auth, now: NOW });
const get = (db, path) => db.store.get(path);
const lines = (db) => [...db.store].filter(([k]) => k.startsWith("portal_people_log/")).map(([, v]) => v);
const people = (db) => JSON.stringify([...db.store].filter(([k]) => k.startsWith("portal_")));
const claimsOf = (r) => JSON.parse(r.customToken);
const good = () => fakeAuth({ users: { [FRESH]: phoneOnly("temp") }, proofs: { t: proof() } });
const CALLS = [
  { action: "me" }, { action: "changePassword", password: OLD, newPassword: NEW }, { action: "changePhoneCheck", password: OLD, phone: FRESH },
  { action: "changePhone", password: OLD, phoneToken: "t" }, { action: "changeEmail", email: "a@b.co" },
];

test("me: the person's own details and nothing else", async () => {
  const db = await world({ email: "mona@example.com", manager: true });
  assert.ok(isSelfAction({ data: { action: "me" } }));
  assert.deepEqual(await call(db, { action: "me", personId: "u2" }), {
    ok: true, name: "منى السيد", phone: PHONE, email: "mona@example.com", manager: true,
  });
  assert.equal((await call(await world(), { action: "me" })).email, "");
});

test("every action: whose session it is, and whether it still holds", async () => {
  const strangers = {
    nobody: null,
    rep: { uid: "m1", token: { firebase: { sign_in_provider: "anonymous" } } },
    "a phone code": { uid: "m1", token: { personId: "m1", credVersion: 3, phone_number: PHONE, firebase: { sign_in_provider: "phone" } } },
    "another uid": session({}, "u2"),
  };
  for (const data of CALLS) {
    for (const [name, who] of Object.entries(strangers)) {
      const db = await world();
      const before = people(db);
      await assert.rejects(call(db, data, good(), who), { code: "permission-denied" }, `${data.action} ${name}`);
      assert.equal(people(db), before);
    }
    for (const [person, over, reason] of [
      [{}, { credVersion: 2 }, "session_ended"], [{ status: "disabled" }, {}, "person_stopped"], [{ status: "pending" }, {}, "person_stopped"],
    ]) {
      const db = await world(person);
      const before = people(db);
      const auth = good();
      assert.deepEqual(await call(db, data, auth, session(over)), { ok: false, reason }, data.action);
      assert.equal(people(db), before);
      assert.deepEqual(auth.calls, []);
    }
    const company = await world({ kind: undefined, companies: { acme: { role: "agency_ops", access: "ops" } } });
    await assert.rejects(call(company, data, good()), { code: "permission-denied" }, `${data.action} of a company person`);
  }
});

test("password: the new one works, other sessions end, this one goes on", async () => {
  const db = await world();
  const auth = fakeAuth();
  const r = await call(db, { action: "changePassword", password: OLD, newPassword: NEW }, auth);
  assert.equal(r.ok, true);
  assert.deepEqual(claimsOf(r), { uid: "m1", claims: { role: "marketing", credVersion: 4, personId: "m1" } });
  assert.equal(get(db, P1).credVersion, 4);
  assert.equal(await verifyPassword(get(db, "portal_people_secrets/m1"), NEW), true);
  assert.equal(await verifyPassword(get(db, "portal_people_secrets/m1"), OLD), false);
  assert.deepEqual(auth.calls, ["revoke m1"]);
  assert.deepEqual(await call(db, { action: "me" }), { ok: false, reason: "session_ended" });
  assert.equal((await call(db, { action: "me" }, auth, session({ credVersion: 4 }))).ok, true);
  assert.deepEqual(lines(db).map((l) => [l.action, l.by]), [["changeOwnPassword", "m1"]]);
  for (const secret of [OLD, NEW, PHONE.slice(1)]) assert.ok(!JSON.stringify(lines(db)).includes(secret));
});

test("password: refused, and nothing is written", async () => {
  for (const [data, reason] of [
    [{ password: "wrong", newPassword: NEW }, "bad_login"], [{ newPassword: NEW }, "bad_login"],
    [{ password: OLD, newPassword: "123" }, "weak_password"], [{ password: OLD, newPassword: "1234567890" }, "weak_password"],
    [{ password: OLD, newPassword: "x01012345678" }, "weak_password"], [{ password: OLD }, "weak_password"],
  ]) {
    const db = await world();
    const before = people(db);
    assert.deepEqual(await call(db, { action: "changePassword", ...data }), { ok: false, reason });
    assert.equal(people(db), before, reason);
  }
});

test("wrong passwords count like wrong logins, whichever action asks", async () => {
  const db = await world();
  let locked = null;
  for (let i = 0; i < 12 && !locked; i++) {
    db.store.forEach((v, k) => k.startsWith("rateLimits/") && db.store.delete(k));
    await call(db, { ...CALLS[1 + (i % 3)], password: "wrong" }, good()).then(
      (r) => assert.deepEqual(r, { ok: false, reason: "bad_login" }), (e) => { locked = e; });
  }
  assert.equal(locked && locked.code, "resource-exhausted");
  assert.equal(get(db, P1).credVersion, 3);
});

test("number, before the code: only a free Egyptian one, and only with the password", async () => {
  for (const [data, answer] of [
    [{ phone: "01155555555" }, { ok: true }], [{ phone: "123" }, { ok: false, reason: "bad_phone" }],
    [{ phone: PHONE }, { ok: false, reason: "same_phone" }], [{ phone: TAKEN }, { ok: false, reason: "phone_in_use" }],
    [{ phone: TAKEN, password: "wrong" }, { ok: false, reason: "bad_login" }],
  ]) {
    const db = await world();
    const before = people(db);
    assert.deepEqual(await call(db, { action: "changePhoneCheck", password: OLD, ...data }), answer);
    assert.equal(people(db), before);
  }
});

test("number: moved everywhere, the code's empty account is gone, this session goes on", async () => {
  const db = await world();
  const auth = good();
  const r = await call(db, { action: "changePhone", password: OLD, phoneToken: "t", phone: TAKEN }, auth);
  assert.deepEqual([r.ok, r.phone, claimsOf(r).claims.credVersion], [true, FRESH, 4]);
  assert.equal(get(db, P1).phone, FRESH);
  assert.equal("authPhonePending" in get(db, P1), false);
  assert.equal(get(db, "portal_join_requests/r1").phone, FRESH);
  assert.deepEqual(auth.calls, ["delete temp", `update m1 {"phoneNumber":"${FRESH}"}`, "revoke m1"]);
  assert.ok(!people(db).includes(PHONE.slice(1)), "the old number is nowhere");
  assert.deepEqual(lines(db).map((l) => l.action), ["changeOwnPhone"]);
  assert.ok(!JSON.stringify(lines(db)).includes(FRESH.slice(1)));
});

test("number: the proof must be a fresh code of a number nobody has", async () => {
  const cases = {
    "no proof": [undefined, "phone_required"], "not a token": ["zzz", "phone_required"],
    "an old code": [proof({ auth_time: NOW / 1000 - 3600 }), "phone_required"],
    "not a phone sign-in": [proof({ firebase: { sign_in_provider: "custom" } }), "phone_required"],
    "a foreign number": [proof({ phone_number: "+15551234567" }), "phone_required"],
    staff: [proof({ role: "admin" }), "phone_in_use"], "an email account": [proof({ email: "a@b.co" }), "phone_in_use"],
    "another person's number": [proof({ phone_number: TAKEN }), "phone_in_use"],
    "another person's account": [proof({ uid: "u2" }), "phone_in_use"],
    "their own number": [proof({ phone_number: PHONE, uid: "m1" }), "same_phone"],
  };
  for (const [name, [p, reason]] of Object.entries(cases)) {
    const db = await world();
    const before = people(db);
    const auth = fakeAuth({ proofs: p && typeof p === "object" ? { t: p } : {} });
    const phoneToken = p && typeof p === "object" ? "t" : p;
    assert.deepEqual(await call(db, { action: "changePhone", password: OLD, phoneToken }, auth), { ok: false, reason }, name);
    assert.equal(people(db), before, name);
    assert.deepEqual(auth.calls, [], name);
  }
  const db = await world();
  assert.deepEqual(await call(db, { action: "changePhone", password: "wrong", phoneToken: "t" }, good()), { ok: false, reason: "bad_login" });
});

test("number: taken between the check and the change", async () => {
  const db = await world();
  assert.deepEqual(await call(db, { action: "changePhoneCheck", password: OLD, phone: FRESH }), { ok: true });
  db.store.set("portal_people/u3", { name: "سبق", phone: FRESH, status: "pending" });
  assert.deepEqual(await call(db, { action: "changePhone", password: OLD, phoneToken: "t" }, good()), { ok: false, reason: "phone_in_use" });
  assert.equal(get(db, P1).phone, PHONE);
});

test("number: Authentication fails after the change: signed in anyway, and `me` finishes it", async () => {
  for (const step of ["delete", "update"]) {
    const db = await world();
    const auth = good();
    auth.fail[step] = true;
    const r = await call(db, { action: "changePhone", password: OLD, phoneToken: "t" }, auth);
    assert.equal(r.ok, true, step);
    assert.deepEqual([get(db, P1).phone, get(db, P1).authPhonePending], [FRESH, true]);
    auth.fail[step] = false;
    auth.calls.length = 0;
    const now = session({ credVersion: 4 });
    assert.equal((await call(db, { action: "me" }, auth, now)).phone, FRESH);
    assert.ok(auth.calls.includes(`update m1 {"phoneNumber":"${FRESH}"}`));
    assert.equal("authPhonePending" in get(db, P1), false);
    auth.calls.length = 0;
    await call(db, { action: "me" }, auth, now);
    assert.deepEqual(auth.calls, [], "once");
  }
});

test("number: an account that is not the code's empty one is never deleted", async () => {
  const mixed = { uid: "staff", providerData: [{ providerId: "phone" }, { providerId: "password" }] };
  for (const holder of [mixed, phoneOnly("u2")]) {
    const db = await world({ phone: FRESH, authPhonePending: true });
    const auth = fakeAuth({ users: { [FRESH]: holder } });
    assert.equal((await call(db, { action: "me" }, auth)).ok, true);
    assert.deepEqual(auth.calls, []);
    assert.equal(get(db, P1).authPhonePending, true);
  }
});

test("email: kept on the person only, taken off with an empty one, gone with the account", async () => {
  const db = await world();
  const auth = fakeAuth();
  assert.deepEqual(await call(db, { action: "changeEmail", email: " mona@example.com " }, auth), { ok: true, email: "mona@example.com" });
  assert.equal(get(db, P1).email, "mona@example.com");
  assert.equal(get(db, P1).credVersion, 3);
  assert.deepEqual(auth.calls, [], "never on the Authentication account");
  assert.ok(!JSON.stringify(lines(db)).includes("mona@"));
  await call(db, { action: "changeEmail", email: "mona@example.com" }, auth);
  assert.equal(lines(db).length, 1, "the same one again is no change");
  for (const email of ["x", "a@b", "a b@c.co", "a@b@c.co", "<a@b.co>", `${"a".repeat(250)}@b.co`]) {
    db.store.forEach((v, k) => k.startsWith("rateLimits/") && db.store.delete(k));
    assert.deepEqual(await call(db, { action: "changeEmail", email }, auth), { ok: false, reason: "bad_email" }, email);
  }
  assert.deepEqual(await call(db, { action: "changeEmail", email: "" }, auth), { ok: true, email: "" });
  assert.equal("email" in get(db, P1), false);
});

test("a deletion that stops half way leaves no email and no number", async () => {
  for (const way of ["self", "admin"]) {
    const db = await world({ email: "mona@example.com", authPhonePending: true });
    const auth = fakeAuth({ fail: { delete: true } });
    if (way === "self") await call(db, { action: "deleteSelf", password: OLD }, auth);
    else {
      const boss = { uid: "boss", token: { role: "super_admin", firebase: { sign_in_provider: "password" } } };
      await portalApprovalsHandler(db, { auth: boss, data: { action: "remove", personId: "m1" }, rawRequest }, { auth });
    }
    assert.equal(get(db, P1).status, "disabled", way);
    assert.ok(!people(db).includes("mona@") && !people(db).includes(PHONE.slice(1)), way);
  }
});
