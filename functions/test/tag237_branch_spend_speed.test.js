// TAG-237: two round trips a call, no receipt read before the permission
// check, and many calls at once do not fail each other.
const test = require("node:test");
const assert = require("node:assert/strict");
const { branchGiftSpendHandler } = require("../branch_gift_spend");
const { LIMITS } = require("../rate_limit");

const OPEN = { isActive: true, companySlug: "co", branchNames: ["فرع نيس2"], branchIds: ["b_1"] };
const log = { info() {}, error() {} };

/** Records what is asked, in order. [failAdd] breaks the counter write. */
function fakeDb({ event = OPEN, count = 0, failAdd = false, failRead = false } = {}) {
  const calls = [];
  const query = { where: () => query, orderBy: () => query, select: () => query, limit: () => query, get: async () => { calls.push("receipts"); return { docs: [] }; } };
  return {
    calls,
    collection: (name) => (name === "receipts_transactions" ? query : { doc: () => ({ name }) }),
    getAll: async (...args) => {
      const { fieldMask } = args.pop();
      calls.push("campaign");
      if (failRead) throw Object.assign(new Error("down"), { code: 14 });
      await new Promise((r) => setTimeout(r, 5));
      return args.map((ref) => (ref.name === "events"
        ? { exists: !!event, data: () => Object.fromEntries(Object.entries(event).filter(([k]) => fieldMask.includes(k))) }
        : { exists: count > 0, data: () => ({ count }) }));
    },
    batch: () => ({ set() {}, commit: async () => { calls.push("add"); if (failAdd) throw new Error("ABORTED"); } }),
  };
}

const call = (db, { uid = "u", token = {}, ...data } = {}, l = log) => branchGiftSpendHandler(db, {
  app: {}, auth: { uid, token }, rawRequest: { headers: {} }, data: { campaignId: "e1", day: "2026-12-26", ...data },
}, { log: l });
const refused = (p, code) => assert.rejects(p, (e) => e.code === code);

test("the campaign and the counters are one read, then the receipts", async () => {
  const db = fakeDb();
  assert.deepEqual(await call(db, { branchName: "فرع نيس2" }), { invoices: 0, gifts: [] });
  assert.deepEqual(db.calls, ["campaign", "add", "receipts", "receipts"]);
});

test("an all-branches campaign without a branch list still answers", async () => {
  await call(fakeDb({ event: { isActive: true, isAllBranches: true, branchNames: ["فرع آخر"] } }), { branchName: "فرع نيس2" });
});

test("no receipt is read for a refused, missing or over-limit call", async () => {
  for (const [opts, code] of [
    [{ event: { ...OPEN, isActive: false } }, "permission-denied"],
    [{ event: null }, "not-found"],
    [{ count: LIMITS.branchSpend[0].max }, "resource-exhausted"],
    [{ failRead: true }, "unavailable"],
  ]) {
    const db = fakeDb(opts);
    await refused(call(db), code);
    assert.equal(db.calls.includes("receipts"), false, code);
  }
});

test("the same question at the same moment is answered once; another caller or branch asks for itself", async () => {
  const db = fakeDb();
  const answers = await Promise.all(Array.from({ length: 49 }, () => call(db)));
  assert.equal(answers.length, 49);
  assert.deepEqual(db.calls, ["campaign", "add", "receipts"]);
  await call(db);
  assert.equal(db.calls.filter((c) => c === "campaign").length, 2);

  const other = fakeDb();
  await Promise.all([call(other), call(other, { uid: "v" }), call(other, { branchName: "فرع نيس2" }), call(other, { token: { role: "admin" } })]);
  assert.equal(other.calls.filter((c) => c === "campaign").length, 4);
});

test("a failed count is logged and the numbers still come; a failure is not kept for the next call", async () => {
  const errors = [];
  assert.deepEqual(await call(fakeDb({ failAdd: true }), {}, { info() {}, error: (...a) => errors.push(a.join(" ")) }), { invoices: 0, gifts: [] });
  assert.match(errors[0], /ABORTED/);
  await refused(call(fakeDb({ failRead: true })), "unavailable");
  await call(fakeDb());
});

test("the timing log has numbers only", async () => {
  const lines = [];
  await call(fakeDb(), { uid: "secret-uid", branchName: "فرع نيس2" }, { info: (...a) => lines.push(a), error() {} });
  assert.equal(lines.length, 1);
  assert.deepEqual(Object.keys(JSON.parse(lines[0][1])), ["campaignMs", "receiptsMs", "receipts", "allBranches", "oneDay"]);
});
