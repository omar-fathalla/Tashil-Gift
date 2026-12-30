/**
 * TAG-321: the users page's server: list, change, stop and remove one person,
 * one campaign only, the log, and what the login gives. Plus the sign-up
 * answers left from TAG-319.
 */
const test = require("node:test");
const assert = require("node:assert/strict");
const { fakeDb } = require("./support/fake_firestore");
const { portalApprovalsHandler } = require("../portal_approvals");
const { portalInviteHandler, portalJoinHandler, sha256 } = require("../portal_join");
const p = require("../portal_people");
const { hashPassword, ROLE_BRAND, ROLE_AGENCY } = require("../portal_secrets");

const PHONE = "+201012345678";
const boss = { uid: "boss", token: { role: "super_admin", firebase: { sign_in_provider: "password" } } };
const OPS = { role: ROLE_AGENCY, access: "ops" };
const SEE = { role: ROLE_BRAND, access: "read" };

function world(extra = {}) {
  return fakeDb({
    "companies/acme": { name: "Acme" }, "companies/beta": { name: "Beta" },
    "events/E1": { companySlug: "acme" }, "events/E2": { companySlug: "beta" },
    "portal_people/u1": {
      name: "محمود السيد", phone: PHONE, status: "approved", credVersion: 1, createdAt: new Date(1000),
      companies: { acme: OPS }, roles: [ROLE_AGENCY],
    },
    "portal_people_secrets/u1": { hash: "x" },
    "portal_join_requests/r1": { personId: "u1", phone: PHONE, status: "approved" },
    "portal_join_requests/r2": { personId: "u1", phone: PHONE, status: "pending" },
    ...extra,
  });
}
function fakeAuth(fail = {}) {
  const calls = [];
  const act = (name) => async (uid) => {
    calls.push(name);
    if (fail[name]) throw Object.assign(new Error("no"), { code: "auth/internal-error" });
    return { uid };
  };
  return {
    calls, fail, updateUser: act("updateUser"), revokeRefreshTokens: act("revoke"), deleteUser: act("delete"),
    getUsers: async (ids) => ({ users: ids.map(({ uid }) => ({ uid, email: `${uid}@example.com` })) }),
  };
}
const send = (db, data, auth = fakeAuth(), who = boss) =>
  portalApprovalsHandler(db, { auth: who, data, rawRequest: { headers: {} } }, { auth });
const person = (db) => db.store.get("portal_people/u1");
const lines = (db) => [...db.store].filter(([k]) => k.startsWith("portal_people_log/")).map(([, v]) => v);
const change = (db, companies, auth) => send(db, { action: "update", personId: "u1", companies }, auth);

test("only the super admin, for every new action", async () => {
  const others = [
    null,
    { uid: "a", token: { role: "admin", firebase: { sign_in_provider: "password" } } },
    { uid: "r", token: { firebase: { sign_in_provider: "anonymous" } } },
    { uid: "u1", token: { role: "partner", personId: "u1", firebase: { sign_in_provider: "custom" } } },
  ];
  for (const action of ["people", "update", "remove", "log"]) {
    for (const who of others) {
      const db = world();
      await assert.rejects(send(db, { action, role: ROLE_AGENCY, personId: "u1", companies: { beta: OPS } }, fakeAuth(), who),
        { code: "permission-denied" });
      assert.equal(person(db).phone, PHONE);
    }
  }
});

test("update: new companies, sessions end, one log line", async () => {
  const db = world();
  const auth = fakeAuth();
  assert.deepEqual(await change(db, { acme: { ...OPS, access: "read" }, beta: OPS }, auth), { ok: true, accountUpdated: true });
  assert.deepEqual(person(db).companies, { acme: { ...OPS, access: "read" }, beta: OPS });
  assert.equal(person(db).credVersion, 2);
  assert.deepEqual(auth.calls, ["revoke"]);
  const [line, ...more] = lines(db);
  assert.equal(more.length, 0);
  assert.equal(line.action, "update");
  assert.equal(line.by, "boss");
  assert.deepEqual(line.before, { companies: { acme: OPS } });
  // The same list again changes nothing and logs nothing.
  await change(db, { beta: OPS, acme: { ...OPS, access: "read" } }, auth);
  assert.equal(person(db).credVersion, 2);
  assert.equal(lines(db).length, 1);
});

test("update keeps the list of roles for the page's filter", async () => {
  const db = world();
  await change(db, { acme: SEE, beta: OPS });
  assert.deepEqual(person(db).roles, [ROLE_AGENCY, ROLE_BRAND]);
});

test("update refuses what is not clear, and writes nothing", async () => {
  const refused = {
    "product company that edits": [{ acme: { ...SEE, access: "ops" } }, "failed-precondition"],
    "one campaign for a product company": [{ acme: { ...SEE, eventId: "E1" } }, "failed-precondition"],
    "no companies": [{}, "invalid-argument"],
    "a list": [["acme"], "invalid-argument"],
    "unknown access": [{ acme: { role: ROLE_AGENCY, access: "admin" } }, "invalid-argument"],
    "unknown role": [{ acme: { role: "admin", access: "read" } }, "invalid-argument"],
    "a company that does not exist": [{ gone: OPS }, "not-found"],
    "another company's campaign": [{ acme: { ...OPS, eventId: "E2" } }, "not-found"],
    "a campaign that does not exist": [{ acme: { ...OPS, eventId: "E9" } }, "not-found"],
  };
  for (const [name, [companies, code]] of Object.entries(refused)) {
    const db = world({ "rules_switches/ep_lock": { on: true } });
    await assert.rejects(change(db, companies), { code }, name);
    assert.deepEqual(person(db).companies, { acme: OPS }, name);
    assert.equal(lines(db).length, 0, name);
  }
});

test("one campaign only while the rules' lock is on", async () => {
  const one = { acme: { ...OPS, eventId: "E1" } };
  const off = world();
  await assert.rejects(change(off, one), { code: "failed-precondition" });
  assert.deepEqual(person(off).companies, { acme: OPS });
  const on = world({ "rules_switches/ep_lock": { on: true } });
  await change(on, one);
  assert.deepEqual(person(on).companies, one);
});

test("stop, back and a new password log one line each, with no secret in it", async () => {
  const db = world();
  const said = [];
  for (const action of ["disable", "disable", "enable", "resetPassword"]) {
    said.push(await send(db, { action, personId: "u1" }));
  }
  assert.deepEqual(lines(db).map((l) => l.action), ["disable", "enable", "resetPassword"]);
  const all = JSON.stringify(lines(db));
  for (const secret of [PHONE, PHONE.slice(1), said[3].password]) assert.ok(!all.includes(secret));
});

test("remove: everything goes but the log line", async () => {
  const db = world();
  const auth = fakeAuth();
  assert.deepEqual(await send(db, { action: "remove", personId: "u1" }, auth), { ok: true, accountUpdated: true });
  assert.equal(person(db), undefined);
  assert.equal(db.store.get("portal_people_secrets/u1"), undefined);
  assert.deepEqual(auth.calls, ["delete"]);
  assert.equal(db.store.get("portal_join_requests/r2").status, "rejected");
  assert.equal(lines(db).length, 1);
  assert.equal(lines(db)[0].name, "محمود السيد");
  assert.ok(!JSON.stringify([...db.store]).includes(PHONE.slice(1)), "the number is nowhere");
});

test("remove that fails halfway: stopped without a number, and only remove finishes it", async () => {
  const db = world();
  const auth = fakeAuth({ delete: true });
  assert.deepEqual(await send(db, { action: "remove", personId: "u1" }, auth), { ok: true, accountUpdated: false });
  assert.equal(person(db).status, "disabled");
  assert.equal(person(db).phone, undefined);
  for (const action of ["enable", "resetPassword"]) {
    await assert.rejects(send(db, { action, personId: "u1" }), { code: "failed-precondition" });
  }
  await assert.rejects(change(db, { beta: OPS }), { code: "failed-precondition" });
  auth.fail.delete = false;
  assert.deepEqual(await send(db, { action: "remove", personId: "u1" }, auth), { ok: true, accountUpdated: true });
  assert.equal(person(db), undefined);
  assert.equal(lines(db).length, 1);
});

test("people: by type and status, in pages, newest first", async () => {
  const extra = {};
  for (let i = 0; i < 205; i++) {
    extra[`portal_people/p${i}`] = {
      name: "ن ن", phone: "x", status: i % 5 ? "approved" : "disabled", createdAt: new Date(2000 + i),
      companies: { acme: SEE }, roles: [ROLE_BRAND],
    };
  }
  const db = world(extra);
  const first = await send(db, { action: "people", role: ROLE_BRAND });
  assert.equal(first.people.length, 200);
  assert.equal(first.people[0].id, "p204");
  const rest = await send(db, { action: "people", role: ROLE_BRAND, cursor: first.next });
  assert.deepEqual(rest.people.map((x) => x.id), ["p4", "p3", "p2", "p1", "p0"]);
  assert.equal(rest.next, null);
  assert.equal((await send(db, { action: "people", role: ROLE_BRAND, status: "disabled" })).people.length, 41);
  const agency = await send(db, { action: "people", role: ROLE_AGENCY });
  assert.deepEqual(agency.people.map((x) => [x.id, x.phone, x.companies]), [["u1", PHONE, { acme: OPS }]]);
  await assert.rejects(send(db, { action: "people" }), { code: "invalid-argument" });
});

test("log: newest first, for one person, with the admin's name", async () => {
  const db = world({
    "portal_people/u2": { name: "منى علي", phone: "+201000000002", status: "approved", companies: { acme: SEE }, roles: [ROLE_BRAND] },
  });
  await send(db, { action: "disable", personId: "u1" });
  await send(db, { action: "disable", personId: "u2" });
  await send(db, { action: "enable", personId: "u1" });
  const all = await send(db, { action: "log" });
  assert.deepEqual(all.log.map((l) => [l.action, l.personId, l.byName]),
    [["enable", "u1", "boss"], ["disable", "u2", "boss"], ["disable", "u1", "boss"]]);
  assert.ok(all.log[0].at > 0);
  const one = await send(db, { action: "log", personId: "u2" });
  assert.deepEqual(one.log.map((l) => l.name), ["منى علي"]);
});

test("login: the campaign comes from the person, never from the link", async () => {
  const password = "gift2027x";
  const secret = await hashPassword(password);
  const at = (companies) => world({
    "portal_people/u1": { name: "محمود السيد", phone: PHONE, status: "approved", credVersion: 4, companies },
    "portal_people_secrets/u1": secret,
  });
  const login = (db, eventId) => p.verifyPersonLogin(db, { phone: PHONE, password, slug: "acme", role: ROLE_AGENCY, eventId });
  const claims = (x) => p.personTokenSpec("acme", ROLE_AGENCY, x).claims;

  const one = at({ acme: { ...OPS, eventId: "E1" } });
  for (const link of ["E1", null]) assert.equal(claims(await login(one, link)).lockedEventId, "E1");
  assert.deepEqual(await login(one, "E7"), { error: "person_other_campaign" });

  const every = await login(at({ acme: OPS }), "E1");
  assert.equal(every.eventId, undefined);
  assert.ok(!("lockedEventId" in claims(every)));
});

test("last login: written, and never a reason to fail", async () => {
  const db = world();
  await p.markPersonLogin(db, "u1");
  assert.ok(person(db).lastLoginAt);
  await p.markPersonLogin(db, "nobody");
});

test("invitations: who used each one, newest invitation first", async () => {
  const invite = (at, x = {}) => ({ companySlug: "acme", role: ROLE_AGENCY, status: "active", requests: 0, createdAt: new Date(at), ...x });
  const db = world({
    "portal_invites/a": invite(1), "portal_invites/b": invite(2, { requests: 2 }), "portal_invites/c": invite(3, { companySlug: "beta" }),
    "portal_join_requests/q1": { inviteId: "b", name: "سارة سمير", phone: PHONE, status: "pending", createdAt: { toMillis: () => 5 } },
    "portal_join_requests/q2": { inviteId: "b", name: "كريم عادل", phone: PHONE, status: "approved", createdAt: { toMillis: () => 9 } },
  });
  const ask = (data) => portalInviteHandler(db, { auth: boss, data: { action: "list", ...data }, rawRequest: { headers: {} } }, { origin: "" });
  assert.deepEqual((await ask({})).invites.map((i) => i.id), ["c", "b", "a"]);
  const { invites } = await ask({ companySlug: "acme" });
  assert.deepEqual(invites.map((i) => i.id), ["b", "a"]);
  assert.deepEqual(invites[0].people.map((x) => x.name), ["كريم عادل", "سارة سمير"]);
  assert.ok(!JSON.stringify(invites).includes(PHONE));
});

test("log: an invitation made and stopped, without its link", async () => {
  const db = world();
  const ask = (data) => portalInviteHandler(db, { auth: boss, data, rawRequest: { headers: {} } }, { origin: "https://x.test" });
  const { id, url } = await ask({ action: "create", companySlug: "acme", role: ROLE_BRAND });
  await ask({ action: "stop", id });
  await ask({ action: "stop", id });
  assert.deepEqual(lines(db).map((l) => [l.action, l.after]), [
    ["invite", { companySlug: "acme", role: ROLE_BRAND }], ["stopInvite", { companySlug: "acme", role: ROLE_BRAND }],
  ]);
  assert.ok(!JSON.stringify(lines(db)).includes(url.split("/").pop()));
});

test("sign-up: a stopped person and a number of somebody else are told so", async () => {
  const token = "A".repeat(22);
  const now = Date.now();
  const submit = (db, uid) => portalJoinHandler(db, {
    auth: { uid, token: { phone_number: PHONE, auth_time: Math.floor(now / 1000), firebase: { sign_in_provider: "phone" } } },
    data: { action: "submit", token, name: "محمود السيد", password: "gift2027x" }, rawRequest: { headers: {} },
  }, { auth: fakeAuth(), now });
  const link = {
    [`portal_invites/${sha256(token)}`]: {
      companySlug: "beta", role: ROLE_AGENCY, status: "active", requests: 0, expiresAt: { toMillis: () => now + 1e6 },
    },
  };
  assert.deepEqual(await submit(world(link), "other"), { ok: false, reason: "phone_in_use" });
  const db = world(link);
  await send(db, { action: "disable", personId: "u1" });
  assert.deepEqual(await submit(db, "u1"), { ok: false, reason: "account_stopped" });
});

test("branch marketing: approve and reject write a whole log line, and it never gets a company", async () => {
  const asks = (id, uid) => ({
    [`portal_people/${uid}`]: { kind: "marketing", name: "هالة", phone: `+20101111111${id[0]}`, status: "pending", branchIds: [], companies: {}, credVersion: 1 },
    [`portal_join_requests/${id}`]: { personId: uid, name: "هالة", role: "marketing", branchId: "b1", status: "pending" },
  });
  const [yes, not] = ["1".repeat(32), "2".repeat(32)];
  const db = world({ "branches/b1": {}, "branches/b2": {}, ...asks(yes, "m1"), ...asks(not, "m2") });
  const undefinedIn = (v) => v === undefined || (v && typeof v === "object" && Object.values(v).some(undefinedIn));

  await send(db, { action: "approve", requestId: yes, branchIds: ["b1", "b2"] });
  await send(db, { action: "reject", requestId: not });
  assert.deepEqual(db.store.get("portal_people/m1").roles, ["marketing"]);
  const log = lines(db);
  assert.equal(undefinedIn(log.map(({ at, ...l }) => l)), false); // Firestore refuses undefined
  assert.deepEqual(log.map((l) => [l.action, l.personId, l.by, l.after]), [
    ["approve", "m1", "boss", { role: "marketing", branchIds: ["b1", "b2"] }],
    ["reject", "m2", "boss", { role: "marketing", branchIds: ["b1"] }],
  ]);
  await assert.rejects(send(db, { action: "update", personId: "m1", companies: { acme: OPS } }), { code: "failed-precondition" });
  assert.deepEqual(db.store.get("portal_people/m1").companies, {});
});
