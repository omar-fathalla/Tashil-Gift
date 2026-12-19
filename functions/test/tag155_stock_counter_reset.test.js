// Stock counter reset (Edku, Dec 2026): a fresh branch row started full while
// the branch had already handed out gifts. (Campaign edits no longer write
// stock at all: see tag38_campaign_edit_save.test.js.)
const test = require("node:test");
const assert = require("node:assert");
const { _test } = require("../branch_allocations");
const { buildClaimed, claimedFor, capRemainingToClaimed } = _test;

const SM = "فرع سموحة (الإسكندرية)";
const AG = "فرع عجمي ستار (الإسكندرية)";
const voucher = (q = 1, extra = {}) => Object.assign({ giftId: "v50", giftName: "فواتشر 50 جنيه", quantity: q }, extra);
const receipts = [
  ...Array.from({ length: 403 }, () => ({ branch_detected: SM, claimed_gifts: [voucher()] })),
  { branch_detected: SM, linkedGifts: [voucher()] }, // scanned, never claimed: not counted
  { branch_detected: AG, claimed_gifts: [{ giftName: "فواتشر 50 جنيه", quantity: 2 }] }, // legacy, no giftId
];
const row = (branchName, alloc, rem, extra = {}) =>
  Object.assign({ giftId: "v50", name: "فواتشر 50 جنيه", branchName, allocatedQuantity: alloc, remainingQuantity: rem, giftType: "voucher", unitValue: 50 }, extra);

test("claimed counts come from claimed_gifts only, by giftId or exact legacy name", () => {
  const claimed = buildClaimed(receipts, 0);
  assert.equal(claimedFor(claimed, row(SM, 0, 0)), 403);
  assert.equal(claimedFor(claimed, row(AG, 0, 0)), 2);
  assert.equal(claimedFor(claimed, row("فرع ستانلي (الإسكندرية)", 0, 0)), 0);
});

test("claims before the last settlement are not counted", () => {
  const docs = [
    { branch_detected: SM, timestamp: "2026-10-01T10:00:00Z", claimed_gifts: [voucher()] },
    { branch_detected: SM, timestamp: "2026-12-12T10:00:00Z", claimed_gifts: [voucher(2)] },
  ];
  const claimed = buildClaimed(docs, Date.parse("2026-12-10T14:17:56Z"));
  assert.equal(claimedFor(claimed, row(SM, 0, 0)), 2);
});

test("bulk: a new row never starts full when the branch already handed out gifts", () => {
  const claimed = buildClaimed(receipts, 0);
  const next = [row(SM, 1000, 1000)];
  const adjusted = capRemainingToClaimed([], next, claimed);
  assert.equal(next[0].remainingQuantity, 597);
  assert.deepEqual(adjusted.map((a) => [a.from, a.to]), [[1000, 597]]);
});

test("bulk: a changed row is capped, an untouched row is left alone", () => {
  const claimed = buildClaimed(receipts, 0);
  const old = [row(SM, 500, 498), row(AG, 1000, 1000)];
  const next = [row(SM, 1000, 998), row(AG, 1000, 1000)];
  capRemainingToClaimed(old, next, claimed);
  assert.equal(next[0].remainingQuantity, 597);
  assert.equal(next[1].remainingQuantity, 1000); // untouched (Agami 2 legacy hand-outs stay a screen warning)
});

test("bulk: a row already below the cap keeps its counter", () => {
  const claimed = buildClaimed(receipts, 0);
  const next = [row(SM, 1000, 500)];
  assert.deepEqual(capRemainingToClaimed([], next, claimed), []);
  assert.equal(next[0].remainingQuantity, 500);
});
