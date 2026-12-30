/** TAG-328: a new password by phone code, and deleting the own account. */
const test = require("node:test");
const assert = require("node:assert/strict");
const { fakeDb } = require("./support/fake_firestore");
const { isSelfAction, portalSelfHandler } = require("../portal_self");
const { portalApprovalsHandler } = require("../portal_approvals");
const { hashPassword, verifyPassword, ROLE_BRAND, ROLE_AGENCY } = require("../portal_secrets");
const { throttleKeys, loginClientIp } = require("../login_throttle");

const PHONE = "+201012345678";
const OLD = "old-password-1";
const NEW = "new-password-2";
const NOW = 1_800_000_000_000;
const SEE = { role: ROLE_BRAND, access: "read" };
const OPS = { role: ROLE_AGENCY, access: "ops" };
const rawRequest = { headers: {}, ip: "10.0.0.9" };

async function world(person = {}, extra = {}) {
  return fakeDb({
    "companies/acme": { name: "Acme" },
    "portal_people/u1": {
      name: "محمود السيد", phone: PHONE, status: "approved", credVersion: 3, createdAt: new Date(1000),
      companies: { acme: SEE }, roles: [ROLE_BRAND], ...person,
    },
    "portal_people/u2": { name: "حد تاني", phone: "+201099999999", status: "approved", credVersion: 1, companies: { acme: SEE } },
    "portal_people_secrets/u1": await hashPassword(OLD),
    "portal_people_secrets/u2": { hash: "other" },
    "portal_join_requests/r1": { personId: "u1", phone: PHONE, status: "approved" },
    "portal_join_requests/r2": { personId: "u1", phone: PHONE, status: "pending" },
    ...extra,
  });
}
function fakeAuth(fail = {}) {
  const calls = [];
  const act = (name) => async (uid) => {
    calls.push(`${name} ${uid}`);
    if (fail[name]) throw Object.assign(new Error("no"), { code: "auth/internal-error" });
  };
  return { calls, fail, updateUser: act("updateUser"), revokeRefreshTokens: act("revoke"), deleteUser: act("delete") };
}
const byPhone = (over = {}, uid = "u1") => ({
  uid,
  token: {
    phone_number: PHONE, auth_time: NOW / 1000 - 30,
    firebase: { sign_in_provider: "phone", identities: { phone: [PHONE] } }, ...over,
  },
});
const bySession = (over = {}, uid = "u1") => ({
  uid, token: { personId: "u1", credVersion: 3, auth_time: NOW / 1000 - 9999, firebase: { sign_in_provider: "custom" }, ...over },
});
const call = (db, who, data, auth = fakeAuth()) =>
  portalSelfHandler(db, { auth: who, data, rawRequest }, { auth, now: NOW });
const boss = { uid: "boss", token: { role: "super_admin", firebase: { sign_in_provider: "password" } } };
const asBoss = (db, data, auth) => portalApprovalsHandler(db, { auth: boss, data, rawRequest }, { auth });
const get = (db, path) => db.store.get(path);
const lines = (db) => [...db.store].filter(([k]) => k.startsWith("portal_people_log/")).map(([, v]) => v);
const numberIsGone = (db) => assert.ok(!JSON.stringify([...db.store]).includes(PHONE.slice(1)), "the number is nowhere");
const reset = (db, who = byPhone(), password = NEW, auth) => call(db, who, { action: "resetPassword", password }, auth);
const erase = (db, who = bySession(), password = OLD, auth, more = {}) => call(db, who, { action: "deleteSelf", password, ...more }, auth);

test("only the own-account actions come here", () => {
  for (const action of ["resetPassword", "deleteCheck", "deleteSelf"]) assert.ok(isSelfAction({ data: { action } }));
  for (const data of [undefined, {}, { action: "submit" }, { action: "constructor" }]) assert.ok(!isSelfAction({ data }));
});

test("reset: new hash, sessions end, one line with no secret", async () => {
  const db = await world();
  const auth = fakeAuth();
  const { userIpKey } = throttleKeys(PHONE, loginClientIp(rawRequest));
  db.store.set(`loginThrottle/${userIpKey}`, { failures: 9 });
  assert.deepEqual(await reset(db, byPhone(), NEW, auth), { ok: true });
  const secret = get(db, "portal_people_secrets/u1");
  assert.equal(await verifyPassword(secret, NEW), true);
  assert.equal(await verifyPassword(secret, OLD), false);
  assert.equal(get(db, "portal_people/u1").credVersion, 4);
  assert.deepEqual(auth.calls, ["revoke u1"]);
  assert.equal(get(db, `loginThrottle/${userIpKey}`), undefined);
  assert.equal(lines(db).length, 1);
  assert.equal(lines(db)[0].action, "resetOwnPassword");
  assert.equal(lines(db)[0].by, "u1");
  for (const s of [PHONE.slice(1), NEW, OLD]) assert.ok(!JSON.stringify(lines(db)).includes(s));
});

test("reset needs a fresh phone sign-in, never a session", async () => {
  const refused = {
    nobody: null,
    session: bySession(),
    rep: { uid: "u1", token: { auth_time: NOW / 1000, firebase: { sign_in_provider: "anonymous" } } },
    "an old code": byPhone({ auth_time: NOW / 1000 - 3600 }),
  };
  for (const [name, who] of Object.entries(refused)) {
    const db = await world();
    await assert.rejects(reset(db, who), (e) => !!e.code, name);
    assert.equal(get(db, "portal_people/u1").credVersion, 3, name);
  }
});

test("reset is refused, and writes nothing", async () => {
  const cases = [
    [{ companies: { acme: SEE, beta: OPS } }, NEW, "ask_admin"],
    [{ status: "pending" }, NEW, "person_pending"],
    [{ status: "disabled" }, NEW, "account_stopped"],
    [{ status: "disabled", phone: undefined }, NEW, "account_stopped"],
    [{ phone: "+201055555555" }, NEW, "no_account"],
    [{}, "123", "weak_password"],
    [{}, undefined, "weak_password"],
  ];
  for (const [person, password, reason] of cases) {
    const db = await world(person);
    const auth = fakeAuth();
    assert.deepEqual(await call(db, byPhone(), { action: "resetPassword", password }, auth), { ok: false, reason });
    assert.equal(get(db, "portal_people/u1").credVersion, 3, reason);
    assert.equal(await verifyPassword(get(db, "portal_people_secrets/u1"), OLD), true, reason);
    assert.equal(lines(db).length, 0);
    assert.deepEqual(auth.calls, []);
  }
});

test("reset: made an editor between the two reads", async () => {
  const db = await world();
  const run = db.runTransaction;
  db.runTransaction = async (fn) => {
    const p = db.store.get("portal_people/u1");
    db.store.set("portal_people/u1", { ...p, companies: { acme: OPS } });
    return run(fn);
  };
  assert.deepEqual(await reset(db), { ok: false, reason: "ask_admin" });
  assert.equal(await verifyPassword(get(db, "portal_people_secrets/u1"), OLD), true);
});

test("TAG-346: the check before the confirmation says what the deletion will", async () => {
  const cases = [
    [{}, byPhone(), ""],
    [{ status: "pending" }, byPhone(), "person_pending"],
    [{ status: "disabled" }, byPhone(), "account_stopped"],
    [{ phone: "+201099999998" }, byPhone(), "no_account"],
    [{ status: "disabled", phone: undefined, deleting: true }, byPhone(), ""],
  ];
  for (const [person, who, reason] of cases) {
    const db = await world(person);
    const auth = fakeAuth();
    const before = JSON.stringify([...db.store].filter(([k]) => k.startsWith("portal_")));
    assert.deepEqual(await call(db, who, { action: "deleteCheck" }, auth), reason ? { ok: false, reason } : { ok: true });
    assert.equal(JSON.stringify([...db.store].filter(([k]) => k.startsWith("portal_"))), before, "nothing changes");
    assert.deepEqual(auth.calls, []);
    const r = await erase(db, who, undefined, auth);
    assert.equal(r.ok ? "" : r.reason, reason, "the same answer from deleteSelf");
  }
  const db = await world();
  for (const who of [null, bySession(), byPhone({ auth_time: NOW / 1000 - 11 * 60 })]) {
    await assert.rejects(call(db, who, { action: "deleteCheck" }), (e) => e.details.reason === "phone_required");
  }
});

test("a number with no account leaves no account behind", async () => {
  for (const action of ["resetPassword", "deleteCheck", "deleteSelf"]) {
    const db = await world();
    const auth = fakeAuth();
    assert.deepEqual(await call(db, byPhone({}, "new"), { action, password: NEW }, auth), { ok: false, reason: "no_account" });
    assert.deepEqual(auth.calls, ["delete new"]);
    // Somebody who also has an e-mail there keeps the account.
    const both = byPhone({ firebase: { sign_in_provider: "phone", identities: { phone: [PHONE], email: ["a@b.c"] } } }, "new");
    const again = fakeAuth();
    await call(db, both, { action, password: NEW }, again);
    assert.deepEqual(again.calls, []);
  }
});

test("delete, three ways: nothing is left but the log's name", async () => {
  const ways = {
    app: (db, auth) => erase(db, bySession(), OLD, auth),
    web: (db, auth) => erase(db, byPhone(), undefined, auth),
    admin: (db, auth) => asBoss(db, { action: "remove", personId: "u1" }, auth),
  };
  for (const [name, way] of Object.entries(ways)) {
    const db = await world();
    const auth = fakeAuth();
    assert.equal((await way(db, auth)).ok, true, name);
    assert.equal(get(db, "portal_people/u1"), undefined, name);
    assert.equal(get(db, "portal_people_secrets/u1"), undefined, name);
    assert.equal(get(db, "portal_join_requests/r2").status, "rejected", name);
    numberIsGone(db);
    assert.deepEqual(auth.calls, ["delete u1"], name);
    assert.deepEqual(lines(db).map((l) => [l.action, l.by, l.name]),
      [[name === "admin" ? "remove" : "deleteSelf", name === "admin" ? "boss" : "u1", "محمود السيد"]]);
    assert.ok(get(db, "portal_people/u2"), "nobody else is touched");
  }
});

test("delete never reads an id from the request", async () => {
  const db = await world();
  await erase(db, bySession(), OLD, undefined, { personId: "u2", uid: "u2" });
  assert.equal(get(db, "portal_people/u1"), undefined);
  assert.ok(get(db, "portal_people/u2"));
  assert.ok(get(db, "portal_people_secrets/u2"));
});

test("delete: a wrong password counts like a login, then closes", async () => {
  const db = await world();
  for (const password of [undefined, ""]) assert.deepEqual(await erase(db, bySession(), password || ""), { ok: false, reason: "bad_login" });
  let locked = null;
  for (let i = 0; i < 30 && !locked; i++) {
    db.store.forEach((v, k) => k.startsWith("rateLimits/") && db.store.delete(k));
    await erase(db, bySession(), "wrong").then(
      (r) => assert.deepEqual(r, { ok: false, reason: "bad_login" }), (e) => { locked = e; });
  }
  assert.equal(locked && locked.code, "resource-exhausted");
  db.store.forEach((v, k) => k.startsWith("rateLimits/") && db.store.delete(k));
  await assert.rejects(erase(db), { code: "resource-exhausted" });
  assert.ok(get(db, "portal_people/u1"));
});

test("delete: whose session it is", async () => {
  const others = {
    nobody: null,
    rep: { uid: "u1", token: { firebase: { sign_in_provider: "anonymous" } } },
    "another uid": bySession({}, "u2"),
    "a portal's shared account": { uid: "portal_x", token: { role: "partner", firebase: { sign_in_provider: "custom" } } },
  };
  for (const [name, who] of Object.entries(others)) {
    const db = await world();
    await assert.rejects(erase(db, who), (e) => !!e.code, name);
    assert.ok(get(db, "portal_people/u1") && get(db, "portal_people/u2"), name);
  }
});

test("delete: a stopped or waiting account asks Tashil", async () => {
  for (const [status, reason] of [["disabled", "account_stopped"], ["pending", "person_pending"]]) {
    for (const who of [bySession(), byPhone()]) {
      const db = await world({ status });
      assert.deepEqual(await erase(db, who), { ok: false, reason });
      assert.equal(get(db, "portal_people/u1").phone, PHONE);
    }
  }
});

test("delete: stopped by the admin at the last moment", async () => {
  const db = await world();
  const run = db.runTransaction;
  // The throttle has its own transactions: change the person just before the last one.
  db.runTransaction = async (fn) => run(async (tx) => fn({
    ...tx,
    get: async (r) => {
      if (r.path === "portal_people/u1") db.store.set(r.path, { ...db.store.get(r.path), status: "disabled" });
      return tx.get(r);
    },
  }));
  assert.deepEqual(await erase(db), { ok: false, reason: "account_stopped" });
  assert.equal(get(db, "portal_people/u1").phone, PHONE);
  assert.ok(get(db, "portal_people_secrets/u1"));
  assert.equal(lines(db).length, 0);
});

test("delete that fails halfway: closed at once, and it can be finished", async () => {
  for (const finish of ["self", "admin"]) {
    const db = await world();
    const auth = fakeAuth({ delete: true });
    assert.deepEqual(await erase(db, bySession(), OLD, auth), { ok: true, finished: false });
    numberIsGone(db);
    assert.equal(get(db, "portal_people/u1").status, "disabled");
    assert.equal(get(db, "portal_people_secrets/u1"), undefined);
    // Nothing brings it back.
    for (const action of ["enable", "disable", "resetPassword"]) {
      await assert.rejects(asBoss(db, { action, personId: "u1" }, auth), { code: "failed-precondition" }, action);
    }
    assert.deepEqual(await reset(db), { ok: false, reason: "account_stopped" });
    auth.fail.delete = false;
    if (finish === "self") assert.deepEqual(await erase(db, bySession(), "", auth), { ok: true, finished: true });
    else await asBoss(db, { action: "remove", personId: "u1" }, auth);
    assert.equal(get(db, "portal_people/u1"), undefined);
    assert.equal(lines(db).length, 1);
    // The answer was lost and the app asks again.
    assert.deepEqual(await erase(db, bySession(), OLD, auth), { ok: true, finished: true });
  }
});
