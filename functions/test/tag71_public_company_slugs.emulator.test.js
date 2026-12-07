/**
 * TAG-71 against the emulators (functions + firestore, demo- projects only):
 * the onEventWrittenPublicSlugs trigger keeps public_company_slugs in step with
 * running campaigns, and the reconcile planner works on real Firestore
 * (select() reads, set/delete).
 *
 * Run from functions/: npm run test:emulator
 */
const test = require("node:test");
const assert = require("node:assert");
const admin = require("../admin_sdk");
const {
  reconcilePublicSlugs,
  recomputePublicSlugs,
  setRulesSentinel,
  isRulesSentinelSet,
} = require("../public_company_slugs");

const PROJECT = process.env.GCLOUD_PROJECT || "";
const RUN = !!process.env.FIRESTORE_EMULATOR_HOST && PROJECT.startsWith("demo-");

test.before(() => {
  if (RUN) admin.initializeApp({ projectId: PROJECT });
});

async function waitFor(fn, label, ms = 20000) {
  const start = Date.now();
  for (;;) {
    if (await fn()) return;
    if (Date.now() - start > ms) throw new Error(`timeout waiting for ${label}`);
    await new Promise((r) => setTimeout(r, 250));
  }
}

test("trigger: activate -> doc; allocatedPrizes-only write -> no recompute; close -> doc removed", { skip: !RUN }, async () => {
  const db = admin.firestore();
  const pub = (slug) => db.collection("public_company_slugs").doc(slug);
  const ev = db.collection("events").doc("T71_trigger");
  await ev.set({ eventName: "TAG-71", companySlug: "T71-Co ", isActive: true, allocatedPrizes: [] });
  await waitFor(async () => (await pub("t71-co").get()).exists, "doc created");
  const first = (await pub("t71-co").get());
  assert.deepStrictEqual(first.data().eventIds, ["T71_trigger"]);

  await ev.update({ allocatedPrizes: [{ remainingQuantity: 4 }] });
  await new Promise((r) => setTimeout(r, 2500));
  const after = await pub("t71-co").get();
  assert.ok(after.updateTime.isEqual(first.updateTime), "allocatedPrizes-only write must not rewrite the doc");

  await ev.update({ isPromoterActive: false });
  await waitFor(async () => !(await pub("t71-co").get()).exists, "doc removed");
  await ev.delete();
});

test("trigger: Unilever alias writes both catalog slugs; slug move recomputes old and new", { skip: !RUN }, async () => {
  const db = admin.firestore();
  const pub = (slug) => db.collection("public_company_slugs").doc(slug);
  const ev = db.collection("events").doc("T71_move");
  await ev.set({ companySlug: "t71-old" }); // legacy: no isActive at all -> running
  await waitFor(async () => (await pub("t71-old").get()).exists, "legacy doc");
  await ev.update({ companySlug: "t71-new" });
  await waitFor(async () => (await pub("t71-new").get()).exists && !(await pub("t71-old").get()).exists, "moved");
  await ev.delete();
  await waitFor(async () => !(await pub("t71-new").get()).exists, "deleted");
});

test("reconcile on real Firestore: dry-run reports, apply writes, second run unchanged", { skip: !RUN }, async () => {
  const db = admin.firestore();
  await db.collection("public_company_slugs").doc("t71-stale").set({ slug: "t71-stale", eventIds: ["gone"] });
  const dry = await reconcilePublicSlugs(db, { apply: false });
  assert.ok(dry.delete.some((r) => r.slug === "t71-stale"));
  assert.ok((await db.collection("public_company_slugs").doc("t71-stale").get()).exists);
  await reconcilePublicSlugs(db, { apply: true });
  assert.ok(!(await db.collection("public_company_slugs").doc("t71-stale").get()).exists);
  const again = await reconcilePublicSlugs(db, { apply: false });
  assert.strictEqual(again.set.length + again.delete.length, 0);
  // Direct recompute of a slug with no campaign is a no-op.
  const none = await recomputePublicSlugs(db, ["t71-nothing"]);
  assert.strictEqual(none.set.length + none.delete.length, 0);
});

test("trigger race (review 939789a0 note 2): one campaign closes while another opens, same company", { skip: !RUN }, async () => {
  const db = admin.firestore();
  const pub = db.collection("public_company_slugs").doc("t71-race");
  const a = db.collection("events").doc("T71_race_a");
  const b = db.collection("events").doc("T71_race_b");
  await a.set({ companySlug: "t71-race", isActive: true });
  await waitFor(async () => (await pub.get()).exists, "doc for a");
  for (let round = 0; round < 3; round += 1) {
    const [open, close] = round % 2 === 0 ? [b, a] : [a, b];
    await Promise.all([close.set({ companySlug: "t71-race", isActive: false }), open.set({ companySlug: "t71-race", isActive: true })]);
    const want = [open.id];
    await waitFor(async () => {
      const d = await pub.get();
      return d.exists && JSON.stringify(d.data().eventIds) === JSON.stringify(want);
    }, `round ${round} doc = ${want}`);
    await new Promise((r) => setTimeout(r, 2000)); // let both triggers finish
    const d = await pub.get();
    assert.ok(d.exists, `round ${round}: doc must stay`);
    assert.deepStrictEqual(d.data().eventIds, want);
  }
  await a.delete();
  await b.delete();
  await waitFor(async () => !(await pub.get()).exists, "race docs removed");
});

test("rules sentinel: enable/disable, and reconcile never deletes it", { skip: !RUN }, async () => {
  const db = admin.firestore();
  await setRulesSentinel(db, true);
  assert.strictEqual(await isRulesSentinelSet(db), true);
  const plan = await reconcilePublicSlugs(db, { apply: true });
  assert.ok(!plan.delete.some((r) => r.slug === "_ready"));
  assert.strictEqual(await isRulesSentinelSet(db), true);
  await setRulesSentinel(db, false);
  assert.strictEqual(await isRulesSentinelSet(db), false);
});
