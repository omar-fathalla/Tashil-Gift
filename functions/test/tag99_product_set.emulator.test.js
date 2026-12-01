/**
 * TAG-99 (phase 2 foundation) against the Firestore emulator (demo- project
 * only): a Unilever-sized product set is written in batches of 500 and a
 * receipt is resolved with a handful of real queries; the rule rebuilt from
 * the candidates gives the same explicitMember() answer as the full rule.
 *
 * Run from functions/: npm run test:emulator
 */
const test = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const admin = require("../admin_sdk");
const { explicitMember } = require("../consuming_spend_ladder");
const ps = require("../product_set");

const PROJECT = process.env.GCLOUD_PROJECT || "";
const RUN = !!process.env.FIRESTORE_EMULATOR_HOST && PROJECT.startsWith("demo-");
let db;

const FIX = JSON.parse(fs.readFileSync(path.join(__dirname, "../../test/fixtures/tag85_unilever_rule_scope.json"), "utf8"));

test.before(() => {
  if (!RUN) return;
  admin.initializeApp({ projectId: PROJECT });
  db = admin.firestore();
});

test("Unilever product set: batched write, receipt-line lookup, same membership", { skip: !RUN }, async () => {
  const names = Array.from({ length: 300 }, (_, i) => `منتج يونيليفر تجريبي ${i}`).concat(["دوف صابون 135 جم"]);
  const rules = FIX.rules.map((r) => Object.assign({}, r, {
    selectedBarcodes: r.selectedBarcodes === "$ladder" ? FIX.ladderBarcodes : r.selectedBarcodes,
    selectedProductNames: names,
  }));
  const eventId = "tag99-products";
  const { docs } = ps.buildProductSetDocs(rules, 1);
  const res = await ps.persistProductSet(db, eventId, docs);
  assert.equal(res.written, docs.size);
  assert.equal(res.batches, Math.ceil(docs.size / 500));

  // An older version is never returned.
  await db.collection("events").doc(eventId).collection("products").doc("0_6221155610669")
    .set({ kind: "barcode", barcode: "6221155610669", barcodeKeys: ["6221155610669"], ruleIds: ["rule_1"], setVersion: 0 });

  const stored = await db.collection("events").doc(eventId).collection("products").where("setVersion", "==", 1).get();
  const storedMap = new Map(stored.docs.map((d) => [d.id, d.data()]));
  for (const rule of rules) assert.equal(ps.setEqualityReport(rule, storedMap).ok, true, rule.id);

  const lines = FIX.receipt.products.concat([
    { name: "باركود أطول برقم", barcode: `${FIX.ladderBarcodes[5]}3` },
    { name: "باركود أقصر برقم", barcode: String(FIX.ladderBarcodes[6]).slice(0, -1) },
    { name: "دوف صابون 135 جم", barcode: "" },
    { name: "شامبو برّه العرض", barcode: "1234567890123" },
  ]);
  const { candidates, queries } = await ps.resolveCandidates(db, eventId, 1, lines);
  assert.ok(queries <= 6, `queries ${queries}`);
  assert.ok(candidates.size <= lines.length * 2, `candidates ${candidates.size}`);
  assert.ok([...candidates.values()].every((d) => d.setVersion === 1));
  for (const rule of rules) {
    const hydrated = ps.hydrateRuleFromCandidates(rule, candidates);
    for (const line of lines) {
      assert.equal(explicitMember(line, hydrated), explicitMember(line, rule), `${rule.id}: ${line.name}`);
    }
  }
});
