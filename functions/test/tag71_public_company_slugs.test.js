const test = require("node:test");
const assert = require("node:assert");
const {
  catalogSlugs,
  isCampaignRunning,
  shouldRecompute,
  affectedSlugs,
  planPublicSlugs,
  recomputePublicSlugs,
  reconcilePublicSlugs,
  dedupeBranches,
  branchesForEvent,
  projectBranch,
  listCampaignBranchesHandler,
  SENTINEL_ID,
  setRulesSentinel,
  isRulesSentinelSet,
} = require("../public_company_slugs");

/** Minimal in-memory Firestore: collections of {id: data}. */
function memDb(init = {}) {
  const cols = {};
  for (const [name, docs] of Object.entries(init)) cols[name] = new Map(Object.entries(docs));
  const col = (name) => (cols[name] = cols[name] || new Map());
  const snapOf = (id, data) => ({ id, exists: data !== undefined, data: () => (data === undefined ? undefined : { ...data }) });
  const query = (name) => ({
    select: () => query(name),
    limit: () => query(name),
    get: async () => {
      const docs = [...col(name).entries()].map(([id, d]) => snapOf(id, d));
      return { docs, size: docs.length };
    },
  });
  const db = {
    cols,
    writes: 0,
    collection: (name) => ({
      ...query(name),
      doc: (id) => ({
        id,
        get: async () => snapOf(id, col(name).get(id)),
        set: async (data) => { db.writes++; col(name).set(id, { ...data }); },
        delete: async () => { db.writes++; col(name).delete(id); },
      }),
    }),
    runTransaction: async (fn) => fn({
      get: async () => ({ exists: false, data: () => ({}) }),
      set: () => {},
    }),
  };
  return db;
}

const slugsIn = (db) => [...(db.cols.public_company_slugs || new Map()).keys()].sort();

// ------------------------------------------------------------- slugs + state

test("catalogSlugs matches CompanyCatalogCache.catalogSlugs", () => {
  assert.deepStrictEqual(catalogSlugs(" Unilever "), ["512", "unilever"]);
  assert.deepStrictEqual(catalogSlugs("512"), ["512", "unilever"]);
  assert.deepStrictEqual(catalogSlugs("يونيليفر"), ["512", "unilever"]);
  assert.deepStrictEqual(catalogSlugs("DevCo-Choco"), ["devco-choco"]);
  assert.deepStrictEqual(catalogSlugs(""), []);
  assert.deepStrictEqual(catalogSlugs(null), []);
  assert.deepStrictEqual(catalogSlugs("a/b"), []);
});

test("isCampaignRunning uses the EventModel defaults", () => {
  assert.strictEqual(isCampaignRunning({}), true); // no isActive, no isPromoterActive
  assert.strictEqual(isCampaignRunning({ isActive: true }), true); // no isPromoterActive
  assert.strictEqual(isCampaignRunning({ isPromoterActive: true }), true); // no isActive
  assert.strictEqual(isCampaignRunning({ isActive: false }), false); // explicit false
  assert.strictEqual(isCampaignRunning({ isActive: true, isPromoterActive: false }), false);
  assert.strictEqual(isCampaignRunning({ isActive: false, isPromoterActive: true }), false);
  assert.strictEqual(isCampaignRunning(null), false);
});

test("shouldRecompute: early exit unless isActive/isPromoterActive/companySlug changed", () => {
  const ev = { isActive: true, companySlug: "acme", allocatedPrizes: [{ remainingQuantity: 3 }] };
  assert.strictEqual(shouldRecompute(ev, { ...ev, allocatedPrizes: [{ remainingQuantity: 2 }] }), false);
  assert.strictEqual(shouldRecompute(ev, { ...ev, isActive: false }), true);
  assert.strictEqual(shouldRecompute(ev, { ...ev, isPromoterActive: false }), true);
  assert.strictEqual(shouldRecompute(ev, { ...ev, companySlug: "other" }), true);
  assert.strictEqual(shouldRecompute(null, ev), true);
  assert.strictEqual(shouldRecompute(ev, null), true);
});

test("affectedSlugs covers the old and the new company", () => {
  assert.deepStrictEqual(affectedSlugs({ companySlug: "acme" }, { companySlug: "Unilever" }).sort(), ["512", "acme", "unilever"]);
});

// ------------------------------------------------------------- trigger recompute

async function write(db, id, after) {
  const before = db.cols.events && db.cols.events.get(id);
  if (after === null) db.cols.events.delete(id); else (db.cols.events = db.cols.events || new Map()).set(id, after);
  if (!shouldRecompute(before || null, after)) return false;
  await recomputePublicSlugs(db, affectedSlugs(before || null, after));
  return true;
}

test("activate, close, last campaign closes", async () => {
  const db = memDb({ events: {} });
  await write(db, "e1", { companySlug: "acme", isActive: true, isPromoterActive: true });
  await write(db, "e2", { companySlug: "acme", isActive: true });
  assert.deepStrictEqual(slugsIn(db), ["acme"]);
  assert.deepStrictEqual(db.cols.public_company_slugs.get("acme").eventIds, ["e1", "e2"]);
  await write(db, "e1", { companySlug: "acme", isActive: false });
  assert.deepStrictEqual(slugsIn(db), ["acme"]);
  await write(db, "e2", { companySlug: "acme", isActive: true, isPromoterActive: false });
  assert.deepStrictEqual(slugsIn(db), []);
});

test("legacy campaigns without isActive / isPromoterActive count as running; explicit false does not", async () => {
  const db = memDb({ events: {} });
  await write(db, "a", { companySlug: "no-promoter-flag", isActive: true });
  await write(db, "b", { companySlug: "no-active-flag", isPromoterActive: true });
  await write(db, "c", { companySlug: "no-flags" });
  await write(db, "d", { companySlug: "off", isActive: false });
  assert.deepStrictEqual(slugsIn(db), ["no-active-flag", "no-flags", "no-promoter-flag"]);
});

test("uppercase slug and Unilever aliases write both catalog slugs", async () => {
  const db = memDb({ events: {} });
  await write(db, "u1", { companySlug: "Unilever ", isActive: true });
  await write(db, "c1", { companySlug: "DevCo-Choco", isActive: true });
  assert.deepStrictEqual(slugsIn(db), ["512", "devco-choco", "unilever"]);
});

test("two Unilever campaigns ('unilever' and 'Unilever '): closing one keeps the docs", async () => {
  const db = memDb({ events: {} });
  await write(db, "u1", { companySlug: "unilever", isActive: true });
  await write(db, "u2", { companySlug: "Unilever ", isActive: true });
  await write(db, "u1", { companySlug: "unilever", isActive: false });
  assert.deepStrictEqual(slugsIn(db), ["512", "unilever"]);
  assert.deepStrictEqual(db.cols.public_company_slugs.get("512").eventIds, ["u2"]);
});

test("two campaigns closed together (any order, replayed) end with no doc", async () => {
  const db = memDb({ events: {
    x: { companySlug: "acme", isActive: true },
    y: { companySlug: "acme", isActive: true },
  } });
  await recomputePublicSlugs(db, ["acme"]);
  db.cols.events.set("x", { companySlug: "acme", isActive: false });
  db.cols.events.set("y", { companySlug: "acme", isActive: false });
  await Promise.all([recomputePublicSlugs(db, ["acme"]), recomputePublicSlugs(db, ["acme"])]);
  await recomputePublicSlugs(db, ["acme"]); // retried trigger
  assert.deepStrictEqual(slugsIn(db), []);
});

test("companySlug change recomputes the old and the new company", async () => {
  const db = memDb({ events: {} });
  await write(db, "e1", { companySlug: "old-co", isActive: true });
  await write(db, "e1", { companySlug: "new-co", isActive: true });
  assert.deepStrictEqual(slugsIn(db), ["new-co"]);
});

test("delete removes the slug when it was the last running campaign", async () => {
  const db = memDb({ events: {} });
  await write(db, "e1", { companySlug: "acme", isActive: true });
  await write(db, "e1", null);
  assert.deepStrictEqual(slugsIn(db), []);
});

test("a claim writing only allocatedPrizes does not recompute", async () => {
  const db = memDb({ events: {} });
  await write(db, "e1", { companySlug: "acme", isActive: true, allocatedPrizes: [{ remainingQuantity: 5 }] });
  const before = db.writes;
  const ran = await write(db, "e1", { companySlug: "acme", isActive: true, allocatedPrizes: [{ remainingQuantity: 4 }] });
  assert.strictEqual(ran, false);
  assert.strictEqual(db.writes, before);
});

// ------------------------------------------------------------- reconcile (backfill)

test("reconcile: dry-run writes nothing; apply writes; second run is all unchanged", async () => {
  const db = memDb({
    events: {
      a: { companySlug: "acme", isActive: true },
      u: { companySlug: "Unilever", isActive: true },
      z: { companySlug: "zed", isActive: false },
    },
    public_company_slugs: { stale: { slug: "stale", eventIds: ["gone"] } },
  });
  const dry = await reconcilePublicSlugs(db, { apply: false });
  assert.deepStrictEqual(dry.set.map((r) => r.slug), ["512", "acme", "unilever"]);
  assert.deepStrictEqual(dry.delete.map((r) => r.slug), ["stale"]);
  assert.strictEqual(db.writes, 0);
  await reconcilePublicSlugs(db, { apply: true });
  assert.deepStrictEqual(slugsIn(db), ["512", "acme", "unilever"]);
  const again = await reconcilePublicSlugs(db, { apply: false });
  assert.strictEqual(again.set.length, 0);
  assert.strictEqual(again.delete.length, 0);
  assert.strictEqual(again.skip.length, 3);
});

test("planPublicSlugs scoped to given slugs leaves other slugs alone", () => {
  const plan = planPublicSlugs([{ id: "a", data: { companySlug: "acme" } }],
    new Map([["other", { eventIds: ["o"] }]]), ["acme"]);
  assert.deepStrictEqual(plan.set.map((r) => r.slug), ["acme"]);
  assert.strictEqual(plan.delete.length, 0);
});

// ------------------------------------------------------------- branches

const ts = (ms) => ({ toMillis: () => ms });
const B = (id, data) => ({ id, data });

const branches = [
  B("b1", { retailChainId: "fathalla", retailChainName: "فتح الله", branchName: "فرع طنطا", branchCode: "231", city: "طنطا", address: "x",
    receiptSignature: { storeId: "231", receiptPattern: "r", posNumberPattern: "p", taxNumber: "t", hotline: "h",
      headerKeywords: ["k"], commercialReg: "SECRET-CR", footerKeywords: ["f"], sampleReceiptUrl: "u" },
    pendingEnrichment: { storeId: "x" }, createdAt: ts(1) }),
  // duplicate of b1 by code (Arabic-Indic digits), newer, no signature -> b1 kept (has signature)
  B("b1-dup", { retailChainId: "fathalla", branchName: "فرع طنطا 2", branchCode: "٢٣١", createdAt: ts(9) }),
  // two dups by code, neither has signature: newest wins
  B("c-old", { retailChainId: "kazyon", branchName: "كازيون أ", branchCode: "77", createdAt: ts(1) }),
  B("c-new", { retailChainId: "kazyon", branchName: "كازيون ب", branchCode: "77", createdAt: ts(5) }),
  B("n1", { retailChainId: "spinneys", branchName: "سبينس المعادي" }),
];

test("dedupeBranches matches _deduplicateBranchList (signature first, then newest; sorted by name)", () => {
  const out = dedupeBranches(branches).map((b) => b.id);
  assert.deepStrictEqual(out.sort(), ["b1", "c-new", "n1"].sort());
  const names = dedupeBranches(branches).map((b) => b.data.branchName);
  assert.deepStrictEqual(names, [...names].sort());
});

test("branchesForEvent: no filters -> all; branchNames only -> those; no match -> all", () => {
  assert.strictEqual(branchesForEvent(branches, {}).length, 3);
  assert.deepStrictEqual(branchesForEvent(branches, { branchNames: [" سبينس المعادي "] }).map((b) => b.id), ["n1"]);
  assert.deepStrictEqual(branchesForEvent(branches, { retailChainId: "Kazyon" }).map((b) => b.id), ["c-new"]);
  assert.strictEqual(branchesForEvent(branches, { branchNames: ["غير موجود"] }).length, 3);
  assert.deepStrictEqual(branchesForEvent([], {}), []);
});

test("projectBranch returns only scan fields (branchCode, retailChainName, signature subset)", () => {
  const p = projectBranch(branches[0]);
  assert.deepStrictEqual(Object.keys(p).sort(),
    ["address", "branchCode", "branchName", "city", "id", "receiptSignature", "retailChainId", "retailChainName"]);
  assert.strictEqual(p.branchCode, "231");
  assert.strictEqual(p.retailChainName, "فتح الله");
  assert.deepStrictEqual(Object.keys(p.receiptSignature).sort(),
    ["headerKeywords", "hotline", "posNumberPattern", "receiptPattern", "storeId", "taxNumber"]);
  assert.ok(!JSON.stringify(p).includes("SECRET-CR"));
  assert.ok(!("receiptSignature" in projectBranch(branches[4])));
});

const req = (eventId, extra = {}) => ({ app: {}, auth: { uid: "rep" }, data: { eventId }, rawRequest: { ip: "1.1.1.1", headers: {} }, ...extra });

test("listCampaignBranches: running campaign only; same branches as getBranchesForEvent", async () => {
  const db = memDb({
    events: {
      all: { isActive: true, companySlug: "acme" },
      names: { isActive: true, branchNames: ["سبينس المعادي"] },
      off: { isActive: false },
      promoOff: { isActive: true, isPromoterActive: false },
    },
    branches: Object.fromEntries(branches.map((b) => [b.id, b.data])),
  });
  const all = await listCampaignBranchesHandler(db, req("all"));
  assert.deepStrictEqual(all.branches.map((b) => b.id).sort(), ["b1", "c-new", "n1"]);
  const names = await listCampaignBranchesHandler(db, req("names"));
  assert.deepStrictEqual(names.branches.map((b) => b.id), ["n1"]);
  await assert.rejects(listCampaignBranchesHandler(db, req("off")), /not open/);
  await assert.rejects(listCampaignBranchesHandler(db, req("promoOff")), /not open/);
  await assert.rejects(listCampaignBranchesHandler(db, req("missing")), /not found/);
  await assert.rejects(listCampaignBranchesHandler(db, req("all", { app: undefined })), /App Check/);
  await assert.rejects(listCampaignBranchesHandler(db, req("all", { auth: undefined })), /Sign-in/);
  await assert.rejects(listCampaignBranchesHandler(db, req("")), /eventId/);
  await assert.rejects(listCampaignBranchesHandler(db, req("a/b")), /eventId/);
});

// ------------------------------------------------- review 939789a0 notes 1+2

test("race: a trigger that read stale events re-reads after its write and fixes the doc", async () => {
  const db = memDb({ events: { x: { companySlug: "acme", isActive: true } } });
  await recomputePublicSlugs(db, ["acme"]); // acme -> [x]
  const stale = new Map(db.cols.events); // trigger A's view: x running... then x closes
  stale.set("x", { companySlug: "acme", isActive: false }); // A sees x closed, y not yet open
  // Commit both writes: x closes, y opens. Trigger B (for y) runs first and wins the read.
  db.cols.events.set("x", { companySlug: "acme", isActive: false });
  db.cols.events.set("y", { companySlug: "acme", isActive: true });
  await recomputePublicSlugs(db, ["acme"]);
  assert.deepStrictEqual(db.cols.public_company_slugs.get("acme").eventIds, ["y"]);
  // Trigger A: its first events read is stale -> deletes the doc, then verifies.
  let reads = 0;
  const staleDb = {
    ...db,
    collection: (name) => {
      const c = db.collection(name);
      if (name !== "events") return c;
      return { ...c, select: () => ({ get: async () => {
        reads++;
        const src = reads === 1 ? stale : db.cols.events;
        return { docs: [...src.entries()].map(([id, d]) => ({ id, exists: true, data: () => ({ ...d }) })) };
      } }) };
    },
  };
  const res = await recomputePublicSlugs(staleDb, ["acme"]);
  assert.strictEqual(res.rounds, 2, "stale write + fix");
  assert.deepStrictEqual(db.cols.public_company_slugs.get("acme").eventIds, ["y"]);
});

test("recompute with nothing to change writes nothing and does one read", async () => {
  const db = memDb({ events: { x: { companySlug: "acme", isActive: true } } });
  await recomputePublicSlugs(db, ["acme"]);
  const w = db.writes;
  const res = await recomputePublicSlugs(db, ["acme"]);
  assert.strictEqual(res.rounds, 0);
  assert.strictEqual(db.writes, w);
});

test("sentinel _ready is never a company slug and reconcile keeps it", async () => {
  assert.deepStrictEqual(catalogSlugs("_ready"), []);
  assert.deepStrictEqual(catalogSlugs(" _READY "), []);
  const db = memDb({ events: { x: { companySlug: "acme", isActive: true } } });
  assert.strictEqual(await isRulesSentinelSet(db), false);
  await setRulesSentinel(db, true);
  assert.strictEqual(await isRulesSentinelSet(db), true);
  const plan = await reconcilePublicSlugs(db, { apply: true });
  assert.ok(!plan.delete.some((r) => r.slug === SENTINEL_ID));
  assert.ok(!plan.skip.some((r) => r.slug === SENTINEL_ID));
  assert.deepStrictEqual(slugsIn(db), [SENTINEL_ID, "acme"].sort());
  // A campaign whose slug is "_ready" never touches the sentinel.
  db.cols.events.set("bad", { companySlug: "_ready", isActive: false });
  await reconcilePublicSlugs(db, { apply: true });
  assert.strictEqual(await isRulesSentinelSet(db), true);
  await setRulesSentinel(db, false);
  assert.strictEqual(await isRulesSentinelSet(db), false);
});

test("listCampaignBranches warns when the branches read hits the limit", async () => {
  const branches = {};
  for (let i = 0; i < 5000; i++) branches[`b${i}`] = { branchName: `B${i}` };
  const db = memDb({ events: { e1: { isActive: true } }, branches });
  const warns = [];
  const orig = console.warn;
  console.warn = (...a) => warns.push(a);
  let res;
  try {
    res = await listCampaignBranchesHandler(db, req("e1"));
  } finally { console.warn = orig; }
  assert.strictEqual(res.branches.length, 5000);
  assert.ok(warns.some((a) => String(a[0]).includes("hit the limit")));
});

test("recompute stops after verifyRounds writes, checks the last one, and warns if never settled", async () => {
  const db = memDb({ events: { x: { companySlug: "acme", isActive: true } } });
  // A slugs collection that silently drops writes: the plan never empties.
  const sticky = {
    ...db,
    collection: (name) => {
      const c = db.collection(name);
      if (name !== "public_company_slugs") return c;
      return { ...c, doc: (id) => ({ ...c.doc(id), set: async () => {}, delete: async () => {} }) };
    },
  };
  const warns = [];
  const orig = console.warn;
  console.warn = (...a) => warns.push(a);
  let res;
  try { res = await recomputePublicSlugs(sticky, ["acme"], { verifyRounds: 2 }); } finally { console.warn = orig; }
  assert.strictEqual(res.rounds, 2);
  assert.strictEqual(res.settled, false);
  assert.ok(warns.some((a) => String(a[0]).includes("still changing")));
  const ok = await recomputePublicSlugs(db, ["acme"], { verifyRounds: 2 });
  assert.strictEqual(ok.rounds, 1);
  assert.strictEqual(ok.settled, true);
});
