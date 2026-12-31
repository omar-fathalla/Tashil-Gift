"use strict";

/**
 * TAG-204 (AIR-103): port of lib/core/services/catalog_close_guess.dart, the
 * app's last-step guess for a line that names no product by any other rule.
 * The server only uses it to send the products the app could guess
 * (receipt_catalog.js productsForLines); the app decides. Both are tested on
 * test/fixtures/close_guess_parity.json. Change them together.
 */

const BUDGET = 2.25;
const CUT_WIDTH = 17;
const CUT_NUMBER_WIDTH = 16;
const SHORT_CUT_WIDTH = 16;
const INITIALS_LENGTH = 6;
const PIECE_WORDS = new Set(["ق", "قطع", "قطعه"]);
const SIZE_WORDS = new Set(["ميني", "مينيز"]);
const UNITS = new Set(["جم", "جرام", "جرامات", "جرا", "جر", "ج", "g", "gm", "gr", "grm", "مل", "ml", "لتر", "l"]);
const VOWELS = new Set("اويه");
const SHAPE = new Map(["بتثني", "جحخ", "دذ", "رز", "سش", "صض", "طظ", "عغ", "فق"].flatMap((g, i) => [...g].map((c) => [c, i])));
const TOO_FAR = 99;

const hasDigit = (w) => /[0-9]/.test(w);
const startsWithDigit = (w) => /^[0-9]/.test(w);

/** CloseGuessWords.of: [normalized] words, glued numbers already split. */
function guessWords(normalized) {
  const words = [];
  let endsWithBareNumber = false;
  for (let i = 0; i < normalized.length; i++) {
    const m = /^([0-9]+)([^0-9]*)$/.exec(normalized[i]);
    if (!m) { words.push(normalized[i]); endsWithBareNumber = false; continue; }
    const afterNumber = (i > 0 && startsWithDigit(normalized[i - 1])) ||
      (i > 1 && PIECE_WORDS.has(normalized[i - 1]) && startsWithDigit(normalized[i - 2]));
    let unit = m[2];
    endsWithBareNumber = unit === "";
    if (unit === "" && i + 1 < normalized.length && (UNITS.has(normalized[i + 1]) || PIECE_WORDS.has(normalized[i + 1]))) {
      unit = normalized[++i];
      endsWithBareNumber = false;
    }
    if (PIECE_WORDS.has(unit)) words.push(`${afterNumber ? "+" : ""}${m[1]}#`);
    else {
      words.push(m[1]);
      if (unit !== "" && !UNITS.has(unit)) words.push(unit);
    }
  }
  return { words, endsWithBareNumber };
}

const gap = (c) => (VOWELS.has(c) ? 0.5 : 1);
function change(a, b) {
  if (a === b) return 0;
  if (VOWELS.has(a) && VOWELS.has(b)) return 0.5;
  return SHAPE.has(a) && SHAPE.get(a) === SHAPE.get(b) ? 0.5 : 1;
}

// TAG-315: the same few words come back for every product of the catalog, so
// the cost of a pair is remembered. Cleared whole when it is full.
const COSTS_MAX = 200000;
const costs = [new Map(), new Map()];
let costsHeld = 0;
function wordCost(read, name, cut = false) {
  const byRead = costs[cut ? 1 : 0];
  let byName = byRead.get(read);
  let cost = byName && byName.get(name);
  if (cost !== undefined) return cost;
  cost = measureCost(read, name, cut);
  if (costsHeld >= COSTS_MAX) {
    costs.forEach((m) => m.clear());
    costsHeld = 0;
    byName = undefined;
  }
  if (!byName) byRead.set(read, byName = new Map());
  byName.set(name, cost);
  costsHeld++;
  return cost;
}

function measureCost(read, name, cut) {
  const n = read.length, m = name.length;
  if (n - m > 4 || (!cut && m - n > 4)) return TOO_FAR;
  let before = new Array(m + 1).fill(0), above = new Array(m + 1).fill(0), row = new Array(m + 1).fill(0);
  for (let j = 1; j <= m; j++) above[j] = above[j - 1] + gap(name[j - 1]);
  for (let i = 1; i <= n; i++) {
    const r = read[i - 1];
    row[0] = above[0] + gap(r);
    let least = row[0];
    for (let j = 1; j <= m; j++) {
      const t = name[j - 1];
      let v = Math.min(above[j - 1] + change(r, t), above[j] + gap(r), row[j - 1] + gap(t));
      if (i > 1 && j > 1 && r === name[j - 2] && read[i - 2] === t) v = Math.min(v, before[j - 2] + 0.75);
      row[j] = v;
      if (v < least) least = v;
    }
    if (least > 3) return TOO_FAR;
    [before, above, row] = [above, row, before];
  }
  if (!cut) return above[m];
  let best = TOO_FAR;
  for (let j = 2; j <= m; j++) if (above[j] < best) best = above[j];
  return best;
}

const consonants = (w) => [...w].filter((c) => !VOWELS.has(c)).join("");
/** The same word but for long vowels («جلكسي» / «جلاكسي»). */
const vowelsApart = (a, b) => a === b || consonants(a) === consonants(b);

const wordLimit = (n) => (n <= 3 ? 0 : n === 4 ? 0.5 : n <= 7 ? 1 : n <= 9 ? 1.5 : 2);
const cutLimit = (n) => (n >= 6 ? 1 : n === 5 ? 0.5 : 0);
const withoutArticle = (w) => (w.length > 4 && w.startsWith("ال") ? w.slice(2) : w);

/** Same as withoutStrayDigit in catalog_close_guess.dart. */
const STRAY_DIGIT = /([0-9٠-٩]\s*(?:ق|قطع|قطعة|قطعه))\s+[1-9١-٩]\s*$/;
const withoutStrayDigit = (line) => line.replace(STRAY_DIGIT, "$1");

/** closeGuessCost: the cost of reading [name] as [line], or null. */
function closeGuessCost(line, name, { printedLength, common }) {
  const words = line.words, cat = name.words;
  if (words.length < 2 || !cat.length || hasDigit(words[0])) return null;
  const genericHead = common.has(cat[0]);
  const ownNeeded = genericHead ? 2 : 1;
  const used = new Array(cat.length).fill(false);
  let best = null;
  // Every word of the name before [c] is on the line, so [c] is the next one.
  const follows = (c) => used.every((u, i) => u === (i < c));
  const go = (k, cost, own, matched, vowelsOnly) => {
    if (cost > BUDGET || (best !== null && cost >= best)) return;
    if (k === words.length) {
      if (own >= ownNeeded && matched >= 2) best = cost;
      return;
    }
    const w = words[k];
    const last = k === words.length - 1;
    const take = (c, extra, { isOwn = false, nameWords = 1, lineWords = 1, sameButVowels = false } = {}) => {
      used.fill(true, c, c + nameWords);
      go(k + lineWords, cost + extra, own + (isOwn ? 1 : 0), matched + nameWords, vowelsOnly && sameButVowels);
      used.fill(false, c, c + nameWords);
    };
    if (k === 0 && words.length > 3) {
      const slip = initialsSlip(words, cat);
      if (slip !== null) take(0, slip === 0 ? 0 : slip + 0.25, { isOwn: true, nameWords: 3, lineWords: 3, sameButVowels: slip === 0 });
    }
    if (hasDigit(w)) {
      for (let c = 0; c < cat.length; c++) {
        if (used[c]) continue;
        if (cat[c] === w || cat[c] === `${w}#`) take(c, 0, { sameButVowels: true });
        else if (last && line.endsWithBareNumber && k >= 2 && w.length >= 2 && printedLength >= CUT_NUMBER_WIDTH &&
          cat[c].length === w.length + 1 && !cat[c].endsWith("#") && cat[c].startsWith(w)) take(c, 0.5);
      }
      return;
    }
    const next = last || hasDigit(words[k + 1]) ? null : words[k + 1];
    for (let c = 0; c < cat.length; c++) {
      if (used[c] || hasDigit(cat[c])) continue;
      if (k === 0 && c !== 0 && !(genericHead && c === 1)) continue;
      const t = cat[c];
      const isOwn = t.length >= 3 && !common.has(t);
      if (w === t) take(c, 0, { isOwn, sameButVowels: true });
      else {
        const read = withoutArticle(w), full = withoutArticle(t);
        const whole = wordCost(read, full);
        if (whole <= wordLimit(Math.min(read.length, full.length))) take(c, whole, { isOwn, sameButVowels: vowelsApart(read, full) });
        if (last && own >= 1 && matched >= 2 && printedLength >= SHORT_CUT_WIDTH && t.length > 3 && follows(c)) {
          if (w.length === 1 && vowelsOnly && !SIZE_WORDS.has(t) && t.startsWith(w) && !VOWELS.has(w)) take(c, 0.5);
          if (w.length === 3 && w[0] !== t[0] && !VOWELS.has(w[0]) && t.slice(1, 3) === w.slice(1)) take(c, 1);
        }
        if (last && own >= 2 && (read.length === 2 || read.length === 3) && printedLength >= CUT_WIDTH &&
          full.length > read.length && full.startsWith(read.slice(0, -1)) && !full.startsWith(read)) take(c, 1);
        if (k > 0 && read.length < full.length) {
          if (read.length >= 3) {
            const cut = wordCost(read, full, true);
            if (cut <= cutLimit(read.length)) take(c, cut + 0.1, { isOwn: isOwn && read.length >= 4 });
          } else if (last && read.length === 2 && printedLength >= CUT_WIDTH && full.startsWith(read)) take(c, 0.5);
        }
      }
      if (c + 1 < cat.length && !used[c + 1] && !hasDigit(cat[c + 1])) {
        const both = t + cat[c + 1];
        if (w.length >= 6) {
          const glued = wordCost(w, both);
          if (glued <= 1) take(c, glued + 0.25, { isOwn: true, nameWords: 2 });
        }
        if (next !== null && both.length >= 6 && w.length + next.length >= 6) {
          const pair = wordCost(w + next, both);
          if (pair > 0 && pair <= 1) take(c, pair + 0.25, { isOwn: true, nameWords: 2, lineWords: 2 });
        }
      }
      if (next !== null && w !== t && t.length >= 5 && w.length + next.length >= 5) {
        const joined = w + next;
        const split = wordCost(joined, t);
        if (split <= (joined.length >= 8 ? 1 : 0.5)) take(c, split + 0.25, { isOwn, lineWords: 2 });
        else if (k + 2 === words.length && t.startsWith(joined)) take(c, 0.5, { lineWords: 2 });
      }
    }
  };
  go(0, 0, 0, 0, true);
  return best;
}

/** The first three words as one when they are initials («سي دي ام»), or null. */
function initials(words) {
  if (words.length < 3) return null;
  const three = words.slice(0, 3);
  if (three.some((w) => w.length > 3 || hasDigit(w))) return null;
  const joined = three.join("");
  return joined.length >= INITIALS_LENGTH ? joined : null;
}

/** Cost of the brand's initials, 0 or one wrong letter, or null. */
function initialsSlip(line, cat) {
  const read = initials(line), full = initials(cat);
  if (read === null || full === null || read.length !== full.length) return null;
  const slip = wordCost(read, full);
  return slip <= 1 ? slip : null;
}

/**
 * Whether [line] can start at the first words of [name]: false means
 * closeGuessCost is null, for every name that starts with the same three words.
 */
function canStart(line, name, common) {
  const [w, second] = line.words, cat = name.words;
  if (line.words.length < 2 || !cat.length || hasDigit(w)) return false;
  const next = hasDigit(second) ? null : w + second;
  if (initialsSlip(line.words, cat) !== null) return true;
  for (let c = 0; c < (common.has(cat[0]) ? 2 : 1) && c < cat.length; c++) {
    const t = cat[c], both = t + (cat[c + 1] || "");
    if (wordCost(withoutArticle(w), withoutArticle(t)) <= 2 || wordCost(w, both) <= 1) return true;
    if (next !== null && (wordCost(next, t) <= 1 || t.startsWith(next) || wordCost(next, both) <= 1)) return true;
  }
  return false;
}

module.exports = { canStart, closeGuessCost, guessWords, withoutStrayDigit, _test: { wordCost, measureCost, COSTS_MAX } };
