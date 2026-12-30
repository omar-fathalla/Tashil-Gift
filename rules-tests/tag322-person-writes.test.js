// TAG-322: an account of one person (personId in the token) writes nothing
// directly, and a view-only (brand) session changes no marketing contact.
const fs = require("fs");
const path = require("path");
const { assertFails, assertSucceeds, initializeTestEnvironment } = require("@firebase/rules-unit-testing");
const { doc, getDoc, setDoc, updateDoc, deleteDoc } = require("firebase/firestore");

let testEnv;
const ctx = (uid, claims) => testEnv.authenticatedContext(uid, claims).firestore();
const partner = (access, extra = {}) => ({ role: "partner", companySlug: "acme", partnerAccess: access, ...extra });
const personOps = () => ctx("p1", partner("ops", { personId: "p1" }));
const personBrand = () => ctx("p2", partner("read", { personId: "p2" }));
const sharedOps = () => ctx("portal_ops", partner("ops"));
const sharedBrand = () => ctx("portal_brand", partner("read"));
const admin = () => ctx("admin-1", { role: "admin" });
const receipt = (uid) => ({ companySlug: "acme", campaignId: "A", submittedByUid: uid, status: "accepted" });

beforeAll(async () => {
  testEnv = await initializeTestEnvironment({
    projectId: "demo-tashil-gift",
    firestore: { rules: fs.readFileSync(path.resolve(__dirname, "..", "firestore.rules"), "utf8") },
  });
});
afterAll(() => testEnv.cleanup());
beforeEach(async () => {
  await testEnv.clearFirestore();
  await testEnv.withSecurityRulesDisabled(async (c) => {
    const db = c.firestore();
    await setDoc(doc(db, "events/A"), { companySlug: "acme", isActive: true });
    await setDoc(doc(db, "receipts_transactions/r1"), receipt("rep"));
    await setDoc(doc(db, "marketing_contacts/m1"), { companySlug: "acme", note: "a" });
  });
});

const writes = (db, uid) => ({
  receiptCreate: () => setDoc(doc(db, "receipts_transactions/new"), receipt(uid)),
  receiptUpdate: () => updateDoc(doc(db, "receipts_transactions/r1"), { status: "rejected" }),
  contactCreate: () => setDoc(doc(db, "marketing_contacts/m2"), { companySlug: "acme" }),
  contactUpdate: () => updateDoc(doc(db, "marketing_contacts/m1"), { note: "b" }),
  log: () => setDoc(doc(db, "portal_access_logs/l1"), { companySlug: "acme" }),
  contactDelete: () => deleteDoc(doc(db, "marketing_contacts/m1")),
});

test("a person writes nothing directly, ops or view only", async () => {
  for (const [db, uid] of [[personOps(), "p1"], [personBrand(), "p2"]]) {
    for (const write of Object.values(writes(db, uid))) await assertFails(write());
  }
});

test("a person still reads the company's receipts, campaign and contacts", async () => {
  for (const db of [personOps(), personBrand()]) {
    for (const p of ["receipts_transactions/r1", "events/A", "marketing_contacts/m1"]) await assertSucceeds(getDoc(doc(db, p)));
  }
});

test("the shared ops user and the admin write as before", async () => {
  for (const write of Object.values(writes(sharedOps(), "portal_ops"))) await assertSucceeds(write());
  await testEnv.withSecurityRulesDisabled((c) => setDoc(doc(c.firestore(), "marketing_contacts/m1"), { companySlug: "acme" }));
  const byAdmin = writes(admin(), "admin-1");
  delete byAdmin.log; // l1 exists already, that would be an update
  for (const write of Object.values(byAdmin)) await assertSucceeds(write());
});

test("the shared brand user reads contacts but changes none", async () => {
  const w = writes(sharedBrand(), "portal_brand");
  for (const k of ["contactCreate", "contactUpdate", "contactDelete", "receiptCreate", "receiptUpdate"]) await assertFails(w[k]());
  await assertSucceeds(getDoc(doc(sharedBrand(), "marketing_contacts/m1")));
  await assertSucceeds(w.log());
});
