/** TAG-324: portalSession's claims and refusals, without the emulator. */
const test = require("node:test");
const assert = require("node:assert");
const { portalSessionHandler } = require("../portal_session");
const { refusePeople } = require("../caller_guard");
const { ROLE_BRAND, ROLE_AGENCY } = require("../portal_secrets");

const COMPANIES = { acme: { name: "أكمي", logoUrl: "http://x/l.png" }, beta: { name: "بيتا", logoUrl: "https://x/l.png" } };
const AGENT = { name: "هاني علي", phone: "+201012345678", status: "approved", credVersion: 2,
  companies: { beta: { role: ROLE_AGENCY, access: "ops" }, acme: { role: ROLE_BRAND, access: "ops" }, gone: { role: ROLE_AGENCY, access: "read" }, odd: { role: "admin" } } };
const SELLER = { name: "منى أحمد", status: "approved", credVersion: 5, kind: "marketing", branchIds: ["b1"], companies: {} };

/** Counters run in transactions; every other read is a plain doc. */
function fakeDb(people) {
  const data = { portal_people: people, companies: COMPANIES };
  const snap = (d) => ({ exists: !!d, data: () => d });
  return {
    collection: (c) => ({ doc: (id) => ({ c, id, get: async () => snap((data[c] || {})[id]) }) }),
    getAll: async (...refs) => refs.map((r) => snap((data[r.c] || {})[r.id])),
    runTransaction: (fn) => fn({ get: async () => snap(), getAll: async (...r) => r.map(() => snap()), set() {}, update() {}, delete() {} }),
  };
}
const minted = [];
const auth = { createCustomToken: async (uid, claims) => { minted.push({ uid, claims }); return `t:${uid}`; } };
const caller = (uid, token, provider = "custom") => ({ uid, token: { firebase: { sign_in_provider: provider }, ...token } });
const call = (people, data, who) => portalSessionHandler(fakeDb(people), { data, auth: who, rawRequest: { headers: {}, ip: "1.1.1.1" } }, { auth });
const agent = caller("u1", { personId: "u1", credVersion: 2 });

test("companies: the person's own, by name, with a safe logo", async () => {
  assert.deepStrictEqual(await call({ u1: AGENT }, { action: "companies" }, agent), {
    ok: true, kind: "company", name: "هاني علي", credentialVersion: 2, personId: "u1",
    companies: [
      { slug: "acme", name: "أكمي", logoUrl: "", role: ROLE_BRAND, access: "read" },
      { slug: "beta", name: "بيتا", logoUrl: "https://x/l.png", role: ROLE_AGENCY, access: "ops" },
    ],
  });
});

test("open: one company in the token, whatever else is asked", async () => {
  const r = await call({ u1: AGENT }, { action: "open", companySlug: "beta", personId: "u2", phone: "01099999999" }, agent);
  assert.deepStrictEqual([r.ok, r.companySlug, r.role, r.access], [true, "beta", ROLE_AGENCY, "ops"]);
  assert.deepStrictEqual(minted.pop(), { uid: "u1", claims: {
    role: "partner", companySlug: "beta", partnerAccess: "ops", portalRole: ROLE_AGENCY, credVersion: 2, personId: "u1",
  } });
});

test("open from a company session switches, with no password", async () => {
  const inAcme = caller("u1", { personId: "u1", credVersion: 2, role: "partner", companySlug: "acme", partnerAccess: "read" });
  assert.strictEqual((await call({ u1: AGENT }, { action: "open", companySlug: "beta" }, inAcme)).ok, true);
  assert.strictEqual(minted.pop().claims.companySlug, "beta");
});

test("a person given one campaign gets it, and only it, in the token", async () => {
  const one = { ...AGENT, companies: { beta: { ...AGENT.companies.beta, eventId: "e9" } } };
  const list = await call({ u1: one }, { action: "companies" }, agent);
  assert.strictEqual(list.companies[0].eventId, "e9");
  const r = await call({ u1: one }, { action: "open", companySlug: "beta", eventId: "other" }, agent);
  assert.strictEqual(r.eventId, "e9");
  assert.strictEqual(minted.pop().claims.lockedEventId, "e9");
});

test("a company that is not theirs is refused", async () => {
  // "gone" is theirs, but its company document was deleted.
  for (const companySlug of ["other", "gone", "odd", "__proto__", "constructor", "", undefined]) {
    assert.deepStrictEqual(await call({ u1: AGENT }, { action: "open", companySlug }, agent), { ok: false, reason: "company_not_allowed" });
  }
  assert.strictEqual(minted.length, 0);
});

test("branch marketing gets its own token, never a company", async () => {
  const who = caller("m1", { personId: "m1", credVersion: 5 });
  const mixed = { ...SELLER, companies: { acme: { role: ROLE_AGENCY, access: "ops" } } };
  const list = await call({ m1: mixed }, { action: "companies" }, who);
  assert.deepStrictEqual([list.kind, list.companies], ["marketing", []]);
  assert.strictEqual((await call({ m1: mixed }, { action: "open", companySlug: "acme" }, who)).kind, "marketing");
  assert.deepStrictEqual(minted.pop(), { uid: "m1", claims: { role: "marketing", credVersion: 5, personId: "m1" } });
});

test("a stopped person or a new password ends the session", async () => {
  for (const action of ["companies", "open"]) {
    const ask = (people, who = agent) => call(people, { action, companySlug: "beta" }, who);
    assert.deepStrictEqual(await ask({}), { ok: false, reason: "person_stopped" });
    assert.deepStrictEqual(await ask({ u1: { ...AGENT, status: "disabled" } }), { ok: false, reason: "person_stopped" });
    assert.deepStrictEqual(await ask({ u1: { ...AGENT, credVersion: 3 } }), { ok: false, reason: "session_ended" });
    assert.deepStrictEqual(await ask({ u1: AGENT }, caller("u1", { personId: "u1" })), { ok: false, reason: "session_ended" });
  }
});

test("only a person's own session may ask", async () => {
  const code = (c) => (e) => e.code === c;
  for (const action of ["companies", "open"]) {
    const ask = (who) => call({ u1: AGENT }, { action, companySlug: "beta" }, who);
    await assert.rejects(ask(undefined), code("unauthenticated"));
    for (const who of [caller("u1", {}, "phone"), caller("u1", { personId: "u1", credVersion: 2 }, "phone"), caller("rep", {}, "anonymous"),
      caller("u2", { personId: "u1", credVersion: 2 }), caller("admin", { role: "super_admin" }, "password")]) {
      await assert.rejects(ask(who), code("permission-denied"));
    }
  }
  for (const action of [undefined, "", "constructor", "Login"]) await assert.rejects(call({}, { action }, agent), code("invalid-argument"));
});

test("the sign-in token is refused by the reps' callables", () => {
  assert.throws(() => refusePeople(agent), (e) => e.code === "permission-denied");
});
