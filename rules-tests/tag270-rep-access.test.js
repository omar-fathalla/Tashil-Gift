// TAG-270: branch codes, phone links and the sign-in config are server only.
const fs = require("fs");
const path = require("path");
const { assertFails, assertSucceeds, initializeTestEnvironment } = require("@firebase/rules-unit-testing");
const { doc, getDoc, setDoc, deleteDoc, collection, getDocs } = require("firebase/firestore");

const PATHS = ["rep_branch_access/b1__acme", "rep_device_links/u", "rep_app_config/sign_in", "rep_code_views/v1"];
const ANON = { firebase: { sign_in_provider: "anonymous", identities: {} } };

let testEnv;
beforeAll(async () => {
  testEnv = await initializeTestEnvironment({
    projectId: "demo-tashil-gift-tag270",
    firestore: { rules: fs.readFileSync(path.resolve(__dirname, "..", "firestore.rules"), "utf8") },
  });
  await testEnv.withSecurityRulesDisabled(async (ctx) => {
    for (const p of [...PATHS, "retail_chains/c1", "public_company_slugs/_ready"]) {
      await setDoc(doc(ctx.firestore(), p), { x: 1 });
    }
  });
});
afterAll(() => testEnv.cleanup());

test.each([
  ["anonymous rep", ANON],
  ["partner ops", { role: "partner", companySlug: "acme", partnerAccess: "ops" }],
  ["admin", { role: "admin" }],
  ["super admin", { role: "super_admin" }],
])("%s cannot read or write any of the three", async (_, token) => {
  const db = testEnv.authenticatedContext("u", token).firestore();
  for (const p of PATHS) {
    const [col] = p.split("/");
    await assertFails(getDoc(doc(db, p)));
    await assertFails(getDocs(collection(db, col)));
    await assertFails(setDoc(doc(db, p), { x: 2 }));
    await assertFails(setDoc(doc(db, `${col}/new`), { x: 2 }));
    await assertFails(deleteDoc(doc(db, p)));
  }
});

test("admin still writes system_settings; a rep still cannot list the chains", async () => {
  const admin = testEnv.authenticatedContext("a", { role: "admin" }).firestore();
  await assertSucceeds(setDoc(doc(admin, "system_settings/t270"), { x: 1 }));
  await assertSucceeds(setDoc(doc(admin, "retail_chains/c1"), { name: "س", nameEn: "Chain" }));
  const rep = testEnv.authenticatedContext("u", ANON).firestore();
  await assertFails(getDocs(collection(rep, "retail_chains")));
});
