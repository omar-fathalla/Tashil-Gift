/**
 * TAG-101: saveCampaignProductSet (write / prune), saveCampaignEdit's
 * product-set checks, and resolveReceiptProductSets bounds, on the
 * in-memory Firestore of test/support/product_set_fake.js.
 */
const test = require("node:test");
const assert = require("node:assert/strict");
const ps = require("../product_set");
const { saveCampaignProductSetHandler, resolveReceiptProductSetsHandler, _testing } = require("../product_set_callables");
const { saveCampaignEditHandler } = require("../campaign_edit_save");
const { fakeDb, convertEvent, VERSION } = require("./support/product_set_fake");

const admin = { uid: "a1", token: { role: "admin", firebase: { sign_in_provider: "password" } } };
const anon = { uid: "u1", token: { firebase: { sign_in_provider: "anonymous" } } };
const partner = (slug) => ({ uid: "p1", token: { role: "partner", companySlug: slug, firebase: { sign_in_provider: "password" } } });
const caps = { productSets: ps.PRODUCT_SET_CAPABILITY };
const APP = { appId: "x" };

const RULES = [
  { id: "r1", ruleTitle: "200", conditionType: "by_spend", minSpend: 200, selectedBarcodes: ["6221155000001", "6221155000002"], selectedProductNames: ["دوف صابون 135 جم"] },
  { id: "r2", ruleTitle: "400", conditionType: "by_spend", minSpend: 400, selectedBarcodes: ["6221155000001", "6221155000002"], selectedProductNames: ["دوف صابون 135 جم"] },
];

async function seed(extra = {}) {
  const db = fakeDb();
  await db.collection("events").doc("e1").set(Object.assign({ eventName: "x", companySlug: "unilever", isActive: true, promotionalRules: RULES }, extra));
  return db;
}
const stored = async (db) => (await db.collection("events").doc("e1").get()).data();

test("saveCampaignProductSet: admins only, current clients only", async () => {
  const db = await seed();
  await assert.rejects(saveCampaignProductSetHandler(db, { auth: anon, data: { eventId: "e1", rules: RULES, clientCapabilities: caps } }), (e) => e.code === "permission-denied");
  await assert.rejects(saveCampaignProductSetHandler(db, { auth: partner("unilever"), data: { eventId: "e1", rules: RULES, clientCapabilities: caps } }), (e) => e.code === "permission-denied");
  await assert.rejects(saveCampaignProductSetHandler(db, { auth: admin, data: { eventId: "e1", rules: RULES } }), (e) => e.code === "failed-precondition");
});

test("saveCampaignProductSet: writes a complete version, returns the summaries, leaves the campaign doc alone", async () => {
  const db = await seed();
  const before = await stored(db);
  const res = await saveCampaignProductSetHandler(db, { auth: admin, data: { eventId: "e1", rules: RULES, clientCapabilities: caps } });
  assert.ok(ps.validSetVersion(res.productSetVersion));
  assert.deepEqual(Object.keys(res.rules).sort(), ["r1", "r2"]);
  assert.equal(res.rules.r1.productSetBarcodeCount, 2);
  assert.deepEqual(res.rules.r1.productSetBrandHints, ["دوف"]);
  const meta = await ps.readMeta(db, "e1", res.productSetVersion);
  assert.equal(meta.complete, true);
  assert.deepEqual(meta.rules, res.rules);
  assert.deepEqual(await stored(db), before);
  // Shared docs: one barcode doc per barcode, both rule ids on it.
  const doc = (await db.collection("events").doc("e1").collection("products").doc(`${res.productSetVersion}_6221155000001`).get()).data();
  assert.deepEqual(doc.ruleIds, ["r1", "r2"]);
});

test("saveCampaignProductSet: bounded input", () => {
  assert.throws(() => _testing.cleanRules([]), /غير صالحة/);
  assert.throws(() => _testing.cleanRules([{ id: "a" }, { id: "a" }]), /مختلف/);
  assert.throws(() => _testing.cleanRules([{ id: "a", selectedBarcodes: ["x".repeat(301)] }]), /أطول/);
});

async function editWith(db, rules, data = {}) {
  return saveCampaignEditHandler(db, { auth: admin, data: Object.assign({ eventId: "e1", fields: { promotionalRules: rules }, clientCapabilities: caps }, data) });
}

async function convertedCampaign() {
  const db = await seed();
  const res = await saveCampaignProductSetHandler(db, { auth: admin, data: { eventId: "e1", rules: RULES, clientCapabilities: caps } });
  const rules = RULES.map((r) => {
    const out = Object.assign({}, r, res.rules[r.id], { productSetVersion: res.productSetVersion });
    delete out.selectedBarcodes;
    delete out.selectedProductNames;
    return out;
  });
  await editWith(db, rules);
  return { db, res, rules };
}

test("saveCampaignEdit: stores the summary from the meta, strips lists, sets the marker", async () => {
  const { db, res } = await convertedCampaign();
  const ev = await stored(db);
  assert.deepEqual(ev.productSetRuleIds, ["r1", "r2"]);
  for (const r of ev.promotionalRules) {
    assert.equal(r.productSetVersion, res.productSetVersion);
    assert.equal(r.selectedBarcodes, undefined);
    assert.equal(r.productSetDigest, res.rules[r.id].productSetDigest);
  }
});

test("saveCampaignEdit: an old editor (no capability) cannot save a product-set campaign", async () => {
  const { db } = await convertedCampaign();
  await assert.rejects(saveCampaignEditHandler(db, { auth: admin, data: { eventId: "e1", fields: { eventName: "y" } } }),
    (e) => e.code === "failed-precondition" && /قديمة/.test(e.message));
});

test("saveCampaignEdit: a product-set rule coming back without version and lists is refused", async () => {
  const { db, rules } = await convertedCampaign();
  const erased = rules.map((r) => ({ id: r.id, ruleTitle: r.ruleTitle, conditionType: r.conditionType, minSpend: r.minSpend }));
  await assert.rejects(editWith(db, erased), (e) => e.code === "failed-precondition" && /كل منتجات الشركة/.test(e.message));
});

test("saveCampaignEdit: both shapes, mixed campaign, missing / foreign meta are refused", async () => {
  const { db, rules } = await convertedCampaign();
  await assert.rejects(editWith(db, [Object.assign({}, rules[0], { selectedBarcodes: ["1"] }), rules[1]]), /مرتين/);
  await assert.rejects(editWith(db, [rules[0], Object.assign({}, RULES[1])]), /بنفس الطريقة/);
  await assert.rejects(editWith(db, [Object.assign({}, rules[0], { productSetVersion: "psnometa000001" })]), /meta_missing/);
  await assert.rejects(editWith(db, [Object.assign({}, rules[0], { productSetDigest: "x" })]), /meta_hash/);
  await assert.rejects(editWith(db, [Object.assign({}, rules[0], { productSetVersion: "../x" })]), (e) => e.code === "invalid-argument");
});

test("saveCampaignEdit: inline campaigns are untouched (zero diff)", async () => {
  const db = await seed();
  await saveCampaignEditHandler(db, { auth: admin, data: { eventId: "e1", fields: { promotionalRules: RULES } } });
  const ev = await stored(db);
  assert.deepEqual(ev.promotionalRules, RULES);
  assert.equal(ev.productSetRuleIds, undefined);
});

test("prune: only after the campaign points at a complete version; keeps one backup", async () => {
  const { db, res } = await convertedCampaign();
  // An older, complete version and an older, abandoned one.
  for (const [v, at, complete] of [["psold000000001", 1, true], ["psold000000002", 2, true], ["psold000000003", 3, false]]) {
    const { docs } = ps.buildProductSetDocs(RULES, v);
    const meta = ps.buildMeta(RULES, v, { docCount: docs.size, createdAtMs: at });
    await ps.persistProductSet(db, "e1", docs, { meta: Object.assign(meta, { complete }) });
  }
  const now = Date.now() + ps.PRUNE_GRACE_MS + 1000;
  const out = await saveCampaignProductSetHandler(db, { auth: admin, data: { eventId: "e1", mode: "prune", clientCapabilities: caps } }, now);
  // psold3 is the newest unreferenced but incomplete: psold2 is the backup.
  assert.deepEqual(out.pruned.sort(), ["psold000000001", "psold000000003"]);
  assert.ok(await ps.readMeta(db, "e1", res.productSetVersion));
  assert.ok(await ps.readMeta(db, "e1", "psold000000002"));
  assert.equal(await ps.readMeta(db, "e1", "psold000000001"), null);
  const left = await db.collection("events").doc("e1").collection("products").where("setVersion", "==", "psold000000001").get();
  assert.equal(left.size, 0);
});

test("prune: nothing when the campaign still has no product-set rule", async () => {
  const db = await seed();
  const out = await saveCampaignProductSetHandler(db, { auth: admin, data: { eventId: "e1", mode: "prune", clientCapabilities: caps } });
  assert.deepEqual(out.pruned, []);
});

test("resolveReceiptProductSets: App Check, sign-in, active campaign, own company, line bounds", async () => {
  const { db } = await convertedCampaign();
  const call = (auth, data, app = APP) => resolveReceiptProductSetsHandler(db, { auth, app, data: Object.assign({ eventId: "e1" }, data) });
  await assert.rejects(call(anon, { lines: [] }, null), /App Check/);
  await assert.rejects(call(null, { lines: [] }), (e) => e.code === "unauthenticated");
  await assert.rejects(call(partner("nestle"), { lines: [] }), (e) => e.code === "permission-denied");
  await assert.rejects(call(anon, { lines: Array.from({ length: 201 }, () => ({ name: "x" })) }), /200/);
  await assert.rejects(call(anon, { lines: [{ name: "x".repeat(301) }] }), /أطول/);
  const ev = await stored(db);
  await db.collection("events").doc("e1").set(Object.assign(ev, { isActive: false }));
  await assert.rejects(call(anon, { lines: [] }), (e) => e.code === "failed-precondition");
  // Staff may still look at an inactive campaign.
  assert.equal((await call(admin, { lines: [] })).productSets, true);
});

test("resolveReceiptProductSets: membership of the lines sent, nothing else", async () => {
  const { db } = await convertedCampaign();
  const res = await resolveReceiptProductSetsHandler(db, { auth: anon, app: APP, data: { eventId: "e1", lines: [
    { name: "دوف صابون 135 جم", barcode: "" },
    { name: "حاجة", barcode: "622115500000" },
    { name: "برّه", barcode: "1111111111111" },
  ] } });
  assert.equal(res.productSets, true);
  assert.deepEqual(res.lines.map((l) => [l.index, l.rules.map((r) => `${r.ruleId}:${r.barcode ? "b" : ""}${r.name ? "n" : ""}`)]), [
    [0, ["r1:n", "r2:n"]],
    [1, ["r1:b", "r2:b"]],
  ]);
  const text = JSON.stringify(res);
  assert.ok(!text.includes("6221155000001") && !text.includes("6221155000002"), "no set barcode is returned");
});

test("resolveReceiptProductSets: inline campaign answers productSets:false and reads no set", async () => {
  const db = await seed();
  const res = await resolveReceiptProductSetsHandler(db, { auth: anon, app: APP, data: { eventId: "e1", lines: [{ name: "x" }] } });
  assert.deepEqual(res, { productSets: false, lines: [] });
});

test("the fake marker VERSION is a valid version id", () => assert.ok(ps.validSetVersion(VERSION)));
test("convertEvent helper keeps summary + marker", async () => {
  const db = fakeDb();
  const ev = await convertEvent(db, "z", { promotionalRules: RULES });
  assert.deepEqual(ev.productSetRuleIds, ["r1", "r2"]);
});
