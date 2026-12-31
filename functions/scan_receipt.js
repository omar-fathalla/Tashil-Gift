"use strict";

/**
 * TAG-273, step 3: a rep's receipt read and judged on the server in one call,
 * with the app's own rules (functions/scan), so a change to the reading, the
 * matching or the campaign inputs needs no new app version. The claim still
 * checks everything again (campaign_eligibility.js).
 *
 * Off until system_settings/scan_server.serverScan names the campaign
 * (scan_switch.js). Off, closed or failed: the phone scans as before.
 *
 *  * `{mode: "status", eventIds, branchId}` to `{on}`: asked when the page opens.
 *  * `{mode: "scan", scanId, tier: "receipt_fast", eventIds, primaryId, isMulti,
 *    images: [{mimeType, data}]}` to the answer of lib/core/services/server_receipt_scan.dart.
 *
 * Every reading is kept in receipt_scans/{id} (server only). The claim counts
 * from those lines, not from the ones the phone saved.
 */
const { HttpsError } = require("firebase-functions/v2/https");
const { Timestamp } = require("firebase-admin/firestore");
const { withCampaignContent } = require("./campaign_content");
const { isSetBacked, withReadingNames } = require("./product_set");
const { withCompanySpellings, withSpelledBarcodes } = require("./company_spellings");
const { setLookupLines } = require("./campaign_product_set");
const { branchesForEvent, dedupeBranches, isCampaignRunning, projectBranch } = require("./public_company_slugs");
const { catalogSlugs, loadCatalog, cleanLines, cleanPriceLines, priceFlagsFor, productsForLines, SMALL_CATALOG } = require("./receipt_catalog");
const { hedgedCall, loadRouteSettings, routeModel } = require("./gemini_route");
const { GEMINI_UPSTREAM_TIMEOUT_MS } = require("./ai_models");
const { createScanResume, resumeScanId, runWithScanResume } = require("./receipt_scan_resume");
const { clientKey, consumeRateLimit, RateLimitError } = require("./rate_limit");
const { modelCaller } = require("./model_call");
const { membersOf } = require("./scan_compare");
const { loadScanVersion } = require("./scan");
const { serverScanFor } = require("./scan_switch");
const { SCANS } = require("./scan_record");

const MAX_EVENTS = 20;
const MAX_IMAGES = 6;
const MAX_IMAGE_CHARS = 12 * 1024 * 1024;
const MAX_LINES = 120;
const DAY_MS = 24 * 60 * 60 * 1000;

/** First reading with its retries, the TAG-205 second reading, and all of them. */
const FIRST_READ_MS = 60 * 1000;
const SECOND_READ_MS = 25 * 1000;
const ALL_READS_MS = 78 * 1000;
/** The app waits 90 s (ServerReceiptScan.timeout); the function ends at 120. */
const CLIENT_BUDGET_MS = 88 * 1000;
const QUOTA_WAIT_MS = 1500;

const str = (v) => (v == null ? "" : String(v)).trim();
const list = (v) => (Array.isArray(v) ? v : []);
const bad = (message) => new HttpsError("invalid-argument", message);
const wait = (ms) => new Promise((resolve) => setTimeout(resolve, ms));

function cleanIds(raw) {
  const ids = [...new Set(list(raw).map(str))];
  if (!ids.length || ids.length > MAX_EVENTS || ids.some((id) => !id || id.length > 128 || id.includes("/"))) {
    throw bad("eventIds are required.");
  }
  return ids;
}

function cleanScan(data) {
  const eventIds = cleanIds(data.eventIds);
  const primaryId = str(data.primaryId);
  if (!eventIds.includes(primaryId)) throw bad("primaryId must be one of eventIds.");
  const isMulti = data.isMulti === true;
  if (!isMulti && eventIds.length > 1) throw bad("One campaign per scan.");
  const images = list(data.images);
  if (!images.length || images.length > MAX_IMAGES) throw bad("images are required.");
  let chars = 0;
  for (const image of images) {
    if (!image || typeof image.data !== "string" || !image.data || !/^image\/[\w.+-]{1,40}$/.test(str(image.mimeType))) {
      throw bad("Invalid image.");
    }
    chars += image.data.length;
  }
  if (chars > MAX_IMAGE_CHARS) throw bad("Images are too large.");
  return { eventIds, primaryId, isMulti, images };
}

/** The fields of ScanOfferDoc (lib/core/scan/scan_offer.dart), dates in ms. */
const OFFER_FIELDS = [
  "targetCompany", "minimumSpend", "requiredProducts", "customPrompt", "promotionalRules", "retailChainName",
  "branchIds", "branchNames", "isAllBranches", "allowMultipleChances", "multiplierBasis", "maxChancesPerReceipt",
  "spendLadderMode", "spend_ladder_mode", "allowComplementaryReceipts", "allow_complementary_receipts",
];
const millis = (v) => (v && typeof v.toMillis === "function" ? v.toMillis() : null);
function offerOf(id, event) {
  const out = { id, startDate: millis(event.startDate), endDate: millis(event.endDate) };
  for (const name of OFFER_FIELDS) if (event[name] !== undefined) out[name] = event[name];
  return out;
}

// ------------------------------------------------------------------ branches

const BRANCHES_KEPT_MS = 10 * 60 * 1000;
const keptBranches = new WeakMap();

/** As CampaignBranchScope and RetailChainsService.getCampaignBranches read them. */
async function readBranches(db, events, primary) {
  const ids = [...new Set(events.flatMap((e) => list(e.branchIds).map(str)).filter(Boolean))];
  const chains = [...new Set(events.flatMap((e) => str(e.retailChainId).split(/[,،]/)).map(str).filter(Boolean))];
  const col = db.collection("branches");
  const rows = (docs) => docs.filter((d) => d.exists !== false).map((d) => ({ id: d.id, data: d.data() || {} }));
  if (!ids.length && !chains.length) {
    return branchesForEvent(rows((await col.get()).docs), primary);
  }
  const ofChains = [];
  for (let i = 0; i < chains.length; i += 30) {
    ofChains.push(...rows((await col.where("retailChainId", "in", chains.slice(i, i + 30)).get()).docs));
  }
  if (!ids.length) return dedupeBranches(ofChains);
  const byId = new Map(ofChains.map((b) => [b.id, b]));
  const missing = ids.filter((id) => !byId.has(id));
  const extra = missing.length ? rows(await db.getAll(...missing.map((id) => col.doc(id)))) : [];
  const found = [...ids.filter((id) => byId.has(id)).map((id) => byId.get(id)), ...extra];
  return dedupeBranches(found.length ? found : ofChains);
}

async function branchesOf(db, events, primary) {
  if (!keptBranches.has(db)) keptBranches.set(db, new Map());
  const kept = keptBranches.get(db);
  const key = JSON.stringify(events.map((e) => [e.branchIds, e.retailChainId, e.branchNames]));
  const hit = kept.get(key);
  if (hit && Date.now() - hit.at < BRANCHES_KEPT_MS) return { branches: hit.branches, source: "cache" };
  const branches = (await readBranches(db, events, primary)).map(projectBranch);
  if (kept.size > 50) kept.clear();
  if (branches.length) kept.set(key, { branches, at: Date.now() });
  return { branches, source: "fresh" };
}

// --------------------------------------------------------------- the reading

const textOf = (answer) => list(answer && answer.candidates && answer.candidates[0] && answer.candidates[0].content
  && answer.candidates[0].content.parts).map((p) => (p && typeof p.text === "string" ? p.text : "")).join("");

/**
 * The app's own way to read (AiReceiptService._firstCheck): the model, then the
 * fallback when it fails for another reason than time, and one more try after a
 * quota refusal, inside [budgetMs].
 */
async function readPhoto({ apiKey, request, route, instructions, images, budgetMs, call = modelCaller }) {
  const endsAt = Date.now() + budgetMs;
  const body = {
    contents: [{ role: "user", parts: [{ text: instructions }, ...images.map((i) => ({ inlineData: { mimeType: i.mimeType, data: i.data } }))] }],
    systemInstruction: request.systemInstruction,
    generationConfig: request.generationConfig,
  };
  let failure;
  for (const requested of [request.model, ...request.fallbacks]) {
    const primary = routeModel(requested, route);
    for (let attempt = 1; attempt <= 2; attempt++) {
      const left = Math.min(GEMINI_UPSTREAM_TIMEOUT_MS, endsAt - Date.now());
      if (left < 1000) throw failure || new HttpsError("deadline-exceeded", "No time left to read.");
      const deadline = AbortSignal.timeout(left);
      const run = call({ apiKey, model: request.model, body, deadline: () => deadline, fn: "scanReceipt", timeoutMs: left });
      try {
        const outcome = await hedgedCall(run, {
          primary,
          fallback: route.fallback,
          hedgeAfterMs: /flash/.test(primary) && route.fallback !== primary ? route.hedgeAfterMs : 0,
        });
        const text = textOf(outcome.value);
        if (!text.trim()) throw new HttpsError("internal", "The reading came back empty.");
        return { text, servedBy: outcome.model, hedged: outcome.hedged };
      } catch (err) {
        failure = err;
        if (err && err.code === "deadline-exceeded") throw err;
        if (!err || err.code !== "resource-exhausted") break;
        await wait(QUOTA_WAIT_MS);
      }
    }
  }
  throw failure;
}

// ------------------------------------------------------------------ one scan

const versions = new WeakMap();
/**
 * The compiled rules of [name], loaded once per process. Their set members are
 * looked up on the campaigns of the last scan that named them ([events]), so
 * no campaign is read twice; a campaign saved in between has another set
 * version, which the rules refuse, and the phone then scans.
 */
function versionFor(db, name, events) {
  if (!versions.has(db)) versions.set(db, { events: new Map(), loaded: new Map() });
  const kept = versions.get(db);
  for (const [id, event] of events) kept.events.set(id, event);
  if (!kept.loaded.has(name)) {
    kept.loaded.set(name, loadScanVersion(name, {
      loadMembers: (eventId, lines) => membersOf(db, eventId, kept.events.get(eventId), lines),
    }));
  }
  return kept.loaded.get(name);
}

/** The campaigns of a scan, or null when the phone must judge them itself. */
async function openCampaigns(db, eventIds) {
  const snaps = await db.getAll(...eventIds.map((id) => db.collection("events").doc(id)));
  if (snaps.some((s) => !s.exists || !isCampaignRunning(s.data()))) return null;
  const events = await Promise.all(snaps.map(async (s) =>
    withReadingNames(db, s.id, await withCompanySpellings(db, await withCampaignContent(db, s.id, s.data())))));
  const company = JSON.stringify(catalogSlugs(events[0].companySlug));
  if (events.some((e) => JSON.stringify(catalogSlugs(e.companySlug)) !== company)) return null;
  return events;
}

async function scan(db, { uid, scan: asked, choice, apiKey, call, log = console.log }) {
  const started = Date.now();
  const at = {};
  const mark = (name) => { at[name] = Date.now() - started; };
  const { eventIds, primaryId, isMulti, images } = asked;
  const [events, route] = await Promise.all([openCampaigns(db, eventIds), loadRouteSettings(db)]);
  if (!events) return { on: false };
  mark("campaigns");
  const primary = events[eventIds.indexOf(primaryId)];
  const { rules, request } = versionFor(db, choice.rulesVersion, new Map(eventIds.map((id, i) => [id, events[i]])));
  const own = rules.ruleCatalog(isMulti
    ? { campaigns: events.map((e) => list(e.promotionalRules)) }
    : { rules: list(primary.promotionalRules) });
  const slugs = catalogSlugs(primary.companySlug);
  const wholeCatalog = () => loadCatalog(db, slugs);

  let branchLoad = { status: "ok", source: "fresh", attempts: 1 };
  const branchesStarted = Date.now();
  const [branches, summary] = await Promise.all([
    branchesOf(db, events, primary).then(
      ({ branches: found, source }) => { branchLoad = { ...branchLoad, status: found.length ? "ok" : "empty", source }; return found; },
      (err) => { branchLoad = { ...branchLoad, status: "error", error: str(err && err.message).slice(0, 200) }; return []; },
    ).finally(() => { branchLoad.ms = Date.now() - branchesStarted; }),
    own.items ? null : !slugs.length ? { count: 0, items: [] } : wholeCatalog().then(
      (c) => ({ count: c.items.length, items: c.items.length <= SMALL_CATALOG ? c.items.filter((p) => p.productName.trim()).map((p) => ({ name: p.productName, barcode: p.barcode })) : [] }),
      (err) => { console.warn("scanReceipt: catalog not read:", str(err && err.message)); return null; },
    ),
  ]);
  mark("lookups");

  let catalogLoad = own.items
    ? { status: "ok", source: "campaign_rules", count: own.items.length, ms: 0, price_ref_count: 0 }
    : { status: summary ? (summary.count ? "ok" : "empty") : "error", source: "server_catalog", phase: "summary", count: summary ? summary.items.length : 0, catalog_count: summary ? summary.count : 0 };
  const why = own.items ? {} : { rules_reason: own.reason, ...(own.ruleId ? { rules_rule: own.ruleId } : {}) };

  const readings = [];
  const readsEnd = Date.now() + ALL_READS_MS;
  let readFailure = null;
  const host = {
    read: async ({ instructions, second }) => {
      const readStarted = Date.now();
      const budgetMs = Math.min(second ? SECOND_READ_MS : FIRST_READ_MS, readsEnd - readStarted);
      try {
        const { text, servedBy, hedged } = await readPhoto({ apiKey, request, route, instructions, images, budgetMs, call });
        const ms = Date.now() - readStarted;
        readings.push({ text: text.slice(0, 200000), servedBy, hedged, ms });
        return { text, ms };
      } catch (err) {
        if (!readings.length) readFailure = err;
        throw err;
      }
    },
    catalog: async ({ lines }) => {
      const lookupStarted = Date.now();
      try {
        const whole = slugs.length ? await wholeCatalog() : null;
        const items = whole ? productsForLines(whole.index, cleanLines(lines.slice(0, MAX_LINES))) : [];
        catalogLoad = {
          status: whole && whole.items.length ? "ok" : "empty", source: "server_catalog", phase: "lines",
          count: items.length, catalog_count: whole ? whole.items.length : 0, version: whole ? whole.key : "", attempts: 1,
          ms: Date.now() - lookupStarted,
        };
        return {
          items: items.map((p) => ({ name: p.productName, barcode: p.barcode })),
          vocabulary: whole ? whole.vocabulary : { brands: [], common: [] },
          setLookupLines: await setLookupLines(db),
        };
      } catch (err) {
        catalogLoad = { status: "error", source: "server_catalog", phase: "lines", count: 0, error: str(err && err.message).slice(0, 200) };
        return null;
      }
    },
    prices: async ({ lines }) => {
      try {
        return { flags: slugs.length ? priceFlagsFor(await wholeCatalog(), cleanPriceLines(lines.slice(0, MAX_LINES))) : [] };
      } catch (_) {
        return null;
      }
    },
  };

  const offers = eventIds.map((id, i) => offerOf(id, events[i]));
  let answer;
  try {
    answer = await rules.scanReceipt({ campaigns: offers, primaryId, isMulti, imageCount: images.length, branches, summary }, host);
  } catch (err) {
    log(JSON.stringify({ severity: "WARNING", fn: "scanReceipt", event: "scan", ok: false, eventId: primaryId, code: str((readFailure || err).code), ms: Date.now() - started, at }));
    throw readFailure || new HttpsError("internal", "The scan could not be finished.", { reason: str(err && err.code) });
  }
  mark("judged");

  const members = {};
  await Promise.all(eventIds.map(async (id, i) => {
    if (list(events[i].promotionalRules).some(isSetBacked)) members[id] = await membersOf(db, id, events[i], answer.set_lines);
  }));

  const result = { ...answer.result, extractedProducts: withSpelledBarcodes(events, list(answer.result.extractedProducts)) };
  const now = Date.now();
  const lastEnd = Math.max(...offers.map((o) => o.endDate || 0));
  const expiresAt = Timestamp.fromMillis(lastEnd ? Math.max(lastEnd, now) + 30 * DAY_MS : now + 90 * DAY_MS);
  let id = "";
  try {
    const ref = db.collection(SCANS).doc();
    await ref.create({
      uid, campaignIds: eventIds, receiptNumber: str(result.receiptNumber), receiptDate: str(result.receiptDate),
      isValid: result.isValid === true, products: result.extractedProducts, targetCompanyTotal: result.targetCompanyTotal,
      readings, rulesVersion: rules.version, createdAt: Timestamp.fromMillis(now), expiresAt,
    });
    id = ref.id;
  } catch (err) {
    // The claim then counts from the receipt, as before.
    console.warn("scanReceipt: reading not kept:", str(err && err.message));
  }
  mark("kept");
  log(JSON.stringify({
    severity: "INFO", fn: "scanReceipt", event: "scan", ok: true, eventId: primaryId, campaigns: eventIds.length, valid: result.isValid === true,
    reads: readings.length, servedBy: readings.map((r) => r.servedBy), rules: rules.version, catalog: catalogLoad.source, ms: Date.now() - started, at,
  }));
  return {
    on: true, scanId: id, result, members, ...(answer.issue ? { issue: answer.issue } : {}),
    price_check: answer.price_check, second_read: answer.second_read, reading_names: answer.reading_names,
    catalog_failed: answer.catalog_failed, catalog_load: { ...catalogLoad, ...why },
    branch_load: { ...branchLoad, count: branches.length, campaign_branch_ids: new Set(events.flatMap((e) => list(e.branchIds))).size },
    rules_version: rules.version,
  };
}

async function scanReceiptHandler(db, request, { apiKey, call } = {}) {
  if (!request.app) throw new HttpsError("failed-precondition", "App Check token is required.");
  const uid = request.auth && request.auth.uid;
  if (!uid) throw new HttpsError("unauthenticated", "Sign-in is required.");
  const data = request.data && typeof request.data === "object" ? request.data : {};
  if (data.mode === "status") {
    const choice = await serverScanFor(db, cleanIds(data.eventIds), str(data.branchId));
    return { on: !!choice };
  }
  if (data.mode !== "scan") throw bad("Unknown mode.");
  const asked = cleanScan(data);
  const choice = await serverScanFor(db, asked.eventIds, str(data.branchId));
  if (!choice) return { on: false };
  if (!resumeScanId(data)) throw bad("scanId is required.");
  const { response } = await runWithScanResume({
    uid,
    data,
    resume: createScanResume({
      db, toTimestamp: (ms) => Timestamp.fromMillis(ms),
      fn: "scanReceipt", slim: (answer) => answer, pendingFreshMs: 2 * 60 * 1000, clientBudgetMs: CLIENT_BUDGET_MS,
    }),
    consumeRateLimit: async () => {
      try {
        await consumeRateLimit({ db, scope: "gemini", key: clientKey({ uid, rawRequest: request.rawRequest }) });
      } catch (err) {
        if (err instanceof RateLimitError) throw new HttpsError("resource-exhausted", err.message, { retryAfterSec: err.retryAfterSec });
        throw err;
      }
    },
    callModel: async () => ({ value: await scan(db, { uid, scan: asked, choice, apiKey: apiKey(), call }), model: null, hedged: false }),
    modelTimeoutMs: CLIENT_BUDGET_MS,
  });
  return response;
}

module.exports = { SCANS, scanReceiptHandler, _test: { cleanScan, offerOf, readBranches, readPhoto, scan } };
