"use strict";

// TAG-202 (AIR-101): a split word together with a last word cut to two
// letters. The app's matcher can pick such a product, so the server list must
// hold it (no change in receipt_catalog.js was needed: a word joined with its
// 1-2 letter neighbour is already tried, and the cut word is not required).
const test = require("node:test");
const assert = require("node:assert/strict");
const { _test } = require("../receipt_catalog");
const { productsForLines } = _test;

const p = (id, productName, barcode) => ({ id, productName, barcode });
const CATALOG = [
  p("hohos", "هوهوز كينج غير مغطى شوكولاته", "6223000556498"),
  p("hohosMix", "هوهوز ميكس شيكولاته", "6223000556504"),
  p("noBarcode", "تايجر بسكويت كراميل مملح", ""),
];
const pick = (name) => productsForLines(CATALOG, [{ name, barcode: "" }]).map((x) => x.id);

test("the split and cut Hohos line brings the product", () => {
  assert.deepEqual(pick("هو هوز كينج غير مغ"), ["hohos"]);
});

test("the short part second, or a split in the middle", () => {
  assert.deepEqual(pick("هوهو ز كينج غير مغ"), ["hohos"]);
  assert.deepEqual(pick("هوهوز كي نج غير مغ"), ["hohos"]);
});

test("a product with no barcode is brought too", () => {
  assert.deepEqual(pick("تا يجر بسكويت كراميل مم"), ["noBarcode"]);
});
