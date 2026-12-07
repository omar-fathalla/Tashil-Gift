/**
 * TAG-70 steps 7-8: migrate_portal_secrets planners. Nothing printed may
 * contain a username or password; apply twice writes once; purge deletes a
 * field only when its hash matches, and every unflagged campaign password.
 */
const test = require("node:test");
const assert = require("node:assert");
const { fakeDb } = require("./support/fake_firestore");
const ps = require("../portal_secrets");
const { _test } = require("../partner_portal");
const { planHash, planPurge, applyHash, readAll, checkProject } = require("../scripts/migrate_portal_secrets");

const { verifyLogin, firestoreStore, defaults } = _test;

function seed() {
  return fakeDb({
    "companies/acme": { name: "Acme", brandManagerUsername: "Boss", brandManagerPassword: "Secret#Brand1", brandCredentialVersion: 3, agencyOpsUsername: "ops", agencyOpsPassword: "Secret#Ops1" },
    "companies/beta": { name: "Beta" }, // both roles on the computable default
    "events/e1": { companySlug: "acme", hasCustomAgencyCredentials: true, customAgencyUsername: "camp1", customAgencyPassword: "Secret#Camp1", customAgencyCredentialVersion: 2 },
    "events/e2": { companySlug: "acme", hasCustomAgencyCredentials: false, customAgencyPassword: "Old#Leaked9" },
    "events/e3": { companySlug: "beta", hasCustomAgencyCredentials: true }, // default campaign creds
  });
}
const now = "ts";

test("project allowlist", () => {
  assert.throws(() => checkProject("practice-firebase-72df1"));
  assert.strictEqual(checkProject("tashil-gift-dev"), "tashil-gift-dev");
  assert.strictEqual(checkProject("demo-x"), "demo-x");
});

test("dry-run report counts defaults and never carries a username or password", async () => {
  const data = await readAll(seed());
  const { report, writes } = planHash(data);
  assert.deepStrictEqual(
    [report.toHash, report.onDefault, report.onDefaultCampaigns, report.campaignsFlagged, report.duplicateKeys, report.alreadyHashed],
    [6, 2, 1, 2, 0, 0],
  );
  const s = JSON.stringify(report);
  for (const bad of ["Boss", "Secret", "camp1", "ops", defaults.brandPass("beta"), defaults.brandUser("beta")]) assert.ok(!s.includes(bad), bad);
  assert.strictEqual(writes.find((w) => w.secretId === ps.companySecretId("acme", ps.ROLE_BRAND)).credentialVersion, 3);
});

test("apply keeps every login working with the same version, and a second run writes nothing", async () => {
  const db = seed();
  const first = planHash(await readAll(db));
  for (const w of first.writes) assert.strictEqual(await applyHash(db, w, now), "written");
  const second = planHash(await readAll(db));
  assert.deepStrictEqual([second.report.toHash, second.report.alreadyHashed], [0, 6]);

  const store = firestoreStore(db);
  const company = (await db.collection("companies").doc("acme").get()).data();
  // fallback OFF: only the hashes answer now
  const b = await verifyLogin({ store, slug: "acme", role: ps.ROLE_BRAND, company, username: "boss", password: "Secret#Brand1", fallback: false });
  assert.strictEqual(b.credentialVersion, 3);
  const ev = (await db.collection("events").doc("e1").get()).data();
  const c = await verifyLogin({ store, slug: "acme", role: ps.ROLE_AGENCY, eventId: "e1", event: ev, company, username: "camp1", password: "Secret#Camp1", fallback: false });
  assert.deepStrictEqual([c.lockedEventId, c.credentialVersion], ["e1", 2]);
  const beta = (await db.collection("companies").doc("beta").get()).data();
  const d = await verifyLogin({ store, slug: "beta", role: ps.ROLE_BRAND, company: beta, username: defaults.brandUser("beta"), password: defaults.brandPass("beta"), fallback: false });
  assert.ok(!d.error);
  const secret = (await db.collection(ps.SECRETS).doc(ps.companySecretId("acme", ps.ROLE_BRAND)).get()).data();
  assert.ok(!JSON.stringify(secret).includes("Secret#Brand1"));
  assert.strictEqual(secret.algo, "scrypt");
});

test("duplicate lookup keys are reported (apply stops on them)", async () => {
  const db = seed();
  // the campaign user takes the company agency username -> same slug+role+user
  await db.collection("events").doc("e1").update({ customAgencyUsername: "OPS" });
  const { report } = planHash(await readAll(db));
  assert.strictEqual(report.duplicateKeys, 1);
});

test("an existing lookup owned by another secret makes applyHash a conflict, not an overwrite", async () => {
  const db = seed();
  const { writes } = planHash(await readAll(db));
  const w = writes[0];
  await db.collection(ps.LOOKUP).doc(w.lookupKey).set({ secretId: "someone_else" });
  assert.strictEqual(await applyHash(db, w, now), "conflict");
});

test("purge deletes only matching fields, plus every unflagged campaign password", async () => {
  const db = seed();
  for (const w of planHash(await readAll(db)).writes) await applyHash(db, w, now);
  // acme agency password changed by hand after the hash: must be kept
  await db.collection("companies").doc("acme").update({ agencyOpsPassword: "Changed#Later1" });
  const { deletes, report } = await planPurge(await readAll(db));
  assert.deepStrictEqual(
    [report.companyFieldsPurged, report.companyFieldsKept, report.campaignPurged, report.campaignKept, report.unflaggedPurged],
    [1, 1, 1, 0, 1],
  );
  const by = Object.fromEntries(deletes.map((d) => [`${d.col}/${d.id}`, d.fields.sort()]));
  assert.deepStrictEqual(by["companies/acme"], ["brandManagerPassword"]);
  assert.deepStrictEqual(by["events/e1"], ["customAgencyPassword", "customAgencyUsername"]);
  assert.deepStrictEqual(by["events/e2"], ["customAgencyPassword"]);
  assert.ok(!by["events/e3"]);
  assert.ok(!JSON.stringify(report).includes("Secret"));
});
