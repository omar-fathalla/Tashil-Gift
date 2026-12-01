/**
 * TAG-99 (phase 1A): Firestore doc-size formula (parity with the app via
 * test/fixtures/firestore_doc_size_cases.json), the campaign-edit size guard
 * and the catalog version trigger helpers.
 */
const test = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const { FieldValue, Timestamp } = require("firebase-admin/firestore");
const { documentBytes, BLOCK_BYTES, WARN_BYTES } = require("../firestore_doc_size");
const { assertDocSize, EditRejected } = require("../campaign_edit_save");
const { changedSlugs, bumpCatalogVersions } = require("../catalog_meta");

const FIX = JSON.parse(fs.readFileSync(path.join(__dirname, "../../test/fixtures/firestore_doc_size_cases.json"), "utf8"));

for (const c of FIX.cases) {
  test(`doc size parity: ${c.name}`, () => {
    assert.equal(documentBytes(c.path, c.data), c.bytes);
  });
}

test("limits are the same as the app (800 / 1000 KiB)", () => {
  assert.equal(WARN_BYTES, 800 * 1024);
  assert.equal(BLOCK_BYTES, 1000 * 1024);
});

test("timestamps and sentinels count 8 bytes", () => {
  const base = documentBytes("events/abc", {});
  assert.equal(documentBytes("events/abc", { t: Timestamp.now() }), base + 2 + 8);
  assert.equal(documentBytes("events/abc", { t: FieldValue.serverTimestamp() }), base + 2 + 8);
});

const big = (n) => "x".repeat(n);

test("edit that grows a doc past the block limit is refused", () => {
  const current = { eventName: "a", promotionalRules: [] };
  const patch = { promotionalRules: [{ selectedProductNames: [big(BLOCK_BYTES)] }] };
  assert.throws(() => assertDocSize("events/e1", current, patch, []),
    (e) => e instanceof EditRejected && /فوق الحد الآمن/.test(e.message) && /لم يتغير أي شيء/.test(e.message));
});

test("edit of an over-limit doc that does not grow it is allowed (can be trimmed)", () => {
  const current = { promotionalRules: [{ selectedProductNames: [big(BLOCK_BYTES + 10000)] }] };
  const patch = { promotionalRules: [{ selectedProductNames: [big(BLOCK_BYTES + 5000)] }] };
  assert.doesNotThrow(() => assertDocSize("events/e1", current, patch, []));
  assert.doesNotThrow(() => assertDocSize("events/e1", current, { eventName: "x" }, ["promotionalRules"]));
});

test("normal edit passes", () => {
  assert.doesNotThrow(() => assertDocSize("events/e1", { a: 1 }, { eventName: "Hair", stockRev: FieldValue.increment(1) }, []));
});

test("changedSlugs: before/after, lower-cased, deduped, invalid dropped", () => {
  assert.deepEqual(changedSlugs(null, { companySlug: " Unilever " }), ["unilever"]);
  assert.deepEqual(changedSlugs({ companySlug: "512" }, null), ["512"]);
  assert.deepEqual(changedSlugs({ companySlug: "a" }, { companySlug: "b" }).sort(), ["a", "b"]);
  assert.deepEqual(changedSlugs({ companySlug: "a" }, { companySlug: "a" }), ["a"]);
  assert.deepEqual(changedSlugs({ companySlug: "a/b" }, { companySlug: "" }), []);
  assert.deepEqual(changedSlugs(null, null), []);
});

test("bumpCatalogVersions: merge-set with an increment per slug", async () => {
  const writes = [];
  const db = {
    collection: (c) => ({ doc: (id) => ({ set: async (data, opts) => writes.push({ c, id, data, opts }) }) }),
  };
  await bumpCatalogVersions(db, ["512", "unilever"]);
  assert.equal(writes.length, 2);
  assert.deepEqual(writes.map((w) => `${w.c}/${w.id}`), ["company_products_meta/512", "company_products_meta/unilever"]);
  for (const w of writes) {
    assert.deepEqual(w.opts, { merge: true });
    assert.ok(w.data.version instanceof FieldValue.increment(1).constructor);
  }
});
