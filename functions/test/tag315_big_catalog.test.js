// TAG-315: companies with thousands of items.
const test = require("node:test");
const assert = require("node:assert/strict");
const guess = require("../catalog_close_guess");
const { loadScanRules } = require("../scan");
const { scanSwitches } = require("../scan_switch");
const { resolveReceiptProductSetsHandler } = require("../campaign_product_set");
const { resolveReceiptCatalogHandler, loadCatalog, productsForLines, _test } = require("../receipt_catalog");
const { split, readPacked, writePacked, COLLECTION } = require("../packed_catalog");
const { buildProductSetDocs, productSetSummary, candidatesFromDocs, hydrateRuleFromCandidates } = require("../product_set");
const { fakeDb } = require("./helpers/fake_firestore");

// ------------------------------------------------------------- made-up items

const BRANDS = "كادبورى,جلاكسى,سنيكرز,تويكس,باونتى,مارس,اوريو,بيمبو,توينكز,فريسكا,هوهوز,مكفتيز,لوكس,دوف,سيجنال,كلير,كنور,ليبتون,نسكافيه,ماجى,هاينز,برسيل,اريال,تايد,داونى".split(",");
const TYPES = "شوكولاتة,بسكويت,كيك,ويفر,شامبو,صابون,مسحوق,عصير,لبن,زبادى,جبنة,مناديل,صلصة,شوربة,قهوة".split(",");
const FLAVOURS = "سادة,بالبندق,بالفراولة,بالكراميل,بالفانيليا,باللوز,بالليمون,بالنعناع,بالحليب,بالمانجو".split(",");
const SIZES = "50جم,80جم,100جم,120جم,200جم,400جم,1ق,6ق".split(",");

/** mulberry32: the same items and receipts in every run. */
function random(seed) {
  let s = seed;
  return (n) => {
    s = (s + 0x6d2b79f5) | 0;
    let t = Math.imul(s ^ (s >>> 15), 1 | s);
    t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
    return ((t ^ (t >>> 14)) >>> 0) % n;
  };
}

function ean(i) {
  const b = `622${String(i * 7 + 100000000).padStart(9, "0")}`;
  const sum = [...b].reduce((t, d, k) => t + Number(d) * (k % 2 ? 3 : 1), 0);
  return b + ((10 - (sum % 10)) % 10);
}

function madeUpItems(count) {
  const rnd = random(11);
  const names = new Set();
  while (names.size < count) names.add([BRANDS, TYPES, FLAVOURS, SIZES].map((l) => l[rnd(l.length)]).join(" "));
  return [...names].map((productName, i) => ({ id: `p${String(i).padStart(5, "0")}`, productName, barcode: ean(i) }));
}

const ITEMS = madeUpItems(4000);
const TILL_WIDTH = 17;

// ------------------------------------------------------- cut names, big offer

async function countCutNames(inOffer, setLookupLines) {
  const listed = ITEMS.filter(inOffer);
  const whole = {
    id: "r1", ruleTitle: "r1", triggerProduct: "x", conditionType: "by_spend", minSpend: 300, minQuantity: 1,
    selectedBarcodes: listed.map((p) => p.barcode), selectedProductNames: listed.map((p) => p.productName),
    rewardType: "game_spin", rewardValue: "1", allowMultipliers: true, matchBrandWords: false,
  };
  const { docs } = buildProductSetDocs([whole], "v1");
  const setBacked = { ...whole, ...productSetSummary(whole), productSetVersion: "v1" };
  delete setBacked.selectedBarcodes;
  delete setBacked.selectedProductNames;
  const scan = loadScanRules({
    loadMembers: async (_, lines) => {
      const r = hydrateRuleFromCandidates(setBacked, candidatesFromDocs(docs, "v1", lines));
      return { r1: { productSetVersion: "v1", selectedBarcodes: r.selectedBarcodes, selectedProductNames: r.selectedProductNames } };
    },
  });
  const offer = new Set(whole.selectedBarcodes);
  const index = _test.buildIndex(ITEMS);
  const rnd = random(5);
  const out = { listed: 0, inline: 0, setBacked: 0, wrong: 0 };
  for (let r = 0; r < 6; r++) {
    const truth = Array.from({ length: 25 }, () => ITEMS[rnd(ITEMS.length)]);
    const lines = truth.map((p) => ({ name: p.productName.slice(0, TILL_WIDTH).trim(), barcode: "", price: 50, quantity: 1, isTargetCompany: true }));
    const catalog = productsForLines(index, lines).map((p) => ({ name: p.productName, barcode: p.barcode }));
    const judge = (rule) => scan.judgeReceipt({
      eventId: "e", rules: [rule], lines, catalog, vocabulary: index.vocabulary.lists, allowMultipleChances: true, setLookupLines,
    });
    const [inline, big] = [await judge(whole), await judge(setBacked)];
    truth.forEach((p, i) => {
      const counted = (answer) => offer.has(answer.lines[i].barcode);
      if (offer.has(p.barcode)) {
        out.listed++;
        if (counted(inline)) out.inline++;
        if (counted(big)) out.setBacked++;
      } else if (counted(inline) || counted(big)) out.wrong++;
    });
  }
  return out;
}

test("names cut by the till: the big offer counts what the small one does, and never an item outside it", async () => {
  const families = new Map();
  const rnd = random(3);
  const family = (p) => {
    const key = p.productName.slice(0, 9);
    if (!families.has(key)) families.set(key, rnd(2) === 1);
    return families.get(key);
  };
  for (const inOffer of [() => true, family]) {
    const before = await countCutNames(inOffer, 80);
    const after = await countCutNames(inOffer, 320);
    assert.equal(before.wrong, 0);
    assert.equal(after.wrong, 0);
    assert.ok(before.setBacked < before.listed / 2, JSON.stringify(before));
    assert.equal(after.setBacked, after.inline, JSON.stringify(after));
    assert.ok(after.setBacked > after.listed * 0.9, JSON.stringify(after));
  }
});

// ------------------------------------------------------------ members callable

const RULE = { id: "r1", conditionType: "by_spend", minSpend: 100, productSetVersion: "v1", productSetCount: 400, hasItemScope: true };
function bigCampaign(switches) {
  const { docs } = buildProductSetDocs([{ id: "r1", selectedBarcodes: ITEMS.map((p) => p.barcode), selectedProductNames: [] }], "v1");
  const db = fakeDb({
    "system_settings/scan_server": switches,
    "events/e1": { isActive: true, companySlug: "77", promotionalRules: [RULE] },
    "events/e1/products/_meta_v1": { complete: true },
  });
  for (const [id, data] of docs) db.docs[`events/e1/products/${id}`] = data;
  return db;
}
const auth = { uid: "u", token: { firebase: { sign_in_provider: "anonymous" } } };
const membersFor = (db, count) => resolveReceiptProductSetsHandler(db, {
  auth, data: { eventId: "e1", lines: ITEMS.slice(0, count).map((p) => ({ barcode: p.barcode, name: "" })) },
});

test("members: 80 lines as before, up to 320 with the switch, and the answer says how many", async () => {
  for (const [on, sent, answered] of [[false, 80, 80], [false, 200, 80], [true, 80, 80], [true, 200, 200], [true, 320, 320], [true, 500, 320]]) {
    const answer = await membersFor(bigCampaign({ wideSetLookup: on }), sent);
    assert.equal(answer.lines, answered, `${on} ${sent}`);
    assert.equal(answer.rules.r1.selectedBarcodes.length, answered);
  }
});

test("members: one failed query fails the whole answer", async () => {
  const db = bigCampaign({ wideSetLookup: true });
  db.failQuery = 5;
  await assert.rejects(membersFor(db, 300));
});

test("the catalog answer carries the limit for a set-backed campaign only", async () => {
  const ask = async (switches, event) => {
    const db = fakeDb({
      "system_settings/scan_server": switches, "company_products/a": { companySlug: "77", productName: "لوكس صابون", barcode: "1" },
      "events/e1": { isActive: true, companySlug: "77", ...event },
    });
    return (await resolveReceiptCatalogHandler(db, { auth, data: { eventId: "e1", lines: [] } })).setLookupLines;
  };
  assert.equal(await ask({ wideSetLookup: true }, { promotionalRules: [RULE] }), 320);
  assert.equal(await ask({}, { promotionalRules: [RULE] }), 80);
  assert.equal(await ask({ wideSetLookup: true }, { promotionalRules: [{ id: "r1" }] }), undefined);
});

test("switches: only true is on, and an unreadable document is off", async () => {
  assert.deepEqual(await scanSwitches(fakeDb({ "system_settings/scan_server": { compare: true, wideSetLookup: "true" } })),
    { compare: true, wideSetLookup: false, packedCatalog: false });
  const broken = { collection: () => { throw new Error("offline"); } };
  assert.deepEqual(await scanSwitches(broken), { compare: false, wideSetLookup: false, packedCatalog: false });
});

// ------------------------------------------------------------- remembered cost

test("a remembered cost is the measured one, cut or not, also after the memory was cleared", () => {
  const { wordCost, measureCost, COSTS_MAX } = guess._test;
  const pairs = [["شوكو", "شوكولاته"], ["توفكيس", "توفيكس"], ["كادبورى", "كادبوري"], ["سو", "سوبر"]];
  const check = () => {
    for (const [a, b] of pairs) for (const cut of [false, true, true, false]) assert.equal(wordCost(a, b, cut), measureCost(a, b, cut), `${a} ${b} ${cut}`);
  };
  check();
  assert.notEqual(wordCost("شوكو", "شوكولاته", true), wordCost("شوكو", "شوكولاته", false));
  for (let i = 0; i <= COSTS_MAX; i++) wordCost(`w${i}`, "سوبر");
  check();
});

// -------------------------------------------------------------- packed catalog

const products = (items, slug) => Object.fromEntries(items.map((p, i) => [`company_products/${p.id}`, {
  companySlug: slug, productName: p.productName, barcode: p.barcode, category: "x", ...(i % 2 ? { referencePrice: 10 + i } : {}),
}]));
const packedIn = (db) => Object.keys(db.docs).filter((p) => p.startsWith(`${COLLECTION}/`)).sort();
const read = async (db, slugs, now = 1000) => {
  _test.cache.clear();
  db.reads = 0;
  const { items, key } = await loadCatalog(db, slugs, now);
  return { items, key, reads: db.reads };
};

test("packed: the second instance reads a few documents and gets the same catalog", async () => {
  const db = fakeDb({ "system_settings/scan_server": { packedCatalog: true }, "company_products_meta/77": { version: 3 }, ...products(ITEMS, "77") });
  const first = await read(db, ["77"]);
  assert.ok(first.reads >= ITEMS.length);
  const second = await read(db, ["77"]);
  assert.ok(second.reads < 10, String(second.reads));
  assert.deepEqual(second.items, first.items);
});

test("packed: off, or a small company, changes nothing", async () => {
  for (const [on, items] of [[false, ITEMS], [true, ITEMS.slice(0, 100)]]) {
    const db = fakeDb({ "system_settings/scan_server": { packedCatalog: on }, "company_products_meta/77": { version: 3 }, ...products(items, "77") });
    await read(db, ["77"]);
    assert.deepEqual(packedIn(db), []);
    assert.equal((await read(db, ["77"])).items.length, items.length);
  }
});

test("packed: another version, a missing part, a mixed build or an old copy is a normal read", async () => {
  const items = ITEMS.slice(0, 900);
  const build = async () => {
    const db = fakeDb({});
    assert.equal(await writePacked(db, ["77"], "77@3", items, 1000, { maxBytes: 20000 }) > 2, true);
    return db;
  };
  assert.deepEqual(await readPacked(await build(), ["77"], "77@3", 2000), items);
  assert.equal(await readPacked(await build(), ["77"], "77@4", 2000), null);
  assert.equal(await readPacked(await build(), ["77"], "77@3", 1000 + 24 * 60 * 60 * 1000), null);
  const missing = await build();
  delete missing.docs[`${COLLECTION}/77_1`];
  assert.equal(await readPacked(missing, ["77"], "77@3", 2000), null);
  const mixed = await build();
  mixed.docs[`${COLLECTION}/77_1`].builtAtMs = 999;
  assert.equal(await readPacked(mixed, ["77"], "77@3", 2000), null);
  const broken = await build();
  broken.docs[`${COLLECTION}/77_1`].items = "[{";
  assert.equal(await readPacked(broken, ["77"], "77@3", 2000), null);
});

test("packed: an edit while it is built is never served from the copy", async () => {
  const db = fakeDb({ "system_settings/scan_server": { packedCatalog: true }, "company_products_meta/77": { version: 3 }, ...products(ITEMS, "77") });
  // The version is read first; the item changes and the version follows.
  await read(db, ["77"]);
  db.docs[`company_products/${ITEMS[0].id}`].productName = "اسم جديد";
  db.docs["company_products_meta/77"].version = 4;
  const after = await read(db, ["77"]);
  assert.equal(after.key, "77@4");
  assert.equal(after.items[0].productName, "اسم جديد");
  assert.equal((await read(db, ["77"])).items[0].productName, "اسم جديد");
});

test("packed: a smaller copy leaves no old part behind", async () => {
  const db = fakeDb({});
  const many = await writePacked(db, ["77"], "77@3", ITEMS.slice(0, 900), 1000, { maxBytes: 20000 });
  const few = await writePacked(db, ["77"], "77@4", ITEMS.slice(0, 900), 1000, { maxBytes: 90000 });
  assert.ok(few < many);
  assert.equal(packedIn(db).length, few);
});

test("packed: the two Unilever slugs make one copy, stale when either changes", async () => {
  const db = fakeDb({
    "system_settings/scan_server": { packedCatalog: true }, "company_products_meta/512": { version: 1 },
    ...products(ITEMS.slice(0, 600), "512"), ...products(ITEMS.slice(600, 700), "unilever"),
  });
  const first = await read(db, ["512", "unilever"]);
  assert.equal(first.items.length, 700);
  assert.ok(packedIn(db).every((p) => p.startsWith(`${COLLECTION}/512+unilever_`)));
  assert.ok((await read(db, ["512", "unilever"])).reads < 10);
  db.docs["company_products_meta/unilever"] = { version: 1 };
  assert.ok((await read(db, ["512", "unilever"])).reads > 600);
});

test("packed: parts are cut by bytes, not letters, and lose nothing", () => {
  const items = ITEMS.slice(0, 500);
  const parts = split(items, 10000);
  for (const p of parts) assert.ok(Buffer.byteLength(p) <= 10000, String(Buffer.byteLength(p)));
  assert.deepEqual(parts.flatMap((p) => JSON.parse(p)), items);
});
