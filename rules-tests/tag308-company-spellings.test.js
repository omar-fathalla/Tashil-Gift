// TAG-308: the company's list of item name spellings and its campaign switch
// are written by the server only; both change what a receipt earns.
const fs = require("fs");
const path = require("path");
const { assertFails, assertSucceeds, initializeTestEnvironment } = require("@firebase/rules-unit-testing");
const { doc, getDoc, setDoc, updateDoc, deleteDoc, deleteField } = require("firebase/firestore");

let testEnv;
const db = (uid, claims) => testEnv.authenticatedContext(uid, claims).firestore();
const superAdmin = () => db("super-1", { role: "super_admin", email: "s@example.com" });
const admin = () => db("admin-1", { role: "admin", email: "ops@example.com" });
const partner = () => db("partner-1", { role: "partner", companySlug: "acme", partnerAccess: "ops" });
const anon = () => db("rep-1", { firebase: { sign_in_provider: "anonymous", identities: {} } });

const DOCS = { "company_product_spellings/acme__1": { companySlug: "acme", spelling: "x", barcode: "1", active: true }, "company_spellings_meta/acme": { version: 1 } };

beforeAll(async () => {
  testEnv = await initializeTestEnvironment({
    projectId: "demo-tashil-gift",
    firestore: { rules: fs.readFileSync(path.resolve(__dirname, "..", "firestore.rules"), "utf8") },
  });
});
afterAll(async () => { await testEnv.cleanup(); });
beforeEach(async () => {
  await testEnv.clearFirestore();
  await testEnv.withSecurityRulesDisabled(async (ctx) => {
    for (const [p, data] of Object.entries(DOCS)) await setDoc(doc(ctx.firestore(), p), data);
    const event = { companySlug: "acme", isActive: true, eventName: "A" };
    await setDoc(doc(ctx.firestore(), "events/on"), { ...event, companySpellings: true });
    await setDoc(doc(ctx.firestore(), "events/off"), event);
  });
});

test("the list: admins read, nobody writes", async () => {
  for (const [p, data] of Object.entries(DOCS)) {
    await assertSucceeds(getDoc(doc(admin(), p)));
    for (const who of [partner(), anon(), testEnv.unauthenticatedContext().firestore()]) await assertFails(getDoc(doc(who, p)));
    for (const who of [superAdmin(), admin(), partner(), anon()]) {
      await assertFails(setDoc(doc(who, p), data));
      await assertFails(setDoc(doc(who, `${p}2`), data));
      await assertFails(deleteDoc(doc(who, p)));
    }
  }
});

test("the campaign switch: no client turns it on or off", async () => {
  const event = { companySlug: "acme", isActive: true, eventName: "B" };
  await assertFails(setDoc(doc(admin(), "events/new"), { ...event, companySpellings: true }));
  await assertSucceeds(setDoc(doc(admin(), "events/new"), event));
  await assertFails(updateDoc(doc(admin(), "events/off"), { companySpellings: true }));
  await assertFails(updateDoc(doc(superAdmin(), "events/on"), { companySpellings: false }));
  await assertFails(updateDoc(doc(admin(), "events/on"), { companySpellings: deleteField() }));
  // An ordinary edit of a campaign that has it on still saves.
  await assertSucceeds(updateDoc(doc(admin(), "events/on"), { eventName: "C" }));
});
