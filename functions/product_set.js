"use strict";

/**
 * TAG-99 (phase 2, foundation): a rule's product set stored once in
 * events/{eventId}/products instead of copied into every rule on the
 * campaign doc, and the receipt-line-only lookup that rebuilds the rule in
 * memory for the unchanged membership check (explicitMember).
 *
 * Plan: docs/plans/TAG-99/2-rule-scopes-indexed-candidates.md. Two doc kinds,
 * each built from its own list on the rule (never zipped by position, never
 * named from the catalog):
 *  * barcode: {kind, barcode, barcodeKeys[], ruleIds[], setVersion}
 *      docId `${setVersion}_${barcode}`; barcode = trim(selectedBarcodes[i]).
 *  * name:    {kind, name, normName, ruleIds[], setVersion}
 *      docId `${setVersion}_n_${sha1(normName)}`; one doc per non-empty
 *      norm(selectedProductNames[i]) (Node norm(), the claim's reference).
 *
 * Lookup per receipt: barcode keys (b, and b minus its last digit when
 * b.length >= 13) with `array-contains-any` in chunks of 30, and norm(name)
 * with `in` in chunks of 30. A rule rebuilt from those candidates gives the
 * same explicitMember() answer as the full rule for those lines:
 *  * exact barcode: key b;
 *  * prefix variant (TAG-86, shorter >= 12, differ by one trailing digit):
 *    receipt longer -> key b.slice(0,-1); catalog longer -> stored key
 *    barcode.slice(0,-1) in barcodeKeys;
 *  * exact norm name: normName in;
 *  * brand / triggerProduct inside the name: from the rule itself.
 *
 * Nothing on the claim path reads this yet: no rule carries productSetVersion
 * and the editor does not write it. Wiring it in (with poolKey ->
 * productSetHash, scope texts -> productSetCoveredBrandTokens and the Dart
 * side) is the next step of phase 2 and needs real Unilever fixtures first.
 */
const crypto = require("node:crypto");
const { norm } = require("./consuming_spend_ladder");
const { GROUP_TOKENS, hasWords } = require("./known_brands");

const SUBCOLLECTION = "products";
const BATCH_SIZE = 500;
const QUERY_CHUNK = 30;

const trimList = (list) =>
  (Array.isArray(list) ? list : []).map((v) => String(v == null ? "" : v).trim()).filter(Boolean);

const sha1 = (text) => crypto.createHash("sha1").update(text, "utf8").digest("hex");

function barcodeKeys(barcode) {
  const b = String(barcode || "").trim();
  if (!b) return [];
  return b.length >= 13 ? [b, b.slice(0, -1)] : [b];
}

const barcodeDocId = (setVersion, barcode) => `${setVersion}_${barcode}`;
const nameDocId = (setVersion, normName) => `${setVersion}_n_${sha1(normName)}`;

/** The barcode part of consuming_spend_ladder.poolKey (same grouping). */
function productSetHash(rule) {
  const codes = trimList(rule && rule.selectedBarcodes).sort();
  if (!codes.length) return "";
  return crypto.createHash("sha256").update(`barcodes:${codes.join(",")}`, "utf8").digest("hex");
}

/**
 * Known brand / company tokens the rule's own product names cover, so
 * namesBrandOutsideCampaign() gets the same answer from the tokens as from
 * the full name list (a token is covered when some name contains its words).
 */
function coveredBrandTokens(names) {
  const normed = trimList(names).map(norm).filter(Boolean);
  const out = new Set();
  for (const token of GROUP_TOKENS) {
    if (normed.some((n) => hasWords(n, token))) out.add(token);
  }
  return [...out].sort();
}

/** Small summary kept on the rule (inline) once its set moves out. */
function productSetSummary(rule) {
  const barcodes = new Set(trimList(rule && rule.selectedBarcodes));
  const names = new Set(trimList(rule && rule.selectedProductNames).map(norm).filter(Boolean));
  return {
    productSetCount: barcodes.size + names.size,
    productSetBarcodeCount: barcodes.size,
    productSetHash: productSetHash(rule),
    productSetCoveredBrandTokens: coveredBrandTokens(rule && rule.selectedProductNames),
    hasItemScope: barcodes.size + names.size > 0,
  };
}

/**
 * Docs for every rule of a campaign at [setVersion]. Rules sharing a barcode
 * or a name share the doc (ruleIds lists them). Returns { docs: Map(docId ->
 * data) }.
 */
function buildProductSetDocs(rules, setVersion) {
  const docs = new Map();
  const add = (id, base, ruleId) => {
    const cur = docs.get(id);
    if (cur) {
      if (!cur.ruleIds.includes(ruleId)) cur.ruleIds.push(ruleId);
    } else {
      docs.set(id, Object.assign(base, { ruleIds: [ruleId], setVersion }));
    }
  };
  for (const rule of rules || []) {
    const ruleId = String((rule && rule.id) || "").trim();
    if (!ruleId) throw new Error("rule without id cannot own a product set");
    for (const barcode of new Set(trimList(rule.selectedBarcodes))) {
      add(barcodeDocId(setVersion, barcode), { kind: "barcode", barcode, barcodeKeys: barcodeKeys(barcode) }, ruleId);
    }
    for (const name of trimList(rule.selectedProductNames)) {
      const normName = norm(name);
      if (!normName) continue;
      add(nameDocId(setVersion, normName), { kind: "name", name, normName }, ruleId);
    }
  }
  for (const doc of docs.values()) doc.ruleIds.sort();
  return { docs };
}

function diff(a, b) {
  return { missing: [...a].filter((x) => !b.has(x)).sort(), extra: [...b].filter((x) => !a.has(x)).sort() };
}

/**
 * Conversion report for one rule: the two set equalities the plan requires,
 * with element-level differences. ok === false stops a conversion.
 */
function setEqualityReport(rule, docs) {
  const ruleId = String(rule.id);
  const namesBefore = new Set(trimList(rule.selectedProductNames).map(norm).filter(Boolean));
  const barcodesBefore = new Set(trimList(rule.selectedBarcodes));
  const namesAfter = new Set();
  const barcodesAfter = new Set();
  for (const doc of docs.values()) {
    if (!doc.ruleIds.includes(ruleId)) continue;
    if (doc.kind === "name") namesAfter.add(doc.normName);
    else if (doc.kind === "barcode") barcodesAfter.add(doc.barcode);
  }
  const names = diff(namesBefore, namesAfter);
  const barcodes = diff(barcodesBefore, barcodesAfter);
  const ok = !names.missing.length && !names.extra.length && !barcodes.missing.length && !barcodes.extra.length;
  return {
    ruleId,
    ok,
    names: { before: namesBefore.size, after: namesAfter.size, ...names },
    barcodes: { before: barcodesBefore.size, after: barcodesAfter.size, ...barcodes },
  };
}

/** Writes [docs] under events/{eventId}/products in batches of [batchSize]. */
async function persistProductSet(db, eventId, docs, { batchSize = BATCH_SIZE } = {}) {
  const col = db.collection("events").doc(eventId).collection(SUBCOLLECTION);
  const entries = [...docs.entries()];
  let batches = 0;
  for (let i = 0; i < entries.length; i += batchSize) {
    const batch = db.batch();
    for (const [id, data] of entries.slice(i, i + batchSize)) batch.set(col.doc(id), data);
    await batch.commit();
    batches++;
  }
  return { written: entries.length, batches };
}

/** Lookup keys for the lines of one receipt (deduped). */
function lineLookupKeys(lines) {
  const codes = new Set();
  const names = new Set();
  for (const line of lines || []) {
    if (!line || typeof line !== "object") continue;
    for (const key of barcodeKeys(line.barcode)) codes.add(key);
    const n = norm(line.name);
    if (n) names.add(n);
  }
  return { barcodeKeys: [...codes], normNames: [...names] };
}

const chunks = (list, size) => {
  const out = [];
  for (let i = 0; i < list.length; i += size) out.push(list.slice(i, i + size));
  return out;
};

/**
 * Candidate docs for [lines] at [setVersion]: about 2-6 queries for a
 * 40-line receipt instead of reading the whole set.
 */
async function resolveCandidates(db, eventId, setVersion, lines) {
  const col = db.collection("events").doc(eventId).collection(SUBCOLLECTION);
  const keys = lineLookupKeys(lines);
  const queries = [];
  for (const part of chunks(keys.barcodeKeys, QUERY_CHUNK)) {
    queries.push(col.where("setVersion", "==", setVersion).where("barcodeKeys", "array-contains-any", part).get());
  }
  for (const part of chunks(keys.normNames, QUERY_CHUNK)) {
    queries.push(col.where("kind", "==", "name").where("setVersion", "==", setVersion)
      .where("normName", "in", part).get());
  }
  const found = new Map();
  for (const snap of await Promise.all(queries)) {
    for (const doc of snap.docs) found.set(doc.id, doc.data());
  }
  return { candidates: found, queries: queries.length };
}

/**
 * [rule] with selectedBarcodes / selectedProductNames rebuilt from the
 * candidate docs that belong to it, each list from its own doc kind.
 */
function hydrateRuleFromCandidates(rule, candidates) {
  const ruleId = String(rule.id);
  const selectedBarcodes = [];
  const selectedProductNames = [];
  for (const doc of candidates.values()) {
    if (!Array.isArray(doc.ruleIds) || !doc.ruleIds.includes(ruleId)) continue;
    if (doc.kind === "barcode") selectedBarcodes.push(doc.barcode);
    else if (doc.kind === "name") selectedProductNames.push(doc.name);
  }
  return Object.assign({}, rule, { selectedBarcodes, selectedProductNames });
}

module.exports = {
  SUBCOLLECTION,
  BATCH_SIZE,
  QUERY_CHUNK,
  barcodeKeys,
  barcodeDocId,
  nameDocId,
  productSetHash,
  coveredBrandTokens,
  productSetSummary,
  buildProductSetDocs,
  setEqualityReport,
  persistProductSet,
  lineLookupKeys,
  resolveCandidates,
  hydrateRuleFromCandidates,
};
