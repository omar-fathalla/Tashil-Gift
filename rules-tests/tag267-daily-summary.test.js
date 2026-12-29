// TAG-267: the server is the only writer of daily_campaign_branch_sales, and
// daily_summary_receipts is closed to every client.
const fs = require("fs");
const path = require("path");
const {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} = require("@firebase/rules-unit-testing");
const {
  doc, getDoc, setDoc, updateDoc, deleteDoc, collection, query, where, getDocs,
} = require("firebase/firestore");

const RULES = path.resolve(__dirname, "..", "firestore.rules");
const COL = "daily_campaign_branch_sales";
const row = (companySlug, campaignId, extra = {}) => ({ companySlug, campaignId, schema: 2, dayType: "receipt", invoicesCount: 5, ...extra });

let testEnv;
const as = (uid, claims) => testEnv.authenticatedContext(uid, claims).firestore();
const partner = (extra) => ({ role: "partner", companySlug: "acme", ...extra });
const clients = {
  "super admin": () => as("root", { role: "super_admin" }),
  admin: () => as("admin-1", { role: "admin" }),
  brand: () => as("portal_brand", partner({ partnerAccess: "read" })),
  operations: () => as("portal_ops", partner({ partnerAccess: "ops" })),
  "campaign user": () => as("portal_camp", partner({ partnerAccess: "ops", lockedEventId: "A" })),
  rep: () => as("rep-1", { firebase: { sign_in_provider: "anonymous", identities: {} } }),
  "signed out": () => testEnv.unauthenticatedContext().firestore(),
};

beforeAll(async () => {
  testEnv = await initializeTestEnvironment({
    projectId: "demo-tashil-gift",
    firestore: { rules: fs.readFileSync(RULES, "utf8") },
  });
});
afterAll(async () => { if (testEnv) await testEnv.cleanup(); });

beforeEach(async () => {
  await testEnv.clearFirestore();
  await testEnv.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    await setDoc(doc(db, COL, "v2_A"), row("acme", "A"));
    await setDoc(doc(db, COL, "v2_B"), row("acme", "B"));
    await setDoc(doc(db, COL, "v2_X"), row("other", "X"));
    await setDoc(doc(db, COL, "state_A"), { companySlug: "acme", campaignId: "A", kind: "state", ready: true });
    await setDoc(doc(db, COL, "old_A"), { companySlug: "acme", campaignId: "A", invoicesCount: 9 });
    await setDoc(doc(db, "daily_summary_receipts", "r1"), { companySlug: "acme", campaignId: "A" });
    await setDoc(doc(db, "rules_switches", "ep_lock"), { on: true });
  });
});

const list = (db, filters) => getDocs(query(collection(db, COL),
  ...Object.entries(filters).map(([k, v]) => where(k, "==", v))));
const ids = (snap) => snap.docs.map((d) => d.id).sort();

describe.each(Object.keys(clients))("%s", (who) => {
  test("cannot create, change or delete a summary", async () => {
    const db = clients[who]();
    await assertFails(setDoc(doc(db, COL, "v2_new"), row("acme", "A")));
    await assertFails(setDoc(doc(db, COL, "v2_A"), row("acme", "A", { invoicesCount: 0 })));
    await assertFails(updateDoc(doc(db, COL, "v2_A"), { invoicesCount: 0 }));
    await assertFails(deleteDoc(doc(db, COL, "v2_A")));
  });

  test("cannot read or write a receipt's share of the summary", async () => {
    const db = clients[who]();
    await assertFails(getDoc(doc(db, "daily_summary_receipts", "r1")));
    await assertFails(setDoc(doc(db, "daily_summary_receipts", "r2"), { companySlug: "acme", campaignId: "A" }));
    await assertFails(deleteDoc(doc(db, "daily_summary_receipts", "r1")));
  });
});

describe("reads stay as they were", () => {
  test("admin reads every company", async () => {
    const db = clients.admin();
    await assertSucceeds(getDoc(doc(db, COL, "v2_X")));
    await assertSucceeds(getDocs(collection(db, COL)));
  });

  test.each(["brand", "operations"])("%s reads its own company only", async (who) => {
    const db = clients[who]();
    await assertSucceeds(getDoc(doc(db, COL, "v2_A")));
    await assertSucceeds(list(db, { companySlug: "acme" }));
    await assertFails(getDoc(doc(db, COL, "v2_X")));
    await assertFails(list(db, { companySlug: "other" }));
    await assertFails(getDocs(collection(db, COL)));
  });

  test("campaign user reads its own campaign only, and must filter by it", async () => {
    const db = clients["campaign user"]();
    await assertSucceeds(list(db, { companySlug: "acme", campaignId: "A" }));
    await assertFails(getDoc(doc(db, COL, "v2_B")));
    await assertFails(list(db, { companySlug: "acme", campaignId: "B" }));
    await assertFails(list(db, { companySlug: "acme", schema: 2 }));
  });

  test("rep and signed out read nothing", async () => {
    for (const who of ["rep", "signed out"]) {
      await assertFails(getDoc(doc(clients[who](), COL, "v2_A")));
      await assertFails(list(clients[who](), { companySlug: "acme", campaignId: "A" }));
    }
  });

  test("the portal's two queries work, and leave out the old documents", async () => {
    for (const who of ["admin", "brand", "campaign user"]) {
      const db = clients[who]();
      const scope = { companySlug: "acme", campaignId: "A" };
      expect(ids(await assertSucceeds(list(db, { ...scope, dayType: "receipt" })))).toEqual(["v2_A"]);
      expect(ids(await assertSucceeds(list(db, { ...scope, kind: "state" })))).toEqual(["state_A"]);
    }
  });
});
