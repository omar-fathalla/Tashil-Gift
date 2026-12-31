"use strict";

/**
 * TAG-308: the ways a company's item names come out of the reading, kept once
 * per company instead of inside every campaign rule.
 *
 *   company_product_spellings/{slug}__{sha256(norm(spelling))}
 *     {companySlug, spelling, normSpelling, barcode, chain, campaignId,
 *      addedBy, addedAt, active, changedBy, changedAt}
 *   company_spellings_meta/{slug}.version   one more with every change
 *
 * Only a campaign with `companySpellings: true` reads them (off when missing;
 * no client can write it). For such a campaign a spelling joins, in memory, the
 * names of every rule that lists its barcode, so the count itself is untouched:
 * a spelling here and the same spelling written in the rule give one answer.
 *
 * The document id is the spelling after norm(), the claim's own folding, so
 * one spelling can never stand for two items. Written by company_spellings_admin.js.
 */
const crypto = require("node:crypto");
const { norm } = require("./consuming_spend_ladder");

const SPELLINGS = "company_product_spellings";
const SPELLINGS_META = "company_spellings_meta";

const text = (v) => String(v == null ? "" : v).trim();
const list = (v) => (Array.isArray(v) ? v : []);

/** Same slugs as CompanyCatalogCache.catalogSlugs / getProductsForCompany. */
function catalogSlugs(companySlug) {
  const clean = text(companySlug).toLowerCase();
  if (clean === "512" || clean === "unilever" || clean === "يونيليفر") return ["512", "unilever"];
  return clean ? [clean] : [];
}

/** The one slug a company's spellings are kept under, or "". */
const spellingSlug = (companySlug) => catalogSlugs(companySlug)[0] || "";

const spellingDocId = (slug, spelling) =>
  `${slug.replace(/\//g, "_")}__${crypto.createHash("sha256").update(norm(spelling), "utf8").digest("hex")}`;

const usesCompanySpellings = (event) => !!event && event.companySpellings === true && !!spellingSlug(event.companySlug);

/**
 * The active spellings among the names of [lines]: [{spelling, barcode}]. One
 * getAll by document id, a read per different name.
 */
async function spellingsOfLines(db, event, lines, { tx } = {}) {
  const slug = spellingSlug(event.companySlug);
  const names = [...new Set(list(lines).map((l) => norm(l && l.name)).filter(Boolean))];
  if (!names.length) return [];
  const refs = names.map((name) => db.collection(SPELLINGS).doc(spellingDocId(slug, name)));
  const snaps = await (tx ? tx.getAll(...refs) : db.getAll(...refs));
  return snaps.filter((s) => s.exists).map((s) => s.data() || {}).filter((d) => d.active === true && text(d.barcode))
    .map((d) => ({ spelling: text(d.spelling), barcode: text(d.barcode) }));
}

/**
 * [rules] with each spelling added to the rules that list its barcode and do
 * not have the name yet. [paired] adds the barcode again next to it, which is
 * how a rule's two lists go together for the reading and the app's catalog;
 * the claim groups rules by their barcodes, so there only the name is added.
 */
function withSpellings(rules, spellings, { paired = false } = {}) {
  if (!spellings.length) return rules;
  return rules.map((rule) => {
    const codes = new Set(list(rule && rule.selectedBarcodes).map(text));
    const mine = spellings.filter((s) => codes.has(s.barcode));
    if (!mine.length) return rule;
    const known = new Set(list(rule.selectedProductNames).map(norm));
    const added = mine.filter((s) => !known.has(norm(s.spelling)));
    if (!added.length) return rule;
    return {
      ...rule,
      selectedProductNames: [...list(rule.selectedProductNames), ...added.map((s) => s.spelling)],
      ...(paired ? { selectedBarcodes: [...rule.selectedBarcodes, ...added.map((s) => s.barcode)] } : {}),
    };
  });
}

const kept = new WeakMap();
/** Every active spelling of the company, read again only when its version changes. */
async function companySpellings(db, companySlug) {
  const slug = spellingSlug(companySlug);
  const meta = await db.collection(SPELLINGS_META).doc(slug).get();
  const version = Number((meta.exists && (meta.data() || {}).version) || 0);
  if (!version) return [];
  if (!kept.has(db)) kept.set(db, new Map());
  const hit = kept.get(db).get(slug);
  if (hit && hit.version === version) return hit.spellings;
  const snap = await db.collection(SPELLINGS).where("companySlug", "==", slug).where("active", "==", true).get();
  const spellings = snap.docs.map((d) => d.data()).filter((d) => text(d.barcode))
    .map((d) => ({ spelling: text(d.spelling), barcode: text(d.barcode) }))
    .sort((a, b) => (a.spelling < b.spelling ? -1 : a.spelling > b.spelling ? 1 : 0));
  kept.get(db).set(slug, { version, spellings });
  return spellings;
}

/** The campaign as the server's scan reads it: the rules with every spelling of their items. */
async function withCompanySpellings(db, event) {
  if (!usesCompanySpellings(event) || !Array.isArray(event.promotionalRules)) return event;
  const promotionalRules = withSpellings(event.promotionalRules, await companySpellings(db, event.companySlug), { paired: true });
  return { ...event, promotionalRules };
}

/**
 * [lines] of a scan where a line read with no barcode, under a name one of the
 * scan's rules lists, gets that name's barcode. The phone judges the answer
 * again with the campaign's own names, which do not have the company's
 * spellings, so without this it refuses what the server accepted.
 */
function withSpelledBarcodes(events, lines) {
  const codes = new Map();
  for (const event of events.filter(usesCompanySpellings)) {
    for (const rule of list(event.promotionalRules)) {
      const names = list(rule && rule.selectedProductNames);
      const barcodes = list(rule && rule.selectedBarcodes);
      if (names.length !== barcodes.length) continue;
      names.forEach((name, i) => {
        const key = norm(name);
        const code = text(barcodes[i]);
        if (!key || !code) return;
        codes.set(key, codes.has(key) && codes.get(key) !== code ? "" : code);
      });
    }
  }
  if (!codes.size) return lines;
  return lines.map((line) => {
    const code = text(line.barcode) ? "" : codes.get(norm(line.name));
    return code ? { ...line, barcode: code, barcodeSource: "company_spelling" } : line;
  });
}

module.exports = {
  SPELLINGS,
  SPELLINGS_META,
  catalogSlugs,
  spellingSlug,
  spellingDocId,
  usesCompanySpellings,
  spellingsOfLines,
  withSpellings,
  companySpellings,
  withCompanySpellings,
  withSpelledBarcodes,
};
