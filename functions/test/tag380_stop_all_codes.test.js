/** TAG-380: the codes page never guesses a company, and one press stops all of a company's codes in a chain. */
const test = require("node:test");
const assert = require("node:assert");
const { fakeDb } = require("./support/fake_firestore");
const { actions, outcome } = require("./support/rep_access_fixture");

const branch = (branchName, retailChainId = "fath", more = {}) => ({ retailChainId, branchName, ...more });
const campaign = (companySlug, eventName, more = {}) => ({
  isActive: true, companySlug, eventName, retailChainId: "fath", ...more,
});

function world(more = {}) {
  const db = fakeDb({
    "retail_chains/fath": { name: "أسواق فتح الله" },
    "retail_chains/carr": { name: "كارفور" },
    "companies/acme": { name: "شركة أ" },
    "companies/beta": { name: "شركة ب" },
    "branches/b1": branch("سموحة"),
    "branches/b2": branch("ستانلي"),
    "branches/b3": branch("ميامي"),
    "branches/c1": branch("المعادي", "carr"),
    "events/e1": campaign("acme", "مهرجان أ"),
    "events/e2": campaign("beta", "مهرجان ب"),
    ...more,
  });
  return { db, a: actions(db) };
}
const states = async (a, chain, slug) =>
  Object.fromEntries((await a.page(chain, slug)).rows.map((r) => [r.id, r.state]));
const stopAll = (a, more) => a.admin({ action: "disableAll", chainId: "fath", ...more });

test("stops this company in this chain only, and its phones leave", async () => {
  const { a } = world();
  const one = await a.create("b1");
  await a.create("b2");
  const other = await a.create("b1", false, "beta");
  await a.create("c1");
  await a.activate("b1", one.code, "u1");
  await a.activate("b1", other.code, "u2");

  assert.deepStrictEqual(await stopAll(a), { stopped: 2, failed: 0 });
  assert.deepStrictEqual(await states(a, "fath", "acme"), { b1: "disabled", b2: "disabled", b3: "none" });
  assert.equal((await states(a, "fath", "beta")).b1, "active");
  assert.equal((await states(a, "carr", "acme")).c1, "active");
  assert.equal((await a.status("u1")).state, "revoked");
  assert.equal((await a.status("u2")).state, "active");
  assert.equal(await outcome(a.activate("b1", one.code, "u3")), "wrong_code");

  // Again: nothing left to stop. A new code works.
  assert.deepStrictEqual(await stopAll(a), { stopped: 0, failed: 0 });
  await a.activate("b1", (await a.create("b1")).code, "u1");
  assert.equal((await a.status("u1")).state, "active");
});

test("both documents of one branch stop", async () => {
  const { db, a } = world();
  db.store.set("branches/b1", branch("سموحة", "fath", { branchCode: "211" }));
  const { code } = await a.create("b1");
  db.store.set("branches/b1dup", branch("سموحة قديم", "fath", { branchCode: "211" }));
  await a.activate("b1", code, "u1");
  assert.equal((await stopAll(a)).stopped, 1);
  assert.equal((await a.status("u1")).state, "revoked");
});

test("a branch that fails does not hold the others", async () => {
  const { db, a } = world();
  await a.create("b1");
  await a.create("b2");
  const real = db.runTransaction.bind(db);
  let n = 0;
  db.runTransaction = (fn) => {
    // The first one is the rate limit's own.
    if (++n === 2) return Promise.reject(Object.assign(new Error("x"), { code: "aborted" }));
    return real(fn);
  };
  const result = await stopAll(a);
  db.runTransaction = real;
  assert.deepStrictEqual(result, { stopped: 1, failed: 1 });
  assert.deepStrictEqual(await stopAll(a), { stopped: 1, failed: 0 });
});

test("super admin only; the chain and the company are required", async () => {
  const { a } = world();
  for (const role of ["admin", "partner", null]) {
    assert.equal(await outcome(a.admin({ action: "disableAll", chainId: "fath" }, role)), "permission-denied");
  }
  assert.equal(await outcome(stopAll(a, { companySlug: "" })), "invalid-argument");
  assert.equal(await outcome(stopAll(a, { chainId: "" })), "invalid-argument");
});

test("status names the running campaigns of the company in the chain", async () => {
  const { a } = world({
    "events/e3": campaign("acme", "حملة كارفور", { retailChainId: "carr" }),
    "events/e4": campaign("acme", "مقفولة", { isActive: false }),
  });
  assert.deepStrictEqual((await a.page("fath", "acme")).campaigns, ["مهرجان أ"]);
  assert.deepStrictEqual((await a.page("carr", "acme")).campaigns, ["حملة كارفور"]);
  assert.deepStrictEqual((await a.page("carr", "beta")).campaigns, []);
});
