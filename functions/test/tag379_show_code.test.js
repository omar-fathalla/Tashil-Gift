/** TAG-379: the super admin can see a branch's working code again. */
const test = require("node:test");
const assert = require("node:assert");
const { fakeDb } = require("./support/fake_firestore");
const { actions, outcome, staff } = require("./support/rep_access_fixture");
const { setRepBranchCodeHandler } = require("../rep_access");

function world() {
  const db = fakeDb({
    "retail_chains/fath": { name: "أسواق فتح الله" },
    "companies/acme": { name: "شركة أ" },
    "companies/beta": { name: "شركة ب" },
    "branches/b1": { retailChainId: "fath", branchName: "سموحة" },
    "branches/b2": { retailChainId: "fath", branchName: "ستانلي" },
    "events/e1": { isActive: true, companySlug: "acme", retailChainId: "fath" },
  });
  const a = actions(db);
  return {
    db, a,
    show: (branchId = "b1", companySlug = "acme", role) => a.admin({ action: "show", branchId, companySlug }, role),
    canShow: async (id = "b1") => (await a.page()).rows.find((r) => r.id === id).canShow,
    views: () => [...db.store].filter(([k]) => k.startsWith("rep_code_views/")).map(([, v]) => v),
    doc: (id = "b1__acme") => db.store.get(`rep_branch_access/${id}`),
  };
}

test("shows the working code, as often as asked, and records each time", async () => {
  const { a, show, canShow, views } = world();
  const { code } = await a.create("b1");
  const other = await a.create("b1", false, "beta");
  assert.equal(await canShow(), true);
  assert.deepStrictEqual(await show(), { branchId: "b1", name: "سموحة", code });
  assert.equal((await show("b1", "beta")).code, other.code);
  assert.equal((await show()).code, code);
  assert.deepStrictEqual(views().map((v) => [v.by, v.branchId, v.companySlug, v.codeVersion]),
    [["boss", "b1", "acme", 1], ["boss", "b1", "beta", 1], ["boss", "b1", "acme", 1]]);
  assert.ok(!JSON.stringify(views()).includes(code.replace(" ", "")));
  // Still a working code.
  await a.activate("b1", code, "u1");
});

test("codes made together, and a new code in place of the old one", async () => {
  const { a, show } = world();
  const { codes } = await a.admin({ action: "createMissing", chainId: "fath" });
  for (const c of codes) assert.equal((await show(c.branchId)).code, c.code);
  const fresh = await a.create("b1");
  assert.equal((await show()).code, fresh.code);
});

test("no code, a stopped one, and all stopped: nothing is kept or shown", async () => {
  const { a, show, canShow, doc, views } = world();
  assert.equal(await outcome(show()), "not-found");
  await a.create("b1");
  await a.create("b2");
  await a.admin({ action: "disable", branchId: "b1" });
  assert.equal(doc().codeSealed, null);
  assert.equal(await canShow(), false);
  await a.admin({ action: "disableAll", chainId: "fath" });
  assert.equal(doc("b2__acme").codeSealed, null);
  for (const id of ["b1", "b2"]) assert.equal(await outcome(show(id)), "not-found");
  assert.deepStrictEqual(views(), []);
});

test("a code made before it can be shown after the next right sign-in", async () => {
  const { a, show, canShow, doc } = world();
  const { code } = await a.create("b1");
  delete doc().codeSealed;
  assert.equal(await canShow(), false);
  assert.equal(await outcome(show()), "not-found");
  const wrong = code.startsWith("0") ? "11111111" : "00000000";
  assert.equal(await outcome(a.activate("b1", wrong, "u0")), "wrong_code");
  assert.equal(await canShow(), false);
  await a.activate("b1", code, "u1");
  assert.equal((await show()).code, code);
  assert.equal((await a.status("u1")).state, "active");
});

test("the sealed text opens only in its own place, version and secret", async () => {
  const { db, a, show, doc, views } = world();
  await a.create("b1");
  await a.create("b2");
  const good = doc().codeSealed;
  assert.notEqual(good, doc("b2__acme").codeSealed);
  const [iv, tag, text] = good.split(".");
  for (const bad of [doc("b2__acme").codeSealed, "", "x", "a.b.c", `${iv}.${tag}`, `${iv}.${tag}.${text}AA`,
    `${iv}.${tag.slice(0, 6)}.${text}`]) {
    doc().codeSealed = bad;
    assert.equal(await outcome(show()), "not-found", bad);
  }
  doc().codeSealed = good;
  doc().codeVersion = 2;
  assert.equal(await outcome(show()), "not-found");
  doc().codeVersion = 1;
  const req = staff({ action: "show", branchId: "b1", companySlug: "acme" });
  assert.equal(await outcome(setRepBranchCodeHandler(db, req, { ...a.opts(), secret: "another" })), "not-found");
  assert.deepStrictEqual(views(), []);
  assert.equal(await outcome(show()), "ok");
});

test("nobody but the super admin; a rep's answer never carries it", async () => {
  const { a, show, doc } = world();
  const { code } = await a.create("b1");
  for (const role of ["admin", "partner", "marketing", null]) {
    assert.equal(await outcome(show("b1", "acme", role)), "permission-denied");
  }
  const seen = JSON.stringify([await a.activate("b1", code, "u1"), await a.status("u1"), await a.directory(), await a.page()]);
  assert.ok(!seen.includes(doc().codeSealed) && !seen.includes(code.replace(" ", "")) && !seen.includes(code));
});

test("no record, no code", async () => {
  const { db, a } = world();
  await a.create("b1");
  const real = db.runTransaction.bind(db);
  db.runTransaction = (fn) => real((tx) => fn(new Proxy(tx, {
    get: (t, k) => (k === "set" ? (ref, ...x) => {
      if (String(ref.path).startsWith("rep_code_views/")) throw Object.assign(new Error("no"), { code: "unavailable" });
      return t.set(ref, ...x);
    } : typeof t[k] === "function" ? t[k].bind(t) : t[k]),
  })));
  assert.equal(await outcome(a.admin({ action: "show", branchId: "b1" })), "unavailable");
});
