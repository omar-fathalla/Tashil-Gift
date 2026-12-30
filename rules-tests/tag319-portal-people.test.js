// TAG-319: invitations, sign-up requests, people and their hashes are server
// only, and a bare phone sign-in can do no more than a visitor.
const fs = require("fs");
const path = require("path");
const { assertFails, assertSucceeds, initializeTestEnvironment } = require("@firebase/rules-unit-testing");
const { doc, getDoc, setDoc, deleteDoc, collection, getDocs } = require("firebase/firestore");
const { ref, getBytes, uploadBytes } = require("firebase/storage");

const COLLECTIONS = ["portal_invites", "portal_join_requests", "portal_people", "portal_people_secrets", "portal_people_log"];
const PHONE = { phone_number: "+201013190000", firebase: { sign_in_provider: "phone", identities: {} } };
const read = (f) => fs.readFileSync(path.resolve(__dirname, "..", f), "utf8");
const png = new Uint8Array([1, 2, 3]);

let testEnv;
beforeAll(async () => {
  testEnv = await initializeTestEnvironment({
    projectId: "demo-tashil-gift-tag319",
    firestore: { rules: read("firestore.rules") },
    storage: { rules: read("storage.rules") },
  });
  await testEnv.withSecurityRulesDisabled(async (ctx) => {
    for (const p of [...COLLECTIONS.map((c) => `${c}/x`), "companies/acme", "receipts_transactions/r1", "admins/a"]) {
      await setDoc(doc(ctx.firestore(), p), { x: 1, companySlug: "acme", submittedByUid: "other" });
    }
    await uploadBytes(ref(ctx.storage(), "receipts/acme/r1.png"), png, { contentType: "image/png", customMetadata: { uploaderUid: "other" } });
  });
});
afterAll(() => testEnv.cleanup());

test.each([
  ["visitor", null],
  ["phone account", PHONE],
  ["the person", { ...PHONE, role: "partner", companySlug: "acme", partnerAccess: "ops", personId: "x" }],
  ["admin", { role: "admin" }],
  ["super admin", { role: "super_admin" }],
])("%s cannot read or write any of the four", async (_, token) => {
  const ctx = token ? testEnv.authenticatedContext("x", token) : testEnv.unauthenticatedContext();
  const db = ctx.firestore();
  for (const c of COLLECTIONS) {
    await assertFails(getDoc(doc(db, `${c}/x`)));
    await assertFails(getDocs(collection(db, c)));
    await assertFails(setDoc(doc(db, `${c}/x`), { status: "approved" }));
    await assertFails(setDoc(doc(db, `${c}/new`), { status: "approved" }));
    await assertFails(deleteDoc(doc(db, `${c}/x`)));
  }
});

test("a phone account without claims reaches no company, receipt or picture", async () => {
  const ctx = testEnv.authenticatedContext("x", PHONE);
  for (const p of ["companies/acme", "receipts_transactions/r1", "admins/a"]) await assertFails(getDoc(doc(ctx.firestore(), p)));
  await assertFails(getBytes(ref(ctx.storage(), "receipts/acme/r1.png")));
  await assertFails(uploadBytes(ref(ctx.storage(), "company_logos/x.png"), png, { contentType: "image/png" }));
  const staff = testEnv.authenticatedContext("a", { role: "admin" });
  await assertSucceeds(getBytes(ref(staff.storage(), "receipts/acme/r1.png")));
});
