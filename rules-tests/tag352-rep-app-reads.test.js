// TAG-352: what the rep app reads directly on production, and nothing more.
const fs = require("fs");
const path = require("path");
const { assertFails, assertSucceeds, initializeTestEnvironment } = require("@firebase/rules-unit-testing");
const { doc, getDoc, setDoc, deleteDoc, collection, getDocs } = require("firebase/firestore");

const ANON = { firebase: { sign_in_provider: "anonymous", identities: {} } };
const OPS = (companySlug, extra = {}) => ({ role: "partner", companySlug, partnerAccess: "ops", ...extra });

let testEnv;
beforeAll(async () => {
  testEnv = await initializeTestEnvironment({
    projectId: "demo-tashil-gift-tag352",
    firestore: { rules: fs.readFileSync(path.resolve(__dirname, "..", "firestore.rules"), "utf8") },
  });
  await testEnv.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    await setDoc(doc(db, "events/on"), { isActive: true, companySlug: "acme" });
    await setDoc(doc(db, "events/off"), { isActive: false, companySlug: "acme" });
    for (const e of ["on", "off"]) await setDoc(doc(db, `events/${e}/stock_used/b1`), { units: 1 });
    await setDoc(doc(db, "rep_app_config/android"), { minVersion: "2.0.260+320" });
    await setDoc(doc(db, "rep_app_config/sign_in"), { x: 1 });
  });
});
afterAll(() => testEnv.cleanup());

const as = (token) => testEnv.authenticatedContext("u", token).firestore();

test("a rep reads the waiting stock of a running campaign only", async () => {
  await assertSucceeds(getDocs(collection(as(ANON), "events/on/stock_used")));
  await assertFails(getDocs(collection(as(ANON), "events/off/stock_used")));
});

test("the small campaign copy that is not there answers empty, not refused", async () => {
  const snap = await assertSucceeds(getDoc(doc(as(ANON), "events/on/rep_view/base")));
  expect(snap.exists()).toBe(false);
  await assertFails(getDoc(doc(as(ANON), "events/off/rep_view/base")));
});

test("a portal session reads its own company only", async () => {
  for (const sub of ["stock_used/b1", "rep_view/base"]) {
    await assertSucceeds(getDoc(doc(as(OPS("acme")), `events/on/${sub}`)));
    await assertFails(getDoc(doc(as(OPS("other")), `events/on/${sub}`)));
  }
});

test("only the android document of the app config is open", async () => {
  await assertSucceeds(getDoc(doc(as(ANON), "rep_app_config/android")));
  await assertFails(getDoc(doc(as(ANON), "rep_app_config/sign_in")));
  await assertFails(getDoc(doc(as(OPS("acme")), "rep_app_config/android")));
  await assertFails(getDoc(doc(testEnv.unauthenticatedContext().firestore(), "rep_app_config/android")));
});

test.each([
  ["rep", ANON],
  ["agency", OPS("acme")],
  ["super admin", { role: "super_admin" }],
])("nobody writes them from a client: %s", async (_, token) => {
  const db = as(token);
  for (const p of ["events/on/stock_used/b1", "events/on/rep_view/base", "rep_app_config/android"]) {
    await assertFails(setDoc(doc(db, p), { x: 2 }));
    await assertFails(deleteDoc(doc(db, p)));
  }
});
