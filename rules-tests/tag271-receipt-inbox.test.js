// TAG-271: receipt_inbox (a photo of the rep app has arrived) and the app's switch.
const fs = require("fs");
const path = require("path");
const { assertFails, assertSucceeds, initializeTestEnvironment } = require("@firebase/rules-unit-testing");
const { collection, deleteDoc, doc, getDoc, getDocs, query, serverTimestamp, setDoc, Timestamp, updateDoc, where } = require("firebase/firestore");

const ANON = { firebase: { sign_in_provider: "anonymous", identities: {} } };
const C = "3f2a1b4c-1111-4222-8333-444455556666";
let testEnv;

const capture = (uid, extra = {}) => ({
  submittedByUid: uid, companySlug: "acme", campaignId: "ev1", timestamp: serverTimestamp(),
  capturedAt: Timestamp.fromMillis(Date.now() - 3600_000), parts: 1, sha256: ["a".repeat(64)],
  customerName: "عميل", customerPhone: "01000000000", appVersion: "2.0.256", ...extra,
});
const as = (uid, token = ANON) => testEnv.authenticatedContext(uid, token).firestore();
const inboxRef = (db, id = C) => doc(db, `receipt_inbox/${id}`);

beforeAll(async () => {
  testEnv = await initializeTestEnvironment({
    projectId: "demo-tashil-gift-tag271",
    firestore: { rules: fs.readFileSync(path.resolve(__dirname, "..", "firestore.rules"), "utf8") },
  });
});
beforeEach(async () => {
  await testEnv.clearFirestore();
  await testEnv.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    await setDoc(doc(db, "events/ev1"), { isActive: true, companySlug: "acme" });
    await setDoc(doc(db, "events/stopped"), { isActive: false, companySlug: "acme" });
    await setDoc(doc(db, "events/repsOff"), { isActive: true, isPromoterActive: false, companySlug: "acme" });
    // Ended a minute ago, and the daily close has not run yet.
    await setDoc(doc(db, "events/midnight"), {
      isActive: true, companySlug: "acme", endDate: Timestamp.fromMillis(Date.now() - 24 * 3600_000 - 60_000),
    });
    await setDoc(inboxRef(db, "taken-capture"), { ...capture("rep1"), timestamp: Timestamp.now() });
    await setDoc(doc(db, "rep_app_config/android"), { offlineQueueEnabled: true });
    await setDoc(doc(db, "rep_app_config/ios"), { offlineQueueEnabled: true });
    await setDoc(doc(db, "rep_app_config/sign_in"), { chain: "x" });
  });
});
afterAll(() => testEnv.cleanup());

test("a rep writes their own capture for a running campaign", async () => {
  await assertSucceeds(setDoc(inboxRef(as("rep1")), capture("rep1")));
});

test("an anonymous rep only, and only as themselves", async () => {
  await assertFails(setDoc(inboxRef(as("rep2")), capture("rep1")));
  await assertFails(setDoc(inboxRef(testEnv.unauthenticatedContext().firestore()), capture("rep1")));
  await assertFails(setDoc(inboxRef(as("p", { role: "partner", companySlug: "acme", partnerAccess: "ops" })), capture("p")));
});

test("refused once the campaign stopped, is closed for reps, is unknown, or is another company's", async () => {
  const db = as("rep1");
  for (const extra of [{ campaignId: "stopped" }, { campaignId: "repsOff" }, { campaignId: "nope" }, { companySlug: "globex" }]) {
    await assertFails(setDoc(inboxRef(db), capture("rep1", extra)));
  }
});

test("accepted between midnight and the daily close: the claim refuses the gift itself", async () => {
  await assertSucceeds(setDoc(inboxRef(as("rep1")), capture("rep1", { campaignId: "midnight" })));
});

test("the arrival time is the server's, and only the known fields", async () => {
  const db = as("rep1");
  await assertFails(setDoc(inboxRef(db), capture("rep1", { timestamp: Timestamp.fromMillis(Date.now() - 60_000) })));
  await assertFails(setDoc(inboxRef(db), capture("rep1", { paid: {} })));
  await assertFails(setDoc(inboxRef(db), capture("rep1", { parts: 2 })));
  await assertFails(setDoc(inboxRef(db), capture("rep1", { customerPhone: "1".repeat(33) })));
  const { sha256: _, ...noHash } = capture("rep1");
  await assertFails(setDoc(inboxRef(db), noHash));
  await assertFails(setDoc(inboxRef(db, "short"), capture("rep1")));
});

test("nothing changes after that, not even by its own rep", async () => {
  const db = as("rep1");
  await assertFails(setDoc(inboxRef(db, "taken-capture"), capture("rep1")));
  await assertFails(updateDoc(inboxRef(db, "taken-capture"), { "paid.ev1": "r" }));
  await assertFails(deleteDoc(inboxRef(db, "taken-capture")));
});

test("read by its rep or an admin; an id that is not there can be asked for", async () => {
  await assertSucceeds(getDoc(inboxRef(as("rep1"), "taken-capture")));
  await assertSucceeds(getDoc(inboxRef(as("a", { role: "admin" }), "taken-capture")));
  await assertSucceeds(getDoc(inboxRef(as("rep1"), "not-there-yet")));
  await assertFails(getDoc(inboxRef(as("rep2"), "taken-capture")));
  await assertFails(getDoc(inboxRef(as("p", { role: "partner", companySlug: "acme", partnerAccess: "ops" }), "taken-capture")));
  await assertFails(getDocs(query(collection(as("rep1"), "receipt_inbox"), where("submittedByUid", "==", "rep1"))));
});

test("a rep finds their own receipts of one capture", async () => {
  const mine = query(collection(as("rep1"), "receipts_transactions"),
    where("submittedByUid", "==", "rep1"), where("capture_id", "==", C));
  await assertSucceeds(getDocs(mine));
  await assertFails(getDocs(query(collection(as("rep1"), "receipts_transactions"), where("capture_id", "==", C))));
});

test("the app's switch: reps read it, admins write it, the other settings stay closed", async () => {
  const rep = as("rep1");
  for (const phone of ["rep_app_config/android", "rep_app_config/ios"]) {
    await assertSucceeds(getDoc(doc(rep, phone)));
    await assertFails(setDoc(doc(rep, phone), { offlineQueueEnabled: false }));
    await assertSucceeds(setDoc(doc(as("a", { role: "admin" }), phone), { offlineQueueEnabled: false }));
  }
  await assertFails(getDoc(doc(rep, "rep_app_config/sign_in")));
});
