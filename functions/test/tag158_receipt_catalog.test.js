// TAG-158 (AIR-95): receipt 174/5/268/191226 («مهرجان ادكو», 20/12/2026) was
// rejected with 0 eligible. «فيبا 3 كجم 1 رواي» names a catalog product with
// no barcode, and «كوريل 1كجم 2*1 + م» has a space where the catalog glues
// «1كجم2». The server list must hold those products so the app's matcher can
// pick them; nothing else changes.
const test = require("node:test");
const assert = require("node:assert/strict");
const { _test } = require("../receipt_catalog");
const { splitGluedNumbers, words, tokensOf, productsForLines } = _test;

const p = (id, productName, barcode) => ({ id, productName, barcode });
const CATALOG = [
  p("viva", "فيبا 3 كجم 1 روابي", ""),
  p("coreil", "كوريل 1كجم2*1 + مبيض1050جم عرض", "6223004149153"),
  p("choco", "شوكو ميني", "6221000000011"),
  p("pepsi", "بيبسي 1 لتر", "6221000000073"),
];
const pick = (name, barcode = "") => productsForLines(CATALOG, [{ name, barcode }]).map((x) => x.id);

test("glued numbers are split from the letters before them only", () => {
  assert.deepEqual(splitGluedNumbers(words("كوريل 1كجم2*1 + مبيض1050جم عرض")),
    ["كوريل", "1كجم", "2", "1", "مبيض", "1050جم", "عرض"]);
  assert.deepEqual(splitGluedNumbers(["200جم", "6ق", "بيبسي"]), ["200جم", "6ق", "بيبسي"]);
  assert.ok(tokensOf("كوريل 1كجم2*1 + مبيض1050جم عرض").includes("مبيض"));
});

test("the receipt's two lines bring their products", () => {
  assert.ok(pick("فيبا 3 كجم 1 رواي").includes("viva")); // no barcode in the catalog
  assert.ok(pick("فيبا 3 كجم 1 رواعى").includes("viva"));
  assert.ok(pick("كوريل 1كجم 2*1 + م").includes("coreil"));
  assert.ok(pick("كوريل 1كجم2*1 + م").includes("coreil"));
});

test("unrelated products stay out", () => {
  assert.deepEqual(pick("بيبسي 1 لتر"), ["pepsi"]);
  assert.ok(!pick("كوريل 1كجم 2*1 + م").includes("pepsi"));
});
