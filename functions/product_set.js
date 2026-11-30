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
 * TAG-101 wires it in:
 *  * every version has its own completion doc `_meta_{setVersion}` (written
 *    last, after every product doc) with each rule's summary, so a claim
 *    that still sees the previous version keeps reading a complete one;
 *  * hydrateEventProductSets() runs once per claim, inside the claim
 *    transaction (tx.get on the meta doc and on the candidate queries), and
 *    fails closed (ProductSetUnavailable) when the meta is missing,
 *    incomplete, of another version, or its hash / digest differ from the
 *    rule. There is no fallback to any other shape;
 *  * rule readers that need the whole list read the summary instead
 *    (ruleHasScope, barcodeScoped, poolKey, barcodeKey, scopeOf().texts).
 */
const crypto = require("node:crypto");
const { norm, barcodePrefixVariant } = require("./consuming_spend_ladder");
const { GROUP_TOKENS, hasWords } = require("./known_brands");

const SUBCOLLECTION = "products";
const BATCH_SIZE = 500;
const QUERY_CHUNK = 30;
const META_PREFIX = "_meta_";
/** Bumped when a client understands product-set rules (sent as clientCapabilities.productSets). */
const PRODUCT_SET_CAPABILITY = 1;
/** prune never deletes a version younger than this (a claim may still be reading it). */
const PRUNE_GRACE_MS = 15 * 60 * 1000;

class ProductSetUnavailable extends Error {
  constructor(reason, detail) {
    super(`product set unavailable: ${reason}${detail ? ` (${detail})` : ""}`);
    this.name = "ProductSetUnavailable";
    this.reason = reason;
    this.detail = detail || null;
  }
}

const VERSION_RE = /^ps[a-z0-9]{6,40}$/;
function newSetVersion(nowMs = Date.now()) {
  return `ps${nowMs.toString(36)}${crypto.randomBytes(4).toString("hex")}`;
}
const validSetVersion = (v) => typeof v === "string" && VERSION_RE.test(v);
const metaDocId = (setVersion) => `${META_PREFIX}${setVersion}`;

const { trimList, isProductSetRule, hasInlineLists, scopeBarcodeCount, ruleHasItemList } = require("./product_set_shape");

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
 * Binds a rule to its exact content (unique barcodes and unique norm names).
 * productSetHash is barcodes only (pool grouping); this one also covers the
 * names, so a meta doc of another set can never be accepted for the rule.
 */
function productSetDigest(rule) {
  const codes = [...new Set(trimList(rule && rule.selectedBarcodes))].sort();
  const names = [...new Set(trimList(rule && rule.selectedProductNames).map(norm).filter(Boolean))].sort();
  return crypto.createHash("sha256").update(`b:${codes.join(",")}|n:${names.join("|")}`, "utf8").digest("hex");
}

/**
 * Same as the selectedProductNames part of PromotionalRuleMatcher
 * ._extractCampaignBrands in Dart: the first word (split on one space after
 * trim) of every name, when it has 3 or more characters.
 * Parity: test/fixtures/product_set_summary_cases.json.
 */
function productSetBrandHints(names) {
  const out = new Set();
  for (const raw of Array.isArray(names) ? names : []) {
    const first = String(raw == null ? "" : raw).trim().split(" ")[0];
    if (first.length >= 3) out.add(first);
  }
  return [...out].sort();
}

/**
 * The item mentions CampaignAiAssistantService.buildPrompt reads from the
 * product names (itemCorpus, TAG-87 form guards): same keys, same lower-cased
 * substring test on the names joined with one space.
 */
const MENTION_KEYS = {
  rollOn: ["رول", "روول", "roll on", "roll-on", "rollon"],
  spray: ["اسبراي", "سبراي", "بخاخ", "spray", "aerosol"],
  tresemme: ["تريزيمي", "tresemme", "tresemmé"],
  clear: ["كلير", "clear"],
  oralCare: ["سيجنال", "كلوس اب", "كلوزاب", "signal", "closeup", "close up"],
};
function productSetMentions(names) {
  const corpus = (Array.isArray(names) ? names : []).map((n) => String(n == null ? "" : n)).join(" ").toLowerCase();
  const out = {};
  for (const [key, words] of Object.entries(MENTION_KEYS)) {
    out[key] = words.some((w) => corpus.includes(w.toLowerCase()));
  }
  return out;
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

/**
 * Small summary kept on the rule (inline) once its set moves out. Every
 * reader that used to need the whole list reads one of these instead:
 *  * productSetBarcodeCount / productSetNameCount: unique barcodes / unique
 *    non-empty norm names (ruleHasScope, scopeOf().barcodeScoped, Dart
 *    _ruleHasItemScope, isBarcodeScopedSpendRule);
 *  * productSetListedCount: max of the raw non-empty list lengths, the
 *    number Dart isBroadCompanyWideSpendRule compares with 20;
 *  * hasItemScope: some trimmed barcode or name (Node nonEmpty, Dart any);
 *  * productSetHash: barcodes only, same grouping as poolKey / barcodeKey /
 *    Dart _spendPoolKey;
 *  * productSetDigest: barcodes + names, binds the rule to its meta doc;
 *  * productSetCoveredBrandTokens: scopeOf().texts (namesBrandOutsideCampaign);
 *  * productSetBrandHints: Dart _extractCampaignBrands and the prompt;
 *  * productSetMentions: the prompt's item guards (roll-on / spray ...).
 */
function productSetSummary(rule) {
  const rawBarcodes = trimList(rule && rule.selectedBarcodes);
  const rawNames = trimList(rule && rule.selectedProductNames);
  const barcodes = new Set(rawBarcodes);
  const names = new Set(rawNames.map(norm).filter(Boolean));
  return {
    productSetCount: barcodes.size + names.size,
    productSetBarcodeCount: barcodes.size,
    productSetNameCount: names.size,
    productSetListedCount: Math.max(rawBarcodes.length, rawNames.length),
    productSetHash: productSetHash(rule),
    productSetDigest: productSetDigest(rule),
    productSetCoveredBrandTokens: coveredBrandTokens(rule && rule.selectedProductNames),
    productSetBrandHints: productSetBrandHints(rule && rule.selectedProductNames),
    productSetMentions: productSetMentions(rule && rule.selectedProductNames),
    hasItemScope: rawBarcodes.length + rawNames.length > 0,
  };
}

/** Summary keys copied from the meta doc onto the rule (the server is the source). */
const SUMMARY_KEYS = [
  "productSetCount", "productSetBarcodeCount", "productSetNameCount", "productSetListedCount",
  "productSetHash", "productSetDigest", "productSetCoveredBrandTokens", "productSetBrandHints",
  "productSetMentions", "hasItemScope",
];

/**
 * Rules the stored marker says are product-set rules but that came back with
 * neither a version nor lists (an old admin build dropped the unknown fields).
 * Such a rule would read as "no scope" (= the whole company); callers refuse it.
 */
function erasedProductSetRules(event) {
  const marker = new Set(trimList(event && event.productSetRuleIds));
  if (!marker.size) return [];
  const rules = Array.isArray(event && event.promotionalRules) ? event.promotionalRules.filter(Boolean) : [];
  return rules.filter((r) => marker.has(String(r.id || "").trim()) && !isProductSetRule(r) && !hasInlineLists(r))
    .map((r) => String(r.id));
}

/** True when the campaign has (or had) product-set rules: old clients must update first. */
function campaignUsesProductSets(event) {
  if (!event) return false;
  if (trimList(event.productSetRuleIds).length) return true;
  const rules = Array.isArray(event.promotionalRules) ? event.promotionalRules : [];
  return rules.some(isProductSetRule);
}

function clientSupportsProductSets(data) {
  const caps = data && typeof data === "object" ? data.clientCapabilities : null;
  return !!caps && typeof caps === "object" && Number(caps.productSets) >= PRODUCT_SET_CAPABILITY;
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

/**
 * Writes [docs] under events/{eventId}/products in batches of [batchSize]
 * (BulkWriter when the SDK has one, so a 50,000-item set is throttled and
 * retried by the SDK), then — only when every doc is written — the
 * version's meta doc [meta]. A failed write never leaves a complete meta.
 */
async function persistProductSet(db, eventId, docs, { batchSize = BATCH_SIZE, meta = null } = {}) {
  const col = db.collection("events").doc(eventId).collection(SUBCOLLECTION);
  const entries = [...docs.entries()];
  let batches = 0;
  if (typeof db.bulkWriter === "function" && meta) {
    const writer = db.bulkWriter();
    const failures = [];
    writer.onWriteError((err) => {
      if (err.failedAttempts < 5) return true;
      failures.push(err);
      return false;
    });
    for (const [id, data] of entries) writer.set(col.doc(id), data);
    await writer.close();
    if (failures.length) throw new Error(`product set write failed for ${failures.length} docs`);
    batches = Math.ceil(entries.length / batchSize);
  } else {
    for (let i = 0; i < entries.length; i += batchSize) {
      const batch = db.batch();
      for (const [id, data] of entries.slice(i, i + batchSize)) batch.set(col.doc(id), data);
      await batch.commit();
      batches++;
    }
  }
  if (meta) await col.doc(metaDocId(meta.setVersion)).set(meta);
  return { written: entries.length, batches };
}

/** Meta doc of one version: complete flag and each rule's summary. */
function buildMeta(rules, setVersion, { docCount, createdBy = null, createdAtMs = Date.now() } = {}) {
  const summaries = {};
  for (const rule of rules) summaries[String(rule.id)] = productSetSummary(rule);
  return {
    kind: "meta",
    setVersion,
    complete: true,
    docCount: Number(docCount) || 0,
    rules: summaries,
    createdAtMs,
    createdBy,
  };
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
 * 40-line receipt instead of reading the whole set. With [tx] the queries
 * are transaction reads (tx.get(query)), so a claim sees the set and the
 * campaign doc at the same point in time.
 */
async function resolveCandidates(db, eventId, setVersion, lines, { tx = null } = {}) {
  const col = db.collection("events").doc(eventId).collection(SUBCOLLECTION);
  const keys = lineLookupKeys(lines);
  const queries = [];
  for (const part of chunks(keys.barcodeKeys, QUERY_CHUNK)) {
    queries.push(col.where("setVersion", "==", setVersion).where("barcodeKeys", "array-contains-any", part));
  }
  for (const part of chunks(keys.normNames, QUERY_CHUNK)) {
    queries.push(col.where("kind", "==", "name").where("setVersion", "==", setVersion)
      .where("normName", "in", part));
  }
  const found = new Map();
  for (const snap of await Promise.all(queries.map((q) => (tx ? tx.get(q) : q.get())))) {
    for (const doc of snap.docs) found.set(doc.id, doc.data());
  }
  return { candidates: found, queries: queries.length };
}

async function readMeta(db, eventId, setVersion, { tx = null } = {}) {
  const ref = db.collection("events").doc(eventId).collection(SUBCOLLECTION).doc(metaDocId(setVersion));
  const snap = tx ? await tx.get(ref) : await ref.get();
  return snap.exists ? snap.data() || {} : null;
}

/**
 * Throws ProductSetUnavailable unless [meta] is the complete meta doc of the
 * rule's own version and its summary has the rule's hash and digest.
 */
function assertMetaMatches(rule, meta) {
  const id = String(rule.id || "");
  const version = String(rule.productSetVersion);
  if (!meta) throw new ProductSetUnavailable("meta_missing", `${id}@${version}`);
  if (meta.complete !== true) throw new ProductSetUnavailable("meta_incomplete", `${id}@${version}`);
  if (String(meta.setVersion) !== version) throw new ProductSetUnavailable("meta_version", `${id}@${version}`);
  const summary = meta.rules && typeof meta.rules === "object" ? meta.rules[id] : null;
  if (!summary) throw new ProductSetUnavailable("meta_rule_missing", `${id}@${version}`);
  if (String(summary.productSetHash || "") !== String(rule.productSetHash || "") ||
      String(summary.productSetDigest || "") !== String(rule.productSetDigest || "")) {
    throw new ProductSetUnavailable("meta_hash", `${id}@${version}`);
  }
  return summary;
}

/**
 * The campaign as the claim evaluates it: every product-set rule rebuilt in
 * memory from the candidates of THIS receipt's lines (never written back).
 * Campaigns without product-set rules are returned unchanged (same object).
 * Fails closed with ProductSetUnavailable:
 *  * a marked rule came back without version or lists (scope erased);
 *  * a rule carries both shapes;
 *  * the version's meta doc is missing / incomplete / of another version /
 *    has another hash or digest.
 */
async function hydrateEventProductSets(db, eventId, event, lines, { tx = null } = {}) {
  const erased = erasedProductSetRules(event);
  if (erased.length) throw new ProductSetUnavailable("scope_erased", erased.join(","));
  const rules = Array.isArray(event && event.promotionalRules) ? event.promotionalRules : [];
  const converted = rules.filter(isProductSetRule);
  if (!converted.length) return { event, stats: null };
  for (const rule of converted) {
    if (hasInlineLists(rule)) throw new ProductSetUnavailable("mixed_shape", String(rule.id));
  }
  const byVersion = new Map();
  for (const rule of converted) {
    const v = String(rule.productSetVersion);
    if (!byVersion.has(v)) byVersion.set(v, []);
    byVersion.get(v).push(rule);
  }
  const candidatesByVersion = new Map();
  let queries = 0;
  for (const [version, versionRules] of byVersion) {
    const meta = await readMeta(db, eventId, version, { tx });
    for (const rule of versionRules) assertMetaMatches(rule, meta);
    const res = await resolveCandidates(db, eventId, version, lines, { tx });
    candidatesByVersion.set(version, res.candidates);
    queries += res.queries;
  }
  const hydrated = rules.map((rule) => (isProductSetRule(rule)
    ? hydrateRuleFromCandidates(rule, candidatesByVersion.get(String(rule.productSetVersion)))
    : rule));
  return {
    event: Object.assign({}, event, { promotionalRules: hydrated }),
    stats: { versions: byVersion.size, queries, rules: converted.length },
  };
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

/**
 * Line membership for the receipt page (resolveReceiptProductSets): for each
 * line, the product-set rules it belongs to by barcode (exact or TAG-86
 * prefix variant) or by exact norm name. Nothing else of the set is returned.
 */
function lineMemberships(lines, hydratedRules) {
  return (lines || []).map((line, index) => {
    const barcode = String((line && line.barcode) || "").trim();
    const name = norm(line && line.name);
    const rules = [];
    for (const rule of hydratedRules) {
      const byBarcode = !!barcode && rule.selectedBarcodes.some((b) => b === barcode || barcodePrefixVariant(barcode, b));
      const byName = !!name && rule.selectedProductNames.some((n) => norm(n) === name);
      if (byBarcode || byName) rules.push({ ruleId: String(rule.id), barcode: byBarcode, name: byName });
    }
    return { index, rules };
  });
}

/**
 * Versions prune may delete: not referenced by the campaign, not the newest
 * unreferenced version (one backup is kept), and older than [graceMs]. Only
 * runs when every product-set rule of the campaign already points at a
 * complete version, i.e. the campaign switched to the new set.
 */
function versionsToPrune(metas, referenced, { nowMs = Date.now(), graceMs = PRUNE_GRACE_MS } = {}) {
  const ref = new Set(referenced.map(String));
  const unreferenced = metas.filter((m) => !ref.has(String(m.setVersion)))
    .sort((a, b) => (Number(b.createdAtMs) || 0) - (Number(a.createdAtMs) || 0));
  const backup = unreferenced.find((m) => m.complete === true);
  return unreferenced.filter((m) => m !== backup && nowMs - (Number(m.createdAtMs) || 0) >= graceMs)
    .map((m) => String(m.setVersion));
}

module.exports = {
  SUBCOLLECTION,
  BATCH_SIZE,
  QUERY_CHUNK,
  META_PREFIX,
  PRODUCT_SET_CAPABILITY,
  PRUNE_GRACE_MS,
  SUMMARY_KEYS,
  ProductSetUnavailable,
  newSetVersion,
  validSetVersion,
  metaDocId,
  productSetDigest,
  productSetBrandHints,
  productSetMentions,
  isProductSetRule,
  hasInlineLists,
  scopeBarcodeCount,
  ruleHasItemList,
  erasedProductSetRules,
  campaignUsesProductSets,
  clientSupportsProductSets,
  buildMeta,
  readMeta,
  assertMetaMatches,
  hydrateEventProductSets,
  lineMemberships,
  versionsToPrune,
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
