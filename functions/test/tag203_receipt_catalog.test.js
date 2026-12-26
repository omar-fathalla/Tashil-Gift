"use strict";

// TAG-203 (AIR-102): «2 ق» for «2 قطعة». The app's matcher can pick such a
// product, so the server list must hold it (no change in receipt_catalog.js
// was needed: numbers and words of 1-2 letters are not required).
const test = require("node:test");
const assert = require("node:assert/strict");
const { _test } = require("../receipt_catalog");
const { productsForLines } = _test;

const p = (id, productName, barcode) => ({ id, productName, barcode });
const CATALOG = [
  p("choco", "اونيرو كوكيز 2 قطعة - شوكولاتة", "6223000559932"),
  p("vanilla", "اونيرو كوكيز 2 قطعة - فانيليا", "6223000559963"),
  p("twinkies", "توينكز شكولاتة سوبر 10ج", "6223000557013"),
];
const pick = (name) => productsForLines(CATALOG, [{ name, barcode: "" }]).map((x) => x.id);

test("both flavours are brought, spaced or glued", () => {
  assert.deepEqual(pick("اونيرو كوكيز 2 ق"), ["choco", "vanilla"]);
  assert.deepEqual(pick("اونيرو كوكيز 2ق"), ["choco", "vanilla"]);
});
