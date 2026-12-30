// TAG-277: the docs the rep app reads instead of the campaign. The cases are
// read by the app's own tests too (test/tag277_rep_view_parity_test.dart).
const test = require("node:test");
const assert = require("node:assert/strict");
const { buildRepView } = require("../rep_view");
const { takeUsedOff, bucketOf } = require("../stock_used");
const { plan } = require("../scripts/rep_view");
const cases = require("../../test/fixtures/rep_view_parity.json");

const plain = (docs) => JSON.parse(JSON.stringify(Object.fromEntries(docs)));

for (const c of cases) {
  test(`docs: ${c.name}`, () => {
    const rows = takeUsedOff(c.rows, (c.used || []).map((u) => ({ id: u.bucket, exists: true, data: () => u }))).rows;
    const docs = plain(buildRepView({ ...c.event, allocatedPrizes: c.rows, stockRev: 4 }, rows, { chain: c.chain || [] }));
    assert.deepEqual(docs, c.docs);
    for (const [branchId, units] of Object.entries(c.left)) {
      const i = c.event.branchIds.indexOf(branchId);
      const name = i >= 0 ? c.event.branchNames[i] : "";
      const doc = docs[bucketOf({ branchId, branchName: name })] || docs.general;
      if (units === null) assert.equal(doc, undefined);
      else assert.equal(doc.rows.reduce((n, r) => n + r.remainingQuantity, 0), units, branchId);
    }
    if (c.anyLeft !== null) assert.equal(docs.base.repView.anyStockLeft, c.anyLeft);
  });
}

test("the base carries no stock, no edit marks and no agency login", () => {
  const { base } = plain(buildRepView({
    eventName: "x", allocatedPrizes: [], stockRev: 3, updatedAt: 1, updatedBy: "u",
    hasCustomAgencyCredentials: true, customAgencyUsername: "u", customAgencyPassword: "p", customAgencyCredentialVersion: 2,
  }, []));
  assert.deepEqual(Object.keys(base).sort(), ["eventName", "repView"]);
});

test("a branch doc is a small part of a big campaign", () => {
  const branchIds = Array.from({ length: 37 }, (_, i) => `fathalla_${200 + i}`);
  const branchNames = branchIds.map((_, i) => `فرع رقم ${i}`);
  const rows = branchIds.flatMap((branchId, b) => Array.from({ length: 10 }, (_, g) => ({
    giftId: `g${g}`, name: `هدية ${g}`, giftType: "product", unitValue: 0, branchId, branchName: branchNames[b],
    allocatedQuantity: 9, remainingQuantity: 9,
  })));
  const docs = buildRepView({ branchIds, branchNames, isAllBranches: false }, rows);
  assert.equal(docs.size, 38);
  assert.equal(docs.get("b_fathalla_200").rows.length, 10);
  const size = (v) => JSON.stringify(v).length;
  assert.ok(size(docs.get("base")) + size(docs.get("b_fathalla_200")) < size(rows) / 5);
});

test("the script writes to production only with a named approval", () => {
  assert.equal(plan([], "tashil-gift"), "show");
  assert.throws(() => plan(["--on"], "tashil-gift"), /approved-by/);
  assert.equal(plan(["--on", "--approved-by", "Mohamed"], "tashil-gift"), "on");
  assert.equal(plan(["--off"], "tashil-gift-dev"), "off");
  assert.throws(() => plan(["--on", "--off"], "tashil-gift-dev"));
});
