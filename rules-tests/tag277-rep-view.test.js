/**
 * TAG-277: events/{id}/rep_view (the rep app's small copy of a campaign). Read
 * exactly like the campaign, one doc at a time as the app does; written by the
 * server only.
 */
const fs = require("fs");
const path = require("path");
const { assertFails, assertSucceeds, initializeTestEnvironment } = require("@firebase/rules-unit-testing");
const { doc, getDoc, setDoc, updateDoc, deleteDoc, collectionGroup, getDocs } = require("firebase/firestore");

let testEnv;
const db = (uid, claims) => testEnv.authenticatedContext(uid, claims).firestore();
const admin = () => db("admin-1", { role: "admin", email: "ops@example.com" });
const partner = (slug = "acme", more = {}) => db("partner-1", { role: "partner", companySlug: slug, partnerAccess: "read", ...more });
const ops = (more = {}) => db("partner-ops", { role: "partner", companySlug: "acme", partnerAccess: "ops", ...more });
const anon = () => db("rep-1", { firebase: { sign_in_provider: "anonymous", identities: {} } });
const nobody = () => testEnv.unauthenticatedContext().firestore();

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
    for (const v of ["base", "b_1"]) await setDoc(doc(d, `events/${id}/rep_view/${v}`), { schemaVersion: 1 });
  }
  if (lock) await setDoc(doc(d, "rules_switches/ep_lock"), { on: true });
});

beforeEach(async () => { await testEnv.clearFirestore(); });

/** The copy gives each person the answer the campaign itself gives. */
async function sameAsCampaign(d, id, allowed) {
  const check = allowed ? assertSucceeds : assertFails;
  for (const path of [`events/${id}`, `events/${id}/rep_view/base`, `events/${id}/rep_view/b_1`]) {
    await check(getDoc(doc(d, path)));
  }
}

describe("TAG-277 rep_view rules", () => {
  test("a rep reads it on a running campaign only", async () => {
    await seed();
    await sameAsCampaign(anon(), "A", true);
    await sameAsCampaign(anon(), "off", false);
    await assertFails(getDoc(doc(anon(), "events/missing/rep_view/base")));
    // A copy that is not there answers "no such document", not a refusal.
    expect((await assertSucceeds(getDoc(doc(anon(), "events/A/rep_view/b_9")))).exists()).toBe(false);
  });

  test("admin and the company's portals read it, another company and signed-out visitors do not", async () => {
    await seed();
    for (const ctx of [admin(), partner(), ops()]) {
      await sameAsCampaign(ctx, "A", true);
      await sameAsCampaign(ctx, "off", true);
    }
    for (const ctx of [partner("other-co"), nobody()]) await sameAsCampaign(ctx, "A", false);
  });

  test("a campaign user reads its own campaign only once the lock is on", async () => {
    await seed(true);
    const locked = ops({ lockedEventId: "A" });
    await sameAsCampaign(locked, "A", true);
    await sameAsCampaign(locked, "B", false);
  });

  test("nobody writes it from a client, and it cannot be read across campaigns", async () => {
    await seed();
    for (const ctx of [admin(), partner(), ops(), anon(), nobody()]) {
      await assertFails(setDoc(doc(ctx, "events/A/rep_view/b_2"), { rows: [] }));
      await assertFails(updateDoc(doc(ctx, "events/A/rep_view/base"), { isActive: true }));
      await assertFails(deleteDoc(doc(ctx, "events/A/rep_view/b_1")));
    }
    await assertFails(getDocs(collectionGroup(anon(), "rep_view")));
  });
});
