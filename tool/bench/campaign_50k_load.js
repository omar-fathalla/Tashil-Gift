#!/usr/bin/env node
/**
 * Load test: one campaign with a very large product list (default 50,000)
 * and several invoices through it. Prints the time of every step as JSON.
 *
 * Runs only on the emulator (demo-* project) or on tashil-gift-dev. It
 * refuses any other project, like tool/seed_dev.js. Everything it writes
 * uses the slug "loadtest50k" and ids that start with "LOADTEST_", and
 * --cleanup removes them.
 *
 *   node tool/bench/campaign_50k_load.js --project demo-tashil --products 50000 --invoices 10
 *   node tool/bench/campaign_50k_load.js --project tashil-gift-dev --cleanup-only
 *   --keep leaves the data in place; --reuse skips the cleanup and catalog seed of a kept run.
 *
 * What is measured (per design):
 *  baseline  current dev: the rule lists live on the campaign doc. The save is
 *            tried at the full size; invoices run on the largest size that saves.
 *            Each invoice reads the campaign, loads the whole company catalog
 *            (what the receipt page does today), evaluates eligibility, and
 *            claims a gift through applyCampaignPrizeClaim (the server path).
 *  stage1    PR #120: the catalog is cached by company_products_meta version,
 *            so each invoice after the first reads one small doc. The save
 *            guard (800/1,000 KiB) is reported.
 *  stage2    products in events/{id}/products (functions/product_set.js): the
 *            campaign doc has no lists; each invoice looks up only its lines.
 * stage1/stage2 run only when the checkout has their modules.
 */
"use strict";

const path = require("node:path");
const FN = path.join(__dirname, "..", "..", "functions");
const admin = require(path.join(FN, "admin_sdk"));
const { evaluateClaimEligibility } = require(path.join(FN, "campaign_eligibility"));

function optional(name) {
  try { return require(path.join(FN, name)); } catch (_) { return null; }
}
const security = optional("security_functions");
const applyClaim = security && (security._testing ? security._testing.applyCampaignPrizeClaim : security.applyCampaignPrizeClaim);
const docSize = optional("firestore_doc_size");
const productSet = optional("product_set");

const args = Object.fromEntries(process.argv.slice(2).map((a, i, all) => {
  if (!a.startsWith("--")) return [];
  const next = all[i + 1];
  return [a.slice(2), next && !next.startsWith("--") ? next : true];
}).filter((x) => x.length));

const PROJECT = String(args.project || process.env.GCLOUD_PROJECT || "");
if (!(PROJECT === "tashil-gift-dev" || PROJECT.startsWith("demo-"))) {
  console.error(`Refusing project "${PROJECT}": only tashil-gift-dev or demo-* (emulator).`);
  process.exit(2);
}
if (PROJECT.startsWith("demo-") && !process.env.FIRESTORE_EMULATOR_HOST) {
  console.error("demo-* needs FIRESTORE_EMULATOR_HOST.");
  process.exit(2);
}
const N = Number(args.products || 50000);
const INVOICES = Number(args.invoices || 10);
const LINES = Number(args.lines || 8);
const SLUG = "loadtest50k";
const PREFIX = "LOADTEST_";
const DAY = 24 * 3600 * 1000;

admin.initializeApp({ projectId: PROJECT });
const db = admin.firestore();
const { Timestamp } = admin.firestore;

const results = { project: PROJECT, products: N, invoices: INVOICES, linesPerInvoice: LINES, startedAt: new Date().toISOString(), steps: {} };
const ms = (t0) => Math.round(Number(process.hrtime.bigint() - t0) / 1e5) / 10;
const now = () => process.hrtime.bigint();
async function timed(label, fn) {
  const t0 = now();
  try {
    const value = await fn();
    results.steps[label] = Object.assign({ ms: ms(t0), ok: true }, value && value.info ? value.info : {});
    return value;
  } catch (e) {
    results.steps[label] = { ms: ms(t0), ok: false, error: String(e && (e.code || "")) + " " + String(e && e.message || e).slice(0, 300) };
    return null;
  }
}
const stats = (list) => {
  const s = list.slice().sort((a, b) => a - b);
  const avg = s.reduce((a, b) => a + b, 0) / (s.length || 1);
  return { n: s.length, avgMs: Math.round(avg * 10) / 10, minMs: s[0], p50Ms: s[Math.floor(s.length / 2)], maxMs: s[s.length - 1] };
};

// ---- synthetic catalog (Arabic names, 13-digit barcodes, like Unilever's) ----
const BRANDS = ["كلير", "دوف", "لوكس", "صن سيلك", "فازلين", "ريكسونا", "أكس", "سيجنال", "ليبتون", "كنور", "هيلمان", "لايفبوي"];
const KINDS = ["شامبو", "بلسم", "صابون", "كريم", "مزيل عرق", "معجون أسنان", "شاي", "مرقة", "مايونيز", "غسول"];
function product(i) {
  const brand = BRANDS[i % BRANDS.length];
  const kind = KINDS[Math.floor(i / BRANDS.length) % KINDS.length];
  const size = [90, 180, 200, 360, 400, 600][i % 6];
  return {
    id: `${PREFIX}p${String(i).padStart(6, "0")}`,
    name: `${kind} ${brand} ${size} مل صنف ${i}`,
    barcode: `622${String(1000000000 + i).slice(-10)}`,
    brand,
  };
}
const catalog = Array.from({ length: N }, (_, i) => product(i));

function campaignDoc(list, extra = {}) {
  const t = Date.now();
  return Object.assign({
    eventName: `Load test ${list.length} products`, targetCompany: "Load test", companySlug: SLUG,
    isActive: true, isPromoterActive: true,
    startDate: Timestamp.fromMillis(t - 5 * DAY), endDate: Timestamp.fromMillis(t + 30 * DAY),
    balanceMode: "campaign_only", allowMultipleChances: false, maxChancesPerReceipt: 1, gameType: "directGift",
    promotionalRules: [{
      id: "r100", conditionType: "by_spend", minSpend: 100, rewardType: "voucher",
      selectedProductIds: list.map((p) => p.id),
      selectedBarcodes: list.map((p) => p.barcode),
      selectedProductNames: list.map((p) => p.name),
      linkedGifts: [{ giftId: "g100", giftName: "قسيمة 100", quantity: 1 }],
    }],
    allocatedPrizes: [{ giftId: "g100", name: "قسيمة 100", giftType: "voucher", unitValue: 100, branchId: "b1", allocatedQuantity: 100000, remainingQuantity: 100000 }],
    loadTest: true,
  }, extra);
}

function invoiceLines(k) {
  // Half the lines are campaign products spread over the whole list, half are other products.
  const out = [];
  for (let j = 0; j < LINES; j++) {
    if (j % 2 === 0) {
      const p = catalog[(k * 7919 + j * 104729) % catalog.length];
      out.push({ name: p.name, barcode: p.barcode, price: 60, quantity: 1, isTargetCompany: true });
    } else {
      out.push({ name: `منتج آخر ${k}-${j}`, barcode: `599${String(k * 100 + j).padStart(10, "0")}`, price: 15, quantity: 1, isTargetCompany: false });
    }
  }
  return out;
}

async function writeCatalog() {
  const writer = db.bulkWriter();
  for (const p of catalog) {
    writer.set(db.collection("company_products").doc(p.id), {
      companySlug: SLUG, name: p.name, barcode: p.barcode, brand: p.brand, loadTest: true,
    });
  }
  await writer.close();
  await db.collection("company_products_meta").doc(SLUG).set({ version: 1, loadTest: true });
  return { info: { docs: N } };
}

async function loadCatalog() {
  const snap = await db.collection("company_products").where("companySlug", "==", SLUG).get();
  return { info: { docs: snap.size }, docs: snap.size };
}

async function runInvoices(label, eventId, { catalogMode, lookup } = {}) {
  const per = { total: [], campaignRead: [], catalog: [], lookup: [], eligibility: [], claim: [] };
  const verdicts = {};
  for (let k = 0; k < INVOICES; k++) {
    const t0 = now();
    let t = now();
    const evSnap = await db.collection("events").doc(eventId).get();
    let event = evSnap.data();
    per.campaignRead.push(ms(t));
    t = now();
    if (catalogMode === "full") await loadCatalog();
    else if (catalogMode === "cached") {
      if (k === 0) await loadCatalog();
      else await db.collection("company_products_meta").doc(SLUG).get();
    }
    per.catalog.push(ms(t));
    const lines = invoiceLines(k);
    if (lookup) {
      t = now();
      event = await lookup(event, lines);
      per.lookup.push(ms(t));
    }
    const receiptId = `${PREFIX}${label}_${k}`;
    const receipt = {
      campaignId: eventId, companySlug: SLUG, submittedByUid: "loadtest-rep", receipt_number: `LT${k}`,
      receipt_date: "", extracted_products: lines, timestamp: Timestamp.now(), status: "accepted", loadTest: true,
    };
    t = now();
    const verdict = evaluateClaimEligibility({ event, receipt, nowMs: Date.now() });
    per.eligibility.push(ms(t));
    verdicts[verdict.ok ? "ok" : verdict.code] = (verdicts[verdict.ok ? "ok" : verdict.code] || 0) + 1;
    if (applyClaim) {
      await db.collection("receipts_transactions").doc(receiptId).set(receipt);
      t = now();
      try {
        await applyClaim(db, {
          eventId, receiptId, actor: { anonymous: true, uid: "loadtest-rep" },
          decrements: [{ prizeIdentifier: "g100", branchId: "b1", count: 1 }],
          receiptPatch: { game_played: true },
        });
        verdicts.claimOk = (verdicts.claimOk || 0) + 1;
      } catch (e) {
        const key = `claimFail:${e.code || ""}:${String(e.message).slice(0, 60)}`;
        verdicts[key] = (verdicts[key] || 0) + 1;
      }
      per.claim.push(ms(t));
    }
    per.total.push(ms(t0));
  }
  const out = { verdicts };
  for (const [k, v] of Object.entries(per)) if (v.length) out[k] = stats(v);
  results.steps[`${label}: invoices`] = out;
}

function sizeOf(eventId, data) {
  if (docSize) return docSize.documentBytes(`events/${eventId}`, data);
  return Buffer.byteLength(JSON.stringify(data), "utf8");
}

async function cleanup() {
  const t0 = now();
  const writer = db.bulkWriter();
  let count = 0;
  const del = (snap) => snap.docs.forEach((d) => { writer.delete(d.ref); count++; });
  del(await db.collection("company_products").where("companySlug", "==", SLUG).get());
  del(await db.collection("receipts_transactions").where("companySlug", "==", SLUG).get());
  const events = await db.collection("events").where("companySlug", "==", SLUG).get();
  for (const ev of events.docs) {
    for (const sub of await ev.ref.listCollections()) del(await sub.get());
    writer.delete(ev.ref); count++;
  }
  writer.delete(db.collection("company_products_meta").doc(SLUG));
  await writer.close();
  results.steps.cleanup = { ms: ms(t0), deleted: count };
}

// Stage 2 queries need the two composite indexes from PR #120 (firestore.indexes.json).
// --ensure-indexes creates them if missing (additive only) and waits until they are READY.
async function ensureIndexes() {
  const { v1 } = require(path.join(FN, "node_modules", "@google-cloud", "firestore"));
  const client = new v1.FirestoreAdminClient();
  const parent = `projects/${PROJECT}/databases/(default)/collectionGroups/products`;
  const wanted = [
    [{ fieldPath: "setVersion", order: "ASCENDING" }, { fieldPath: "barcodeKeys", arrayConfig: "CONTAINS" }],
    [{ fieldPath: "kind", order: "ASCENDING" }, { fieldPath: "setVersion", order: "ASCENDING" }, { fieldPath: "normName", order: "ASCENDING" }],
  ];
  const sig = (fields) => fields.filter((f) => f.fieldPath !== "__name__")
    .map((f) => `${f.fieldPath}:${f.order || f.arrayConfig}`).join(",");
  const t0 = now();
  for (;;) {
    const [list] = await client.listIndexes({ parent });
    const bySig = new Map(list.filter((i) => i.queryScope === "COLLECTION").map((i) => [sig(i.fields), i]));
    let pending = 0;
    for (const fields of wanted) {
      const have = bySig.get(sig(fields));
      if (!have) {
        await client.createIndex({ parent, index: { queryScope: "COLLECTION", fields } });
        pending++;
      } else if (have.state !== "READY") pending++;
    }
    if (!pending) break;
    if (ms(t0) > 20 * 60 * 1000) throw new Error("indexes not READY after 20 minutes");
    await new Promise((r) => setTimeout(r, 15000));
  }
  results.steps["stage2 indexes ready"] = { ms: ms(t0), ok: true };
}

async function main() {
  if (args["ensure-indexes"] && productSet) await ensureIndexes();
  if (args["cleanup-only"]) { await cleanup(); return; }
  if (!args.reuse) {
    await cleanup();
    await timed(`seed catalog (${N} docs, BulkWriter)`, writeCatalog);
  }
  await timed(`load whole catalog once (${N} docs)`, loadCatalog);

  // ---------- baseline: lists on the campaign doc ----------
  const fullId = `${PREFIX}full`;
  const full = campaignDoc(catalog);
  results.sizes = { [`campaign doc with ${N} products (bytes)`]: sizeOf(fullId, full) };
  results.sizes["Gemini prompt product list (chars, names joined)"] = catalog.map((p) => p.name).join(", ").length;
  if (docSize) {
    const bytes = sizeOf(fullId, full);
    results.sizes.stage1Guard = bytes > docSize.BLOCK_BYTES ? "refused (> 1,000 KiB)" : bytes > docSize.WARN_BYTES ? "warning (> 800 KiB)" : "ok";
  }
  await timed(`baseline: save campaign with ${N} products on the doc`, () => db.collection("events").doc(fullId).set(full));

  // Largest list that fits under 1 MiB, found by size formula (binary search).
  let lo = 0, hi = N;
  while (lo < hi) {
    const mid = Math.ceil((lo + hi) / 2);
    if (sizeOf(`events/${PREFIX}fit`, campaignDoc(catalog.slice(0, mid))) <= 1048576 - 2048) lo = mid; else hi = mid - 1;
  }
  results.sizes["largest list that fits in one campaign doc"] = lo;
  const fitId = `${PREFIX}fit`;
  const fitList = catalog.slice(0, lo);
  // Invoices must hit products in the list that fits.
  const savedCatalog = catalog.slice();
  await timed(`baseline: save campaign with ${lo} products (fits)`, () => db.collection("events").doc(fitId).set(campaignDoc(fitList)));
  catalog.length = 0; catalog.push(...fitList);
  await runInvoices(`baseline (${lo} products on doc, full catalog load ${N})`, fitId, { catalogMode: "full" });
  // The catalog load still covers the whole company (N docs): loadCatalog queries by slug.

  // ---------- stage 1: catalog cache ----------
  if (docSize) {
    await runInvoices(`stage1 (${lo} products on doc, catalog cached)`, fitId, { catalogMode: "cached" });
  }
  catalog.length = 0; catalog.push(...savedCatalog);

  // ---------- stage 2: products subcollection ----------
  if (productSet && productSet.writeProductSetVersion) {
    // PR #123 (TAG-101): wired into the claim. The claim transaction hydrates the rule itself.
    const id2 = `${PREFIX}subcol`;
    const rule = campaignDoc(catalog).promotionalRules[0];
    let written;
    await timed(`stage2: write product set (${N} barcodes + ${N} names, BulkWriter + meta)`, async () => {
      written = await productSet.writeProductSetVersion(db, id2, [rule]);
      return { info: { docs: written.docCount } };
    });
    const slim = campaignDoc([], {});
    slim.promotionalRules[0] = productSet.compactRule(rule, written.summaries[rule.id]);
    results.sizes["stage2 campaign doc (bytes)"] = sizeOf(id2, slim);
    await timed(`stage2: save slim campaign doc`, () => db.collection("events").doc(id2).set(slim));
    await runInvoices(`stage2 (${N} products in subcollection, PR #123)`, id2, {
      catalogMode: "none",
      lookup: (event, lines) => productSet.hydrateEventProductSets(db, id2, event, lines),
    });
  } else if (productSet) {
    const id2 = `${PREFIX}subcol`;
    const rule = campaignDoc(catalog).promotionalRules[0];
    const setVersion = "v1";
    let docs;
    await timed(`stage2: build product docs (${N} barcodes + ${N} names)`, async () => {
      docs = productSet.buildProductSetDocs([rule], setVersion).docs;
      return { info: { docs: docs.size } };
    });
    const slim = campaignDoc([], {});
    slim.promotionalRules[0] = Object.assign({}, slim.promotionalRules[0], {
      selectedProductIds: [], selectedBarcodes: [], selectedProductNames: [], productSetVersion: setVersion,
      productSetSummary: productSet.productSetSummary ? productSet.productSetSummary(rule) : null,
    });
    results.sizes["stage2 campaign doc (bytes)"] = sizeOf(id2, slim);
    await timed(`stage2: save slim campaign doc`, () => db.collection("events").doc(id2).set(slim));
    await timed(`stage2: write ${docs ? docs.size : 0} product docs (batches of ${productSet.BATCH_SIZE})`, async () => {
      const r = await productSet.persistProductSet(db, id2, docs);
      return { info: r };
    });
    await runInvoices(`stage2 (${N} products in subcollection)`, id2, {
      catalogMode: "none",
      lookup: async (event, lines) => {
        const { candidates } = await productSet.resolveCandidates(db, id2, setVersion, lines);
        const rules = event.promotionalRules.map((r) => productSet.hydrateRuleFromCandidates(r, candidates));
        return Object.assign({}, event, { promotionalRules: rules });
      },
    });
  }
  if (!args.keep) await cleanup();
}

main().then(() => {
  results.finishedAt = new Date().toISOString();
  console.log(JSON.stringify(results, null, 2));
  process.exit(0);
}).catch((e) => {
  results.fatal = String(e && e.stack || e);
  console.log(JSON.stringify(results, null, 2));
  process.exit(1);
});
