/** TAG-319: phone, name and password rules, token claims, session state, link origin. */
const test = require("node:test");
const assert = require("node:assert");
const p = require("../portal_people");
const { portalInviteOrigin } = require("../env_config");
const { inviteState, MAX_REQUESTS } = require("../portal_join");
const { throttleKeys } = require("../login_throttle");
const { ROLE_BRAND, ROLE_AGENCY } = require("../portal_secrets");

test("every way of writing one mobile is one number, and one login limit", () => {
  const forms = ["01012345678", "201012345678", "+201012345678", "00201012345678",
    "٠١٠١٢٣٤٥٦٧٨", "010 1234-5678", "\u200e+20 101 234 5678"];
  for (const f of forms) assert.strictEqual(p.egyptMobile(f), "+201012345678", f);
  const keys = new Set(forms.map((f) => throttleKeys(p.egyptMobile(f), "1.1.1.1").userIpKey));
  assert.strictEqual(keys.size, 1);
});

test("anything that is not an Egyptian mobile stays a plain user name", () => {
  for (const v of ["", null, "brand_acme", "0101234567", "010123456789", "01312345678", "+966501234567", "x01012345678"]) {
    assert.strictEqual(p.egyptMobile(v), "", String(v));
  }
});

test("a name is two words of letters", () => {
  assert.strictEqual(p.personName("  محمد   أحمد "), "محمد أحمد");
  assert.strictEqual(p.personName("Mona El-Sayed"), "Mona El-Sayed");
  for (const v of ["", "محمد", "محمد 123", "<b>a b</b>", `${"ا".repeat(60)} ${"ب".repeat(60)}`]) {
    assert.strictEqual(p.personName(v), "", v);
  }
});

test("password: 8 characters, not only digits, not the phone", () => {
  const phone = "+201012345678";
  assert.ok(p.validPersonPassword("gift2027", phone));
  for (const v of [undefined, "gift202", "12345678", "٠١٢٣٤٥٦٧٨", "a01012345678", " gift2027", "a".repeat(129)]) {
    assert.ok(!p.validPersonPassword(v, phone), String(v));
  }
});

test("a product company never gets more than read, whatever is stored", () => {
  const person = { companies: { acme: { role: ROLE_BRAND, access: "ops" }, beta: { role: ROLE_AGENCY, access: "ops" }, odd: { role: "admin" } } };
  assert.deepStrictEqual(p.companyGrant(person, "acme"), { role: ROLE_BRAND, access: "read" });
  assert.deepStrictEqual(p.companyGrant(person, "beta"), { role: ROLE_AGENCY, access: "ops" });
  for (const slug of ["odd", "none", "constructor", "__proto__"]) assert.strictEqual(p.companyGrant(person, slug), null, slug);
});

test("token: one company, the person's own version", () => {
  assert.deepStrictEqual(p.personTokenSpec("beta", ROLE_AGENCY, { uid: "u1", access: "ops", credentialVersion: 3 }), {
    uid: "u1",
    claims: { role: "partner", companySlug: "beta", partnerAccess: "ops", portalRole: ROLE_AGENCY, credVersion: 3, personId: "u1" },
  });
});

test("session state answers only the owner of a person session", async () => {
  let reads = 0;
  const doc = { status: "approved", credVersion: 2, companies: { acme: { role: ROLE_BRAND } } };
  const db = { collection: () => ({ doc: () => ({ get: async () => { reads++; return { exists: true, data: () => doc }; } }) }) };
  const auth = (personId, portalRole = ROLE_BRAND) => ({ uid: "u1", token: { personId, portalRole } });
  assert.strictEqual(await p.personSessionState(db, null, "acme"), null);
  assert.strictEqual(await p.personSessionState(db, auth(undefined), "acme"), null);
  assert.strictEqual(await p.personSessionState(db, auth("u2"), "acme"), null);
  assert.strictEqual(reads, 0);
  assert.deepStrictEqual(await p.personSessionState(db, auth("u1"), "acme"), { active: true, credentialVersion: 2 });
  assert.strictEqual((await p.personSessionState(db, auth("u1"), "beta")).active, false);
  assert.strictEqual((await p.personSessionState(db, auth("u1", ROLE_AGENCY), "acme")).active, false);
  doc.status = "disabled";
  assert.strictEqual((await p.personSessionState(db, auth("u1"), "acme")).active, false);
});

test("invite states", () => {
  const at = (n) => ({ toMillis: () => n });
  assert.strictEqual(inviteState(null, 1), "stopped");
  assert.strictEqual(inviteState({ status: "stopped", expiresAt: at(9) }, 1), "stopped");
  assert.strictEqual(inviteState({ status: "active", expiresAt: at(1) }, 1), "expired");
  assert.strictEqual(inviteState({ status: "active", expiresAt: at(9), requests: MAX_REQUESTS }, 1), "full");
  assert.strictEqual(inviteState({ status: "active", expiresAt: at(9), requests: 1 }, 1), "active");
});

test("link origin: own setting, else the public site", () => {
  const prod = { GCLOUD_PROJECT: "tashil-gift" };
  assert.strictEqual(portalInviteOrigin(prod), "https://tashil-gift.web.app");
  assert.strictEqual(portalInviteOrigin({ ...prod, PORTAL_INVITE_ORIGIN: "https://gift.sw-point.com/" }), "https://gift.sw-point.com");
  assert.strictEqual(portalInviteOrigin({ ...prod, PORTAL_INVITE_ORIGIN: "http://bad" }), "https://tashil-gift.web.app");
});
