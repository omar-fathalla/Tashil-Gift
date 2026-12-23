"use strict";

// TAG-170 (AIR-98): the last word cut to two letters together with one vowel
// slip. The app's matcher can pick such a product, so the server list must
// hold it (no change in receipt_catalog.js was needed: words of 1-2 letters
// are not required and a vowel slip is already a loose match).
const test = require("node:test");
const assert = require("node:assert/strict");
const { _test } = require("../receipt_catalog");
const { productsForLines } = _test;

const p = (id, productName, barcode) => ({ id, productName, barcode });
const CATALOG = [
  p("twinkies", "توينكز شكولاتة سوبر 10ج", "6223000557013"),
  p("twinkiesCream", "توينكز كريم 10ج", "6223000557020"),
  p("knorr", "كنور صوص الديمي جلاس", ""),
  p("galaxy", "جلاكسى شوكولاته كراميل", "6221134005578"),
];
const pick = (name) => productsForLines(CATALOG, [{ name, barcode: "" }]).map((x) => x.id);

test("both reads of the Twinkies line bring the product", () => {
  assert.deepEqual(pick("توينكز شوكولاتة سو"), ["twinkies"]);
  assert.deepEqual(pick("توينكز شيكولاتة سو"), ["twinkies"]);
});

test("a product with no barcode is brought too", () => {
  assert.deepEqual(pick("كنور صوص الدمي جل"), ["knorr"]);
});
