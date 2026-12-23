"use strict";

// TAG-167 (AIR-97): two neighbouring words printed as one, by the till
// («فريروروشيه» for «فريرو روشيه») or by the catalog («مكفتيزبسكويت»). The
// server list must hold those products so the app's matcher can pick them.
const test = require("node:test");
const assert = require("node:assert/strict");
const { _test } = require("../receipt_catalog");
const { productsForLines } = _test;

const p = (id, productName, barcode) => ({ id, productName, barcode });
const CATALOG = [
  p("f100", "فريرو روشيه شيكولاته 8ق 100جم", "8000500192801"),
  p("f200", "فريرو روشيه شيكولاته بالبندق 200 جم t16", "8000500037874"),
  p("mini", "مكفتيزبسكويت مينى قرفة و التفاح وقطع زبيب45جم", "6222024106733"),
  p("share", "سيليبريشن شير باج مشكل 163جم", "5000159609746"),
];
const pick = (name) => productsForLines(CATALOG, [{ name, barcode: "" }]).map((x) => x.id);

test("a glued first word brings its products", () => {
  assert.deepEqual(pick("فريروروشيه شيكولا"), ["f100", "f200"]);
});

test("a glued word later in the line does too", () => {
  assert.deepEqual(pick("شيكولاته فريروروشيه"), ["f100", "f200"]);
});

test("two line words the catalog glues bring the product", () => {
  assert.deepEqual(pick("مكفتيز بسكويت مينى"), ["mini"]);
});

test("the other words must still match, and short words are not glued", () => {
  assert.deepEqual(pick("فريروروشيه كولكشن"), []);
  assert.deepEqual(pick("شيرباج مشكل"), []);
});
