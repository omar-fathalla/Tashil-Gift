"use strict";

/**
 * TAG-157: the receipt page no longer downloads the company catalog.
 *
 * Before, every campaign whose offer rules are not plain product lists
 * (TAG-149: set-backed rules, brand words, product scope) made the rep's phone
 * read the whole `company_products` catalog of the campaign company before
 * the scan (Edku: 385 docs). On a slow phone that ran past the 5 s budget and
 * qualifying receipts were rejected with «تعذر تحميل كتالوج الشركة».
 *
 * Now the server keeps the catalog (in instance memory, per catalog version)
 * and the phone asks, after the AI read, only for the products this
 * receipt's lines can name:
 *
 *  * mode "summary" {eventId}: catalog size, and the products themselves when
 *    there are 25 or fewer (the scan prompt lists a small catalog).
 *  * mode "lines" {eventId, lines:[{name, barcode}]}: the products the lines
 *    can name, plus the whole catalog's vocabulary (brands, common words).
 *  * mode "prices" {eventId, lines:[{name, barcode, price}]}: the price check
 *    (ReceiptPriceSanity) of the target lines against the whole catalog.
 *
 * The returned products are a SUPERSET of every product the app's
 * CatalogBarcodeFill rules can pick for these lines: every rule there
 * (TAG-126/149/151/153) needs at least one line word equal to a catalog word,
 * or a line word of 3 letters or more that starts a catalog word (in the words
 * as read, or with numbers stripped of their unit). Products sharing a
 * barcode or a name with a returned product, products whose barcode is a line
 * barcode, and products whose barcode (6 digits or more) is inside a line or
 * returned barcode are added too, so the app's barcode map gives the same
 * answers. The app then runs the very same fill code on this short list, with
 * the vocabulary of the whole catalog, so the result is the same as with the
 * whole catalog. Order is the catalog's own (document id), as the app read it.
 *
 * The company comes from the campaign doc, never from the caller, and the
 * campaign must be active (staff excepted): an anonymous rep page reads only
 * what it could read before (TAG-71: catalogs of companies with an active
 * campaign).
 */
const { canStart, closeGuessCost, guessWords, withoutStrayDigit } = require("./catalog_close_guess");
const { HttpsError } = require("firebase-functions/v2/https");
const { setLookupLines } = require("./campaign_product_set");
const { eventHasProductSets } = require("./product_set");
const { readPacked, writePacked } = require("./packed_catalog");
const { scanSwitches } = require("./scan_switch");

const MAX_LINES = 120;
const SMALL_CATALOG = 25;
const MIN_LOGGED_ITEMS = 500;
const CACHE_MAX_AGE_MS = 30 * 60 * 1000;
const STAFF_ROLES = new Set(["super_admin", "admin"]);

const bad = (msg) => new HttpsError("invalid-argument", msg);
const plainObject = (v) => !!v && typeof v === "object" && !Array.isArray(v);
const str = (v) => (v == null ? "" : String(v));

function isStaff(auth) {
  const provider = auth && auth.token && auth.token.firebase && auth.token.firebase.sign_in_provider;
  return !!(auth && auth.uid && provider !== "anonymous" && STAFF_ROLES.has(auth.token.role));
}

// ------------------------------------------------- CatalogBarcodeFill twins

/** Same as CatalogBarcodeFill.normalize (lib/core/services/catalog_barcode_fill.dart). */
function normalize(value) {
  let s = "";
  for (const ch of str(value)) {
    const u = ch.codePointAt(0);
    if (u >= 0x0660 && u <= 0x0669) s += String.fromCharCode(0x30 + u - 0x0660);
    else if (u >= 0x06f0 && u <= 0x06f9) s += String.fromCharCode(0x30 + u - 0x06f0);
    else s += ch;
  }
  return s
    .replace(/[أإآ]/g, "ا")
    .replace(/ة/g, "ه")
    .replace(/ى/g, "ي")
    .replace(/[^\u0600-\u06FFa-zA-Z0-9]+/g, " ")
    .replace(/[\u064B-\u0670\u065F\u0640]/g, "")
    .replace(/\s+/g, " ")
    .trim()
    .toLowerCase();
}

const words = (value) => normalize(value).split(" ").filter((w) => w.length > 0);
const DIGIT = /\d/;
const UNITS = new Set(["جم", "جرام", "جرامات", "جر", "ج", "g", "gm", "gr", "grm", "مل", "ml", "لتر", "l"]);
const NUMBER_WITH_UNIT = /^(\d+(?:\.\d+)?)([^\d.]*)$/;

/** Same as CatalogBarcodeFill._bareNumbers. */
function bareNumbers(list) {
  const out = [];
  for (let i = 0; i < list.length; i++) {
    const w = list[i];
    const m = NUMBER_WITH_UNIT.exec(w);
    if (!m) { out.push(w); continue; }
    const unit = m[2];
    if (unit && !UNITS.has(unit)) { out.push(w); continue; }
    out.push(m[1]);
    if (!unit && i + 1 < list.length && list[i + 1] !== "ج" && UNITS.has(list[i + 1])) i++;
  }
  return out;
}

/** Same as CatalogVocabulary.of: brands (first words) and common words (2+ brands). */
function vocabularyOf(names) {
  const brands = new Set();
  const brandsUsing = new Map();
  for (const name of names) {
    const ws = words(name);
    if (!ws.length) continue;
    brands.add(ws[0]);
    for (const w of ws.slice(1)) {
      if (w.length < 3 || DIGIT.test(w)) continue;
      if (!brandsUsing.has(w)) brandsUsing.set(w, new Set());
      brandsUsing.get(w).add(ws[0]);
    }
  }
  const common = [];
  for (const [w, b] of brandsUsing) if (b.size >= 2) common.push(w);
  return { brands: [...brands].sort(), common: common.sort() };
}

/**
 * Same as CatalogBarcodeFill.splitGluedNumbers (TAG-158, AIR-95 ب): every
 * number split from the letters glued BEFORE it («1كجم2» → «1كجم» «2»,
 * «مبيض1050جم» → «مبيض» «1050جم»).
 */
function splitGluedNumbers(list) {
  const out = [];
  for (const w of list) {
    let start = 0;
    for (let i = 1; i < w.length; i++) {
      if (/\d/.test(w[i]) && !/\d/.test(w[i - 1])) { out.push(w.slice(start, i)); start = i; }
    }
    out.push(w.slice(start));
  }
  return out;
}

/**
 * Line tokens and catalog tokens: the words as read and with bare numbers,
 * and (TAG-158) the same with glued numbers split.
 */
function tokensOf(name) {
  const ws = words(name);
  const split = splitGluedNumbers(ws);
  return [...new Set([...ws, ...bareNumbers(ws), ...split, ...bareNumbers(split)])];
}

/** Every string [w] becomes with up to [max] letters deleted (w itself included). */
function deletes(w, max) {
  const out = new Set([w]);
  let level = [w];
  for (let k = 0; k < max; k++) {
    const next = [];
    for (const x of level) {
      for (let i = 0; i < x.length; i++) {
        const y = x.slice(0, i) + x.slice(i + 1);
        if (!out.has(y)) { out.add(y); next.push(y); }
      }
    }
    level = next;
  }
  return out;
}

/** Same as CatalogBarcodeFill._withoutArticle. */
const withoutArticle = (w) => (w.length > 4 && w.startsWith("ال") ? w.slice(2) : w);

/** Same as CatalogBarcodeFill.oneLetterApart. */
function oneLetterApart(a, b) {
  if (a === b || a.length < 4 || b.length < 4 || Math.abs(a.length - b.length) > 1) return false;
  let i = 0, j = 0, edits = 0;
  while (i < a.length && j < b.length) {
    if (a[i] === b[j]) { i++; j++; continue; }
    if (++edits > 1) return false;
    if (a.length > b.length) i++;
    else if (b.length > a.length) j++;
    else { i++; j++; }
  }
  edits += (a.length - i) + (b.length - j);
  return edits === 1;
}

const VOWELS = new Set(["ا", "و", "ي"]);

/** Same as CatalogBarcodeFill.vowelApart. */
function vowelApart(a, b) {
  if (a === b || a.length < 3 || b.length < 3 || DIGIT.test(a) || DIGIT.test(b)) return false;
  if (a.length === b.length) {
    let diff = -1;
    for (let i = 0; i < a.length; i++) {
      if (a[i] === b[i]) continue;
      if (diff >= 0) return false;
      diff = i;
    }
    if (diff < 0) return false;
    const pair = new Set([a[diff], b[diff]]);
    return pair.size === 2 && pair.has("و") && pair.has("ي");
  }
  if (Math.abs(a.length - b.length) !== 1) return false;
  const long = a.length > b.length ? a : b;
  const short = a.length > b.length ? b : a;
  for (let i = 0; i < long.length; i++) {
    if (!VOWELS.has(long[i])) continue;
    if (long.slice(0, i) + long.slice(i + 1) === short) return true;
  }
  return false;
}

/** Same as CatalogBarcodeFill._editsUpTo (optimal string alignment). */
function editsUpTo(a, b, max) {
  if (Math.abs(a.length - b.length) > max) return max + 1;
  const d = Array.from({ length: a.length + 1 }, () => new Array(b.length + 1).fill(0));
  for (let i = 0; i <= a.length; i++) d[i][0] = i;
  for (let j = 0; j <= b.length; j++) d[0][j] = j;
  for (let i = 1; i <= a.length; i++) {
    for (let j = 1; j <= b.length; j++) {
      const cost = a[i - 1] === b[j - 1] ? 0 : 1;
      let v = Math.min(d[i - 1][j] + 1, d[i][j - 1] + 1, d[i - 1][j - 1] + cost);
      if (i > 1 && j > 1 && a[i - 1] === b[j - 2] && a[i - 2] === b[j - 1] && d[i - 2][j - 2] + 1 < v) v = d[i - 2][j - 2] + 1;
      d[i][j] = v;
    }
  }
  return d[a.length][b.length];
}

/** Same as CatalogBarcodeFill.typoApart. */
function typoApart(a, b) {
  if (a === b || DIGIT.test(a) || DIGIT.test(b)) return false;
  a = withoutArticle(a);
  b = withoutArticle(b);
  const shorter = Math.min(a.length, b.length);
  if (a === b) return shorter >= 5;
  if (shorter < 5) return false;
  const max = shorter >= 8 ? 2 : 1;
  return editsUpTo(a, b, max) <= max;
}

/** Any one-word slip CatalogBarcodeFill allows (the first word too). */
const slipApart = (w, t) => oneLetterApart(w, t) || vowelApart(w, t) || typoApart(w, t);

/** TAG-167 (AIR-97): a word that may be printed glued to its neighbour. */
const isGluable = (w) => w.length >= 4 && !DIGIT.test(w);

/** Lookup tables over a catalog, built once per catalog version. */
function buildIndex(catalog) {
  const tokenToIdx = new Map();
  const codeToIdx = new Map();
  const nameToIdx = new Map();
  const firstToIdx = new Map();
  const deleteToTokens = new Map();
  // TAG-167: two neighbouring catalog words joined («فريروروشيه») -> products.
  const pairToIdx = new Map();
  const add = (map, k, v) => { if (!map.has(k)) map.set(k, []); map.get(k).push(v); };
  catalog.forEach((p, i) => {
    for (const t of tokensOf(p.productName)) add(tokenToIdx, t, i);
    const ws = words(p.productName);
    for (let k = 0; k + 1 < ws.length; k++) if (isGluable(ws[k]) && isGluable(ws[k + 1])) add(pairToIdx, ws[k] + ws[k + 1], i);
    if (ws.length) add(firstToIdx, ws[0], i);
    const firsts = new Set([ws[0]]);
    // TAG-158: the first word with bare numbers and with glued numbers split.
    const split = splitGluedNumbers(ws);
    for (const list of [bareNumbers(ws), split, bareNumbers(split)]) {
      if (list.length && !firsts.has(list[0])) { firsts.add(list[0]); add(firstToIdx, list[0], i); }
    }
    const code = str(p.barcode).trim();
    if (code) add(codeToIdx, code, i);
    add(nameToIdx, str(p.productName), i);
  });
  // One edit: oneLetterApart, vowelApart, a typo in a 5+ letter word (also
  // after a leading «ال», which typoApart does not count). Two edits: a typo
  // pair in words of 8+ letters without «ال».
  const del2ToTokens = new Map();
  for (const t of tokenToIdx.keys()) {
    // oneLetterApart (4+ letters) is the one slip that lets a catalog word
    // carry a digit: «معجون» matches «8معجون».
    if (DIGIT.test(t)) {
      if (t.length >= 4) for (const d of deletes(t, 1)) add(deleteToTokens, d, t);
      continue;
    }
    const bare = withoutArticle(t);
    for (const d of new Set([...deletes(t, 1), ...deletes(bare, 1)])) add(deleteToTokens, d, t);
    if (bare.length >= 8) for (const d of deletes(bare, 2)) add(del2ToTokens, d, t);
  }
  const sortedTokens = [...tokenToIdx.keys()].sort();
  const vocab = vocabularyOf(catalog.filter((p) => str(p.productName).trim() && str(p.barcode).trim()).map((p) => p.productName));
  const vocabulary = { brands: new Set(vocab.brands), common: new Set(vocab.common), lists: vocab };
  // TAG-204: the words the close guess compares, grouped by their first three.
  const guessNames = catalog.map((p) => guessWords(splitGluedNumbers(words(p.productName))));
  const guessGroups = new Map();
  guessNames.forEach((g, i) => add(guessGroups, g.words.slice(0, 3).join(" "), i));
  return { guessNames, guessGroups, catalog, tokenToIdx, codeToIdx, nameToIdx, firstToIdx, pairToIdx, deleteToTokens, del2ToTokens, sortedTokens, vocabulary };
}

/** Catalog tokens longer than [w] that start with [w] (binary search). */
function tokensStartingWith(sorted, w) {
  let lo = 0, hi = sorted.length;
  while (lo < hi) { const mid = (lo + hi) >> 1; if (sorted[mid] < w) lo = mid + 1; else hi = mid; }
  const out = [];
  for (let i = lo; i < sorted.length && sorted[i].startsWith(w); i++) if (sorted[i].length > w.length) out.push(sorted[i]);
  return out;
}

/** Same as CatalogBarcodeFill._swapOneVowel: one و↔ي swap. */
function swapOneVowel(w) {
  const out = [];
  for (let i = 0; i < w.length; i++) {
    if (w[i] === "و") out.push(w.slice(0, i) + "ي" + w.slice(i + 1));
    else if (w[i] === "ي") out.push(w.slice(0, i) + "و" + w.slice(i + 1));
  }
  return out;
}

/**
 * Products with a catalog token that the line word [w] (letters, 3+) can be
 * matched to by any CatalogBarcodeFill word rule: equal, starting it (a cut
 * word), starting it after one و↔ي swap, or up to two edits apart (one
 * letter, one vowel, a swap of neighbours; two slips in words of 8+
 * letters; a leading «ال» not counted, as typoApart). Found with
 * symmetric-delete indexes: two words k edits apart (insert, delete, change
 * or a swap of neighbours) always share a string with k letters deleted.
 */
function looseMatches(ix, w, memo) {
  if (memo.has(w)) return memo.get(w);
  const tokens = new Set();
  if (ix.tokenToIdx.has(w)) tokens.add(w);
  for (const t of tokensStartingWith(ix.sortedTokens, w)) tokens.add(t);
  for (const v of swapOneVowel(w)) {
    if (ix.tokenToIdx.has(v)) tokens.add(v);
    for (const t of tokensStartingWith(ix.sortedTokens, v)) tokens.add(t);
  }
  // Candidates from the symmetric-delete indexes, kept only when the app's
  // own slip test (ported exactly) says yes.
  const bare = withoutArticle(w);
  const near = new Set();
  for (const d of new Set([...deletes(w, 1), ...deletes(bare, 1)])) for (const t of ix.deleteToTokens.get(d) || []) near.add(t);
  if (bare.length >= 8) for (const d of deletes(bare, 2)) for (const t of ix.del2ToTokens.get(d) || []) near.add(t);
  for (const t of near) if (slipApart(w, t)) tokens.add(t);
  const out = new Set();
  for (const t of tokens) for (const i of ix.tokenToIdx.get(t)) out.add(i);
  memo.set(w, out);
  return out;
}

const isWord = (w) => !DIGIT.test(w) && w.length >= 3;
const isShort = (w) => !DIGIT.test(w) && w.length <= 2;

/**
 * Products the word list [L] of one line can name. Every CatalogBarcodeFill
 * rule matches EVERY word of the line to the catalog name except the
 * leading brand / common words the TAG-153 rule drops ([maxDrop], with the
 * next word equal to the name's first word). A word joined with a 1-2 letter
 * neighbour (TAG-151 ب) is matched as the joined word. So a product must
 * match every word of 3+ letters loosely (or the word joined with its short
 * neighbour exactly). A line with no such word needs one equal word.
 * TAG-167 (AIR-97): a word may also be two neighbouring catalog words glued
 * («فريروروشيه»), or be joined with a 4+ letter neighbour the catalog glues
 * («مكفتيز بسكويت» for «مكفتيزبسكويت»).
 */
function productsForWords(ix, L, maxDrop, memo) {
  const out = new Set();
  if (L.length < 2) return out;
  // A word may instead be joined with a 1-2 letter neighbour (TAG-151 ب) or,
  // both 4+ letters, with any neighbour (TAG-167) into one catalog word: then
  // the product holds that joined word.
  const joins2 = (a, b) => isGluable(a) && isGluable(b);
  const joinedWith = (k) => {
    const out2 = [];
    if (k > 0 && (isShort(L[k - 1]) || joins2(L[k - 1], L[k]))) out2.push(L[k - 1] + L[k]);
    if (k + 1 < L.length && (isShort(L[k + 1]) || joins2(L[k], L[k + 1]))) out2.push(L[k] + L[k + 1]);
    return out2;
  };
  const matchesOf = (k) => {
    const m = looseMatches(ix, L[k], memo);
    const joins = joinedWith(k);
    const glued = ix.pairToIdx.get(L[k]) || [];
    if (!joins.length && !glued.length) return m;
    const all = new Set([...m, ...glued]);
    for (const j of joins) for (const i of ix.tokenToIdx.get(j) || []) all.add(i);
    return all;
  };
  for (let d = 0; d <= maxDrop && d < L.length; d++) {
    let set = null;
    if (d > 0) {
      // TAG-153 rule د: the word after the dropped ones is the catalog
      // name's own first word, exactly, and not a common word; each dropped
      // word is a common word, or (the first one) a brand or one slip off a
      // brand.
      if (!isWord(L[d]) || ix.vocabulary.common.has(L[d])) continue;
      let dropsOk = true;
      for (let k = 0; k < d && dropsOk; k++) {
        const w = L[k];
        if (ix.vocabulary.common.has(w)) continue;
        if (k === 0 && ix.vocabulary.brands.has(w)) continue;
        if (k === 0 && [...ix.vocabulary.brands].some((b) => b !== L[d] && (oneLetterApart(w, b) || typoApart(w, b)))) continue;
        dropsOk = false;
      }
      if (!dropsOk) continue;
      set = new Set(ix.firstToIdx.get(L[d]) || []);
      if (!set.size) continue;
    }
    const req = [];
    for (let k = d; k < L.length; k++) if (isWord(L[k])) req.push(k);
    if (!req.length && d === 0) {
      for (const w of L) for (const i of ix.tokenToIdx.get(w) || []) out.add(i);
      continue;
    }
    for (const k of req) {
      const m = matchesOf(k);
      set = set === null ? new Set(m) : new Set([...set].filter((i) => m.has(i)));
      if (!set.size) break;
    }
    for (const i of set || []) out.add(i);
  }
  return out;
}

/** Same as CatalogBarcodeFill.printedLength. */
function printedLength(name) {
  const printed = str(name).replace(/[ً-ٰٟـ]/g, "").replace(/\s+/g, " ").trim().length;
  return Math.max(printed, normalize(name).length);
}

/** TAG-204 (AIR-103): products the app's close guess can pick for [name]. */
function productsForGuess(ix, lineName) {
  const name = withoutStrayDigit(lineName);
  const line = guessWords(splitGluedNumbers(words(name)));
  const options = { printedLength: printedLength(name), common: ix.vocabulary.common };
  const out = [];
  for (const group of ix.guessGroups.values()) {
    if (!canStart(line, ix.guessNames[group[0]], options.common)) continue;
    for (const i of group) if (closeGuessCost(line, ix.guessNames[i], options) !== null) out.push(i);
  }
  return out;
}

/** Every substring of [code] with 6 characters or more. */
function longSubstrings(code) {
  const out = [];
  for (let len = 6; len <= code.length; len++) for (let i = 0; i + len <= code.length; i++) out.push(code.slice(i, i + len));
  return out;
}

/** TAG-171: the 13-digit codes a 14-digit reading holds with one digit too many. */
function oneDigitRemoved(code) {
  if (!/^\d{14}$/.test(code)) return [];
  return Array.from(code, (_, i) => code.slice(0, i) + code.slice(i + 1));
}

/** Codes one digit off [code] (same length). */
function oneDigitVariants(code) {
  const out = [];
  for (let i = 0; i < code.length; i++) {
    if (!/\d/.test(code[i])) continue;
    for (let d = 0; d <= 9; d++) {
      const c = String(d);
      if (c !== code[i]) out.push(code.slice(0, i) + c + code.slice(i + 1));
    }
  }
  return out;
}

/**
 * The catalog products (in catalog order) the [lines] can need, see the file
 * comment. [catalogOrIndex] is [{id, productName, barcode, ...}] or the
 * result of buildIndex. Names: the words as read (word rules) and with bare
 * numbers (TAG-153 rules, up to two leading words dropped).
 */
function productsForLines(catalogOrIndex, lines) {
  const ix = Array.isArray(catalogOrIndex) ? buildIndex(catalogOrIndex) : catalogOrIndex;
  const pick = new Set();
  const memo = new Map();
  const take = (list) => { if (list) for (const i of list) pick.add(i); };
  for (const line of lines) {
    const raw = words(line.name);
    take(productsForWords(ix, raw, 0, memo));
    take(productsForWords(ix, bareNumbers(raw), 2, memo));
    // TAG-158 (AIR-95 ب): the app's second pass, glued numbers split.
    const split = splitGluedNumbers(raw);
    if (split.length !== raw.length) {
      take(productsForWords(ix, split, 0, memo));
      take(productsForWords(ix, bareNumbers(split), 2, memo));
    }
    // A line's printed barcode, a barcode (6+) inside it (the app's barcode
    // map), one digit off it, or it without one digit (the digit fix also
    // checks the name).
    const code = str(line.barcode).trim();
    if (!code) take(productsForGuess(ix, line.name));
    if (code) {
      take(ix.codeToIdx.get(code));
      for (const sub of longSubstrings(code)) take(ix.codeToIdx.get(sub));
      for (const v of oneDigitVariants(code)) take(ix.codeToIdx.get(v));
      for (const v of oneDigitRemoved(code)) take(ix.codeToIdx.get(v));
    }
  }
  // Closure: same barcode or same name as a picked product, or a barcode
  // (6+ digits) inside a picked product's barcode, until nothing changes.
  let frontier = [...pick];
  while (frontier.length) {
    const next = [];
    for (const i of frontier) {
      const p = ix.catalog[i];
      const code = str(p.barcode).trim();
      const grow = (list) => { if (list) for (const j of list) if (!pick.has(j)) { pick.add(j); next.push(j); } };
      if (code) {
        grow(ix.codeToIdx.get(code));
        for (const sub of longSubstrings(code)) grow(ix.codeToIdx.get(sub));
      }
      grow(ix.nameToIdx.get(str(p.productName)));
    }
    frontier = next;
  }
  return [...pick].sort((a, b) => a - b).map((i) => ix.catalog[i]);
}

function oneDigitApart(a, b) {
  if (a.length !== b.length || a === b) return false;
  let diff = 0;
  for (let i = 0; i < a.length; i++) if (a[i] !== b[i] && ++diff > 1) return false;
  return diff === 1;
}

// ------------------------------------------------------------ catalog cache

/** Same slugs as CompanyCatalogCache.catalogSlugs / getProductsForCompany. */
function catalogSlugs(companySlug) {
  const clean = str(companySlug).trim().toLowerCase();
  if (clean === "512" || clean === "unilever" || clean === "يونيليفر") return ["512", "unilever"];
  return clean ? [clean] : [];
}

const cache = new Map();

async function readVersion(db, slug) {
  const snap = await db.collection("company_products_meta").doc(slug).get();
  const v = snap.exists ? (snap.data() || {}).version : null;
  return typeof v === "number" ? Math.trunc(v) : 0;
}

/** The catalog of [slugs] in document-id order, cached per catalog version. */
async function loadCatalog(db, slugs, nowMs = Date.now()) {
  const [versions, { packedCatalog }] = await Promise.all([
    Promise.all(slugs.map((s) => readVersion(db, s))),
    scanSwitches(db),
  ]);
  const key = slugs.map((s, i) => `${s}@${versions[i]}`).join(",");
  const hit = cache.get(key);
  if (hit && nowMs - hit.at < CACHE_MAX_AGE_MS) return { key, ...hit, fromCache: true };
  const started = Date.now();
  const packed = packedCatalog ? await readPacked(db, slugs, key, nowMs) : null;
  const items = packed || await readProducts(db, slugs);
  const readMs = Date.now() - started;
  if (packedCatalog && !packed) await writePacked(db, slugs, key, items, nowMs);
  if (items.length >= MIN_LOGGED_ITEMS) {
    console.log(JSON.stringify({ severity: "INFO", fn: "loadCatalog", key, items: items.length, packed: !!packed, readMs }));
  }
  const vocabulary = vocabularyOf(items.filter((p) => p.productName.trim() && p.barcode.trim()).map((p) => p.productName));
  for (const k of cache.keys()) if (k.split(",").map((p) => p.split("@")[0]).join(",") === slugs.join(",")) cache.delete(k);
  const entry = { items, vocabulary, index: buildIndex(items), at: nowMs };
  cache.set(key, entry);
  return { key, ...entry, fromCache: false };
}

/** Every product of [slugs], one document each, in document-id order. */
async function readProducts(db, slugs) {
  const col = db.collection("company_products");
  const snap = slugs.length > 1 ? await col.where("companySlug", "in", slugs).get()
    : await col.where("companySlug", "==", slugs[0]).get();
  return snap.docs
    .map((d) => {
      const x = d.data() || {};
      const out = { id: d.id, productName: str(x.productName), barcode: str(x.barcode) };
      if (x.category) out.category = str(x.category);
      if (x.unitSize) out.unitSize = str(x.unitSize);
      if (typeof x.referencePrice === "number") out.referencePrice = x.referencePrice;
      return out;
    })
    .sort((a, b) => (a.id < b.id ? -1 : a.id > b.id ? 1 : 0));
}

// ------------------------------------------------------------------ price check
// Exact port of ReceiptPriceSanity (lib/core/utils/receipt_scan_checks.dart):
// a target line whose unit price is below half or above double the catalog
// `referencePrice` is flagged, so the app runs its one focused re-read.

const PRICE_LOW_RATIO = 0.5;
const PRICE_HIGH_RATIO = 2.0;

function priceNormalize(s) {
  return str(s)
    .toLowerCase()
    .replace(/[أإآ]/g, "ا")
    .replace(/ة/g, "ه")
    .replace(/ى/g, "ي")
    .replace(/[ـ\u064B-\u0652]/g, "")
    .replace(/[^\p{L}\s]/gu, " ")
    .replace(/\s+/g, " ")
    .trim();
}

function priceTokens(s) {
  return new Set(priceNormalize(s).split(" ").filter((t) => t.length >= 2));
}

function priceDocFrequency(catalog) {
  const df = new Map();
  for (const c of catalog) for (const t of priceTokens(c.productName)) df.set(t, (df.get(t) || 0) + 1);
  return df;
}

function priceReferenceFor(line, catalog, df) {
  const bc = str(line.barcode).trim();
  if (bc) {
    for (const c of catalog) {
      if (str(c.barcode).trim() === bc && (c.referencePrice || 0) > 0) return [c.referencePrice, "barcode"];
    }
  }
  const known = [...priceTokens(line.name)].filter((t) => (df.get(t) || 0) > 0)
    .sort((x, y) => df.get(x) - df.get(y));
  if (!known.length) return null;
  const key = known[0];
  if (df.get(key) > Math.max(3, Math.ceil(catalog.length * 0.03))) return null;
  const need = Math.ceil(known.length / 2);
  const prices = [];
  for (const c of catalog) {
    const ref = c.referencePrice || 0;
    if (ref <= 0) continue;
    const ct = priceTokens(c.productName);
    if (!ct.has(key)) continue;
    if (known.filter((t) => ct.has(t)).length >= need) prices.push(ref);
  }
  if (!prices.length) return null;
  prices.sort((a, b) => a - b);
  const m = Math.floor(prices.length / 2);
  return [prices.length % 2 === 1 ? prices[m] : (prices[m - 1] + prices[m]) / 2, "name"];
}

/** [{index, name, price, ref, by}] for the target [lines] (name, barcode, price). */
function suspiciousPriceLines(lines, catalog, df) {
  if (catalog.every((c) => (c.referencePrice || 0) <= 0)) return [];
  const freq = df || priceDocFrequency(catalog);
  const out = [];
  lines.forEach((l, index) => {
    if (!(l.price > 0)) return;
    const ref = priceReferenceFor(l, catalog, freq);
    if (!ref) return;
    const ratio = l.price / ref[0];
    if (ratio < PRICE_LOW_RATIO || ratio > PRICE_HIGH_RATIO) {
      out.push({ index, name: l.name, price: l.price, ref: ref[0], by: ref[1] });
    }
  });
  return out;
}

function cleanPriceLines(raw) {
  if (!Array.isArray(raw)) throw bad("سطور الفاتورة غير صالحة.");
  if (raw.length > MAX_LINES) throw bad("سطور الفاتورة أكتر من الحد.");
  return raw.filter(plainObject).map((line) => ({
    barcode: str(line.barcode).trim().slice(0, 64),
    name: str(line.name).slice(0, 300),
    price: typeof line.price === "number" && Number.isFinite(line.price) ? line.price : 0,
  }));
}

// ------------------------------------------------------------------ handler

function cleanLines(raw) {
  if (!Array.isArray(raw)) throw bad("سطور الفاتورة غير صالحة.");
  if (raw.length > MAX_LINES) throw bad("سطور الفاتورة أكتر من الحد.");
  return raw.filter(plainObject).map((line) => ({
    barcode: str(line.barcode).trim().slice(0, 64),
    name: str(line.name).slice(0, 300),
  }));
}

/** Lines priced far from [catalog] (a loadCatalog answer). */
function priceFlagsFor(catalog, lines) {
  const entry = cache.get(catalog.key) || catalog;
  if (!entry.priceDf) entry.priceDf = priceDocFrequency(catalog.items);
  return suspiciousPriceLines(lines, catalog.items, entry.priceDf);
}

async function resolveReceiptCatalogHandler(db, request, nowMs = Date.now()) {
  if (!request.auth || !request.auth.uid) throw new HttpsError("unauthenticated", "سجّل الدخول الأول.");
  const data = plainObject(request.data) ? request.data : {};
  const eventId = str(data.eventId).trim();
  if (!eventId || eventId.includes("/") || eventId.length > 128) throw bad("رقم الحملة غير صالح.");
  const mode = str(data.mode || "lines");
  if (mode !== "lines" && mode !== "summary" && mode !== "prices") throw bad("وضع غير معروف.");
  const lines = mode === "lines" ? cleanLines(data.lines) : mode === "prices" ? cleanPriceLines(data.lines) : [];

  const snap = await db.collection("events").doc(eventId).get();
  if (!snap.exists) throw new HttpsError("not-found", "الحملة غير موجودة.");
  const event = snap.data() || {};
  if (event.isActive !== true && !isStaff(request.auth)) {
    throw new HttpsError("failed-precondition", "الحملة غير نشطة حالياً.");
  }
  const slugs = catalogSlugs(event.companySlug);
  if (!slugs.length) return { ok: true, count: 0, items: [], vocabulary: { brands: [], common: [] }, version: "" };

  const started = Date.now();
  const catalog = await loadCatalog(db, slugs, nowMs);
  const base = { ok: true, count: catalog.items.length, version: catalog.key, fromCache: catalog.fromCache };
  if (mode === "summary") {
    return Object.assign(base, {
      items: catalog.items.length <= SMALL_CATALOG ? catalog.items : [],
      ms: Date.now() - started,
    });
  }
  if (mode === "prices") {
    return Object.assign(base, {
      flags: priceFlagsFor(catalog, lines),
      priceRefCount: catalog.items.filter((c) => (c.referencePrice || 0) > 0).length,
      ms: Date.now() - started,
    });
  }
  return Object.assign(base, {
    items: productsForLines(catalog.index, lines),
    vocabulary: catalog.vocabulary,
    // TAG-315: how many lines the app may ask the campaign's item sets for.
    ...(eventHasProductSets(event) ? { setLookupLines: await setLookupLines(db) } : {}),
    ms: Date.now() - started,
  });
}

module.exports = {
  resolveReceiptCatalogHandler,
  catalogSlugs,
  loadCatalog,
  productsForLines,
  priceFlagsFor,
  cleanLines,
  cleanPriceLines,
  SMALL_CATALOG,
  _test: { printedLength, splitGluedNumbers, oneLetterApart, vowelApart, typoApart, normalize, words, bareNumbers, vocabularyOf, tokensOf, productsForLines, buildIndex, catalogSlugs, cleanLines, loadCatalog, cache, oneDigitApart, priceNormalize, priceTokens, suspiciousPriceLines, priceDocFrequency },
};
