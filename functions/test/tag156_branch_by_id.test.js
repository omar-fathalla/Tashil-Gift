// TAG-156: each branch stands alone. Branches with similar names
// (سموحة / سموحة ميني, نيس / نيس2, طنطا / طنطا اوت ليت) never share a stock
// row: rows and receipts are matched by branch id, and names only by the
// whole name (without the city in brackets and "فرع"), never by a part.
const test = require("node:test");
const assert = require("node:assert/strict");
const { _test } = require("../branch_allocations");
const { branchMatches, buildClaimed, claimedFor, assertBranchRowsDistinct } = _test;
const { resolvePrizeIndexForDecrement } = require("../security_functions")._testing;

const SM = "فرع سموحة (الإسكندرية)";
const SMM = "فرع سموحة ميني (الإسكندرية)";
const row = (branchId, branchName, alloc, rem, giftId = "water") =>
  ({ giftId, name: giftId, branchId, branchName, allocatedQuantity: alloc, remainingQuantity: rem, giftType: "product", unitValue: 0 });

test("a branch name matches only the whole name, never a part of it", () => {
  assert.equal(branchMatches(SM, "سموحة"), true);
  assert.equal(branchMatches("فرع سموحه (الاسكندرية)", SM), true);
  for (const [a, b] of [
    [SM, SMM], ["فرع نيس (الإسكندرية / الساحل الشمالي)", "فرع نيس2 (الإسكندرية / الساحل الشمالي)"],
    ["فرع طنطا (الغربية)", "فرع طنطا اوت ليت (الغربية)"], ["فرع كفر الدوار (البحيرة)", "فرع كفر الدوار مول (البحيرة)"],
    ["فرع الابراهيمية (الإسكندرية)", "فرع الابراهيمية ميني (الإسكندرية)"], ["فرع الدخيلة ميني", "فرع الدخيلة ميني2"],
  ]) {
    assert.equal(branchMatches(a, b), false, `${a} / ${b}`);
    assert.equal(branchMatches(b, a), false, `${b} / ${a}`);
  }
});

test("hand-outs are counted per branch id, even under a wrong row name", () => {
  const receipts = [
    { branch_id: "fathalla_211", canonical_branch: "فرع سموحة (الإسكندرية)", claimed_gifts: [{ giftId: "water", quantity: 1 }] },
    { branch_id: "fathalla_240", canonical_branch: SMM, claimed_gifts: [{ giftId: "water", quantity: 3 }] },
  ];
  const claimed = buildClaimed(receipts, 0);
  // Smouha's row carried Smouha Mini's name (Saada, Dec 19 2026).
  assert.equal(claimedFor(claimed, row("fathalla_211", SMM, 50, 49)), 1);
  assert.equal(claimedFor(claimed, row("fathalla_240", SMM, 50, 47)), 3);
  // A row saved without an id still counts by its whole name only.
  assert.equal(claimedFor(claimed, row("", SM, 50, 49)), 1);
});

test("a changed row named after another branch of the campaign is refused", () => {
  const names = [SM, SMM];
  const ids = ["fathalla_211", "fathalla_240"];
  const old = [row("fathalla_211", SM, 50, 49)];
  assert.throws(
    () => assertBranchRowsDistinct(old, [row("fathalla_211", SMM, 0, 0)], names, ids),
    /تبع فرع تاني/,
  );
  // The right rows for both branches pass.
  assertBranchRowsDistinct(old, [row("fathalla_211", SM, 1, 0), row("fathalla_240", SMM, 50, 50)], names, ids);
});

test("two rows of one gift for one branch are refused when one of them changed", () => {
  const old = [row("fathalla_211", SM, 50, 50), row("fathalla_211", SM, 10, 10)];
  // Old duplicates left as they are never block a save.
  assertBranchRowsDistinct(old, old.map((p) => Object.assign({}, p)), [SM], ["fathalla_211"]);
  assert.throws(
    () => assertBranchRowsDistinct(old, [row("fathalla_211", SM, 60, 60), row("fathalla_211", SM, 10, 10)], [SM], ["fathalla_211"]),
    /صفين رصيد/,
  );
});

test("a claim of one branch never draws from the similar-named branch", () => {
  const rows = [row("fathalla_211", SM, 1, 0), row("fathalla_240", SMM, 50, 50)];
  const dec = (branchId) => ({ prizeIdentifier: "water", giftId: "water", branchId, count: 1 });
  // By id.
  assert.equal(resolvePrizeIndexForDecrement(rows, dec("fathalla_211"), {}).index, 0);
  assert.equal(resolvePrizeIndexForDecrement(rows, dec("fathalla_240"), {}).index, 1);
  // By name only (no id on the receipt): the whole name decides.
  assert.equal(resolvePrizeIndexForDecrement(rows, dec("سموحة"), {}).index, 0);
  assert.equal(resolvePrizeIndexForDecrement(rows, dec("سموحة ميني"), {}).index, 1);
  // سموحة without a row of its own gets no stock, not سموحة ميني's.
  const onlyMini = [row("fathalla_240", SMM, 50, 50)];
  assert.equal(resolvePrizeIndexForDecrement(onlyMini, dec("سموحة"), {}).index, -1);
});
