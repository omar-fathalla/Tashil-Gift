// TAG-135: a campaign user (/ep/ custom login, token claim lockedEventId)
// reaches only its own campaign once rules_switches/ep_lock exists.
const fs = require("fs");
const path = require("path");
const {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} = require("@firebase/rules-unit-testing");
const {
  doc,
  getDoc,
  setDoc,
  updateDoc,
  deleteDoc,
  collection,
  query,
  where,
  getDocs,
  documentId,
} = require("firebase/firestore");

const PROJECT_ID = "demo-tashil-gift";
const RULES_DIR = path.resolve(__dirname, "..");

let testEnv;

const campUser = () => testEnv.authenticatedContext("portal_camp", {
  role: "partner", companySlug: "acme", partnerAccess: "ops", lockedEventId: "A",
}).firestore();
const companyOps = () => testEnv.authenticatedContext("portal_ops", {
  role: "partner", companySlug: "acme", partnerAccess: "ops",
}).firestore();
const brand = () => testEnv.authenticatedContext("portal_brand", {
  role: "partner", companySlug: "acme", partnerAccess: "read",
}).firestore();
const admin = () => testEnv.authenticatedContext("admin-1", { role: "admin" }).firestore();
const anon = () => testEnv.authenticatedContext("rep-1", {
  firebase: { sign_in_provider: "anonymous", identities: {} },
}).firestore();

async function lock(on) {
  await testEnv.withSecurityRulesDisabled(async (ctx) => {
    const ref = doc(ctx.firestore(), "rules_switches/ep_lock");
    if (on) await setDoc(ref, { on: true });
    else await deleteDoc(ref);
  });
}

const receipt = (campaignId, extra = {}) => ({
  companySlug: "acme", campaignId, submittedByUid: "rep-x", status: "accepted", ...extra,
});

beforeAll(async () => {
  testEnv = await initializeTestEnvironment({
    projectId: PROJECT_ID,
    firestore: { rules: fs.readFileSync(path.join(RULES_DIR, "firestore.rules"), "utf8") },
  });
});

afterAll(async () => {
  if (testEnv) await testEnv.cleanup();
});

beforeEach(async () => {
  await testEnv.clearFirestore();
  await testEnv.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    await setDoc(doc(db, "events/A"), { companySlug: "acme", isActive: true });
    await setDoc(doc(db, "events/B"), { companySlug: "acme", isActive: true });
    await setDoc(doc(db, "events/A/content/prompt"), { text: "a" });
    await setDoc(doc(db, "events/B/content/prompt"), { text: "b" });
    await setDoc(doc(db, "events/B/sharded_counters/c1"), { n: 1 });
    await setDoc(doc(db, "events/A/sharded_counters/c1"), { n: 1 });
    await setDoc(doc(db, "receipts_transactions/rA"), receipt("A"));
    await setDoc(doc(db, "receipts_transactions/rB"), receipt("B"));
    await setDoc(doc(db, "campaign_stock_settlements/sA"), { companySlug: "acme", campaignId: "A" });
    await setDoc(doc(db, "campaign_stock_settlements/sB"), { companySlug: "acme", campaignId: "B" });
    await setDoc(doc(db, "campaign_stock_settlements/sOld"), { companySlug: "acme", campaign_id: "A" });
    await setDoc(doc(db, "daily_campaign_branch_sales/dA"), { companySlug: "acme", campaignId: "A" });
    await setDoc(doc(db, "daily_campaign_branch_sales/dB"), { companySlug: "acme", campaignId: "B" });
    await setDoc(doc(db, "marketing_contacts/m1"), { companySlug: "acme", cleanPhone: "201000000000" });
    await setDoc(doc(db, "gift_stock_movements/g1"), { companySlug: "acme", giftId: "x" });
    await setDoc(doc(db, "company_gifts/gift1"), { companySlug: "acme", name: "Mug" });
    await setDoc(doc(db, "company_products/p1"), { companySlug: "acme", name: "Bar" });
    await setDoc(doc(db, "branches/b1"), { name: "Branch" });
    await setDoc(doc(db, "rules_switches/ep_lock"), { on: true });
  });
});

const byCampaign = (db, col, id) =>
  getDocs(query(collection(db, col), where("companySlug", "==", "acme"), where("campaignId", "==", id)));

describe("switch ON: the campaign user sees only campaign A", () => {
  test("events: get/list A only (documentId filter); companySlug-only list refused", async () => {
    const db = campUser();
    await assertSucceeds(getDoc(doc(db, "events/A")));
    await assertFails(getDoc(doc(db, "events/B")));
    await assertSucceeds(getDocs(query(collection(db, "events"),
      where("companySlug", "==", "acme"), where(documentId(), "==", "A"))));
    await assertFails(getDocs(query(collection(db, "events"),
      where("companySlug", "==", "acme"), where(documentId(), "==", "B"))));
    await assertFails(getDocs(query(collection(db, "events"), where("companySlug", "==", "acme"))));
  });

  test("events subcollections: content and counters of B refused", async () => {
    const db = campUser();
    await assertSucceeds(getDoc(doc(db, "events/A/content/prompt")));
    await assertFails(getDoc(doc(db, "events/B/content/prompt")));
    await assertSucceeds(getDoc(doc(db, "events/A/sharded_counters/c1")));
    await assertFails(getDoc(doc(db, "events/B/sharded_counters/c1")));
  });

  test("receipts: get/update/list/create for A only", async () => {
    const db = campUser();
    await assertSucceeds(getDoc(doc(db, "receipts_transactions/rA")));
    await assertFails(getDoc(doc(db, "receipts_transactions/rB")));
    await assertSucceeds(updateDoc(doc(db, "receipts_transactions/rA"), { status: "rejected" }));
    await assertFails(updateDoc(doc(db, "receipts_transactions/rB"), { status: "rejected" }));
    await assertSucceeds(byCampaign(db, "receipts_transactions", "A"));
    await assertFails(byCampaign(db, "receipts_transactions", "B"));
    await assertFails(getDocs(query(collection(db, "receipts_transactions"), where("companySlug", "==", "acme"))));
    await assertSucceeds(setDoc(doc(db, "receipts_transactions/nA"),
      { companySlug: "acme", campaignId: "A", submittedByUid: "portal_camp" }));
    await assertFails(setDoc(doc(db, "receipts_transactions/nB"),
      { companySlug: "acme", campaignId: "B", submittedByUid: "portal_camp" }));
  });

  test("settlements and daily sales: by campaignId A only; old campaign_id-only docs just drop out", async () => {
    const db = campUser();
    for (const col of ["campaign_stock_settlements", "daily_campaign_branch_sales"]) {
      const ok = await assertSucceeds(byCampaign(db, col, "A"));
      expect(ok.docs.map((d) => d.id).sort()).toEqual([col === "campaign_stock_settlements" ? "sA" : "dA"]);
      await assertFails(byCampaign(db, col, "B"));
      await assertFails(getDocs(query(collection(db, col), where("companySlug", "==", "acme"))));
    }
    await assertFails(getDoc(doc(db, "campaign_stock_settlements/sOld")));
  });

  test("marketing contacts, stock movements and access logs are refused", async () => {
    const db = campUser();
    await assertFails(getDoc(doc(db, "marketing_contacts/m1")));
    await assertFails(setDoc(doc(db, "marketing_contacts/m2"), { companySlug: "acme" }));
    await assertFails(updateDoc(doc(db, "marketing_contacts/m1"), { note: "x" }));
    await assertFails(deleteDoc(doc(db, "marketing_contacts/m1")));
    await assertFails(getDoc(doc(db, "gift_stock_movements/g1")));
    await assertFails(setDoc(doc(db, "portal_access_logs/l1"), { companySlug: "acme" }));
  });

  test("company gifts, products and branches stay readable", async () => {
    const db = campUser();
    await assertSucceeds(getDoc(doc(db, "company_gifts/gift1")));
    await assertSucceeds(getDoc(doc(db, "company_products/p1")));
    await assertSucceeds(getDoc(doc(db, "branches/b1")));
  });

  test("the switch itself is closed to every client", async () => {
    for (const db of [campUser(), companyOps(), admin(), anon()]) {
      await assertFails(getDoc(doc(db, "rules_switches/ep_lock")));
      await assertFails(setDoc(doc(db, "rules_switches/ep_lock"), { on: false }));
    }
  });

  test("company ops user, brand, admin and anonymous rep are unchanged", async () => {
    for (const db of [companyOps(), brand()]) {
      await assertSucceeds(getDoc(doc(db, "events/B")));
      await assertSucceeds(getDoc(doc(db, "receipts_transactions/rB")));
      await assertSucceeds(getDocs(query(collection(db, "events"), where("companySlug", "==", "acme"))));
      await assertSucceeds(getDoc(doc(db, "marketing_contacts/m1")));
      await assertSucceeds(getDoc(doc(db, "campaign_stock_settlements/sOld")));
    }
    await assertSucceeds(updateDoc(doc(companyOps(), "receipts_transactions/rB"), { status: "rejected" }));
    await assertSucceeds(getDoc(doc(admin(), "receipts_transactions/rB")));
    await assertSucceeds(getDoc(doc(anon(), "events/B")));
  });
});

describe("review 57063359 #2: an old receipt without campaignId", () => {
  test("company ops and brand still get and list it with the switch on; the campaign user does not", async () => {
    await testEnv.withSecurityRulesDisabled((ctx) =>
      setDoc(doc(ctx.firestore(), "receipts_transactions/rOld"), { companySlug: "acme", submittedByUid: "rep-x", status: "accepted" }));
    for (const db of [companyOps(), brand()]) {
      await assertSucceeds(getDoc(doc(db, "receipts_transactions/rOld")));
      const all = await assertSucceeds(getDocs(query(collection(db, "receipts_transactions"), where("companySlug", "==", "acme"))));
      expect(all.docs.map((d) => d.id)).toContain("rOld");
    }
    // (Updating such a receipt was already refused before TAG-135: partnerReceiptUpdate compares campaignId.)
    await assertFails(getDoc(doc(campUser(), "receipts_transactions/rOld")));
    await assertFails(updateDoc(doc(campUser(), "receipts_transactions/rOld"), { status: "accepted" }));
    // A partner create without campaignId: fine for the company ops user, refused for the campaign user.
    await assertSucceeds(setDoc(doc(companyOps(), "receipts_transactions/n0"), { companySlug: "acme", submittedByUid: "portal_ops" }));
    await assertFails(setDoc(doc(campUser(), "receipts_transactions/n1"), { companySlug: "acme", submittedByUid: "portal_camp" }));
  });
});

describe("switch OFF: the campaign user is as before TAG-135", () => {
  test("reads the whole company again", async () => {
    await lock(false);
    const db = campUser();
    await assertSucceeds(getDoc(doc(db, "events/B")));
    await assertSucceeds(getDocs(query(collection(db, "events"), where("companySlug", "==", "acme"))));
    await assertSucceeds(getDoc(doc(db, "receipts_transactions/rB")));
    await assertSucceeds(updateDoc(doc(db, "receipts_transactions/rB"), { status: "rejected" }));
    await assertSucceeds(byCampaign(db, "campaign_stock_settlements", "B"));
    await assertSucceeds(getDoc(doc(db, "marketing_contacts/m1")));
    await assertSucceeds(getDoc(doc(db, "gift_stock_movements/g1")));
    await assertSucceeds(getDoc(doc(db, "events/B/content/prompt")));
  });
});
