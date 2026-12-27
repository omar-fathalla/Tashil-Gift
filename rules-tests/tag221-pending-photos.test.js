// TAG-221: photo bytes that wait next to a receipt until the server stores them.
const fs = require("fs");
const path = require("path");
const { assertFails, assertSucceeds, initializeTestEnvironment } = require("@firebase/rules-unit-testing");
const { Bytes, collection, deleteDoc, doc, getDoc, getDocs, serverTimestamp, setDoc, updateDoc, writeBatch } = require("firebase/firestore");

const ANON = { firebase: { sign_in_provider: "anonymous", identities: {} } };
const UPLOAD = "1766770000000_abc";
let testEnv;

const receipt = (uid, extra = {}) => ({
  submittedByUid: uid, campaignId: "ev1", companySlug: "acme", receipt_number: "123", status: "accepted",
  storage_path: "receipts/acme/ev1/123.jpg", timestamp: serverTimestamp(),
  photo_upload: { id: UPLOAD, pending: true, parts: [1], total: 1 },
  ...extra,
});
const photo = (extra = {}) => ({ uploadId: UPLOAD, part: 1, chunk: 0, chunks: 1, size: 3, bytes: Bytes.fromUint8Array(new Uint8Array([1, 2, 3])), ...extra });
const as = (uid, token = ANON) => testEnv.authenticatedContext(uid, token).firestore();
const photoRef = (db, id = "R", p = `${UPLOAD}_p1_0`) => doc(db, `receipts_transactions/${id}/pending_photos/${p}`);

function saveBoth(db, id, r, p = photo()) {
  const batch = writeBatch(db);
  batch.set(doc(db, `receipts_transactions/${id}`), r);
  batch.set(photoRef(db, id), p);
  return batch.commit();
}

beforeAll(async () => {
  testEnv = await initializeTestEnvironment({
    projectId: "demo-tashil-gift-tag221",
    firestore: { rules: fs.readFileSync(path.resolve(__dirname, "..", "firestore.rules"), "utf8") },
  });
});
beforeEach(async () => {
  await testEnv.clearFirestore();
  await testEnv.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    await setDoc(doc(db, "events/ev1"), { isActive: true, companySlug: "acme" });
    await saveBoth(db, "R", receipt("rep1"));
  });
});
afterAll(() => testEnv.cleanup());

test("the rep saves the receipt and its photo in one batch", async () => {
  await assertSucceeds(saveBoth(as("rep1"), "new", receipt("rep1")));
});

test("a full receipt with a large photo stays inside the rule limits", async () => {
  const extra = Object.fromEntries(Array.from({ length: 60 }, (_, i) => [`f${i}`, i]));
  const big = photo({ size: 900000, bytes: Bytes.fromUint8Array(new Uint8Array(900000)) });
  const db = as("rep1");
  const batch = writeBatch(db);
  batch.set(doc(db, "receipts_transactions/big"), receipt("rep1", extra));
  for (let c = 0; c < 4; c++) batch.set(photoRef(db, "big", `${UPLOAD}_p1_${c}`), { ...big, chunk: c, chunks: 4 });
  await assertSucceeds(batch.commit());
});

test("the same receipt number again is refused as a whole", async () => {
  await assertFails(saveBoth(as("rep1"), "R", receipt("rep1")));
});

test("nobody adds a photo to someone else's receipt", async () => {
  await assertFails(setDoc(photoRef(as("rep2"), "R", `${UPLOAD}_p1_1`), photo({ chunk: 1 })));
  await assertFails(saveBoth(as("rep2"), "stolen", receipt("rep1")));
  await assertFails(setDoc(photoRef(testEnv.unauthenticatedContext().firestore(), "R", "x"), photo()));
});

test("no photo once the receipt does not wait for one, or for another scan", async () => {
  const db = as("rep1");
  await assertFails(setDoc(photoRef(db, "R", "x"), photo({ uploadId: "other" })));
  await assertFails(saveBoth(db, "done", receipt("rep1", { photo_upload: { id: UPLOAD, pending: false } })));
  const { photo_upload: _, ...plain } = receipt("rep1");
  await assertFails(saveBoth(db, "plain", plain));
  await assertFails(setDoc(photoRef(db, "no-receipt"), photo()));
});

test("only the known fields", async () => {
  const db = as("rep1");
  await assertFails(saveBoth(db, "a", receipt("rep1"), photo({ note: "x" })));
  await assertFails(saveBoth(db, "b", receipt("rep1"), photo({ bytes: "text" })));
});

test("a photo is read by whoever reads the receipt", async () => {
  const partner = (slug) => ({ role: "partner", companySlug: slug, partnerAccess: "read" });
  for (const db of [as("rep1"), as("p", partner("acme")), as("a", { role: "admin" })]) {
    await assertSucceeds(getDoc(photoRef(db)));
    await assertSucceeds(getDocs(collection(db, "receipts_transactions/R/pending_photos")));
  }
  for (const db of [as("rep2"), as("p", partner("other")), testEnv.unauthenticatedContext().firestore()]) {
    await assertFails(getDoc(photoRef(db)));
    await assertFails(getDocs(collection(db, "receipts_transactions/R/pending_photos")));
  }
});

test("a photo never changes, and only an admin deletes it", async () => {
  await assertFails(updateDoc(photoRef(as("rep1")), { size: 4 }));
  await assertFails(updateDoc(photoRef(as("a", { role: "admin" })), { size: 4 }));
  await assertFails(deleteDoc(photoRef(as("rep1"))));
  await assertSucceeds(deleteDoc(photoRef(as("a", { role: "admin" }))));
});
