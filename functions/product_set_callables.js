"use strict";

/**
 * TAG-101 callables for product-set rules (plan:
 * docs/plans/TAG-99/2-rule-scopes-indexed-candidates.md):
 *
 *  * saveCampaignProductSet (admins): `mode: "write"` writes a NEW version of
 *    the campaign's product sets under events/{id}/products (meta doc
 *    `_meta_{v}` first with complete:false, then every product doc through
 *    BulkWriter, then the meta with complete:true and each rule's summary)
 *    and returns the summaries. The campaign doc is not touched: the editor
 *    then saves the campaign with the summaries (saveCampaignEdit checks
 *    them against the meta). `mode: "prune"` deletes old versions only when
 *    every product-set rule of the stored campaign points at a complete
 *    version; it keeps the newest unreferenced complete version as a backup
 *    and never deletes a version younger than PRUNE_GRACE_MS.
 *
 *  * resolveReceiptProductSets (receipt page, display only): for the lines
 *    the page sends, which product-set rules each line belongs to (by barcode
 *    or by name). It returns membership for those lines only — no other
 *    barcode or name of the set. The claim recomputes everything itself.
 *    App Check is enforced by the callable options; anonymous and other
 *    non-staff callers only for an ACTIVE campaign, partners only for their
 *    own company; at most MAX_RESOLVE_LINES lines, names and barcodes bounded.
 */
const { HttpsError } = require("firebase-functions/v2/https");
const ps = require("./product_set");

const STAFF_ROLES = new Set(["super_admin", "admin"]);
const MAX_RULES = 50;
const MAX_ITEMS_PER_LIST = 100000;
const MAX_ITEM_CHARS = 300;
const MAX_RESOLVE_LINES = 200;
const MAX_LINE_NAME_CHARS = 300;
const MAX_LINE_BARCODE_CHARS = 64;
const DELETE_PAGE = 400;

const bad = (msg) => new HttpsError("invalid-argument", msg);
const plainObject = (v) => !!v && typeof v === "object" && !Array.isArray(v);
const validEventId = (id) => typeof id === "string" && id.trim() && id.length <= 128 && !id.includes("/");

function isStaff(auth) {
  const provider = auth && auth.token && auth.token.firebase && auth.token.firebase.sign_in_provider;
  return !!auth && !!auth.uid && provider !== "anonymous" && STAFF_ROLES.has(auth.token && auth.token.role);
}

function assertStaff(auth) {
  if (!isStaff(auth)) throw new HttpsError("permission-denied", "حفظ منتجات القواعد متاح للإدارة فقط.");
}

function cleanList(value, label) {
  if (value == null) return [];
  if (!Array.isArray(value) || value.length > MAX_ITEMS_PER_LIST) throw bad(`${label} غير صالحة.`);
  return value.map((v) => {
    const text = String(v == null ? "" : v);
    if (text.length > MAX_ITEM_CHARS) throw bad(`${label}: عنصر أطول من ${MAX_ITEM_CHARS} حرف.`);
    return text;
  });
}

/** Rules of a write request: id + the two lists, nothing else. */
function cleanRules(value) {
  if (!Array.isArray(value) || !value.length || value.length > MAX_RULES || !value.every(plainObject)) {
    throw bad("قواعد المنتجات غير صالحة.");
  }
  const seen = new Set();
  return value.map((rule) => {
    const id = String(rule.id || "").trim();
    if (!id || id.length > 128 || seen.has(id)) throw bad("كل قاعدة لازم يكون ليها رقم مختلف.");
    seen.add(id);
    return {
      id,
      selectedBarcodes: cleanList(rule.selectedBarcodes, "باركودات القاعدة"),
      selectedProductNames: cleanList(rule.selectedProductNames, "أسماء منتجات القاعدة"),
    };
  });
}

async function writeVersion(db, eventId, rules, uid, nowMs) {
  const setVersion = ps.newSetVersion(nowMs);
  const { docs } = ps.buildProductSetDocs(rules, setVersion);
  const reports = rules.map((rule) => ps.setEqualityReport(rule, docs));
  const failed = reports.filter((r) => !r.ok);
  if (failed.length) {
    // buildProductSetDocs cannot produce this; refuse rather than store a different set.
    throw new HttpsError("internal", `product set mismatch for ${failed.map((r) => r.ruleId).join(",")}`);
  }
  const col = db.collection("events").doc(eventId).collection(ps.SUBCOLLECTION);
  const meta = ps.buildMeta(rules, setVersion, { docCount: docs.size, createdBy: uid, createdAtMs: nowMs });
  // Incomplete marker first, so a failed write is still found (and pruned) later.
  await col.doc(ps.metaDocId(setVersion)).set(Object.assign({}, meta, { complete: false, rules: {} }));
  const res = await ps.persistProductSet(db, eventId, docs, { meta });
  return {
    productSetVersion: setVersion,
    rules: meta.rules,
    written: res.written,
    reports: reports.map((r) => ({ ruleId: r.ruleId, names: r.names.after, barcodes: r.barcodes.after })),
  };
}

async function deleteVersion(db, eventId, setVersion) {
  const col = db.collection("events").doc(eventId).collection(ps.SUBCOLLECTION);
  let deleted = 0;
  for (;;) {
    const snap = await col.where("setVersion", "==", setVersion).limit(DELETE_PAGE).get();
    const docs = snap.docs.filter((d) => d.id !== ps.metaDocId(setVersion));
    if (!docs.length) break;
    const batch = db.batch();
    for (const d of docs) batch.delete(d.ref);
    await batch.commit();
    deleted += docs.length;
    if (snap.docs.length < DELETE_PAGE) break;
  }
  // The meta doc goes last: while any product doc of the version exists, it is still findable.
  await col.doc(ps.metaDocId(setVersion)).delete();
  return deleted;
}

async function pruneVersions(db, eventId, { nowMs = Date.now(), graceMs = ps.PRUNE_GRACE_MS } = {}) {
  const snap = await db.collection("events").doc(eventId).get();
  if (!snap.exists) throw new HttpsError("not-found", "الحملة غير موجودة.");
  const event = snap.data() || {};
  const rules = (Array.isArray(event.promotionalRules) ? event.promotionalRules : []).filter(ps.isProductSetRule);
  const referenced = [...new Set(rules.map((r) => String(r.productSetVersion)))];
  if (!referenced.length) return { pruned: [], deleted: 0, skipped: "campaign_has_no_product_set_rules" };
  const col = db.collection("events").doc(eventId).collection(ps.SUBCOLLECTION);
  const metaSnap = await col.where("kind", "==", "meta").get();
  const metas = metaSnap.docs.map((d) => d.data() || {});
  for (const v of referenced) {
    const meta = metas.find((m) => String(m.setVersion) === v);
    if (!meta || meta.complete !== true) return { pruned: [], deleted: 0, skipped: "current_version_incomplete" };
  }
  const versions = ps.versionsToPrune(metas, referenced, { nowMs, graceMs });
  let deleted = 0;
  for (const v of versions) deleted += await deleteVersion(db, eventId, v);
  return { pruned: versions, deleted };
}

/**
 * @param {object} db  Firestore (Admin SDK)
 * @param {{auth: object, data: object}} request
 */
async function saveCampaignProductSetHandler(db, request, nowMs = Date.now()) {
  assertStaff(request.auth);
  const data = plainObject(request.data) ? request.data : {};
  if (!ps.clientSupportsProductSets(data)) throw new HttpsError("failed-precondition", "حدّث صفحة الإدارة.");
  const eventId = String(data.eventId || "").trim();
  if (!validEventId(eventId)) throw bad("رقم الحملة غير صالح.");
  const mode = data.mode === "prune" ? "prune" : "write";
  if (mode === "prune") return Object.assign({ ok: true, mode }, await pruneVersions(db, eventId, { nowMs }));
  const rules = cleanRules(data.rules);
  if (data.creating !== true) {
    const snap = await db.collection("events").doc(eventId).get();
    if (!snap.exists) throw new HttpsError("not-found", "الحملة غير موجودة.");
  }
  return Object.assign({ ok: true, mode }, await writeVersion(db, eventId, rules, request.auth.uid, nowMs));
}

function cleanResolveLines(value) {
  if (!Array.isArray(value) || value.length > MAX_RESOLVE_LINES) throw bad(`عدد الأصناف أكبر من ${MAX_RESOLVE_LINES}.`);
  return value.map((line) => {
    const l = plainObject(line) ? line : {};
    const name = String(l.name == null ? "" : l.name);
    const barcode = String(l.barcode == null ? "" : l.barcode).trim();
    if (name.length > MAX_LINE_NAME_CHARS || barcode.length > MAX_LINE_BARCODE_CHARS) throw bad("بيانات الصنف أطول من المسموح.");
    return { name, barcode };
  });
}

/**
 * @param {object} db  Firestore (Admin SDK)
 * @param {{auth: object, data: object, app?: object}} request
 */
async function resolveReceiptProductSetsHandler(db, request) {
  if (!request || request.app == null) throw new HttpsError("failed-precondition", "App Check token is required.");
  if (!request.auth || !request.auth.uid) throw new HttpsError("unauthenticated", "Sign-in is required.");
  const data = plainObject(request.data) ? request.data : {};
  const eventId = String(data.eventId || "").trim();
  if (!validEventId(eventId)) throw bad("رقم الحملة غير صالح.");
  const lines = cleanResolveLines(data.lines);
  const snap = await db.collection("events").doc(eventId).get();
  if (!snap.exists) throw new HttpsError("not-found", "الحملة غير موجودة.");
  const event = snap.data() || {};
  const token = request.auth.token || {};
  if (!isStaff(request.auth)) {
    if (event.isActive !== true) throw new HttpsError("failed-precondition", "الحملة مش شغالة.");
    if (token.role === "partner" && (!token.companySlug || token.companySlug !== event.companySlug)) {
      throw new HttpsError("permission-denied", "الحملة دي مش لشركتك.");
    }
  }
  if (!ps.campaignUsesProductSets(event)) return { productSets: false, lines: [] };
  let hydrated;
  try {
    hydrated = (await ps.hydrateEventProductSets(db, eventId, event, lines)).event;
  } catch (e) {
    if (e instanceof ps.ProductSetUnavailable) {
      throw new HttpsError("failed-precondition", "تعذر قراءة منتجات قواعد الحملة حالياً.", { reason: "product_set_unavailable", productSetReason: e.reason });
    }
    throw e;
  }
  const rules = hydrated.promotionalRules.filter(ps.isProductSetRule);
  return {
    productSets: true,
    versions: [...new Set(rules.map((r) => String(r.productSetVersion)))],
    lines: ps.lineMemberships(lines, rules).filter((l) => l.rules.length),
  };
}

module.exports = {
  saveCampaignProductSetHandler,
  resolveReceiptProductSetsHandler,
  pruneVersions,
  deleteVersion,
  writeVersion,
  _testing: { cleanRules, cleanResolveLines, MAX_RESOLVE_LINES, MAX_RULES },
};
