"use strict";

// TAG-204 (AIR-103): the server must send every product the app's close guess
// can pick. Same cases as test/tag204_close_guess_test.dart.
const test = require("node:test");
const assert = require("node:assert/strict");
const { closeGuessCost, guessWords, canStart, withoutStrayDigit } = require("../catalog_close_guess");
const { _test } = require("../receipt_catalog");
const { normalize, words, splitGluedNumbers, printedLength, productsForLines, vocabularyOf } = _test;
const fixture = require("../../test/fixtures/close_guess_parity.json");

const ready = (s) => guessWords(splitGluedNumbers(words(s)));
const common = new Set(vocabularyOf(fixture.catalog).common);
const MARGIN = 1;

for (const { line, expect } of fixture.cases) {
  test(`close guess: ${line}`, () => {
    // As CatalogBarcodeFill.guesses does before it compares anything.
    if (/\d\s*ق\s*\+/.test(line)) return assert.deepEqual(expect, []);
    const read = withoutStrayDigit(line);
    const costs = fixture.catalog.map((name) => {
      const cost = closeGuessCost(ready(read), ready(name), { printedLength: printedLength(read), common });
      if (cost !== null) assert.ok(canStart(ready(read), ready(name), common), `canStart hides ${name}`);
      return cost;
    });
    const best = Math.min(...costs.filter((c) => c !== null));
    assert.deepEqual(costs.flatMap((c, i) => (c !== null && c <= best + MARGIN ? [i] : [])), expect);
  });
}

test("productsForLines brings the guessed product", () => {
  const catalog = fixture.catalog.map((productName, i) => ({ id: String(i), productName, barcode: `62230000000${10 + i}` }));
  const pick = (line) => productsForLines(catalog, [line]).map((p) => Number(p.id));
  for (const { line, expect } of fixture.cases) {
    for (const i of expect) assert.ok(pick({ name: line, barcode: "" }).includes(i), line);
  }
});

test("printedLength counts symbols, as the app does", () => {
  assert.equal(printedLength("كوريل 1كجم 2*1 + م"), 18);
  assert.equal(normalize("ة"), "ه");
});
