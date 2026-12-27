const test = require("node:test");
const assert = require("node:assert");
const { resolveEventBranch, projectReceipt, maskPhone, listBranchReceiptsHandler } = require("../list_branch_receipts");

const ev = {
  isActive: true, isPromoterActive: true, companySlug: "469",
  branchNames: ["فرع طنطا (الغربية)", "فرع عجمي ستار (الإسكندرية)"],
  branchIds: ["fathalla_231", "fathalla_224"],
};

test("resolveEventBranch maps canonical name to aligned branch id", () => {
  assert.deepStrictEqual(resolveEventBranch(ev, "فرع عجمي ستار (الإسكندرية)", ""),
    { branchName: "فرع عجمي ستار (الإسكندرية)", branchId: "fathalla_224" });
  assert.strictEqual(resolveEventBranch(ev, "فرع غير موجود", ""), null);
});

test("projectReceipt hides personal data and flags session", () => {
  const p = projectReceipt("x", { customerPhone: "01012345678", customerName: "A", image_url: "u", submittedByUid: "u1", status: "accepted" }, "u2");
  assert.strictEqual(p.customer_phone_masked, "********678");
  assert.strictEqual(p.same_session, false);
  assert.ok(!("customerName" in p) && !("image_url" in p));
  assert.strictEqual(maskPhone("12"), null);
});

const BRANCH = "فرع عجمي ستار (الإسكندرية)";
/** Filters, orders and limits like Firestore; unordered reads come by id. */
function fakeDb(docs, { missingIndex = false, reads = [] } = {}) {
  const ms = (v) => (v && v.toDate ? v.toDate().getTime() : v instanceof Date ? v.getTime() : v);
  const ops = {
    "==": (a, b) => a === b, in: (a, b) => b.includes(a),
    ">=": (a, b) => a != null && ms(a) >= ms(b), "<": (a, b) => a != null && ms(a) < ms(b),
  };
  const q = (filters, order = null, max = Infinity) => ({
    where: (f, op, v) => q([...filters, [f, op, v]], order, max),
    orderBy: (f) => q(filters, f, max),
    limit: (n) => q(filters, order, n),
    select: () => q(filters, order, max),
    get: async () => {
      if (order && missingIndex) throw Object.assign(new Error("The query requires an index"), { code: 9 });
      const hits = docs.filter((d) => filters.every(([f, op, v]) => ops[op](d.data[f], v)) && (!order || d.data[order] != null));
      hits.sort(order ? (a, b) => ms(b.data[order]) - ms(a.data[order]) : (a, b) => a.id.localeCompare(b.id));
      const out = hits.slice(0, max);
      reads.push(out.length);
      return { docs: out.map((d) => ({ id: d.id, data: () => d.data })) };
    },
  });
  return {
    collection: (name) => {
      if (name === "events") return { doc: () => ({ get: async () => ({ exists: true, data: () => ev }) }) };
      if (name === "rateLimits") {
        return { doc: () => ({}) };
      }
      return q([]);
    },
    runTransaction: async (fn) => fn({ getAll: async (...refs) => refs.map(() => ({ exists: false, data: () => ({}) })), get: async () => ({ exists: false }), set: () => {} }),
  };
}

test("handler returns other-session receipts for the branch (by id and name)", async () => {
  const db = fakeDb([
    { id: "a", data: { campaignId: "E", branch_id: "fathalla_224", branch_detected: "فرع عجمي ستار (الإسكندرية)", submittedByUid: "old", status: "accepted", timestamp: new Date(3) } },
    { id: "b", data: { campaignId: "E", branch_detected: "فرع عجمي ستار (الإسكندرية)", submittedByUid: "me", status: "rejected", timestamp: new Date(2) } },
    { id: "c", data: { campaignId: "E", branch_id: "fathalla_231", submittedByUid: "old", timestamp: new Date(1) } },
  ]);
  const res = await listBranchReceiptsHandler(db, { app: {}, auth: { uid: "me" }, data: { campaignId: "E", branchName: "فرع عجمي ستار (الإسكندرية)" }, rawRequest: { ip: "1.1.1.1", headers: {} } });
  assert.deepStrictEqual(res.receipts.map((r) => r.id).sort(), ["a", "b"]);
  assert.strictEqual(res.otherSessionCount, 1);
});

test("handler rejects missing App Check and foreign branch", async () => {
  await assert.rejects(listBranchReceiptsHandler(fakeDb([]), { auth: { uid: "x" }, data: {} }));
  await assert.rejects(listBranchReceiptsHandler(fakeDb([]), { app: {}, auth: { uid: "x" }, data: { campaignId: "E", branchName: "غير" }, rawRequest: { headers: {} } }));
});

// TAG-219: ids in no date order, as on the real branches.
const T0 = Date.UTC(2026, 11, 20);
const busy = (n) => Array.from({ length: n }, (_, i) => ({
  id: `rcpt_${String((i * 7919) % n).padStart(5, "0")}`,
  data: {
    campaignId: "E", branch_detected: BRANCH, ...(i % 2 ? { branch_id: "fathalla_224" } : {}),
    status: i % 3 ? "accepted" : "rejected", timestamp: new Date(T0 + i * 60000), submittedByUid: "old",
  },
}));
const ask = (db, data = {}) => listBranchReceiptsHandler(db, {
  app: {}, auth: { uid: "me" }, rawRequest: { headers: {} }, data: { campaignId: "E", branchName: BRANCH, ...data },
});
const idsByDate = (docs) => docs.slice().reverse().map((d) => d.id);

for (const n of [600, 2000]) {
  test(`a branch with ${n} receipts shows its newest ones, in order`, async () => {
    const docs = busy(n);
    const old = await ask(fakeDb(docs));
    assert.deepStrictEqual(old.receipts.map((r) => r.id), idsByDate(docs).slice(0, 300));
    const reads = [];
    const page = await ask(fakeDb(docs, { reads }), { limit: 100 });
    assert.deepStrictEqual(page.receipts.map((r) => r.id), idsByDate(docs).slice(0, 100));
    assert.strictEqual(page.hasMore, true);
    assert.ok(reads.every((r) => r <= 101), String(reads));
  });
}
test("older pages reach every receipt once the repeated one is dropped", async () => {
  const docs = busy(600);
  docs[300].data.timestamp = { toDate: () => new Date(T0 + 300 * 60000) }; // microseconds lost
  const seen = new Map();
  let before;
  for (let i = 0; i < 9; i++) {
    const page = await ask(fakeDb(docs), { limit: 100, ...(before ? { before } : {}) });
    page.receipts.forEach((r) => seen.set(r.id, r));
    before = page.receipts.at(-1).timestamp;
    if (!page.hasMore) break;
  }
  assert.deepStrictEqual([...seen.keys()], idsByDate(docs));
});
test("since: only what came after it", async () => {
  const reads = [];
  const page = await ask(fakeDb(busy(600), { reads }), { limit: 100, since: new Date(T0 + 590 * 60000).toISOString() });
  assert.strictEqual(page.receipts.length, 10);
  assert.strictEqual(page.hasMore, false);
  assert.ok(reads.every((r) => r <= 10));
});
test("a missing index falls back to the old read; another error does not", async () => {
  const docs = busy(40);
  const page = await ask(fakeDb(docs, { missingIndex: true }), { limit: 10 });
  assert.deepStrictEqual(page.receipts.map((r) => r.id), idsByDate(docs));
  assert.strictEqual("hasMore" in page, false);
});
test("a receipt waiting for review, saved without a branch id, is listed too", async () => {
  const page = await ask(fakeDb([
    { id: "w", data: { campaignId: "E", branch_detected: BRANCH, status: "pending_review", timestamp: new Date(T0) } },
  ]));
  assert.deepStrictEqual(page.receipts.map((r) => r.id), ["w"]);
});
test("a bad cursor or limit is ignored", async () => {
  const page = await ask(fakeDb(busy(5)), { limit: -3, before: "x", since: 5 });
  assert.strictEqual(page.receipts.length, 1);
  assert.strictEqual((await ask(fakeDb(busy(5)), { limit: "x" })).receipts.length, 5);
});
