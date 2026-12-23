// TAG-157: the receipt page asks the server for the catalog products a
// receipt's lines can name instead of reading the whole catalog. The list must
// hold every product the app's CatalogBarcodeFill rules could pick, and the
// vocabulary must be the whole catalog's.
const test = require("node:test");
const assert = require("node:assert/strict");
const { resolveReceiptCatalogHandler, _test } = require("../receipt_catalog");
const { normalize, bareNumbers, words, vocabularyOf, productsForLines, oneLetterApart, vowelApart, typoApart } = _test;

const p = (id, productName, barcode) => ({ id, productName, barcode });
const CATALOG = [
  p("a1", "جوي فادج البندق 6ق", "6221000000011"),
  p("a2", "لواكر جاردينا بسكويت ويفر بالبندق 125جم", "6221000000028"),
  p("a3", "ام اند ام شوكو تريت", "6221000000035"),
  p("a4", "توداى كيك شيكولاته", "6221000000042"),
  p("a5", "توفيكس ساور 45 جم", "6221000000059"),
  p("a6", "كلوريل 1050جم", "6221000000066"),
  p("a7", "بيبسي 1 لتر", "6221000000073"),
  p("a8", "سفن اب 1 لتر", "6221000000080"),
  p("a9", "جوي بسكويت فانيليا", "6221000000097"),
  p("a10", "مكفتيز دايجستف", "6221000000103"),
];
const ids = (list) => list.map((x) => x.id);
const pick = (name, barcode = "") => ids(productsForLines(CATALOG, [{ name, barcode }]));

test("normalize and bare numbers match the app", () => {
  assert.equal(normalize("لواكر جاردينيا ١٢٥جم"), "لواكر جاردينيا 125جم");
  assert.equal(normalize("أسواق فتحـــى (الإسكندرية)"), "اسواق فتحي الاسكندريه");
  assert.deepEqual(bareNumbers(words("بيبسي 200 جم")), ["بيبسي", "200"]);
  assert.deepEqual(bareNumbers(words("170 ج م")), ["170", "ج", "م"]);
  assert.deepEqual(bareNumbers(words("جوي 6ق")), ["جوي", "6ق"]);
});

test("the slip tests are the app's", () => {
  assert.equal(oneLetterApart("جاردينيا", "جاردينا"), true);
  assert.equal(oneLetterApart("جوي", "جوز"), false);
  assert.equal(vowelApart("فيرو", "فرو"), true);
  assert.equal(vowelApart("شوكو", "شيكو"), true);
  assert.equal(vowelApart("بار", "نار"), false);
  assert.equal(typoApart("توفكيس", "توفيكس"), true);
  assert.equal(typoApart("المحلة", "الحملة"), false);
  assert.equal(typoApart("الشوكولاته", "شوكولاته"), true);
});

test("every app rule's product is in the list", () => {
  assert.ok(pick("لواكر جاردينيا بسك").includes("a2")); // cut word + one letter
  assert.ok(pick("ام اند ام شوكو تر").includes("a3")); // TAG-151 cut last word
  assert.ok(pick("تود اى كيك").includes("a4")); // TAG-151 split word
  assert.ok(pick("توفكيس ساور 45").includes("a5")); // TAG-153 typo + bare number
  assert.ok(pick("مكفتيز بسكويت جوي فادج").includes("a1")); // TAG-153 leading brand words
  assert.ok(pick("شوكو تريت ام اند ام").includes("a3"));
});

test("unrelated products stay out", () => {
  const got = pick("لواكر جاردينيا بسك");
  assert.ok(!got.includes("a7") && !got.includes("a6"));
  assert.deepEqual(pick("كلوريل 1050جم"), ["a6"]);
});

test("barcodes: printed, inside a longer code, one digit off, and same barcode or name", () => {
  assert.deepEqual(pick("سطر", "6221000000073"), ["a7"]);
  assert.deepEqual(pick("سطر", "6221000000074"), ["a7"]); // one digit off
  // TAG-171: one digit too many at the start, in the middle, at the end.
  for (const code of ["96221000000073", "62210009000073", "62210000000739"]) assert.deepEqual(pick("سطر", code), ["a7"], code);
  assert.deepEqual(pick("سطر", "622100990000073"), []); // two too many
  const cat = [...CATALOG, p("b1", "بيبسي 1 لتر", "111"), p("b2", "شيء اخر", "6221000000073")];
  const got = ids(productsForLines(cat, [{ name: "سطر", barcode: "6221000000073" }]));
  assert.deepEqual(got, ["a7", "b1", "b2"]); // same barcode (b2) and same name (b1), catalog order
});

test("vocabulary is the whole catalog's", () => {
  const v = vocabularyOf(CATALOG.map((x) => x.productName));
  assert.ok(v.brands.includes("جوي") && v.brands.includes("كلوريل"));
  assert.ok(v.common.includes("بسكويت")); // used by two brands
  assert.ok(!v.common.includes("فادج"));
});

function fakeDb(events, products, meta = {}) {
  const reads = { products: 0 };
  const docSnap = (data) => ({ exists: data !== undefined, data: () => data });
  return {
    reads,
    collection(name) {
      if (name === "events") return { doc: (id) => ({ get: async () => docSnap(events[id]) }) };
      if (name === "company_products_meta") return { doc: (id) => ({ get: async () => docSnap(meta[id]) }) };
      if (name === "company_products") {
        return {
          where: (_f, op, v) => ({
            get: async () => {
              reads.products++;
              const slugs = op === "in" ? v : [v];
              return { docs: products.filter((x) => slugs.includes(x.companySlug)).map((x) => ({ id: x.id, data: () => x })) };
            },
          }),
        };
      }
      throw new Error(name);
    },
  };
}

test("handler: the company comes from an active campaign; summary and lines", async () => {
  _test.cache.clear();
  const products = CATALOG.map((x) => Object.assign({ companySlug: "40" }, x));
  const db = fakeDb({ e1: { isActive: true, companySlug: "40" }, e2: { isActive: false, companySlug: "40" } }, products);
  const anon = { auth: { uid: "u", token: { firebase: { sign_in_provider: "anonymous" } } } };

  const sum = await resolveReceiptCatalogHandler(db, Object.assign({ data: { mode: "summary", eventId: "e1" } }, anon));
  assert.equal(sum.count, 10);
  assert.equal(sum.items.length, 10); // 25 or fewer: the products themselves

  const res = await resolveReceiptCatalogHandler(db, Object.assign({ data: { eventId: "e1", lines: [{ name: "كلوريل 1050جم" }] } }, anon));
  assert.deepEqual(ids(res.items), ["a6"]);
  assert.ok(res.vocabulary.brands.includes("جوي"));
  assert.equal(db.reads.products, 1, "the catalog is read once and kept per version");

  await assert.rejects(resolveReceiptCatalogHandler(db, Object.assign({ data: { eventId: "e2", lines: [] } }, anon)), /غير نشطة/);
  await assert.rejects(resolveReceiptCatalogHandler(db, { data: { eventId: "e1", lines: [] } }), /سجّل الدخول/);
  await assert.rejects(resolveReceiptCatalogHandler(db, Object.assign({ data: { eventId: "e1", lines: new Array(121).fill({ name: "x" }) } }, anon)), /أكتر من الحد/);
});

test("handler: Unilever reads both slugs", async () => {
  _test.cache.clear();
  const products = [Object.assign({ companySlug: "512" }, p("u1", "كلير شامبو", "1")), Object.assign({ companySlug: "unilever" }, p("u2", "دوف صابون", "2"))];
  const db = fakeDb({ e: { isActive: true, companySlug: "Unilever" } }, products);
  const res = await resolveReceiptCatalogHandler(db, { auth: { uid: "u", token: {} }, data: { mode: "summary", eventId: "e" } });
  assert.equal(res.count, 2);
});

test("price check: same flags as ReceiptPriceSanity on the whole catalog", async () => {
  const { suspiciousPriceLines, priceTokens } = _test;
  const catalog = [
    { id: "a", productName: "كنور مكعبات فراخ", barcode: "6221000000101", referencePrice: 10 },
    { id: "b", productName: "كنور مكعبات لحمة", barcode: "6221000000102", referencePrice: 12 },
    { id: "c", productName: "دوف شامبو 400مل", barcode: "6221000000103", referencePrice: 150 },
    { id: "d", productName: "دوف صابونة", barcode: "6221000000104" },
    { id: "e", productName: "لايف بوي صابون", barcode: "6221000000105", referencePrice: 20 },
  ];
  assert.deepStrictEqual([...priceTokens("دوف شامبو 400مل")], ["دوف", "شامبو", "مل"]);
  const flags = suspiciousPriceLines([
    { name: "دوف شامبو", barcode: "", price: 40 },            // 40/150 < 0.5 -> flag (name)
    { name: "كنور", barcode: "6221000000101", price: 30 },      // barcode ref 10 -> flag
    { name: "كنور مكعبات فراخ", barcode: "", price: 11 },       // close to 10 -> ok
    { name: "منتج غريب", barcode: "", price: 999 },             // no ref
    { name: "لايف بوي", barcode: "", price: 0 },                // no price
  ], catalog);
  assert.deepStrictEqual(flags.map((f) => [f.index, f.ref, f.by]), [[0, 150, "name"], [1, 10, "barcode"]]);
  assert.deepStrictEqual(suspiciousPriceLines([{ name: "دوف شامبو", barcode: "", price: 40 }],
    catalog.map((c) => ({ ...c, referencePrice: undefined }))), []);
});

test("handler: prices mode returns flags", async () => {
  _test.cache.clear();
  const db = fakeDb({ ev1: { isActive: true, companySlug: "77" } }, [
    { id: "p1", companySlug: "77", productName: "دوف شامبو", barcode: "6221000000103", referencePrice: 150 },
  ]);
  const res = await resolveReceiptCatalogHandler(db, { auth: { uid: "u1", token: {} }, data: { mode: "prices", eventId: "ev1", lines: [{ name: "دوف شامبو", price: 400 }] } });
  assert.strictEqual(res.flags.length, 1);
  assert.strictEqual(res.flags[0].ref, 150);
  assert.strictEqual(res.priceRefCount, 1);
});

test("a catalog word glued to a digit is one letter apart (8معجون)", () => {
  const cat = [p("x", "سيجنال وايت كومبليت 8معجون اسنان 100 مل", "6221048404566")];
  assert.deepStrictEqual(ids(productsForLines(cat, [{ name: "سيجنال معجون اسنان", barcode: "" }])), ["x"]);
});
