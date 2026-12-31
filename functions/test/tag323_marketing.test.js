/** TAG-323: who the marketing token is for, who the other callables refuse, and which campaigns are in a branch. */
const test = require("node:test");
const assert = require("node:assert/strict");
process.env.GCLOUD_PROJECT = process.env.GCLOUD_PROJECT || "demo-tashil";
const p = require("../portal_people");
const { refusePeople } = require("../caller_guard");
const { marketingViewHandler, runsIn, branchIn, stateOf } = require("../marketing_view");
const { branchGroups } = require("../rep_access");
const { listBranchReceiptsHandler } = require("../list_branch_receipts");
const { buildRepView } = require("../rep_view");
const { cleanFields } = require("../campaign_edit_save")._test || require("../campaign_edit_save");
const { fakeDb } = require("./support/fake_firestore");

const person = (more = {}) => ({ kind: "marketing", status: "approved", credVersion: 3, branchIds: ["b1"], companies: {}, ...more });

test("the marketing token is only for an approved marketing person", () => {
  assert.deepEqual(p.marketingTokenSpec("u1", person()), {
    uid: "u1", claims: { role: "marketing", credVersion: 3, personId: "u1" },
  });
  const company = { status: "approved", credVersion: 1, companies: { acme: { role: "agency_ops", access: "ops" } } };
  for (const x of [null, {}, company, person({ status: "pending" }), person({ status: "disabled" }), person({ kind: "Marketing" })]) {
    assert.equal(p.marketingTokenSpec("u1", x), null);
  }
  assert.equal(p.marketingTokenSpec("", person()), null);
});

test("an approved marketing person writes for no company (TAG-322's check)", async () => {
  const db = fakeDb({ "portal_people/u1": person({ name: "منى" }) });
  const token = p.marketingTokenSpec("u1", person()).claims;
  await assert.rejects(p.assertActivePerson(db, { uid: "u1", token }, "acme"), (e) => e.details.reason === "person_inactive");
});

const sessions = {
  marketing: { role: "marketing", personId: "u1", credVersion: 1 },
  noCompanyYet: { personId: "u1" },
};

test("every callable refuses a marketing token and a person with no company, except the ones named here", async () => {
  const functions = require("../index");
  // Their own checks: the marketing page itself, signing up and in, and a log line.
  const open = {
    marketing: ["marketingView", "portalJoin", "partnerPortalInfo", "partnerPortalLogin", "portalSession", "logReceiptSaveFailure"],
    noCompanyYet: ["portalJoin", "partnerPortalInfo", "partnerPortalLogin", "portalSession", "logReceiptSaveFailure"],
  };
  const names = Object.keys(functions).filter((n) => functions[n].__endpoint && functions[n].__endpoint.callableTrigger);
  assert.ok(names.length > 20, `${names.length} callables`);
  for (const [who, token] of Object.entries(sessions)) {
    for (const name of names.filter((n) => !open[who].includes(n))) {
      const request = { app: {}, auth: { uid: "u1", token }, rawRequest: { headers: {} }, data: { imagePayload: "x" } };
      await assert.rejects(async () => functions[name].run(request), (e) => {
        assert.equal(e.code, "permission-denied", `${name} for ${who}: ${e.code} ${e.message}`);
        return true;
      }, `${name} answered ${who}`);
    }
  }
});

test("a rep, the staff and a person working for a company are not refused by the guard", () => {
  for (const token of [{}, { role: "admin" }, { role: "partner" }, { role: "partner", personId: "u1" }]) {
    assert.doesNotThrow(() => refusePeople({ uid: "u1", token }));
  }
  assert.doesNotThrow(() => refusePeople(null));
});

test("a portal reads the branch history of its own company's campaigns only", async () => {
  const event = { isActive: true, companySlug: "acme", branchNames: ["سموحة"], branchIds: ["b1"] };
  const call = (token) => listBranchReceiptsHandler(fakeDb({ "events/e1": event }), {
    app: {}, auth: { uid: "u1", token }, rawRequest: { headers: {} }, data: { campaignId: "e1", branchName: "سموحة" },
  });
  const other = { message: /another company/ };
  await assert.rejects(call({ role: "partner", companySlug: "beta" }), other);
  await assert.rejects(call({ role: "partner" }), other);
  await assert.rejects(call({ role: "partner", companySlug: "acme", lockedEventId: "e2" }), other);
  for (const token of [{}, { role: "partner", companySlug: "ACME" }, { role: "partner", companySlug: "acme", lockedEventId: "e1" }]) {
    await assert.doesNotReject(call(token));
  }
});

const branches = [
  { id: "f1", data: { retailChainId: "fath", branchName: "سموحة", branchCode: "211" } },
  { id: "f1b", data: { retailChainId: "fath", branchName: "فتح الله سموحة", branchCode: "211" } },
  { id: "f2", data: { retailChainId: "fath", branchName: "سموحة ميني", branchCode: "212" } },
  { id: "c1", data: { retailChainId: "carr", branchName: "سموحة", branchCode: "211" } },
];
const groups = branchGroups(branches).map((g) => ({
  ...g, chainId: g.chosen.data.retailChainId, names: g.ids.map((id) => branches.find((b) => b.id === id).data.branchName),
}));
const directory = { groups };
const group = (id) => groups.find((g) => g.ids.includes(id));
/** f = سموحة with two docs, m = سموحة ميني, c = the other chain's سموحة. */
const where = (ev) => [["f", "f1"], ["m", "f2"], ["c", "c1"]].filter(([, id]) => runsIn(ev, group(id), directory)).map(([k]) => k).join("");

test("a campaign is in a branch by id, else by whole name; a list wins over the chain it also names", () => {
  assert.equal(group("f1"), group("f1b"));
  assert.equal(where({}), "fmc");
  assert.equal(where({ retailChainId: "fath" }), "fm");
  assert.equal(where({ retailChainId: "carr, fath" }), "fmc");
  assert.equal(where({ isAllBranches: true, retailChainId: "carr" }), "c");
  assert.equal(where({ isAllBranches: false, retailChainId: "fath", branchIds: ["f2"], branchNames: ["سموحة ميني"] }), "m");
  assert.equal(where({ isAllBranches: false, retailChainId: "fath", branchIds: ["f1b"], branchNames: ["أي اسم"] }), "f");
  assert.equal(where({ isAllBranches: false, branchIds: ["c1"], branchNames: ["سموحة"] }), "c");
  assert.equal(where({ isAllBranches: false, branchNames: ["سموحة"], retailChainId: "fath" }), "f");
  assert.equal(where({ isAllBranches: false, branchIds: ["deleted"], branchNames: ["سموحة ميني"] }), "m");
  assert.equal(where({ isAllBranches: false, branchIds: ["deleted"], branchNames: [] }), "");
});

test("receipts of a branch: all its ids and names, but no name another branch of the campaign has too", () => {
  const of = (ev, id) => { const b = branchIn(ev, group(id), directory); return [[...b.ids].sort(), [...b.names].sort()]; };
  assert.deepEqual(of({ retailChainId: "fath" }, "f1b"), [["f1", "f1b"], ["سموحة", "فتح الله سموحة"]]);
  assert.deepEqual(of({}, "f1"), [["f1", "f1b"], ["فتح الله سموحة"]]);
  assert.deepEqual(of({}, "c1"), [["c1"], []]);
  assert.deepEqual(of({ branchIds: ["f1"], branchNames: ["سموحة قديم"] }, "f1")[1], ["سموحة", "سموحة قديم", "فتح الله سموحة"].sort());
});

test("ended after its last Cairo day, stopped before it", () => {
  const at = (v) => Date.parse(v);
  const ev = (more = {}) => ({ isActive: true, endDate: new Date("2026-12-29T22:00:00Z"), ...more }); // 30 Dec in Cairo
  assert.equal(stateOf(ev(), at("2026-12-30T21:59:00Z")), "running");
  assert.equal(stateOf(ev(), at("2026-12-30T22:00:00Z")), "ended");
  assert.equal(stateOf(ev({ isActive: false }), at("2026-12-30T21:59:00Z")), "stopped");
  assert.equal(stateOf(ev({ isActive: false }), at("2026-12-30T22:00:00Z")), "ended");
  assert.equal(stateOf(ev({ isPromoterActive: false }), at("2026-12-30T12:00:00Z")), "stopped");
});

test("agencyName: empty, 80 and 81 characters", () => {
  const name = (v) => cleanFields({ agencyName: v }).agencyName;
  assert.equal(name(""), "");
  assert.equal(name(null), "");
  assert.equal(name("  وكالة   النجوم "), "وكالة النجوم");
  assert.equal(name("ن".repeat(80)).length, 80);
  for (const v of ["ن".repeat(81), 5, {}, ["x"]]) assert.throws(() => name(v), (e) => e.code === "invalid-argument");
});

test("the rep app's copy of a campaign has no agency name", () => {
  const base = buildRepView({ eventName: "عرض", agencyName: "وكالة", isActive: true }, []).get("base");
  assert.equal(base.eventName, "عرض");
  assert.equal("agencyName" in base, false);
});

test("two branches of a chain with one name and no city are told apart by their code", () => {
  const { branchLabels } = require("../rep_access");
  const doc = (id, branchName, branchCode, city = "") => ({ id, data: { retailChainId: "f", branchName, branchCode, city } });
  const labels = [...branchLabels(branchGroups([
    doc("a", "سموحة", "211"), doc("b", "سموحة", "212"), doc("c", "نيس", "213", "دمنهور"), doc("d", "نيس", "214", "طنطا"), doc("e", "ميامي", "215"),
  ])).values()];
  assert.deepEqual(labels, ["سموحة - 211", "سموحة - 212", "نيس (دمنهور)", "نيس (طنطا)", "ميامي"]);
});

test("a manager's home branch missing from the kept copy is read again, not refused", async () => {
  const { marketingViewHandler } = require("../marketing_view");
  const branch = (branchName, branchCode) => ({ retailChainId: "fath", branchName, branchCode });
  const db = fakeDb({
    "retail_chains/fath": { name: "فتح الله" }, "branches/b2": branch("ميامي", "212"),
    "portal_people/u2": person({ branchIds: ["b2"] }), "portal_people/u1": person({ manager: true }),
  });
  const ask = (uid, data) => marketingViewHandler(db, {
    app: {}, auth: { uid, token: { role: "marketing", personId: uid, credVersion: 3 } }, rawRequest: { headers: {} }, data,
  });
  await ask("u2", { action: "campaigns" }); // the copy is kept without b1
  db.store.set("branches/b1", branch("سموحة", "211"));
  const out = await ask("u1", { action: "campaigns", branchId: "b2" });
  assert.deepEqual(out.branches.map((b) => b.id), ["b1", "b2"]);
});

test("TAG-394: receipts of one day: `since` and `before` bound it, a wrong `since` is refused", async () => {
  const first = Date.parse("2026-01-14T22:00:00.000Z");
  const last = first + 864e5 - 1;
  const now = first + 36e5 * 40;
  const at = { older: first - 1, first, mid: first + 36e5, last, next: last + 1 };
  const db = fakeDb({
    "portal_people/m1": person({ credVersion: 1, name: "منى" }),
    "retail_chains/c1": { name: "سلسلة" },
    "branches/b1": { retailChainId: "c1", branchName: "سموحة", branchCode: "211" },
    "events/e1": {
      isActive: true, isPromoterActive: true, companySlug: "acme", isAllBranches: false, retailChainId: "c1", branchIds: ["b1"], branchNames: ["سموحة"],
      startDate: new Date(first - 864e5), endDate: new Date(now + 864e5),
    },
    ...Object.fromEntries(Object.entries(at).map(([id, ms]) => [`receipts_transactions/${id}`, {
      campaignId: "e1", branch_id: "b1", branch_detected: "سموحة", status: "accepted", timestamp: new Date(ms),
    }])),
  });
  const ask = async (data) => (await marketingViewHandler(db, {
    app: {}, rawRequest: { headers: {}, ip: "127.0.0.1" }, data: { action: "receipts", branchId: "b1", campaignId: "e1", ...data },
    auth: { uid: "m1", token: { role: "marketing", personId: "m1", credVersion: 1, firebase: { sign_in_provider: "custom" } } },
  }, { now })).receipts.map((r) => r.id);
  const since = new Date(first).toISOString();
  const before = new Date(last).toISOString();
  assert.deepEqual(await ask({ since, before }), ["last", "mid", "first"]);
  assert.deepEqual(await ask({ before }), ["last", "mid", "first", "older"], "an older app");
  assert.deepEqual(await ask({}), ["next", "last", "mid", "first", "older"]);
  await assert.rejects(ask({ since: "yesterday" }), { code: "invalid-argument" });
});
