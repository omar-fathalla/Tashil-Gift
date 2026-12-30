// TAG-323: a branch marketing user reads through marketingView only: nothing
// in Firestore or Storage opens or takes a write.
const fs = require("fs");
const path = require("path");
const { assertFails, assertSucceeds, initializeTestEnvironment } = require("@firebase/rules-unit-testing");
const { Bytes, collection, deleteDoc, doc, getDoc, getDocs, query, serverTimestamp, setDoc, updateDoc, where, writeBatch } = require("firebase/firestore");
const { getBytes, ref, uploadBytes } = require("firebase/storage");

const read = (f) => fs.readFileSync(path.resolve(__dirname, "..", f), "utf8");
const png = new Uint8Array([1, 2, 3]);
const TOKEN = { role: "marketing", personId: "m1", credVersion: 1, companySlug: "acme", firebase: { sign_in_provider: "custom", identities: {} } };
const DOCS = ["events/e1", "events/e1/stock_used/b_1", "events/e1/rep_view/base", "events/e1/content/products", "events/e1/products/x",
  "receipts_transactions/r1", "receipts_transactions/r1/pending_photos/u1_p0_0", "receipt_inbox/capture-0001", "branches/b1",
  "retail_chains/c1", "companies/acme", "company_gifts/g1", "company_products/p1", "gift_stock_movements/s1", "marketing_contacts/m1",
  "company_supervisors/s1", "campaign_stock_settlements/s1", "daily_campaign_branch_sales/d1", "portal_people/m1", "system_settings/claims"];

let testEnv;
let db;
beforeAll(async () => {
  testEnv = await initializeTestEnvironment({
    projectId: "demo-tashil-gift-tag323",
    firestore: { rules: read("firestore.rules") },
    storage: { rules: read("storage.rules") },
  });
  await testEnv.withSecurityRulesDisabled(async (ctx) => {
    for (const p of DOCS) await setDoc(doc(ctx.firestore(), p), { companySlug: "acme", isActive: true, submittedByUid: "m1", campaignId: "e1" });
    await uploadBytes(ref(ctx.storage(), "receipts/acme/r1.png"), png, { contentType: "image/png", customMetadata: { uploaderUid: "other" } });
  });
  db = testEnv.authenticatedContext("m1", TOKEN).firestore();
});
afterAll(() => testEnv.cleanup());

test.each(DOCS)("%s: no read, no write", async (p) => {
  const at = doc(db, p);
  await assertFails(getDoc(at));
  await assertFails(getDocs(query(collection(db, p.split("/").slice(0, -1).join("/")), where("companySlug", "==", "acme"))));
  await assertFails(updateDoc(at, { x: 1 }));
  await assertFails(deleteDoc(at));
  await assertFails(setDoc(doc(db, `${p}-new`), { companySlug: "acme", submittedByUid: "m1", campaignId: "e1", timestamp: serverTimestamp() }));
});

test("no photo waits next to a receipt of theirs, and none goes to Storage", async () => {
  const waiting = { photo_upload: { id: "u2", pending: true }, submittedByUid: "own", campaignId: "e1", companySlug: "acme", timestamp: serverTimestamp() };
  const chunk = { uploadId: "u2", part: 0, chunk: 0, chunks: 1, size: 3, bytes: Bytes.fromUint8Array(png) };
  await testEnv.withSecurityRulesDisabled((ctx) => setDoc(doc(ctx.firestore(), "receipts_transactions/r2"), waiting));
  const add = (token) => {
    const own = testEnv.authenticatedContext("own", token).firestore();
    const batch = writeBatch(own);
    batch.set(doc(own, `receipts_transactions/r2/pending_photos/u2_p0_${token.role || "rep"}`), chunk);
    return batch.commit();
  };
  await assertFails(add(TOKEN));
  await assertSucceeds(add({ firebase: { sign_in_provider: "anonymous", identities: {} } }));

  const upload = (token) => uploadBytes(ref(testEnv.authenticatedContext("own", token).storage(), `receipts/acme/${token.role || "rep"}.png`), png,
    { contentType: "image/png", customMetadata: { uploaderUid: "own" } });
  await assertFails(upload(TOKEN));
  await assertSucceeds(upload({ firebase: { sign_in_provider: "anonymous", identities: {} } }));
  await assertFails(getBytes(ref(testEnv.authenticatedContext("m1", TOKEN).storage(), "receipts/acme/r1.png")));
});
