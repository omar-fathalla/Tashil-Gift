// TAG-315: company_catalog_packed holds whole catalogs with prices: server only.
const fs = require("fs");
const path = require("path");
const { assertFails, initializeTestEnvironment } = require("@firebase/rules-unit-testing");
const { doc, getDoc, setDoc, deleteDoc, collection, getDocs, query, where } = require("firebase/firestore");

let testEnv;
beforeAll(async () => {
  testEnv = await initializeTestEnvironment({
    projectId: "demo-tashil-gift-tag315",
    firestore: { rules: fs.readFileSync(path.resolve(__dirname, "..", "firestore.rules"), "utf8") },
  });
  await testEnv.withSecurityRulesDisabled((ctx) => setDoc(doc(ctx.firestore(), "company_catalog_packed/acme_0"), { catalog: "acme" }));
});
afterAll(() => testEnv.cleanup());

test.each([
  ["anonymous rep", { firebase: { sign_in_provider: "anonymous", identities: {} } }],
  ["brand of the company", { role: "partner", companySlug: "acme", partnerAccess: "read" }],
  ["partner ops", { role: "partner", companySlug: "acme", partnerAccess: "ops" }],
  ["admin", { role: "admin" }],
  ["super admin", { role: "super_admin" }],
])("%s cannot read or write packed catalogs", async (_, token) => {
  const db = testEnv.authenticatedContext("u", token).firestore();
  const col = collection(db, "company_catalog_packed");
  await assertFails(getDoc(doc(col, "acme_0")));
  await assertFails(getDocs(query(col, where("catalog", "==", "acme"))));
  await assertFails(setDoc(doc(col, "acme_1"), { catalog: "acme" }));
  await assertFails(deleteDoc(doc(col, "acme_0")));
});
