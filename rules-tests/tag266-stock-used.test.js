/**
 * TAG-266: events/{id}/stock_used/{branch} (gifts handed out and not yet taken
 * off the campaign). Read like the campaign, with the query the app uses;
 * written by the server only.
 */
const fs = require("fs");
const path = require("path");
const { assertFails, assertSucceeds, initializeTestEnvironment } = require("@firebase/rules-unit-testing");
const { doc, getDoc, setDoc, updateDoc, deleteDoc, collection, collectionGroup, getDocs, query, where } = require("firebase/firestore");

let testEnv;
const db = (uid, claims) => testEnv.authenticatedContext(uid, claims).firestore();
const admin = () => db("admin-1", { role: "admin", email: "ops@example.com" });
const partner = (slug = "acme", more = {}) => db("partner-1", { role: "partner", companySlug: slug, partnerAccess: "read", ...more });
const ops = (more = {}) => db("partner-ops", { role: "partner", companySlug: "acme", partnerAccess: "ops", ...more });
const anon = () => db("rep-1", { firebase: { sign_in_provider: "anonymous", identities: {} } });
const nobody = () => testEnv.unauthenticatedContext().firestore();
const waiting = (d, id) => getDocs(query(collection(d, `events/${id}/stock_used`), where("units", ">", 0)));

beforeAll(async () => {
  testEnv = await initializeTestEnvironment({
    projectId: "demo-tashil-gift",
    firestore: { rules: fs.readFileSync(path.resolve(__dirname, "..", "firestore.rules"), "utf8") },
  });
});
afterAll(async () => { await testEnv.cleanup(); });

const seed = (lock) => testEnv.withSecurityRulesDisabled(async (ctx) => {
  const d = ctx.firestore();
  for (const [id, isActive] of [["A", true], ["B", true], ["off", false]]) {
    await setDoc(doc(d, `events/${id}`), { companySlug: "acme", isActive, eventName: id });
    await setDoc(doc(d, `events/${id}/stock_used/b_1`), { eventId: id, bucket: "b_1", units: 2, used: { "g:cup#0": { n: 2 } } });
  }
  if (lock) await setDoc(doc(d, "rules_switches/ep_lock"), { on: true });
});

beforeEach(async () => { await testEnv.clearFirestore(); });

describe("TAG-266 stock_used rules", () => {
  test("a rep reads it on a running campaign only", async () => {
    await seed();
    expect((await assertSucceeds(waiting(anon(), "A"))).size).toBe(1);
    await assertFails(waiting(anon(), "off"));
    await assertFails(waiting(anon(), "missing"));
  });

  test("admin and the company's portals read it, another company and signed-out visitors do not", async () => {
    await seed();
    for (const ctx of [admin(), partner(), ops()]) {
      await assertSucceeds(waiting(ctx, "A"));
      await assertSucceeds(waiting(ctx, "off"));
    }
    for (const ctx of [partner("other-co"), nobody()]) {
      await assertFails(waiting(ctx, "A"));
      await assertFails(getDoc(doc(ctx, "events/A/stock_used/b_1")));
    }
  });

  test("a campaign user reads its own campaign only once the lock is on", async () => {
    await seed(true);
    const locked = ops({ lockedEventId: "A" });
    await assertSucceeds(waiting(locked, "A"));
    await assertFails(waiting(locked, "B"));
  });

  test("nobody writes it from a client, and it cannot be read across campaigns", async () => {
    await seed();
    for (const ctx of [admin(), partner(), ops(), anon(), nobody()]) {
      await assertFails(setDoc(doc(ctx, "events/A/stock_used/b_2"), { units: 1, used: {} }));
      await assertFails(updateDoc(doc(ctx, "events/A/stock_used/b_1"), { units: 0 }));
      await assertFails(deleteDoc(doc(ctx, "events/A/stock_used/b_1")));
    }
    await assertFails(getDocs(collectionGroup(anon(), "stock_used")));
  });
});
