/**
 * TAG-270 against the Firestore emulator (demo- projects only): what needs
 * real transactions and a real count() query.
 *
 * Run from functions/: npm run test:emulator
 */
const test = require("node:test");
const assert = require("node:assert");
const admin = require("../admin_sdk");
const { actions, outcome } = require("./support/rep_access_fixture");
const throttle = require("../login_throttle");

const PROJECT = process.env.GCLOUD_PROJECT || "";
const RUN = !!process.env.FIRESTORE_EMULATOR_HOST && PROJECT.startsWith("demo-");

test.before(() => {
  if (RUN) admin.initializeApp({ projectId: PROJECT });
});

/** One chain and one branch of its own per test, so other files cannot collide. */
async function world(tag) {
  const db = admin.firestore();
  const chain = `t270-${tag}`;
  const id = `t270_${tag}_b1`;
  await db.collection("retail_chains").doc(chain).set({ name: "سلسلة", nameEn: `Chain ${tag}` });
  await db.collection("branches").doc(id).set({ retailChainId: chain, branchName: "سموحة", branchCode: "211" });
  for (const slug of ["acme", "beta"]) await db.collection("companies").doc(slug).set({ name: slug });
  await db.collection("events").doc(`t270_${tag}_e1`).set({
    isActive: true, companySlug: "acme", retailChainId: chain,
  });
  return { db, a: actions(db), chain, id };
}

test("parallel wrong codes never get more tries than the limits", { skip: !RUN }, async () => {
  const { a, id } = await world("par");
  const { code } = await a.create(id);
  const perPhone = await Promise.all(Array.from({ length: 12 }, () =>
    outcome(a.activate(id, "00000000", "t270-same", "60.0.0.1"))));
  assert.ok(perPhone.filter((x) => x === "wrong_code").length <= 5, String(perPhone));
  const perIp = [];
  for (let k = 0; k < 3; k++) {
    perIp.push(...await Promise.all(Array.from({ length: 12 }, (_, i) =>
      outcome(a.activate(id, "00000000", `t270-u${k}-${i}`, "60.0.0.2")))));
  }
  assert.ok(perIp.filter((x) => x === "wrong_code").length <= 20, String(perIp));
  assert.equal(await outcome(a.activate(id, code, "t270-late", "60.0.0.2")), "throttled");
  // The portals' own limit on the same address is untouched.
  await throttle.beginLoginAttempt({ db: admin.firestore(), identifier: "t270-portal", ip: "60.0.0.2" });
});

test("two 'new code' presses together leave one working code", { skip: !RUN }, async () => {
  const { a, id } = await world("two");
  const made = await Promise.all([a.create(id), a.create(id)]);
  const results = [];
  for (const [i, m] of made.entries()) {
    results.push(await outcome(a.activate(id, m.code, `t270-two-${i}`, `61.0.0.${i}`)));
  }
  assert.deepStrictEqual(results.sort(), ["ok", "wrong_code"]);
});

test("TAG-317: codes of two companies made together both work, each for its own", { skip: !RUN }, async () => {
  const { a, id } = await world("both");
  let n = 0;
  a.makeCode = () => (n++ < 2 ? "33333333" : `4444000${n}`);
  const made = await Promise.all([a.create(id), a.create(id, false, "beta")]);
  assert.notEqual(made[0].code, made[1].code);
  const got = [];
  for (const [i, m] of made.entries()) {
    got.push((await a.activate(id, m.code, `t270-both-${i}`, `65.0.0.${i}`)).company.slug);
  }
  assert.deepStrictEqual(got, ["acme", "beta"]);
});

test("two 'create missing' presses together make one code per branch", { skip: !RUN }, async () => {
  const { a, id, chain } = await world("miss");
  const press = () => a.admin({ action: "createMissing", chainId: chain });
  const codes = (await Promise.all([press(), press()])).flatMap((r) => r.codes);
  assert.equal(codes.length, 1);
  assert.equal(await outcome(a.activate(id, codes[0].code, "t270-miss", "62.0.0.1")), "ok");
});

test("phones of the last 30 days are counted by the server", { skip: !RUN }, async () => {
  const { a, id, chain } = await world("count");
  const { code } = await a.create(id);
  for (const n of [1, 2, 3]) await a.activate(id, code, `t270-c${n}`, `63.0.0.${n}`);
  assert.equal((await a.page(chain)).rows[0].phones, 3);
  a.now += 31 * 24 * 3600 * 1000;
  await a.status("t270-c1");
  assert.equal((await a.page(chain)).rows[0].phones, 1);
});

test("TAG-379, TAG-380: a code is shown again with its record; stopping all ends both", { skip: !RUN }, async () => {
  const { db, a, id, chain } = await world("show");
  const { code } = await a.create(id);
  assert.equal((await a.admin({ action: "show", branchId: id })).code, code);
  const views = await db.collection("rep_code_views").where("branchId", "==", id).get();
  assert.equal(views.size, 1);
  await a.activate(id, code, "t379-u", "65.0.0.1");
  assert.deepStrictEqual(await a.admin({ action: "disableAll", chainId: chain }), { stopped: 1, failed: 0 });
  assert.equal(await outcome(a.admin({ action: "show", branchId: id })), "not-found");
  assert.equal((await a.status("t379-u")).state, "revoked");
});

test("signing in changes neither the user nor the receipts", { skip: !RUN }, async () => {
  const { db, a, id } = await world("uid");
  const ref = db.collection("receipts_transactions").doc("T270_receipt");
  await ref.set({ submittedByUid: "t270-keep", status: "accepted", is_valid: true });
  const before = await ref.get();
  await a.activate(id, (await a.create(id)).code, "t270-keep", "64.0.0.1");
  await a.create(id, true);
  assert.equal((await a.status("t270-keep")).state, "revoked");
  assert.ok((await ref.get()).updateTime.isEqual(before.updateTime));
  await ref.delete();
});
