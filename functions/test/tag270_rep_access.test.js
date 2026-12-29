/**
 * TAG-270: rep app sign-in with a branch code (rep_access.js). Rules that need
 * real transactions are in tag270_rep_access.emulator.test.js.
 */
const test = require("node:test");
const assert = require("node:assert");
const logger = require("firebase-functions/logger");
const { fakeDb } = require("./support/fake_firestore");
const { SECRET, rep, actions, outcome } = require("./support/rep_access_fixture");
const {
  normalizeCode, ipBucket, repAccessHandler, repSignInDirectoryHandler,
} = require("../rep_access");
const { listCampaignBranchesHandler } = require("../public_company_slugs");

const branch = (branchName, more = {}) => ({ retailChainId: "fath", branchName, ...more });
const campaign = (companySlug, more = {}) => ({
  isActive: true, companySlug, targetCompany: companySlug.toUpperCase(), retailChainId: "fath", ...more,
});

function world(more = {}) {
  const db = fakeDb({
    "retail_chains/fath": { name: "أسواق فتح الله", nameEn: "Fathalla Market" },
    "retail_chains/carr": { name: "كارفور" },
    "branches/b1": branch("سموحة", { branchCode: "211", receiptSignature: { storeId: "211", taxNumber: "TAX" } }),
    "branches/b2": branch("ستانلي", { branchCode: "212" }),
    "branches/c1": { retailChainId: "carr", branchName: "المعادي", branchCode: "1" },
    ...more,
  });
  return { db, a: actions(db) };
}
const ids = (r) => r.companies.map((c) => [c.slug, c.campaignIds]);

test("right code links the phone; the answer is the branch and its companies", async () => {
  const { db, a } = world({ "events/e1": campaign("acme") });
  const { code } = await a.create("b1");
  assert.match(code, /^\d{4} \d{4}$/);
  const r = await a.activate("b1", code);
  assert.deepStrictEqual(r, {
    state: "active",
    branch: { id: "b1", name: "سموحة", chainId: "fath", chainName: "Fathalla Market" },
    companies: [{ slug: "acme", name: "ACME", campaignIds: ["e1"] }],
  });
  assert.deepStrictEqual(await a.status(), r);
  const link = db.store.get("rep_device_links/rep1");
  assert.equal(link.expireAt - link.lastSeenAt, 180 * 24 * 3600 * 1000);
});

test("Arabic digits, spaces and dashes in the code are accepted", () => {
  assert.equal(normalizeCode(" ٤٨٢١ ٧٣٥٠ "), "48217350");
  assert.equal(normalizeCode("4821-7350"), "48217350");
  for (const bad of ["", "4821735", "482173501", "4821735x", null, 48217350]) assert.equal(normalizeCode(bad), "");
});

test("every refusal is the same answer", async () => {
  const { db, a } = world();
  const { code } = await a.create("b1");
  const { code: other } = await a.create("b2");
  const { code: gone } = await a.create("c1");
  db.store.delete("branches/c1");
  const wrong = code === "0000 0000" ? "1111 1111" : "0000 0000";
  const errors = [];
  let n = 0;
  const refused = (id, c) => a.activate(id, c, `u${n++}`).then(() => assert.fail("let in"), (e) => errors.push(e));
  await refused("b1", wrong);
  await refused("b1", other); // another branch's code
  await refused("b1", "12");
  await refused("nope", code);
  await refused("c1", gone); // deleted branch
  await refused("a/b", code);
  await a.admin({ action: "disable", branchId: "b1" });
  await refused("b1", code);
  assert.equal(errors.length, 7);
  for (const e of errors) {
    assert.deepStrictEqual([e.code, e.message, e.details],
      ["permission-denied", "Wrong branch or code.", { reason: "wrong_code" }]);
  }
});

test("new code: the old one stops; phones stay or all leave", async () => {
  const { a } = world();
  const { code: first } = await a.create("b1");
  await a.activate("b1", first);
  const { code: second } = await a.create("b1");
  assert.equal(await outcome(a.activate("b1", first, "x1")), "wrong_code");
  assert.equal((await a.status()).state, "active");
  await a.activate("b1", second, "rep2");
  await a.create("b1", true);
  assert.equal((await a.status()).state, "revoked");
  assert.equal((await a.status("rep2")).state, "revoked");
  assert.equal((await a.status("never")).state, "none");
});

test("disable signs the phones out; a later code does not bring them back", async () => {
  const { a } = world();
  const { code } = await a.create("b1");
  await a.activate("b1", code);
  await a.admin({ action: "disable", branchId: "b1" });
  assert.equal((await a.status()).state, "revoked");
  await a.create("b1");
  assert.equal((await a.status()).state, "revoked");
});

test("an expired link counts as none even before the TTL deletes it", async () => {
  const { a } = world();
  await a.activate("b1", (await a.create("b1")).code);
  a.now += 181 * 24 * 3600 * 1000;
  assert.equal((await a.status()).state, "none");
});

test("directory: names and ids only, branches with a working code only, no cache", async () => {
  const { a } = world({ "branches/b3": branch("سيدي بشر") });
  assert.deepStrictEqual(await a.directory(), { chains: [], defaultChainId: null });
  await a.create("b1");
  await a.create("b2");
  await a.create("c1");
  await a.admin({ action: "disable", branchId: "b2" });
  await a.admin({ action: "setDefaultChain", chainId: "fath" });
  assert.deepStrictEqual(await a.directory(), {
    chains: [
      { chainId: "fath", nameEn: "Fathalla Market", branches: [{ id: "b1", name: "سموحة" }] },
      { chainId: "carr", nameEn: "كارفور", branches: [{ id: "c1", name: "المعادي" }] },
    ].sort((x, y) => x.nameEn.localeCompare(y.nameEn, "ar")),
    defaultChainId: "fath",
  });
  await a.admin({ action: "setDefaultChain", chainId: "carr" });
  assert.equal((await a.directory()).defaultChainId, "carr");
  await a.admin({ action: "disable", branchId: "c1" });
  assert.equal((await a.directory()).defaultChainId, null);
});

test("two branches with one name get their city", async () => {
  const { a } = world({
    "branches/b1": branch("النصر", { branchCode: "1", city: "القاهرة" }),
    "branches/b2": branch("النصر", { branchCode: "2", city: "الإسكندرية" }),
  });
  await a.create("b1");
  await a.create("b2");
  const names = (await a.directory()).chains[0].branches.map((b) => b.name).sort();
  assert.deepStrictEqual(names, ["النصر (الإسكندرية)", "النصر (القاهرة)"]);
});

test("default chain: must exist; a deleted one is nobody", async () => {
  const { db, a } = world();
  assert.equal(await outcome(a.admin({ action: "setDefaultChain", chainId: "zzz" })), "not-found");
  await a.admin({ action: "setDefaultChain", chainId: "fath" });
  assert.equal((await a.page()).defaultChainId, "fath");
  db.store.delete("retail_chains/fath");
  assert.equal((await a.page("carr")).defaultChainId, null);
  assert.equal((await a.directory()).defaultChainId, null);
});

test("companies: two, none, and a campaign of every branch", async () => {
  const { a } = world({
    "events/e1": campaign("acme", { branchIds: ["b1"], branchNames: ["سموحة"], retailChainId: "" }),
    "events/e2": campaign("beta"),
    "events/e3": campaign("beta", { retailChainId: "" }),
    "events/e4": campaign("off", { isPromoterActive: false }),
    "events/e5": campaign("closed", { isActive: false }),
  });
  const at = async (id, uid) => ids(await a.activate(id, (await a.create(id)).code, uid));
  assert.deepStrictEqual(await at("b1", "u1"), [["acme", ["e1"]], ["beta", ["e2", "e3"]]]);
  assert.deepStrictEqual(await at("b2", "u2"), [["beta", ["e2", "e3"]]]);
  assert.deepStrictEqual(await at("c1", "u3"), [["beta", ["e3"]]]);
});

test("closed campaigns, and ones without isActive, are not even read", async () => {
  const noField = campaign("old");
  delete noField.isActive;
  const { db, a } = world({
    "events/e1": campaign("acme"),
    "events/e2": campaign("closed", { isActive: false }),
    "events/e3": noField,
  });
  const read = [];
  const spy = (q) => ({
    where: (...args) => spy(q.where(...args)),
    select: (...fields) => spy(q.select(...fields)),
    get: async () => {
      const snap = await q.get();
      read.push(...snap.docs.map((d) => d.id));
      return snap;
    },
  });
  const collection = db.collection.bind(db);
  db.collection = (name) => (name === "events" ? spy(collection(name)) : collection(name));
  const r = await a.activate("b1", (await a.create("b1")).code);
  assert.deepStrictEqual([ids(r), read], [[["acme", ["e1"]]], ["e1"]]);
});

test("a campaign that closes while the rep is signed in leaves status", async () => {
  const { db, a } = world({ "events/e1": campaign("acme") });
  await a.activate("b1", (await a.create("b1")).code);
  db.store.get("events/e1").isActive = false;
  const r = await a.status();
  assert.deepStrictEqual([r.state, r.companies], ["active", []]);
});

test("same branches as listCampaignBranches, except a campaign with no isActive", async () => {
  const events = {
    noPromoterField: campaign("a1"),
    twoChains: campaign("a2", { retailChainId: "carr, fath" }),
    namesOnly: campaign("a3", { retailChainId: "", branchNames: ["ستانلي"] }),
    missingBranches: campaign("a4", { retailChainId: "", branchIds: ["deleted"] }),
    noIsActive: campaign("a5", { isActive: undefined }),
  };
  delete events.noIsActive.isActive;
  const { db, a } = world({
    "branches/b1dup": branch("سموحة قديم", { branchCode: "211" }),
    ...Object.fromEntries(Object.entries(events).map(([k, v]) => [`events/${k}`, v])),
  });
  const seen = {};
  for (const id of ["b1", "b2", "c1"]) {
    const r = await a.activate(id, (await a.create(id)).code, `u-${id}`);
    for (const c of r.companies) for (const e of c.campaignIds) (seen[e] = seen[e] || []).push(id);
  }
  for (const id of Object.keys(events)) {
    const link = (await listCampaignBranchesHandler(db, rep("w", "1.1.1.1", { eventId: id }))).branches
      .map((b) => b.id).sort();
    assert.ok(link.length, id);
    assert.deepStrictEqual(seen[id], id === "noIsActive" ? undefined : link, id);
  }
});

test("DEF is no store code: each branch has its own code, both see the campaign", async () => {
  for (const more of [{}, { retailChainId: "", branchIds: ["d2"] }]) {
    const { a } = world({
      "branches/d1": branch("فلمنج", { branchCode: "DEF" }),
      "branches/d2": branch("عجمي", { branchCode: "def" }),
      "events/e1": campaign("acme", more),
    });
    const c1 = (await a.create("d1")).code;
    const c2 = (await a.create("d2")).code;
    assert.deepStrictEqual(ids(await a.activate("d1", c1, "u1")), [["acme", ["e1"]]]);
    assert.deepStrictEqual(ids(await a.activate("d2", c2, "u2")), [["acme", ["e1"]]]);
    assert.equal((await a.directory()).chains[0].branches.length, 2);
    assert.equal((await a.page()).rows.length, 4);
    await a.admin({ action: "disable", branchId: "d1" });
    assert.equal((await a.status("u1")).state, "revoked");
    assert.equal((await a.status("u2")).state, "active");
  }
});

/** b1 holds the code and a phone, then its duplicate b1new becomes the one shown. */
async function moved() {
  const w = world();
  const { code } = await w.a.create("b1");
  await w.a.activate("b1", code);
  w.db.store.set("branches/b1new", branch("سموحة", {
    branchCode: "٢١١", receiptSignature: { storeId: "211" }, createdAt: new Date(),
  }));
  return { ...w, code };
}
const row = async (a) => (await a.page()).rows.find((r) => r.name === "سموحة");

test("duplicate docs are one branch: shown once, the old doc's code still works", async () => {
  const { db, a, code } = await moved();
  assert.deepStrictEqual(await row(a), { id: "b1new", name: "سموحة", state: "active", phones: 1, activeCodes: 1 });
  assert.deepStrictEqual((await a.directory()).chains[0].branches, [{ id: "b1new", name: "سموحة" }]);
  assert.equal((await a.activate("b1new", code, "rep2")).branch.id, "b1new");
  assert.equal((await row(a)).phones, 2);
  const { codes } = await a.admin({ action: "createMissing", chainId: "fath" });
  assert.deepStrictEqual(codes.map((c) => c.branchId), ["b2"]);
  assert.equal(db.store.has("rep_branch_access/b1new"), false);
});

test("duplicate docs: a new code retires the old doc's code, phones by choice", async () => {
  for (const [signOut, state] of [[false, "active"], [true, "revoked"]]) {
    const { a, code } = await moved();
    const { code: fresh } = await a.create("b1new", signOut);
    assert.equal(await outcome(a.activate("b1new", code, "x")), "wrong_code");
    assert.equal((await a.activate("b1new", fresh, "y")).state, "active");
    assert.equal((await a.status()).state, state);
    assert.equal((await row(a)).activeCodes, 1);
  }
});

test("duplicate docs: disable reaches the phone signed in on the old doc", async () => {
  const { a } = await moved();
  await a.admin({ action: "disable", branchId: "b1new" });
  assert.equal((await a.status()).state, "revoked");
  assert.deepStrictEqual((await a.admin({ action: "createMissing", chainId: "fath" })).codes.map((c) => c.branchId), ["b2"]);
});

test("the doc with the link deleted: revoked, even with a duplicate left", async () => {
  const { db, a, code } = await moved();
  db.store.delete("branches/b1");
  assert.equal((await a.status()).state, "revoked");
  assert.equal(await outcome(a.activate("b1new", code, "x")), "wrong_code");
});

test("editing a branch keeps its code and phone; two merged branches keep both codes", async () => {
  const { db, a } = world();
  const { code: one } = await a.create("b1");
  const { code: two } = await a.create("b2");
  await a.activate("b1", one);
  await a.activate("b2", two, "rep2");
  Object.assign(db.store.get("branches/b1"), { branchName: "سموحة الجديد", branchCode: "999" });
  assert.equal((await a.status()).branch.name, "سموحة الجديد");
  db.store.get("branches/b2").branchCode = "999";
  const rows = (await a.page()).rows;
  assert.deepStrictEqual(rows.map((r) => [r.activeCodes, r.phones]), [[2, 2]]);
  await a.activate(rows[0].id, one, "x");
  await a.activate(rows[0].id, two, "y");
  await a.admin({ action: "disable", branchId: rows[0].id });
  assert.equal((await a.status()).state, "revoked");
  assert.equal((await a.status("rep2")).state, "revoked");
});

test("createMissing skips working and switched-off codes; phones older than 30 days are not counted", async () => {
  const { a } = world({ "branches/b3": branch("سيدي بشر") });
  await a.activate("b1", (await a.create("b1")).code);
  await a.create("b2");
  await a.admin({ action: "disable", branchId: "b2" });
  const r = await a.admin({ action: "createMissing", chainId: "fath" });
  assert.deepStrictEqual([r.codes.map((c) => c.name), r.failed], [["سيدي بشر"], 0]);
  assert.equal((await a.activate("b3", r.codes[0].code, "u3")).state, "active");
  a.now += 31 * 24 * 3600 * 1000;
  assert.deepStrictEqual((await a.page()).rows.map((x) => x.phones), [0, 0, 0]);
});

test("only super_admin may use setRepBranchCode; only anonymous reps may sign in", async () => {
  const { db, a } = world();
  for (const role of ["admin", "partner", null]) {
    for (const action of ["status", "create", "createMissing", "disable", "setDefaultChain"]) {
      assert.equal(await outcome(a.admin({ action, branchId: "b1", chainId: "fath" }, role)), "permission-denied");
    }
  }
  const { setRepBranchCodeHandler } = require("../rep_access");
  const anon = rep("r", "1.1.1.1", { action: "create", branchId: "b1" });
  anon.auth.token.role = "super_admin";
  assert.equal(await outcome(setRepBranchCodeHandler(db, anon, a.opts())), "permission-denied");

  for (const handler of [repAccessHandler, repSignInDirectoryHandler]) {
    const req = rep("r", "1.1.1.1", { action: "status" });
    assert.equal(await outcome(handler(db, { ...req, app: undefined }, a.opts())), "failed-precondition");
    assert.equal(await outcome(handler(db, { ...req, auth: null }, a.opts())), "unauthenticated");
    req.auth.token.firebase.sign_in_provider = "password";
    assert.equal(await outcome(handler(db, req, a.opts())), "permission-denied");
  }
});

test("the raw code is in no document and no log line", async () => {
  const lines = [];
  const saved = {};
  for (const k of ["info", "warn", "error"]) {
    saved[k] = logger[k];
    logger[k] = (...x) => lines.push(JSON.stringify(x));
  }
  try {
    const { db, a } = world();
    const codes = [(await a.create("b1")).code];
    codes.push(...(await a.admin({ action: "createMissing", chainId: "fath" })).codes.map((c) => c.code));
    await a.activate("b1", codes[0]);
    const all = JSON.stringify([...db.store]) + lines.join("\n");
    assert.ok(lines.length >= 2);
    assert.equal(codes.length, 2);
    for (const c of codes) {
      assert.ok(!all.includes(c) && !all.includes(c.replace(" ", "")));
    }
    assert.ok(!all.includes(SECRET));
  } finally {
    Object.assign(logger, saved);
  }
});

test("limits: 5 per phone, 20 per address, and a success does not count", async () => {
  const { a } = world();
  const { code } = await a.create("b1");
  for (let i = 0; i < 8; i++) await a.activate("b1", code, "good", "50.0.0.1");
  for (let i = 0; i < 5; i++) assert.equal(await outcome(a.activate("b1", "bad", "bad", "50.0.0.2")), "wrong_code");
  assert.equal(await outcome(a.activate("b1", code, "bad", "50.0.0.3")), "throttled");
  a.now += 15 * 60 * 1000;
  assert.equal(await outcome(a.activate("b1", code, "bad", "50.0.0.3")), "ok");
  for (let i = 0; i < 20; i++) await outcome(a.activate("b1", "bad", `p${i}`, "50.0.0.4"));
  assert.equal(await outcome(a.activate("b1", code, "fresh", "50.0.0.4")), "throttled");
  assert.equal(await outcome(a.activate("b1", code, "fresh", "50.0.0.5")), "ok");
});

test("limits: 300 wrong codes a day per address", async () => {
  const { a } = world();
  const { code } = await a.create("b1");
  for (let i = 0; i < 300; i++) {
    if (i % 20 === 0) a.now += 10 * 60 * 1000;
    assert.equal(await outcome(a.activate("b1", "bad", `p${i}`, "50.0.0.9")), "wrong_code");
  }
  a.now += 10 * 60 * 1000;
  assert.equal(await outcome(a.activate("b1", code, "fresh", "50.0.0.9")), "throttled");
});

test("the address bucket: IPv4 as is, IPv6 per /64", () => {
  assert.equal(ipBucket("41.2.3.4"), "41.2.3.4");
  assert.equal(ipBucket("::ffff:41.2.3.4"), "41.2.3.4");
  const one = ipBucket("2a02:1:2:3::1");
  assert.equal(ipBucket("2A02:0001:2:3:aaaa:bbbb:cccc:dddd"), one);
  assert.notEqual(ipBucket("2a02:1:2:4::1"), one);
  assert.notEqual(ipBucket("2a02:1:2::1"), one);
  assert.equal(ipBucket("garbage"), "unknown");
});
