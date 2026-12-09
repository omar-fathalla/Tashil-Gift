/**
 * TAG-70: portal passwords as server-only hashes.
 * partnerPortalLogin (verifyLogin), setPortalCredentials, campaign_edit_save.
 */
const test = require("node:test");
const assert = require("node:assert");
const { fakeDb } = require("./support/fake_firestore");
const ps = require("../portal_secrets");
const { _test, portalTokenSpec } = require("../partner_portal");
const { setPortalCredentialsHandler, sessionUid } = require("../portal_credentials_admin");
const { cleanFields, PORTAL_CREDENTIAL_FIELDS, PORTAL_FIELDS_MOVED } = require("../campaign_edit_save");
const { portalPasswordFallback } = require("../env_config");

const { verifyLogin, defaults, firestoreStore, publicInfo } = _test;

const ADMIN = { uid: "admin-1", token: { role: "admin", firebase: { sign_in_provider: "password" } } };

function fakeAuth({ fail = {} } = {}) {
  const calls = [];
  return {
    calls,
    revokeRefreshTokens: async (uid) => {
      calls.push(uid);
      if (fail[uid]) {
        const e = new Error(fail[uid]);
        e.code = fail[uid];
        throw e;
      }
    },
  };
}

function setup(extra = {}) {
  const db = fakeDb({
    "companies/acme": {
      name: "Acme", slug: "acme",
      brandManagerUsername: "boss", brandManagerPassword: "Plain#Brand1", brandCredentialVersion: 3,
      agencyOpsUsername: "ops", agencyOpsPassword: "Plain#Ops1", agencyCredentialVersion: 2,
    },
    "companies/beta": { name: "Beta", slug: "beta" },
    "events/e1": { companySlug: "acme", eventName: "E1", isActive: true },
    "events/e2": { companySlug: "acme", eventName: "E2", isActive: true },
    ...extra,
  });
  const auth = fakeAuth();
  const call = (data, who = ADMIN) => setPortalCredentialsHandler(db, { auth: who, data }, { auth });
  const login = async (data, { fallback = true } = {}) => {
    const slug = data.companySlug;
    const eventId = data.eventId || null;
    const read = async (p) => {
      const s = await db.doc(p).get();
      return s.exists ? s.data() : null;
    };
    return verifyLogin({
      store: firestoreStore(db),
      slug,
      role: data.role,
      eventId,
      event: eventId ? await read(`events/${eventId}`) : null,
      company: await read(`companies/${slug}`),
      username: data.username,
      password: data.password,
      fallback,
    });
  };
  return { db, auth, call, login };
}

const BRAND = "brand_manager";
const AGENCY = "agency_ops";

// ------------------------------------------------------------------ hashing

test("hash: random salt, constant-time verify, nothing reversible stored", async () => {
  const a = await ps.hashPassword("Correct#Horse1");
  const b = await ps.hashPassword("Correct#Horse1");
  assert.notStrictEqual(a.salt, b.salt);
  assert.notStrictEqual(a.hash, b.hash);
  assert.ok(!JSON.stringify(a).includes("Correct#Horse1"));
  assert.strictEqual(await ps.verifyPassword(a, "Correct#Horse1"), true);
  assert.strictEqual(await ps.verifyPassword(a, "correct#horse1"), false);
  assert.strictEqual(await ps.verifyPassword(null, "x"), false);
});

test("generated passwords: 16 chars, no look-alikes, one symbol; 12 is the minimum typed", () => {
  for (let i = 0; i < 50; i++) {
    const p = ps.generatePassword();
    assert.strictEqual(p.length, 16);
    assert.ok(!/[0O1lI]/.test(p), p);
    assert.ok(/[#@%+=]/.test(p));
    assert.ok(ps.validPassword(p));
  }
  assert.strictEqual(ps.validPassword("short#1"), false);
  assert.strictEqual(ps.validPassword(" padded#password "), false);
  assert.strictEqual(ps.validPassword("twelve#chars"), true);
});

test("lookup key: per company + role + normalised username", () => {
  assert.strictEqual(ps.lookupKey("acme", BRAND, " Boss "), ps.lookupKey("ACME", BRAND, "boss"));
  assert.notStrictEqual(ps.lookupKey("acme", BRAND, "boss"), ps.lookupKey("beta", BRAND, "boss"));
  assert.notStrictEqual(ps.lookupKey("acme", BRAND, "boss"), ps.lookupKey("acme", AGENCY, "boss"));
});

test("fallback flag: on by default, off only by PORTAL_PASSWORD_FALLBACK=off|false|0", () => {
  assert.strictEqual(portalPasswordFallback({}), true);
  for (const v of ["off", "false", "0", " OFF "]) assert.strictEqual(portalPasswordFallback({ PORTAL_PASSWORD_FALLBACK: v }), false);
  assert.strictEqual(portalPasswordFallback({ PORTAL_PASSWORD_FALLBACK: "on" }), true);
});

// ------------------------------------------------------------------ setPortalCredentials

test("setPortalCredentials: staff only", async () => {
  const { call } = setup();
  for (const who of [
    null,
    { uid: "a", token: { firebase: { sign_in_provider: "anonymous" } } },
    { uid: "p", token: { role: "partner", firebase: { sign_in_provider: "custom" } } },
    { uid: "x", token: { role: "admin", firebase: { sign_in_provider: "anonymous" } } },
  ]) {
    await assert.rejects(call({ action: "set", target: "brand", companySlug: "acme" }, who), /permission-denied|للإدارة/);
  }
});

test("set brand: hash stored, plaintext deleted, version bumped where partnerPortalInfo reads it, password returned once", async () => {
  const { db, call, login, auth } = setup();
  const r = await call({ action: "set", target: "brand", companySlug: "acme" });
  assert.strictEqual(r.ok, true);
  assert.strictEqual(r.username, "boss");
  assert.ok(r.password.length >= 12);
  assert.strictEqual(r.credentialVersion, 4);
  assert.strictEqual(r.revoked, true);

  const company = (await db.doc("companies/acme").get()).data();
  assert.strictEqual(company.brandCredentialVersion, 4);
  assert.ok(!("brandManagerPassword" in company));
  assert.strictEqual(company.agencyOpsPassword, "Plain#Ops1", "other role untouched");
  assert.strictEqual(publicInfo({ slug: "acme", company }).brandCredentialVersion, 4);

  const secret = (await db.doc("portal_secrets/company__acme__brand_manager").get()).data();
  assert.ok(!JSON.stringify(secret).includes(r.password));
  assert.strictEqual(secret.slug, "acme");
  assert.strictEqual(secret.sessionUid, sessionUid("acme", BRAND, "boss", null));
  const look = (await db.doc(`portal_secrets_by_user/${ps.lookupKey("acme", BRAND, "boss")}`).get()).data();
  assert.strictEqual(look.secretId, "company__acme__brand_manager");

  // Old plaintext password is refused even though the fallback is on.
  assert.strictEqual((await login({ companySlug: "acme", role: BRAND, username: "boss", password: "Plain#Brand1" })).error, "invalid_brand");
  assert.strictEqual((await login({ companySlug: "acme", role: BRAND, username: defaults.brandUser("acme"), password: defaults.brandPass("acme") })).error, "invalid_brand");
  const ok = await login({ companySlug: "acme", role: BRAND, username: "BOSS", password: r.password });
  assert.deepStrictEqual([ok.role, ok.username, ok.credentialVersion, ok.isCampaignTier], [BRAND, "boss", 4, false]);
  // Revoked the session uid the old login produced.
  assert.ok(auth.calls.includes(portalTokenSpec("acme", { role: BRAND, username: "boss", isCampaignTier: false }).uid));
});

test("set with a new username: old lookup removed, old username refused, old uid revoked", async () => {
  const { db, call, login, auth } = setup();
  const first = await call({ action: "set", target: "agency", companySlug: "acme" });
  auth.calls.length = 0;
  const r = await call({ action: "set", target: "agency", companySlug: "acme", username: "field_team" });
  assert.strictEqual(r.username, "field_team");
  assert.strictEqual((await db.doc(`portal_secrets_by_user/${ps.lookupKey("acme", AGENCY, "ops")}`).get()).exists, false);
  assert.strictEqual((await login({ companySlug: "acme", role: AGENCY, username: "ops", password: first.password })).error, "invalid_agency");
  assert.strictEqual((await login({ companySlug: "acme", role: AGENCY, username: "field_team", password: r.password })).username, "field_team");
  assert.deepStrictEqual(auth.calls.sort(), [sessionUid("acme", AGENCY, "ops", null), sessionUid("acme", AGENCY, "field_team", null)].sort());
  assert.strictEqual((await db.doc("companies/acme").get()).data().agencyOpsUsername, "field_team");
});

test("typed password: >= 12 chars or refused; username rules", async () => {
  const { call, login } = setup();
  await assert.rejects(call({ action: "set", target: "brand", companySlug: "acme", password: "short#1" }), /12/);
  await assert.rejects(call({ action: "set", target: "brand", companySlug: "acme", username: "has space" }), /اسم المستخدم/);
  const r = await call({ action: "set", target: "brand", companySlug: "acme", password: "My#Own-Pass12" });
  assert.strictEqual(r.password, "My#Own-Pass12");
  assert.ok(!(await login({ companySlug: "acme", role: BRAND, username: "boss", password: "My#Own-Pass12" })).error);
});

test("a username used by the same role in the same company is refused (company agency vs campaign user)", async () => {
  const { call } = setup();
  await call({ action: "set", target: "agency", companySlug: "acme" });
  await assert.rejects(call({ action: "set", target: "campaign", eventId: "e1", username: "OPS" }), /مستخدم/);
  // Same username for another role or another company is fine.
  await call({ action: "set", target: "brand", companySlug: "acme", username: "ops" });
  await call({ action: "set", target: "agency", companySlug: "beta", username: "ops" });
});

test("review f8fb4771 #1: usernames not hashed yet still count as taken", async () => {
  // Company agency user "ops" has no hash yet: a campaign may not take it.
  const a = setup();
  await assert.rejects(a.call({ action: "set", target: "campaign", eventId: "e1", username: "Ops" }), /يوزر العمليات/);

  // Another flagged campaign with a legacy username and no hash yet.
  const b = setup({
    "events/e3": { companySlug: "acme", eventName: "E3", isActive: true, hasCustomAgencyCredentials: true, customAgencyUsername: "camp3" },
  });
  await assert.rejects(b.call({ action: "set", target: "campaign", eventId: "e1", username: "CAMP3" }), /حملة تانية/);
  // The company agency user may not take it either.
  await assert.rejects(b.call({ action: "set", target: "agency", companySlug: "acme", username: "camp3" }), /يوزر حملة/);
  // Once e3 is hashed, the lookup check takes over (still refused).
  await b.call({ action: "set", target: "campaign", eventId: "e3" });
  await assert.rejects(b.call({ action: "set", target: "agency", companySlug: "acme", username: "camp3" }), /مستخدم/);
  // A free name and an unflagged campaign's old username are fine.
  const c = setup({ "events/e4": { companySlug: "acme", hasCustomAgencyCredentials: false, customAgencyUsername: "old4" } });
  await c.call({ action: "set", target: "campaign", eventId: "e1", username: "old4" });
  await c.call({ action: "set", target: "agency", companySlug: "acme", username: "fresh" });
});

test("same username in two companies: both log in after their hashes exist", async () => {
  const { call, login } = setup();
  const a = await call({ action: "set", target: "brand", companySlug: "acme", username: "shared" });
  const b = await call({ action: "set", target: "brand", companySlug: "beta", username: "shared" });
  assert.ok(!(await login({ companySlug: "acme", role: BRAND, username: "shared", password: a.password })).error);
  assert.ok(!(await login({ companySlug: "beta", role: BRAND, username: "shared", password: b.password })).error);
  assert.strictEqual((await login({ companySlug: "beta", role: BRAND, username: "shared", password: a.password })).error, "invalid_brand");
});

test("revoke: user-not-found counts as done; other failures still return the password with revoked:false", async () => {
  const db = fakeDb({ "companies/acme": { name: "Acme", slug: "acme" } });
  const uid = sessionUid("acme", BRAND, defaults.brandUser("acme"), null);
  const notFound = fakeAuth({ fail: { [uid]: "auth/user-not-found" } });
  const r1 = await setPortalCredentialsHandler(db, { auth: ADMIN, data: { action: "set", target: "brand", companySlug: "acme" } }, { auth: notFound });
  assert.strictEqual(r1.revoked, true);
  assert.ok(r1.password.length >= 12);

  const uid2 = sessionUid("acme", AGENCY, defaults.agencyUser("acme"), null);
  const broken = fakeAuth({ fail: { [uid2]: "auth/internal-error" } });
  const r2 = await setPortalCredentialsHandler(db, { auth: ADMIN, data: { action: "set", target: "agency", companySlug: "acme" } }, { auth: broken });
  assert.strictEqual(r2.revoked, false);
  assert.ok(r2.password.length >= 12);
});

test("status: usernames, versions, hash/default flags, never a password or hash", async () => {
  const { call } = setup({ "companies/gamma": { name: "Gamma", slug: "gamma" } });
  await call({ action: "set", target: "brand", companySlug: "acme" });
  const s = await call({ action: "status", companySlug: "acme", eventId: "e1" });
  assert.deepStrictEqual([s.brand.hasHash, s.brand.onDefault, s.brand.credentialVersion], [true, false, 4]);
  assert.deepStrictEqual([s.agency.hasHash, s.agency.onDefault], [false, false]);
  assert.strictEqual(s.campaign.enabled, false);
  const g = await call({ action: "status", companySlug: "gamma" });
  assert.deepStrictEqual([g.brand.onDefault, g.agency.onDefault, g.brand.username], [true, true, "brand_gamma"]);
  const text = JSON.stringify(s) + JSON.stringify(g);
  for (const bad of ["Plain#Brand1", "Plain#Ops1", "salt", "hash\""]) assert.ok(!text.includes(bad), bad);
});

// ------------------------------------------------------------------ campaign agency user

test("campaign: enable writes flag + hash in one go; doc keeps no username or password", async () => {
  const { db, call, login } = setup();
  const r = await call({ action: "set", target: "campaign", eventId: "e1", username: "ramadan_ops" });
  const ev = (await db.doc("events/e1").get()).data();
  assert.strictEqual(ev.hasCustomAgencyCredentials, true);
  assert.strictEqual(ev.customAgencyCredentialVersion, 2);
  assert.ok(!("customAgencyPassword" in ev) && !("customAgencyUsername" in ev));
  const s = await login({ companySlug: "acme", role: AGENCY, eventId: "e1", username: "ramadan_ops", password: r.password });
  assert.deepStrictEqual([s.isCampaignTier, s.lockedEventId, s.credentialVersion], [true, "e1", 2]);
  // From /ops/acme too (no eventId): found through the lookup.
  const s2 = await login({ companySlug: "acme", role: AGENCY, username: "ramadan_ops", password: r.password });
  assert.strictEqual(s2.lockedEventId, "e1");
  // On another campaign's link: refused.
  assert.strictEqual((await login({ companySlug: "acme", role: AGENCY, eventId: "e2", username: "ramadan_ops", password: r.password })).error, "invalid_agency");
  // Campaign user on the brand portal.
  assert.strictEqual((await login({ companySlug: "acme", role: BRAND, username: "ramadan_ops", password: r.password })).error, "agency_creds_on_brand");
});

test("/ep/ on a campaign with its own user: the company agency user gets campaign_requires_custom", async () => {
  const { call, login } = setup();
  const ops = await call({ action: "set", target: "agency", companySlug: "acme" });
  await call({ action: "set", target: "campaign", eventId: "e1" });
  assert.strictEqual((await login({ companySlug: "acme", role: AGENCY, eventId: "e1", username: "ops", password: ops.password })).error, "campaign_requires_custom");
  // The company agency user still opens other campaigns.
  assert.strictEqual((await login({ companySlug: "acme", role: AGENCY, eventId: "e2", username: "ops", password: ops.password })).lockedEventId, "e2");
});

test("campaign user stops when the admin turns the flag off (even if a doc is left) and after disable", async () => {
  const { db, call, login, auth } = setup();
  const r = await call({ action: "set", target: "campaign", eventId: "e1", username: "camp_user" });
  // Flag flipped by hand (doc still there): refused.
  await db.doc("events/e1").update({ hasCustomAgencyCredentials: false });
  assert.ok((await login({ companySlug: "acme", role: AGENCY, username: "camp_user", password: r.password })).error);
  await db.doc("events/e1").update({ hasCustomAgencyCredentials: true });
  assert.ok(!(await login({ companySlug: "acme", role: AGENCY, username: "camp_user", password: r.password })).error);

  auth.calls.length = 0;
  const d = await call({ action: "disable", target: "campaign", eventId: "e1" });
  assert.strictEqual(d.revoked, true);
  assert.deepStrictEqual(auth.calls, [sessionUid("acme", AGENCY, "camp_user", "e1")]);
  const ev = (await db.doc("events/e1").get()).data();
  assert.strictEqual(ev.hasCustomAgencyCredentials, false);
  assert.strictEqual((await db.doc("portal_secrets/event__e1").get()).exists, false);
  assert.strictEqual((await db.doc(`portal_secrets_by_user/${ps.lookupKey("acme", AGENCY, "camp_user")}`).get()).exists, false);
  assert.ok((await login({ companySlug: "acme", role: AGENCY, username: "camp_user", password: r.password })).error);
});

test("campaign moved to another company: old slug refused; re-set writes the new lookup and revokes the old-slug uid", async () => {
  const { db, call, login, auth } = setup();
  const r = await call({ action: "set", target: "campaign", eventId: "e1", username: "mover" });
  await db.doc("events/e1").update({ companySlug: "beta" });
  assert.ok((await login({ companySlug: "acme", role: AGENCY, username: "mover", password: r.password })).error);
  assert.ok((await login({ companySlug: "beta", role: AGENCY, username: "mover", password: r.password })).error, "old doc is for acme");

  auth.calls.length = 0;
  const r2 = await call({ action: "set", target: "campaign", eventId: "e1" });
  assert.strictEqual((await db.doc(`portal_secrets_by_user/${ps.lookupKey("acme", AGENCY, "mover")}`).get()).exists, false);
  assert.strictEqual((await db.doc(`portal_secrets_by_user/${ps.lookupKey("beta", AGENCY, "mover")}`).get()).exists, true);
  assert.ok(auth.calls.includes(sessionUid("acme", AGENCY, "mover", "e1")), "old slug uid revoked");
  assert.ok(!(await login({ companySlug: "beta", role: AGENCY, eventId: "e1", username: "mover", password: r2.password })).error);
});

// ------------------------------------------------------------------ fallback

test("fallback on: an entity with no hash logs in with its field or the default, like before", async () => {
  const { login } = setup();
  assert.ok(!(await login({ companySlug: "acme", role: BRAND, username: "boss", password: "Plain#Brand1" })).error);
  assert.ok(!(await login({ companySlug: "beta", role: BRAND, username: defaults.brandUser("beta"), password: defaults.brandPass("beta") })).error);
  assert.strictEqual((await login({ companySlug: "acme", role: BRAND, username: "ops", password: "Plain#Ops1" })).error, "agency_creds_on_brand");
  assert.strictEqual((await login({ companySlug: "acme", role: AGENCY, username: "boss", password: "Plain#Brand1" })).error, "brand_creds_on_agency");
});

test("fallback off: no hash means no login; a flagged campaign without a hash says campaign_credentials_missing", async () => {
  const { db, login } = setup();
  const off = { fallback: false };
  assert.strictEqual((await login({ companySlug: "acme", role: BRAND, username: "boss", password: "Plain#Brand1" }, off)).error, "invalid_brand");
  assert.strictEqual((await login({ companySlug: "beta", role: BRAND, username: defaults.brandUser("beta"), password: defaults.brandPass("beta") }, off)).error, "invalid_brand");
  await db.doc("events/e2").update({ hasCustomAgencyCredentials: true });
  const r = await login({ companySlug: "acme", role: AGENCY, eventId: "e2", username: defaults.campUser("acme", "e2"), password: defaults.campPass("acme", "e2") }, off);
  assert.strictEqual(r.error, "campaign_credentials_missing");
});

test("wrong-role answers with hashes on both sides", async () => {
  const { call, login } = setup();
  const b = await call({ action: "set", target: "brand", companySlug: "acme" });
  const a = await call({ action: "set", target: "agency", companySlug: "acme" });
  assert.strictEqual((await login({ companySlug: "acme", role: BRAND, username: "ops", password: a.password })).error, "agency_creds_on_brand");
  assert.strictEqual((await login({ companySlug: "acme", role: AGENCY, username: "boss", password: b.password })).error, "brand_creds_on_agency");
});

test("unknown user costs a scrypt too (no fast reject)", async () => {
  const { call, login } = setup();
  const b = await call({ action: "set", target: "brand", companySlug: "acme" });
  await login({ companySlug: "acme", role: BRAND, username: "boss", password: b.password }); // warm up
  const time = async (u) => {
    const t = process.hrtime.bigint();
    for (let i = 0; i < 3; i++) await login({ companySlug: "acme", role: BRAND, username: u, password: "wrong-wrong-1" });
    return Number(process.hrtime.bigint() - t) / 1e6;
  };
  const known = await time("boss");
  const unknown = await time("nobody");
  assert.ok(unknown > known * 0.4, `unknown ${unknown}ms vs known ${known}ms`);
});

// ------------------------------------------------------------------ campaign edit save

test("saveCampaignEdit refuses every campaign agency login field with a reload message", () => {
  for (const key of ["hasCustomAgencyCredentials", "customAgencyUsername", "customAgencyPassword", "customAgencyCredentialVersion"]) {
    assert.ok(PORTAL_CREDENTIAL_FIELDS.has(key));
    assert.throws(() => cleanFields({ eventName: "x", [key]: key === "hasCustomAgencyCredentials" ? false : "" }), (e) => {
      assert.strictEqual(e.code, "failed-precondition");
      assert.strictEqual(e.message, PORTAL_FIELDS_MOVED);
      assert.match(e.message, /حدّث الصفحة/);
      return true;
    });
  }
  assert.deepStrictEqual(Object.keys(cleanFields({ eventName: "x" })), ["eventName"]);
});
