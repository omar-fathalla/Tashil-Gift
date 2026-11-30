/**
 * TAG-101: a campaign whose rules moved to product sets gives the SAME claim
 * result as the inline campaign, on every eligibility fixture we have, for
 * the three rule readers of the claim (evaluateClaimEligibility, the
 * consuming ladder rounds, the exclusive unit cap), in both ladder modes.
 * The product-set event is hydrated by hydrateEventProductSets() from an
 * in-memory Firestore (test/support/product_set_fake.js), so the candidate
 * lookup, the meta check and the summary readers are all exercised.
 *
 * Also: fail-closed cases (_meta missing / incomplete / other version /
 * other hash or digest, scope erased, both shapes), prefix in both
 * directions, prune / version selection, and the summary semantics.
 */
const test = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const ps = require("../product_set");
const { evaluateClaimEligibility } = require("../campaign_eligibility");
const { roundsFromRules, poolKey } = require("../consuming_spend_ladder");
const { exclusiveLadderUnits } = require("../exclusive_spend_ladder");
const { fakeDb, convertEvent, VERSION } = require("./support/product_set_fake");

const FIX = path.join(__dirname, "..", "..", "test", "fixtures");
const load = (name) => JSON.parse(fs.readFileSync(path.join(FIX, name), "utf8"));
const NOW = Date.UTC(2026, 10, 28, 10, 0, 0);

function ladder(rules, barcodes) {
  return rules.map((r) => Object.assign({}, r, {
    selectedBarcodes: r.selectedBarcodes === "$ladder" ? barcodes : r.selectedBarcodes,
  }));
}

/** Lines made from a rule's own lists: exact, prefix both ways, name-only, outsiders. */
function linesFromRules(rules) {
  const lines = [];
  for (const r of rules) {
    const codes = (r.selectedBarcodes || []).filter(Boolean);
    const names = (r.selectedProductNames || []).filter(Boolean);
    if (codes[0]) lines.push({ name: names[0] || "صنف", barcode: codes[0], price: 90, quantity: 2, isTargetCompany: true });
    if (codes[1] && codes[1].length >= 13) lines.push({ name: "أقصر برقم", barcode: codes[1].slice(0, -1), price: 70, quantity: 1 });
    if (codes[2] && codes[2].length >= 12) lines.push({ name: "أطول برقم", barcode: `${codes[2]}7`, price: 55, quantity: 1, isTargetCompany: true });
    if (names[3]) lines.push({ name: `  ${names[3]}!! `, barcode: "", price: 120, quantity: 1 });
    if (names[4]) lines.push({ name: names[4], barcode: "9990000000001", price: 40, quantity: 3, isTargetCompany: true });
  }
  lines.push({ name: "شامبو برّه العرض", barcode: "1234567890123", price: 60, quantity: 1, isTargetCompany: true });
  lines.push({ name: "نسكافيه 3 في 1", barcode: "", price: 30, quantity: 2, isTargetCompany: true });
  return lines;
}

function cases() {
  const out = [];
  for (const c of load("eligibility_parity.json").cases) {
    out.push({ name: `parity: ${c.name}`, event: c.event, lines: c.receipt });
  }
  const t85 = load("tag85_unilever_rule_scope.json");
  const r85 = ladder(t85.rules, t85.ladderBarcodes);
  out.push({ name: "tag85 unilever receipt", event: { maxChancesPerReceipt: t85.maxChancesPerReceipt, promotionalRules: r85 },
    lines: t85.receipt.products, targetCompanyTotal: t85.receipt.targetCompanyTotal });
  out.push({ name: "tag85 rules, lines from the set", event: { promotionalRules: r85 }, lines: linesFromRules(r85) });
  const t87 = load("tag87_unilever_rules.json");
  const r87 = ladder(t87.rules, t87.ladderBarcodes);
  out.push({ name: "tag87 rules, tag85 receipt", event: { promotionalRules: r87 }, lines: t85.receipt.products });
  const t67 = load("tag67_knorr_unilever_receipts.json");
  for (const brand of ["knorr", "unilever"]) {
    for (const [num, receipt] of Object.entries(t67.receipts)) {
      out.push({ name: `tag67 ${brand} x ${num}`, event: Object.assign({}, t67[brand].meta, { promotionalRules: t67[brand].rules }), lines: receipt.products });
    }
  }
  const cadbury = load("cadbury_oreo_dairymilk_rules.json");
  out.push({ name: "cadbury/oreo names+barcodes", event: { promotionalRules: cadbury }, lines: linesFromRules(cadbury) });
  const galaxy = load("galaxy_rules_20261029.json");
  out.push({ name: "galaxy names+barcodes", event: { promotionalRules: galaxy }, lines: linesFromRules(galaxy) });
  return out;
}

const strip = (key, value) => (["selectedBarcodes", "selectedProductNames", "selectedProductIds"].includes(key) ||
  key.startsWith("productSet") || key === "hasItemScope" ? undefined : value);

function outcome(event, receipt) {
  const v = evaluateClaimEligibility({ event, receipt, nowMs: NOW });
  const rounds = roundsFromRules(event.promotionalRules || [], receipt.extracted_products, event.allowMultipleChances === true);
  return {
    eligibility: { ok: v.ok, code: v.code || null, serverUnits: v.serverUnits == null ? null : v.serverUnits },
    exclusiveUnits: exclusiveLadderUnits(event, receipt),
    consuming: JSON.parse(JSON.stringify(rounds, strip)),
  };
}

let seq = 0;
for (const c of cases()) {
  for (const mode of ["exclusive", "consuming"]) {
    for (const allow of [false, true]) {
      test(`inline == product set: ${c.name} [${mode}, multipliers ${allow}]`, async () => {
        const base = Object.assign({ isActive: true, maxChancesPerReceipt: 0 }, c.event,
          { spendLadderMode: mode, allowMultipleChances: allow });
        const receipt = { extracted_products: c.lines, receipt_date: "2026-11-28", timestamp: NOW,
          target_company_total: c.targetCompanyTotal };
        const db = fakeDb();
        const eventId = `ev${seq++}`;
        const stored = await convertEvent(db, eventId, base);
        assert.ok(stored.promotionalRules.some(ps.isProductSetRule), "fixture has listed rules");
        assert.ok(stored.promotionalRules.every((r) => !ps.isProductSetRule(r) || !ps.hasInlineLists(r)));
        const { event: hydrated, stats } = await db.runTransaction((tx) =>
          ps.hydrateEventProductSets(db, eventId, stored, c.lines, { tx }));
        assert.ok(db.lastTx.txReads >= 1, "meta and candidates are transaction reads");
        assert.ok(stats.queries <= 2 * Math.ceil((c.lines.length * 2) / 30) + 2, `queries ${stats.queries}`);
        assert.deepEqual(outcome(hydrated, receipt), outcome(base, receipt));
      });
    }
  }
}

test("hydration reads only the receipt's candidates, never the whole set", async () => {
  const t85 = load("tag85_unilever_rule_scope.json");
  const rules = ladder(t85.rules, t85.ladderBarcodes);
  const db = fakeDb();
  const stored = await convertEvent(db, "big", { promotionalRules: rules });
  db.store.reads.length = 0;
  const { event } = await ps.hydrateEventProductSets(db, "big", stored, t85.receipt.products);
  const loaded = event.promotionalRules.reduce((n, r) => n + (r.selectedBarcodes || []).length, 0);
  assert.ok(loaded <= t85.receipt.products.length * 2 * rules.length, `loaded ${loaded}`);
  assert.equal(db.store.reads.filter((r) => r.kind === "doc").length, 1, "one meta read for one version");
});

test("a campaign without product sets is returned unchanged (zero diff) and reads nothing", async () => {
  const db = fakeDb();
  const event = { promotionalRules: [{ id: "r1", selectedBarcodes: ["1"], minSpend: 10 }] };
  const res = await ps.hydrateEventProductSets(db, "x", event, [{ barcode: "1" }]);
  assert.equal(res.event, event);
  assert.equal(db.store.reads.length, 0);
});

async function converted() {
  const db = fakeDb();
  const rules = [{ id: "r1", conditionType: "by_spend", minSpend: 100, selectedBarcodes: ["6221155000001", "6221155000002"], selectedProductNames: ["دوف صابون"] }];
  const stored = await convertEvent(db, "e1", { promotionalRules: rules });
  return { db, stored, col: db.collection("events").doc("e1").collection("products") };
}

const rejects = (p, reason) => assert.rejects(p, (e) => e instanceof ps.ProductSetUnavailable && e.reason === reason);

test("fail closed: _meta missing", async () => {
  const { db, stored, col } = await converted();
  await col.doc(ps.metaDocId(VERSION)).delete();
  await rejects(ps.hydrateEventProductSets(db, "e1", stored, [{ barcode: "6221155000001" }]), "meta_missing");
});

test("fail closed: _meta incomplete", async () => {
  const { db, stored, col } = await converted();
  const meta = (await col.doc(ps.metaDocId(VERSION)).get()).data();
  await col.doc(ps.metaDocId(VERSION)).set(Object.assign(meta, { complete: false }));
  await rejects(ps.hydrateEventProductSets(db, "e1", stored, []), "meta_incomplete");
});

test("fail closed: _meta of another version", async () => {
  const { db, stored, col } = await converted();
  const meta = (await col.doc(ps.metaDocId(VERSION)).get()).data();
  await col.doc(ps.metaDocId(VERSION)).set(Object.assign(meta, { setVersion: "psother0000001" }));
  await rejects(ps.hydrateEventProductSets(db, "e1", stored, []), "meta_version");
});

test("fail closed: hash or digest differ from the rule", async () => {
  const { db, stored } = await converted();
  const badHash = Object.assign({}, stored, { promotionalRules: [Object.assign({}, stored.promotionalRules[0], { productSetHash: "x" })] });
  await rejects(ps.hydrateEventProductSets(db, "e1", badHash, []), "meta_hash");
  const badDigest = Object.assign({}, stored, { promotionalRules: [Object.assign({}, stored.promotionalRules[0], { productSetDigest: "x" })] });
  await rejects(ps.hydrateEventProductSets(db, "e1", badDigest, []), "meta_hash");
  const otherRule = Object.assign({}, stored, { promotionalRules: [Object.assign({}, stored.promotionalRules[0], { id: "r9" })] });
  await rejects(ps.hydrateEventProductSets(db, "e1", otherRule, []), "meta_rule_missing");
});

test("fail closed: an old editor erased the rule's set (marker, no version, no lists)", async () => {
  const { db, stored } = await converted();
  const erased = Object.assign({}, stored, { promotionalRules: [{ id: "r1", conditionType: "by_spend", minSpend: 100 }] });
  await rejects(ps.hydrateEventProductSets(db, "e1", erased, []), "scope_erased");
});

test("fail closed: a rule with both shapes", async () => {
  const { db, stored } = await converted();
  const both = Object.assign({}, stored, { promotionalRules: [Object.assign({}, stored.promotionalRules[0], { selectedBarcodes: ["1"] })] });
  await rejects(ps.hydrateEventProductSets(db, "e1", both, []), "mixed_shape");
});

test("a claim on the previous version still reads it while the next one is written", async () => {
  const { db, stored } = await converted();
  // A second version is written for the same campaign (not yet on the campaign doc).
  const next = [{ id: "r1", selectedBarcodes: ["6221155000003"], selectedProductNames: [] }];
  const v2 = "pstest00000002";
  const { docs } = ps.buildProductSetDocs(next, v2);
  await ps.persistProductSet(db, "e1", docs, { meta: ps.buildMeta(next, v2, { docCount: docs.size, createdAtMs: 2 }) });
  const { event } = await ps.hydrateEventProductSets(db, "e1", stored, [{ barcode: "6221155000001" }, { barcode: "6221155000003" }]);
  // Candidates may be a superset (shared 12-digit key) but only of the rule's own version.
  const got = event.promotionalRules[0].selectedBarcodes;
  assert.ok(got.includes("6221155000001"));
  assert.ok(!got.includes("6221155000003"), "the next version never leaks into a claim on the current one");
});

test("prune keeps the referenced version and one backup, and nothing younger than the grace", () => {
  const metas = [
    { setVersion: "v1", complete: true, createdAtMs: 1 },
    { setVersion: "v2", complete: true, createdAtMs: 2 },
    { setVersion: "v3", complete: false, createdAtMs: 3 },
    { setVersion: "v4", complete: true, createdAtMs: 4 },
    { setVersion: "v5", complete: true, createdAtMs: 5 },
  ];
  // v5 is current; v4 is the backup; v3 (incomplete) and older go once past the grace.
  assert.deepEqual(ps.versionsToPrune(metas, ["v5"], { nowMs: 10, graceMs: 5 }).sort(), ["v1", "v2", "v3"]);
  assert.deepEqual(ps.versionsToPrune(metas, ["v5"], { nowMs: 10, graceMs: 8 }).sort(), ["v1", "v2"]);
  assert.deepEqual(ps.versionsToPrune(metas, ["v5"], { nowMs: 10, graceMs: 100 }), []);
});

test("summary semantics: counts, listed max, hints, mentions, hash, digest", () => {
  const rule = {
    selectedBarcodes: ["6221155000001", " 6221155000001 ", "6221155000002", ""],
    selectedProductNames: ["ريكسونا رول اون 50 مل", "دوف صابون", "دوف  صابون", "اكس", "!!!"],
  };
  const s = ps.productSetSummary(rule);
  assert.equal(s.productSetBarcodeCount, 2);
  assert.equal(s.productSetNameCount, 3); // «دوف  صابون» = «دوف صابون» after norm, «!!!» is empty
  assert.equal(s.productSetListedCount, 5);
  assert.equal(s.hasItemScope, true);
  assert.deepEqual(s.productSetBrandHints, ["!!!", "اكس", "دوف", "ريكسونا"]); // same as Dart _extractCampaignBrands (first word, 3+ chars)
  assert.equal(s.productSetMentions.rollOn, true);
  assert.equal(s.productSetMentions.spray, false);
  assert.equal(s.productSetHash, ps.productSetHash(rule));
  assert.notEqual(s.productSetDigest, ps.productSetDigest({ selectedBarcodes: rule.selectedBarcodes }));
});

test("poolKey groups product-set rules exactly like the inline rules", async () => {
  const t85 = load("tag85_unilever_rule_scope.json");
  const rules = ladder(t85.rules, t85.ladderBarcodes);
  const db = fakeDb();
  const stored = await convertEvent(db, "pk", { promotionalRules: rules });
  for (let i = 0; i < rules.length; i++) {
    for (let j = 0; j < rules.length; j++) {
      assert.equal(poolKey(stored.promotionalRules[i]) === poolKey(stored.promotionalRules[j]),
        poolKey(rules[i]) === poolKey(rules[j]), `${rules[i].id} vs ${rules[j].id}`);
    }
  }
});

test("line memberships: only the lines sent, by barcode (prefix both ways) or name", async () => {
  const { db, stored } = await converted();
  const lines = [
    { barcode: "622115500000", name: "x" },
    { barcode: "62211550000017", name: "y" },
    { barcode: "6221155000009", name: "دوف - صابون" },
    { barcode: "6221155000008", name: "غير" },
  ];
  const { event } = await ps.hydrateEventProductSets(db, "e1", stored, lines);
  const out = ps.lineMemberships(lines, event.promotionalRules);
  assert.deepEqual(out.map((l) => l.rules.map((r) => [r.ruleId, r.barcode, r.name])), [
    [["r1", true, false]],
    [["r1", true, false]],
    [["r1", false, true]],
    [],
  ]);
  assert.ok(!JSON.stringify(out).includes("6221155000002"), "no other barcode of the set leaks");
});
