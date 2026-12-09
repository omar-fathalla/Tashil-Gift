const test = require("node:test");
const assert = require("node:assert");
const { _test } = require("../partner_portal");
const { verifyLogin, publicInfo, deterministicPin, defaults } = _test;

// TAG-70: no hashes stored yet -> the legacy plaintext/default fallback answers, like before.
function emptyStore(events = []) {
  return { secret: async () => null, lookup: async () => null, event: async (id) => (events.find((e) => e.id === id) || {}).data || null, companyEvents: async () => events };
}
const verifyCredentials = ({ companyEvents, ...a }) => verifyLogin({ store: emptyStore(companyEvents || []), fallback: true, ...a });

test("pin matches dart2js output", async () => {
  assert.strictEqual(deterministicPin("abc", "BM2026"), "1656");
  assert.strictEqual(deterministicPin("583:Ev_XyZ12", "CAMP2026"), "8960");
});

const company = { name: "Co", logoUrl: "https://x/l.png", brandManagerUsername: "Boss", brandManagerPassword: "p1", brandCredentialVersion: 4, agencyOpsUsername: "ops", agencyOpsPassword: "p2" };

test("brand login: case-insensitive user, exact password", async () => {
  const r = (await verifyCredentials({ slug: "co", role: "brand_manager", username: " boss ", password: "p1", company }));
  assert.strictEqual(r.credentialVersion, 4);
  assert.strictEqual(r.username, "Boss");
  assert.strictEqual((await verifyCredentials({ slug: "co", role: "brand_manager", username: "boss", password: "P1", company })).error, "invalid_brand");
});

test("role isolation", async () => {
  assert.strictEqual((await verifyCredentials({ slug: "co", role: "brand_manager", username: "ops", password: "p2", company })).error, "agency_creds_on_brand");
  assert.strictEqual((await verifyCredentials({ slug: "co", role: "agency_ops", username: "boss", password: "p1", company })).error, "brand_creds_on_agency");
});

test("agency company + campaign tiers", async () => {
  assert.strictEqual((await verifyCredentials({ slug: "co", role: "agency_ops", username: "ops", password: "p2", company })).isCampaignTier, false);
  const ev = { companySlug: "co", hasCustomAgencyCredentials: true, customAgencyUsername: "camp", customAgencyPassword: "p3", customAgencyCredentialVersion: 2 };
  const r = (await verifyCredentials({ slug: "co", role: "agency_ops", eventId: "e1", event: ev, username: "camp", password: "p3", company }));
  assert.deepStrictEqual([r.isCampaignTier, r.lockedEventId, r.credentialVersion], [true, "e1", 2]);
  assert.strictEqual((await verifyCredentials({ slug: "co", role: "agency_ops", eventId: "e1", event: ev, username: "ops", password: "p2", company })).error, "campaign_requires_custom");
  const r2 = (await verifyCredentials({ slug: "co", role: "agency_ops", username: "camp", password: "p3", company, companyEvents: [{ id: "e1", data: ev }] }));
  assert.strictEqual(r2.lockedEventId, "e1");
});

test("defaults used only when fields empty", async () => {
  const r = (await verifyCredentials({ slug: "zz", role: "brand_manager", username: defaults.brandUser("zz"), password: defaults.brandPass("zz"), company: {} }));
  assert.ok(!r.error);
  assert.strictEqual((await verifyCredentials({ slug: "co", role: "brand_manager", username: defaults.brandUser("co"), password: defaults.brandPass("co"), company })).error, "invalid_brand");
});

test("publicInfo never leaks credentials", async () => {
  const info = publicInfo({ slug: "co", eventId: null, event: null, company });
  const s = JSON.stringify(info);
  for (const bad of ["p1", "p2", "Boss", "Password", "Username"]) assert.ok(!s.includes(bad), bad);
  assert.strictEqual(info.companyName, "Co");
  assert.strictEqual(info.logoUrl, "https://x/l.png");
});

test("portal token claims", async () => {
  const { portalTokenSpec } = _test;
  const a = portalTokenSpec("583", { role: "brand_manager", username: "Dina", credentialVersion: 4, isCampaignTier: false });
  assert.deepStrictEqual(a.claims, { role: "partner", companySlug: "583", partnerAccess: "read", portalRole: "brand_manager", credVersion: 4 });
  assert.ok(a.uid.startsWith("portal_") && a.uid.length <= 128);
  const b = portalTokenSpec("583", { role: "agency_ops", username: "x", credentialVersion: 2, isCampaignTier: true, lockedEventId: "e1" });
  assert.strictEqual(b.claims.partnerAccess, "ops");
  assert.strictEqual(b.claims.lockedEventId, "e1");
  assert.notStrictEqual(a.uid, b.uid);
});
