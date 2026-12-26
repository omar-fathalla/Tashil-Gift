const test = require("node:test");
const assert = require("node:assert");
const { checkReceiptDuplicateHandler, deterministicDocId, giftLabel, resumeInfo } = require("../receipt_duplicate_check");

function db(existing) {
  const id = deterministicDocId("E", "123");
  const docs = { [id]: existing };
  const q = { where: () => q, limit: () => q, select: () => q, get: async () => ({ docs: [] }) };
  return {
    collection: (n) => n === "events"
      ? { doc: () => ({ get: async () => ({ exists: true, data: () => ({ companySlug: "469", branchNames: [], eventName: "مهرجان" }) }) }) }
      : n === "rateLimits" ? { doc: () => ({}) }
      : { doc: (docId) => ({ get: async () => ({ id: docId, exists: !!docs[docId], data: () => docs[docId] }) }), ...q },
    runTransaction: async (fn) => fn({ getAll: async (...r) => r.map(() => ({ exists: false, data: () => ({}) })), get: async () => ({ exists: false }), set: () => {} }),
  };
}
const anon = (uid) => ({ uid, token: { firebase: { sign_in_provider: "anonymous" } } });
const req = (extra, uid = "rep1") => ({ app: {}, auth: anon(uid), rawRequest: { headers: {} }, data: { receiptNumber: "123", companySlug: "469", campaignId: "E", ...extra } });
const fresh = (over = {}) => ({
  status: "accepted", is_valid: true, submittedByUid: "rep1", chances_earned: 2, game_played: false,
  prize_won: null, branch_id: "fathalla_243", canonical_branch: "فرع طنطا", customerPhone: "0100000111",
  timestamp: new Date(Date.now() - 10 * 60 * 1000), ...over,
});

test("TAG-163: same rep, accepted, not played, <24h -> resumable with ids only", async () => {
  const r = await checkReceiptDuplicateHandler(db(fresh()), req({}));
  assert.strictEqual(r.duplicate, true);
  assert.strictEqual(r.locked, true, "old clients keep the locked message");
  assert.strictEqual(r.resumable, true);
  assert.strictEqual(r.receiptId, deterministicDocId("E", "123"));
  assert.deepStrictEqual(r.resume, { chancesEarned: 2, branchId: "fathalla_243", branchName: "فرع طنطا" });
  assert.ok(!JSON.stringify(r).includes("0100000111"));
  assert.strictEqual(r.summary.giftValue, "2 فرصة");
});

for (const [name, over, opts] of [
  ["another uid", {}, { uid: "rep2" }],
  ["game played", { game_played: true }],
  ["claimedAt set", { claimedAt: new Date() }],
  ["claimed_at set", { claimed_at: new Date().toISOString() }],
  ["prize_won set", { prize_won: "شنطة" }],
  ["claimed_gifts set", { claimed_gifts: [{ name: "x" }] }],
  ["claim_status set", { claim_status: "pending" }],
  ["rejected", { status: "rejected", is_valid: false }],
  ["no chances", { chances_earned: 0 }],
  ["older than 24h", { timestamp: new Date(Date.now() - 25 * 60 * 60 * 1000) }],
  ["multi scan", {}, { multi: true }],
]) {
  test(`TAG-163: not resumable when ${name}`, async () => {
    const extra = opts && opts.multi ? { isMultiScan: true } : {};
    const r = await checkReceiptDuplicateHandler(db(fresh(over)), req(extra, (opts && opts.uid) || "rep1"));
    assert.notStrictEqual(r.resumable, true);
    assert.strictEqual(r.resume, undefined);
  });
}

test("TAG-163: giftLabel keeps prize_won for a played receipt", () => {
  assert.strictEqual(giftLabel({ prize_won: "شنطة", chances_earned: 2, game_played: true }, null), "شنطة");
});
test("TAG-163: giftLabel shows saved chances, not the rule title, before play", () => {
  assert.strictEqual(giftLabel({ status: "accepted", matched_reward_value: "4 × اشتري ب 350", chances_earned: 2 }, null), "2 فرصة");
});
test("TAG-163: giftLabel falls back to reward when no chances stored", () => {
  assert.strictEqual(giftLabel({ status: "accepted", matched_reward_value: "هدية" }, null), "هدية");
});
test("TAG-163: resumeInfo ignores future timestamps beyond a minute of skew", () => {
  assert.strictEqual(resumeInfo(fresh({ timestamp: new Date(Date.now() + 5 * 60 * 1000) }), { uid: "rep1", isMultiScan: false, nowMs: Date.now() }), null);
});
