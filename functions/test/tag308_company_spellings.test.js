// TAG-308: the company's list of item name spellings, its switch per campaign,
// and the callable and script that write it.
const test = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const os = require("node:os");
const path = require("node:path");
const { fakeDb } = require("./support/fake_firestore");
const { spellingDocId, withSpellings, withCompanySpellings, spellingsOfLines, SPELLINGS, SPELLINGS_META } = require("../company_spellings");
const { companySpellingsHandler } = require("../company_spellings_admin");
const { copyPlan, options, run } = require("../scripts/company_spellings");
const { hydrateEventProductSets, writeProductSetVersion, compactRule, withReadingNames, ProductSetUnavailable } = require("../product_set");
const { evaluateClaimEligibility } = require("../campaign_eligibility");
const { dryRunCampaignEligibilityHandler } = require("../campaign_dry_run");
const { applyCampaignPrizeClaim } = require("../security_functions")._testing;

const KIT = { productName: "كيت كات مينتشرز 160جم", barcode: "6221000000011", companySlug: "77" };
const JOY = { productName: "جوي فادج البندق 6ق", barcode: "6221000000073", companySlug: "77" };
const KIT_READ = "كبت كاث منشر";
const rule = (over = {}) => ({
  id: "r1", ruleTitle: "عرض", triggerProduct: "الاصناف", conditionType: "by_spend", minSpend: 100, minQuantity: 1,
  selectedBarcodes: [KIT.barcode, JOY.barcode], selectedProductNames: [KIT.productName, JOY.productName],
  matchBrandWords: false, rewardType: "voucher", rewardValue: "50", rewardAmount: 50, linkedGifts: [{ giftId: "g1", giftName: "فاوتشر 50", quantity: 1 }], ...over,
});
const campaign = (over = {}) => ({
  companySlug: "77", eventName: "عرض 1", isActive: true, promotionalRules: [rule()], isAllBranches: true,
  allocatedPrizes: [{ giftId: "g1", giftName: "فاوتشر 50", allocatedQuantity: 5, remainingQuantity: 5 }], ...over,
});
const line = (name, over = {}) => ({ name, barcode: "", price: 120, quantity: 1, isTargetCompany: true, ...over });
const listed = (spelling, barcode, over = {}) => ({
  [`${SPELLINGS}/${spellingDocId("77", spelling)}`]: { companySlug: "77", spelling, barcode, active: true, ...over },
});
const receipt = (lines) => ({
  campaignId: "e1", companySlug: "77", receipt_number: "1/1/1", receipt_date: "2026-12-20", status: "accepted", is_valid: true,
  submittedByUid: "rep1", chances_earned: 1, remaining_chances: 1, target_company_total: 120, extracted_products: lines, timestamp: { toMillis: () => 0 },
});
const admin = { uid: "a1", token: { role: "admin", firebase: { sign_in_provider: "password" } } };
const ask = (db, data, auth = admin) => companySpellingsHandler(db, { auth, data: { companySlug: "77", ...data } });
const catalog = { "company_products/k": KIT, "company_products/j": JOY, "company_products_meta/77": { version: 1 } };
let versions = 1;
const setup = (docs = {}) => fakeDb({ ...catalog, "company_products_meta/77": { version: ++versions }, ...docs });
const reads = (db) => {
  const seen = [];
  const count = (refs) => { seen.push(...refs.map((r) => r.path).filter((p) => p.startsWith("company_product_spellings"))); };
  const getAll = db.getAll;
  db.getAll = async (...refs) => { count(refs); return getAll(...refs); };
  return seen;
};
const units = (event, lines) => {
  const v = evaluateClaimEligibility({ event, receipt: receipt(lines), nowMs: Date.UTC(2026, 11, 20, 12), system: false });
  return v.ok ? v.serverUnits : v.code;
};

test("one document for a spelling, whatever its hamza, spaces or case", () => {
  const ids = ["أحمد ة kit KAT", "احمد  ه Kit-kat", " إحمد ه kit kat "].map((s) => spellingDocId("77", s));
  assert.equal(new Set(ids).size, 1);
  assert.notEqual(spellingDocId("78", "kit"), spellingDocId("77", "kit"));
});

test("switch off or missing: the same event back and no read of the list", async () => {
  for (const companySpellings of [undefined, false, "true", 1]) {
    const db = setup(listed(KIT_READ, KIT.barcode));
    const seen = reads(db);
    const event = campaign({ companySpellings });
    assert.equal(await hydrateEventProductSets(db, "e1", event, [line(KIT_READ)]), event);
    assert.equal(await withCompanySpellings(db, event), event);
    assert.equal(seen.length, 0);
  }
});

test("a spelling in the list and the same spelling in the rule: one answer, inline and in a product set", async () => {
  const written = rule({ selectedBarcodes: [KIT.barcode, KIT.barcode, JOY.barcode], selectedProductNames: [KIT.productName, KIT_READ, JOY.productName] });
  const receipts = [
    [line(KIT_READ)], [line(KIT_READ, { price: 60 }), line(JOY.productName, { price: 60 })], [line(KIT_READ, { price: 90 })],
    [line("شيء تاني خالص")], [line(KIT_READ, { barcode: "6290000000001" })], [line(KIT.productName)], [],
  ];
  for (const setBacked of [false, true]) {
    const db = setup(listed(KIT_READ, KIT.barcode));
    const inRule = campaign({ promotionalRules: [written] });
    const inList = campaign({ companySpellings: true });
    if (setBacked) {
      for (const [id, e] of [["rule", inRule], ["list", inList]]) {
        db.bulkWriter = () => ({ onWriteError() {}, set: (r, d) => r.set(d), close: async () => {} });
        const { summaries } = await writeProductSetVersion(db, id, e.promotionalRules, { setVersion: `v${id}` });
        e.promotionalRules = e.promotionalRules.map((r) => compactRule(r, summaries[r.id]));
      }
    }
    const answers = [];
    for (const lines of receipts) {
      const a = units(await hydrateEventProductSets(db, "rule", inRule, lines), lines);
      const b = units(await hydrateEventProductSets(db, "list", inList, lines), lines);
      assert.deepEqual(b, a, JSON.stringify(lines));
      answers.push(typeof b);
    }
    assert.ok(answers.includes("string") && answers.some((t) => t !== "string"), "some counted and some did not");
  }
});

test("a copied campaign, spellings in both places: nothing changes", async () => {
  const both = campaign({
    companySpellings: true,
    promotionalRules: [rule({ selectedBarcodes: [KIT.barcode, KIT.barcode], selectedProductNames: [KIT.productName, KIT_READ] })],
  });
  const db = setup({ ...listed(KIT_READ, KIT.barcode), [`${SPELLINGS_META}/77`]: { version: 1 } });
  assert.deepEqual((await hydrateEventProductSets(db, "e1", both, [line(KIT_READ)])).promotionalRules, both.promotionalRules);
  assert.deepEqual((await withCompanySpellings(db, both)).promotionalRules, both.promotionalRules);
});

test("stopped spellings, another company and a rule without the item do not count", async () => {
  const db = setup({ ...listed(KIT_READ, KIT.barcode, { active: false }), ...listed("اسم غريب", "6221000000999") });
  const event = campaign({ companySpellings: true });
  assert.deepEqual(await spellingsOfLines(db, event, [line(KIT_READ)]), []);
  const out = await hydrateEventProductSets(db, "e1", event, [line("اسم غريب")]);
  assert.deepEqual(out.promotionalRules, event.promotionalRules);
  assert.deepEqual(await spellingsOfLines(setup(listed(KIT_READ, KIT.barcode)), campaign({ companySlug: "88" }), [line(KIT_READ)]), []);
});

test("the list cannot be read at the claim: a temporary refusal and no stock taken", async () => {
  const db = setup({ "events/e1": campaign({ companySpellings: true }), "receipts_transactions/r1": receipt([line(KIT_READ)]), ...listed(KIT_READ, KIT.barcode) });
  const claim = () => applyCampaignPrizeClaim(db, {
    eventId: "e1", receiptId: "r1", decrements: [{ prizeIdentifier: "g1", count: 1 }], receiptPatch: { game_played: true },
    actor: { anonymous: true, uid: "rep1" }, nowMs: Date.UTC(2026, 11, 20, 12),
  });
  const transaction = db.runTransaction;
  db.runTransaction = (fn) => transaction((tx) => fn({ ...tx, getAll: async () => { throw new Error("down"); } }));
  await assert.rejects(claim(), (e) => e.code === "failed-precondition" && e.details.reason === "campaign_product_set_unavailable");
  assert.equal(db.store.get("events/e1").allocatedPrizes[0].remainingQuantity, 5);
  assert.equal(db.store.get("receipts_transactions/r1").claimed_gifts, undefined);
  db.runTransaction = transaction;
  await claim();
  assert.equal(db.store.get("events/e1").allocatedPrizes[0].remainingQuantity, 4, "and once it answers, the gift is given");
  await assert.rejects(hydrateEventProductSets({ ...db, getAll: async () => { throw new Error("down"); } }, "e1", campaign({ companySpellings: true }), [line("x")]), ProductSetUnavailable);
});

test("dry run: 200 lines, and the switch of the saved campaign only", async () => {
  const lines = Array.from({ length: 199 }, (_, i) => line(`صنف رقم ${i}`, { price: 1, isTargetCompany: false }));
  const db = setup({ "events/e1": campaign({ companySpellings: true }), "events/e2": campaign(), ...listed(KIT_READ, KIT.barcode) });
  const seen = reads(db);
  const dry = (data) => dryRunCampaignEligibilityHandler(db, { auth: admin, data: { receipt: { receipt_date: "2026-12-20", extracted_products: [...lines, line(KIT_READ)] }, ...data } });
  assert.equal((await dry({ eventId: "e1" })).ok, true);
  assert.equal(seen.length, 200);
  assert.equal((await dry({ eventId: "e2" })).ok, false);
  assert.equal((await dry({ campaign: campaign(), contentEventId: "e1" })).ok, true);
  assert.equal((await dry({ campaign: campaign({ companySpellings: true }) })).ok, false);
});

test("the scan's rules: each spelling next to its barcode, read again only for a new version", async () => {
  const db = setup({ ...listed(KIT_READ, KIT.barcode), [`${SPELLINGS_META}/77`]: { version: 1 } });
  const event = campaign({ companySpellings: true });
  const [r] = (await withCompanySpellings(db, event)).promotionalRules;
  assert.deepEqual(r.selectedProductNames, [KIT.productName, JOY.productName, KIT_READ]);
  assert.deepEqual(r.selectedBarcodes, [KIT.barcode, JOY.barcode, KIT.barcode]);
  assert.deepEqual(event.promotionalRules[0].selectedProductNames, [KIT.productName, JOY.productName], "the stored campaign is untouched");
  db.store.get(`${SPELLINGS}/${spellingDocId("77", KIT_READ)}`).active = false;
  assert.equal((await withCompanySpellings(db, event)).promotionalRules[0].selectedProductNames.length, 3);
  db.store.get(`${SPELLINGS_META}/77`).version = 2;
  assert.equal((await withCompanySpellings(db, event)).promotionalRules[0].selectedProductNames.length, 2);
  assert.equal(withSpellings([{}], [{ spelling: "س", barcode: "1" }])[0].selectedProductNames, undefined);
});

test("reading names of a product set: one per item, only up to 300 items and with the switch on", async () => {
  const save = async (r) => {
    const db = setup();
    db.bulkWriter = () => ({ onWriteError() {}, set: (ref, d) => ref.set(d), close: async () => {} });
    const { summaries } = await writeProductSetVersion(db, "e1", [r], { setVersion: "v1" });
    return { db, event: campaign({ companySpellings: true, promotionalRules: [compactRule(r, summaries.r1)] }) };
  };
  const { db, event } = await save(rule({ selectedBarcodes: ["1", "2", "2", "3"], selectedProductNames: ["أ", "ب", "ب غلط", "15225"] }));
  assert.deepEqual((await withReadingNames(db, "e1", event)).promotionalRules[0].productSetReadingNames, ["أ", "ب"]);
  const off = { ...event, companySpellings: false };
  assert.equal(await withReadingNames(db, "e1", off), off);
  const many = Array.from({ length: 301 }, (_, i) => i + 1);
  const big = await save(rule({ selectedBarcodes: many.map(String), selectedProductNames: many.map((i) => `صنف ${i}`) }));
  assert.equal((await withReadingNames(big.db, "e1", big.event)).promotionalRules[0].productSetReadingNames, undefined);
});

test("adding: the campaigns it reaches are named first, then one document", async () => {
  const db = setup({
    "events/e1": campaign({ companySpellings: true }), "events/e2": campaign({ eventName: "مقفول" }),
    "events/e3": campaign({ eventName: "واقفة", companySpellings: true, isActive: false }),
    "events/e4": campaign({ eventName: "من غير الصنف", companySpellings: true, promotionalRules: [rule({ selectedBarcodes: [JOY.barcode], selectedProductNames: [JOY.productName] })] }),
  });
  const add = { action: "add", barcode: KIT.barcode, spelling: `  ${KIT_READ} `, campaignId: "e1" };
  assert.deepEqual(await ask(db, add), { needsConfirm: true, campaigns: ["عرض 1"] });
  assert.equal([...db.store.keys()].some((k) => k.startsWith(SPELLINGS)), false);
  assert.deepEqual(await ask(db, { ...add, confirm: true }), { ok: true, changed: true });
  const doc = db.store.get(`${SPELLINGS}/${spellingDocId("77", KIT_READ)}`);
  assert.deepEqual([doc.spelling, doc.barcode, doc.active, doc.addedBy, doc.campaignId], [KIT_READ, KIT.barcode, true, "a1", "e1"]);
  assert.equal(db.store.get(`${SPELLINGS_META}/77`).version, 1);
  assert.deepEqual(await ask(db, { ...add, confirm: true }), { ok: true, changed: false });
  assert.deepEqual(await ask(db, { action: "list", barcode: KIT.barcode }), { spellings: [{ spelling: KIT_READ, active: true }] });
  // Stopped, and back.
  await ask(db, { action: "setActive", active: false, barcode: KIT.barcode, spelling: KIT_READ });
  const stopped = await hydrateEventProductSets(db, "e1", campaign({ companySpellings: true }), [line(KIT_READ)]);
  assert.equal(typeof units(stopped, [line(KIT_READ)]), "string", "refused");
  assert.deepEqual((await ask(db, { action: "list", barcode: KIT.barcode })).spellings, [{ spelling: KIT_READ, active: false }]);
  assert.equal((await ask(db, { action: "setActive", active: true, barcode: KIT.barcode, spelling: KIT_READ })).needsConfirm, true);
  await ask(db, { action: "setActive", active: true, confirm: true, barcode: KIT.barcode, spelling: KIT_READ });
  assert.equal(db.store.get(`${SPELLINGS_META}/77`).version, 3);
});

test("a spelling that belongs to another item is refused, also when two are added at once", async () => {
  const db = setup({ "events/e1": campaign({ companySpellings: true, promotionalRules: [rule({ selectedBarcodes: [KIT.barcode, JOY.barcode], selectedProductNames: [KIT.productName, "جوى مكتوبه"] })] }) });
  const add = (barcode, spelling) => ask(db, { action: "add", barcode, spelling, confirm: true });
  const because = (reason) => (e) => e.details && e.details.reason === reason;
  await assert.rejects(add(KIT.barcode, JOY.productName), because("other_item"));
  await assert.rejects(add(KIT.barcode, "جوي مكتوبة"), because("other_item"));
  await assert.rejects(add(KIT.barcode, KIT.productName), because("own_name"));
  await assert.rejects(add(KIT.barcode, "15225"), because("not_a_name"));
  await assert.rejects(add("999", KIT_READ), because("no_item"));
  const both = await Promise.allSettled([add(KIT.barcode, KIT_READ), add(JOY.barcode, KIT_READ)]);
  // The fake database does not queue transactions; the id is what keeps it to one.
  assert.equal([...db.store.keys()].filter((k) => k.startsWith(SPELLINGS)).length, 1);
  assert.equal(both.filter((r) => r.status === "fulfilled").length, 1);
  await assert.rejects(add(JOY.barcode, KIT_READ), because("other_item"));
});

test("admins only", async () => {
  for (const auth of [null, { uid: "r", token: { firebase: { sign_in_provider: "anonymous" } } }, { uid: "p", token: { role: "partner" } }, { uid: "m", token: { role: "marketing" } }]) {
    await assert.rejects(ask(setup(), { action: "list", barcode: "1" }, auth), (e) => e.code === "permission-denied");
  }
});

test("the copy script: a plan first, a backup, the switch, and back", async () => {
  const event = campaign({ promotionalRules: [
    rule({ selectedBarcodes: [KIT.barcode, KIT.barcode, KIT.barcode, JOY.barcode, JOY.barcode], selectedProductNames: ["كيت كات", KIT_READ, "15225", JOY.productName, KIT_READ] }),
    { id: "r2", productSetVersion: "v1" }, { id: "r3", selectedBarcodes: ["1"], selectedProductNames: ["أ", "ب"] },
  ] });
  const plan = copyPlan(event, [KIT, JOY], new Map());
  assert.deepEqual([...plan.add.values()], [{ spelling: KIT_READ, barcode: KIT.barcode }]);
  assert.deepEqual(plan.skipped.map((s) => s.reason), ["other_item", "names stored without their barcode", "names and barcodes do not line up"]);

  const db = setup({ "events/e1": event });
  const before = JSON.stringify([...db.store]);
  assert.equal((await run(db, { campaign: "e1" })).written, false);
  assert.equal(JSON.stringify([...db.store]), before);
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), "spellings-"));
  const backup = path.join(dir, "b.json");
  assert.equal((await run(db, { campaign: "e1", apply: true, backup })).written, true);
  assert.deepEqual(db.store.get("events/e1").promotionalRules, event.promotionalRules, "the rule keeps its spellings");
  const again = await run(db, { campaign: "e1" });
  assert.deepEqual([again.add.length, again.already], [0, 1]);
  await run(db, { campaign: "e1", on: true });
  assert.equal(db.store.get("events/e1").companySpellings, true);
  await run(db, { campaign: "e1", off: true });
  assert.ok(!db.store.get("events/e1").companySpellings);
  await run(db, { undo: backup, apply: true });
  assert.equal([...db.store.keys()].some((k) => k.startsWith(`${SPELLINGS}/`)), false);
  fs.rmSync(dir, { recursive: true });

  const line_ = (...a) => options(["--campaign", "e1", ...a]);
  assert.throws(() => line_("--project", "tashil-gift", "--on"), /approved-by/);
  assert.throws(() => line_("--project", "practice-firebase-72df1"), /not allowed/);
  assert.throws(() => line_("--project", "tashil-gift-dev", "--apply"), /backup/);
  assert.equal(line_("--project", "tashil-gift").apply, false);
});
