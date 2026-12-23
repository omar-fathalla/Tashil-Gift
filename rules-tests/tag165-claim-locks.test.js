// TAG-165: receipt_claim_locks is written by the claim transaction only.
const fs = require("fs");
const path = require("path");
const { assertFails, initializeTestEnvironment } = require("@firebase/rules-unit-testing");
const { doc, getDoc, setDoc, deleteDoc, collection, getDocs } = require("firebase/firestore");

let testEnv;
beforeAll(async () => {
  testEnv = await initializeTestEnvironment({
    projectId: "demo-tashil-gift-tag165",
    firestore: { rules: fs.readFileSync(path.resolve(__dirname, "..", "firestore.rules"), "utf8") },
  });
  await testEnv.withSecurityRulesDisabled((ctx) => setDoc(doc(ctx.firestore(), "receipt_claim_locks/L"), { trans: "18" }));
});
afterAll(() => testEnv.cleanup());

test.each([
  ["anonymous rep", { firebase: { sign_in_provider: "anonymous", identities: {} } }],
  ["partner ops", { role: "partner", companySlug: "acme", partnerAccess: "ops" }],
  ["admin", { role: "admin" }],
  ["super admin", { role: "super_admin" }],
])("%s cannot read or write claim locks", async (_, token) => {
  const db = testEnv.authenticatedContext("u", token).firestore();
  const ref = doc(db, "receipt_claim_locks/L");
  await assertFails(getDoc(ref));
  await assertFails(getDocs(collection(db, "receipt_claim_locks")));
  await assertFails(setDoc(ref, { trans: "1" }));
  await assertFails(setDoc(doc(db, "receipt_claim_locks/N"), { trans: "1" }));
  await assertFails(deleteDoc(ref));
});
