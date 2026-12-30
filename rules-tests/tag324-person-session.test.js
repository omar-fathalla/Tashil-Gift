// TAG-324: a person who signed in and has not opened a company yet (personId,
// no role) reads and writes nothing, even what the same account uploaded while
// it worked in a company.
const fs = require("fs");
const path = require("path");
const { assertFails, assertSucceeds, initializeTestEnvironment } = require("@firebase/rules-unit-testing");
const { Bytes, collection, deleteDoc, doc, getDoc, getDocs, query, setDoc, updateDoc, where } = require("firebase/firestore");
const { getBytes, ref, uploadBytes } = require("firebase/storage");

const read = (f) => fs.readFileSync(path.resolve(__dirname, "..", f), "utf8");
const png = new Uint8Array([1, 2, 3]);
const custom = { firebase: { sign_in_provider: "custom", identities: {} } };
const BARE = { ...custom, personId: "p1", credVersion: 1 };
const COMPANY = { ...BARE, role: "partner", companySlug: "acme", partnerAccess: "ops" };
const DOCS = ["events/e1", "events/e1/stock_used/b_1", "events/e1/rep_view/base", "events/e1/content/products", "events/e1/products/x",
  "receipts_transactions/r1", "receipts_transactions/r1/pending_photos/u1_p0_0", "receipt_inbox/capture-0001", "branches/b1",
  "retail_chains/c1", "companies/acme", "company_gifts/g1", "company_products/p1", "gift_stock_movements/s1", "marketing_contacts/m1",
  "company_supervisors/s1", "campaign_stock_settlements/s1", "daily_campaign_branch_sales/d1", "portal_people/p1", "system_settings/claims",
  "rep_app_config/android", "rep_app_config/ios", "public_company_slugs/acme"];

let env;
let db;
const files = (token) => env.authenticatedContext("p1", token).storage();
const mine = { contentType: "image/png", customMetadata: { uploaderUid: "p1" } };
beforeAll(async () => {
  env = await initializeTestEnvironment({
    projectId: "demo-tashil-gift-tag324",
    firestore: { rules: read("firestore.rules") },
    storage: { rules: read("storage.rules") },
  });
  await env.withSecurityRulesDisabled(async (ctx) => {
    for (const p of DOCS) {
      await setDoc(doc(ctx.firestore(), p), { companySlug: "acme", isActive: true, submittedByUid: "p1", campaignId: "e1", photo_upload: { id: "u2", pending: true } });
    }
  });
  db = env.authenticatedContext("p1", BARE).firestore();
});
afterAll(() => env.cleanup());

test.each(DOCS)("%s: no read, no write", async (p) => {
  const at = doc(db, p);
  await assertFails(getDoc(at));
  await assertFails(getDocs(query(collection(db, p.split("/").slice(0, -1).join("/")), where("companySlug", "==", "acme"))));
  await assertFails(updateDoc(at, { x: 1 }));
  await assertFails(deleteDoc(at));
  await assertFails(setDoc(doc(db, `${p}-new`), { companySlug: "acme", submittedByUid: "p1", campaignId: "e1" }));
});

test("no photo waits next to the person's own receipt", async () => {
  const chunk = { uploadId: "u2", part: 0, chunk: 0, chunks: 1, size: 3, bytes: Bytes.fromUint8Array(png) };
  const add = (token, id) => setDoc(doc(env.authenticatedContext("p1", token).firestore(), `receipts_transactions/r1/pending_photos/${id}`), chunk);
  await assertFails(add(BARE, "u2_p0_0"));
  await assertSucceeds(add(COMPANY, "u2_p0_1"));
});

test("no receipt photo in or out, though the company session has both", async () => {
  await assertSucceeds(uploadBytes(ref(files(COMPANY), "receipts/acme/own.png"), png, mine));
  await assertSucceeds(getBytes(ref(files(COMPANY), "receipts/acme/own.png")));
  await assertFails(getBytes(ref(files(BARE), "receipts/acme/own.png")));
  await assertFails(uploadBytes(ref(files(BARE), "receipts/acme/more.png"), png, mine));
});
