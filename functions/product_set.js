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
 * TAG-101 (phase 2 wiring): a rule that carries productSetVersion keeps only
 * the summary inline (productSetSummary); its lists live here. A version is
 * usable only once its `_meta_{version}` doc exists (written last). The claim
 * and dry run rebuild such rules from the receipt lines
 * (hydrateEventProductSets) and fail closed when the meta doc is missing.
 * Rules without productSetVersion are untouched (zero change).
 */
const crypto = require("node:crypto");
const { norm } = require("./consuming_spend_ladder");
const { GROUP_TOKENS, hasWords } = require("./known_brands");
const { spellingsOfLines, usesCompanySpellings, withSpellings } = require("./company_spellings");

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

// A barcode that is not a plain id (slash, spaces, very long) is hashed so the
// doc id stays valid; the barcode itself is always in the doc.
const barcodeDocId = (setVersion, barcode) =>
  (/^[A-Za-z0-9._-]{1,120}$/.test(barcode) ? `${setVersion}_${barcode}` : `${setVersion}_b_${sha1(barcode)}`);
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

/**
 * First word of each product name (deduped, at most [limit]): what the
 * client's _extractCampaignBrands and the AI prompt read instead of the full
 * name list once the set moves out.
 *
 * TAG-391: the reading leaves out the lines of a brand it is not told, so the
 * limit only guards the size of the campaign doc (it was 40, and a company of
 * 50 brands lost the lines of the last 10).
 */
const BRAND_HINTS = 200;
function brandHints(names, limit = BRAND_HINTS) {
  const counts = new Map();
  for (const name of trimList(names)) {
    const first = name.split(/\s+/)[0];
    if (!first || norm(first).length < 2) continue;
    counts.set(first, (counts.get(first) || 0) + 1);
  }
  if (counts.size > limit) {
    console.warn(JSON.stringify({ severity: "WARNING", fn: "brandHints", words: counts.size, kept: limit }));
  }
  return [...counts.entries()].sort((a, b) => b[1] - a[1] || a[0].localeCompare(b[0]))
    .slice(0, limit).map(([word]) => word);
}

/** Small summary kept on the rule (inline) once its set moves out. */
function productSetSummary(rule) {
  const barcodes = new Set(trimList(rule && rule.selectedBarcodes));
  const names = new Set(trimList(rule && rule.selectedProductNames).map(norm).filter(Boolean));
  const rawNames = trimList(rule && rule.selectedProductNames);
  return {
    productSetCount: barcodes.size + names.size,
    productSetBarcodeCount: barcodes.size,
    productSetNameCount: names.size,
    productSetHash: productSetHash(rule),
    productSetCoveredBrandTokens: coveredBrandTokens(rule && rule.selectedProductNames),
    productSetBrandHints: brandHints(rawNames),
    productSetMentionsRollOn: rawNames.some((n) => /رول|roll/i.test(n)),
    // Required brands some product name contains (the app's combo check reads
    // this for a barcode-matched line instead of scanning every name).
    productSetBrandsInNames: trimList(rule && rule.requiredBrands).filter((brand) => {
      const token = norm(brand);
      return !!token && rawNames.some((n) => norm(n).includes(token));
    }),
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
    // TAG-128: a 14-digit carton carries its item's EAN-13 (no check digit)
    // in digits 2-13, which is the 12-digit key barcodeKeys stores for that
    // EAN-13, so the carton finds its item with the same query. Only the
    // all_company_except exclusion compares cartons; other rules stay exact.
    const code = String(line.barcode || "").trim();
    if (/^\d{14}$/.test(code)) codes.add(code.slice(1, 13));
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
async function resolveCandidates(db, eventId, setVersion, lines, { tx } = {}) {
  const col = db.collection("events").doc(eventId).collection(SUBCOLLECTION);
  const keys = lineLookupKeys(lines);
  const queries = [];
  for (const part of chunks(keys.barcodeKeys, QUERY_CHUNK)) {
    const q = col.where("setVersion", "==", setVersion).where("barcodeKeys", "array-contains-any", part);
    queries.push(tx ? tx.get(q) : q.get());
  }
  for (const part of chunks(keys.normNames, QUERY_CHUNK)) {
    const q = col.where("kind", "==", "name").where("setVersion", "==", setVersion).where("normName", "in", part);
    queries.push(tx ? tx.get(q) : q.get());
  }
  const found = new Map();
  for (const snap of await Promise.all(queries)) {
    for (const doc of snap.docs) found.set(doc.id, doc.data());
  }
  return { candidates: found, queries: queries.length };
}

/**
 * In-memory twin of resolveCandidates over [docs] (Map docId -> data), same
 * filters as the two queries. Used by tests to prove the rebuilt rules give
 * the inline answer, and by the dev conversion report.
 */
function candidatesFromDocs(docs, setVersion, lines) {
  const keys = lineLookupKeys(lines);
  const codeSet = new Set(keys.barcodeKeys);
  const nameSet = new Set(keys.normNames);
  const found = new Map();
  for (const [id, doc] of docs) {
    if (doc.setVersion !== setVersion) continue;
    if (Array.isArray(doc.barcodeKeys) && doc.barcodeKeys.some((k) => codeSet.has(k))) found.set(id, doc);
    else if (doc.kind === "name" && nameSet.has(doc.normName)) found.set(id, doc);
  }
  return found;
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

// ------------------------------------------------------------ wiring (TAG-101)

/** Set-backed rule fields that replace the inline lists on the campaign doc. */
const SUMMARY_FIELDS = [
  "productSetVersion", "productSetCount", "productSetBarcodeCount", "productSetNameCount", "productSetHash",
  "productSetCoveredBrandTokens", "productSetBrandHints", "productSetMentionsRollOn", "productSetBrandsInNames",
  "hasItemScope",
];
const INLINE_LIST_FIELDS = ["selectedBarcodes", "selectedProductNames", "selectedProductIds"];
const MAX_VERSION_CHARS = 40;

class ProductSetUnavailable extends Error {
  constructor(message, details) {
    super(message);
    this.name = "ProductSetUnavailable";
    this.details = details || {};
  }
}

function setVersionOf(rule) {
  const v = rule && typeof rule.productSetVersion === "string" ? rule.productSetVersion.trim() : "";
  return v && v.length <= MAX_VERSION_CHARS && /^[A-Za-z0-9_-]+$/.test(v) ? v : "";
}

const isSetBacked = (rule) => !!setVersionOf(rule);

function eventHasProductSets(event) {
  const rules = Array.isArray(event && event.promotionalRules) ? event.promotionalRules : [];
  return rules.some(isSetBacked);
}

/** Inline list entries a set-backed rule must not carry (the "two places" guard). */
function hasInlineLists(rule) {
  return INLINE_LIST_FIELDS.some((f) => trimList(rule && rule[f]).length > 0);
}

/** Whether hydrateEventProductSets has anything to look up for this campaign. */
const needsLineLookup = (event) => eventHasProductSets(event)
  || (usesCompanySpellings(event) && Array.isArray(event.promotionalRules));

async function readSpellings(db, event, lines, { tx }) {
  if (!usesCompanySpellings(event)) return [];
  try {
    return await spellingsOfLines(db, event, lines, { tx });
  } catch (e) {
    if (tx && e && e.code === 10) throw e; // ABORTED: the transaction runs again
    throw new ProductSetUnavailable("company spellings could not be read", { cause: String((e && e.message) || e) });
  }
}

const metaDocId = (setVersion) => `_meta_${setVersion}`;

function newSetVersion(nowMs = Date.now()) {
  return `ps${nowMs.toString(36)}${crypto.randomBytes(3).toString("hex")}`;
}

/**
 * Event with every set-backed rule rebuilt for [lines] (selectedBarcodes /
 * selectedProductNames = only the members those lines can hit). Throws
 * ProductSetUnavailable when a rule carries both shapes, or its version has
 * no meta doc (partial or missing write): no gift without the product check.
 * A campaign with companySpellings also gets the company's spellings of those
 * lines (TAG-308), found first so that a set answers for their barcodes too; if
 * they cannot be read it throws as well.
 * Returns the event unchanged (same object) when there is nothing to add.
 */
async function hydrateEventProductSets(db, eventId, event, lines, { tx } = {}) {
  if (!needsLineLookup(event)) return event;
  const spellings = await readSpellings(db, event, lines, { tx });
  if (!eventHasProductSets(event)) {
    return Object.assign({}, event, { promotionalRules: withSpellings(event.promotionalRules, spellings) });
  }
  const lookup = [...(lines || []), ...spellings.map((s) => ({ barcode: s.barcode }))];
  const rules = event.promotionalRules;
  const versions = new Set();
  for (const rule of rules) {
    if (!isSetBacked(rule)) continue;
    if (hasInlineLists(rule)) {
      throw new ProductSetUnavailable("rule has both inline lists and a product set", { ruleId: rule && rule.id });
    }
    versions.add(setVersionOf(rule));
  }
  const col = db.collection("events").doc(eventId).collection(SUBCOLLECTION);
  const byVersion = new Map();
  let queries = 0;
  for (const version of versions) {
    const metaRef = col.doc(metaDocId(version));
    const meta = await (tx ? tx.get(metaRef) : metaRef.get());
    if (!meta.exists || !(meta.data() || {}).complete) {
      throw new ProductSetUnavailable("product set version is not complete", { version });
    }
    const found = await resolveCandidates(db, eventId, version, lookup, { tx });
    queries += found.queries + 1;
    byVersion.set(version, found.candidates);
  }
  const hydrated = rules.map((rule) =>
    (isSetBacked(rule) ? hydrateRuleFromCandidates(rule, byVersion.get(setVersionOf(rule))) : rule));
  const out = Object.assign({}, event, { promotionalRules: withSpellings(hydrated, spellings) });
  Object.defineProperty(out, "productSetReads", { value: queries, enumerable: false });
  return out;
}

const READING_NAMES = 300;
/**
 * TAG-308: {ruleId: names}, each item once under its first name, for the
 * server's scan to name them in the reading (ReadingProductNames). Empty when
 * the campaign has more than 300 items, which the reading is not given.
 */
function readingNames(rules) {
  const out = {};
  const all = new Set();
  for (const rule of rules) {
    const codes = Array.isArray(rule.selectedBarcodes) ? rule.selectedBarcodes : [];
    const names = Array.isArray(rule.selectedProductNames) ? rule.selectedProductNames : [];
    if (codes.length !== names.length) return {};
    const named = new Set();
    out[String(rule.id)] = names.map((n) => String(n || "").trim()).filter((name, i) => {
      const code = String(codes[i] || "").trim();
      if (!/\p{L}/u.test(name) || (code && named.has(code))) return false;
      named.add(code);
      all.add(name);
      return true;
    });
    if (all.size > READING_NAMES) return {};
  }
  return out;
}

/** [event] with those names on its set-backed rules; a version saved before TAG-308 has none. */
async function withReadingNames(db, eventId, event) {
  if (!usesCompanySpellings(event) || !eventHasProductSets(event)) return event;
  const col = db.collection("events").doc(eventId).collection(SUBCOLLECTION);
  const versions = [...new Set(event.promotionalRules.filter(isSetBacked).map(setVersionOf))];
  const metas = await Promise.all(versions.map(async (v) => [v, ((await col.doc(metaDocId(v)).get()).data() || {}).readingNames || {}]));
  const byVersion = new Map(metas);
  return {
    ...event,
    promotionalRules: event.promotionalRules.map((rule) => {
      const names = isSetBacked(rule) && byVersion.get(setVersionOf(rule))[String(rule.id)];
      return names && names.length ? { ...rule, productSetReadingNames: names } : rule;
    }),
  };
}

/**
 * Writes the sets of [rules] (each {id, selectedBarcodes, selectedProductNames})
 * as one new version, the meta doc last, and returns per-rule summaries plus
 * the equality report. Nothing on the campaign doc changes here.
 */
async function writeProductSetVersion(db, eventId, rules, { setVersion = newSetVersion(), nowMs = Date.now() } = {}) {
  const list = (rules || []).filter(Boolean);
  if (!list.length) throw new Error("no rules");
  const { docs } = buildProductSetDocs(list, setVersion);
  const reports = list.map((rule) => setEqualityReport(rule, docs));
  if (reports.some((r) => !r.ok)) {
    const err = new Error("set equality failed");
    err.reports = reports;
    throw err;
  }
  const col = db.collection("events").doc(eventId).collection(SUBCOLLECTION);
  const writer = db.bulkWriter();
  writer.onWriteError((error) => error.failedAttempts < 5);
  for (const [id, data] of docs) writer.set(col.doc(id), data);
  await writer.close();
  const summaries = {};
  for (const rule of list) {
    summaries[String(rule.id)] = Object.assign({ productSetVersion: setVersion }, productSetSummary(rule));
  }
  await col.doc(metaDocId(setVersion)).set({
    kind: "meta",
    readingNames: readingNames(list),
    setVersion,
    complete: true,
    docCount: docs.size,
    ruleIds: list.map((r) => String(r.id)).sort(),
    summaries,
    createdAtMs: nowMs,
  });
  return { setVersion, docCount: docs.size, summaries, reports };
}

/** Deletes every product doc whose version is not in [keep]. Returns the count. */
async function pruneProductSetVersions(db, eventId, keep) {
  const keepSet = new Set(keep || []);
  const col = db.collection("events").doc(eventId).collection(SUBCOLLECTION);
  const snap = await col.select("setVersion").get();
  const writer = db.bulkWriter();
  let deleted = 0;
  // Meta docs last per version would be ideal; deleting a stale version's meta
  // early only makes that (unreferenced) version unusable sooner.
  for (const doc of snap.docs) {
    const v = String((doc.data() || {}).setVersion || "");
    if (keepSet.has(v)) continue;
    writer.delete(doc.ref);
    deleted++;
  }
  await writer.close();
  return deleted;
}

/** Rule as stored on the campaign doc: summary inline, lists removed. */
function compactRule(rule, summary) {
  const out = Object.assign({}, rule, summary);
  for (const f of INLINE_LIST_FIELDS) delete out[f];
  return out;
}

module.exports = {
  SUMMARY_FIELDS,
  INLINE_LIST_FIELDS,
  ProductSetUnavailable,
  setVersionOf,
  isSetBacked,
  eventHasProductSets,
  needsLineLookup,
  hasInlineLists,
  metaDocId,
  newSetVersion,
  hydrateEventProductSets,
  writeProductSetVersion,
  withReadingNames,
  pruneProductSetVersions,
  compactRule,
  brandHints,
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
  candidatesFromDocs,
};
