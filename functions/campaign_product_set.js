"use strict";

/**
 * TAG-101 (TAG-99 phase 2): callables around a campaign's product sets.
 *
 *  * saveCampaignProductSet (staff): mode "write" stores the sets of the given
 *    rules as one new version in events/{id}/products (meta doc last) and
 *    returns the per-rule summaries the editor puts on the rules instead of
 *    the lists. Mode "prune" deletes every version the stored campaign doc no
 *    longer references. Neither mode writes the campaign doc itself: the
 *    editor saves it (create, or saveCampaignEdit which checks the version is
 *    complete).
 *  * resolveReceiptProductSets (any signed-in user, incl. the anonymous rep
 *    page): the members of each set-backed rule that a receipt's lines can
 *    hit, so the app's PromotionalRuleMatcher runs on the same rebuilt rules
 *    as the claim. It reveals only whether the posted lines are in the set.
 */
const { HttpsError } = require("firebase-functions/v2/https");
const {
  hydrateEventProductSets,
  eventHasProductSets,
  isSetBacked,
  setVersionOf,
  writeProductSetVersion,
  pruneProductSetVersions,
  ProductSetUnavailable,
} = require("./product_set");

const { scanSwitches } = require("./scan_switch");

const STAFF_ROLES = new Set(["super_admin", "admin"]);
const MAX_RULES = 50;
const MAX_ITEMS = 250000;
const MAX_LINES = 80;
// TAG-315: the most lines one receipt's lookup may ask for, with the switch on.
const MAX_WIDE_LINES = 320;

const bad = (msg) => new HttpsError("invalid-argument", msg);
const plainObject = (v) => !!v && typeof v === "object" && !Array.isArray(v);
const str = (v) => (v == null ? "" : String(v));

function isStaff(auth) {
  const provider = auth && auth.token && auth.token.firebase && auth.token.firebase.sign_in_provider;
  return !!(auth && auth.uid && provider !== "anonymous" && STAFF_ROLES.has(auth.token.role));
}

function eventIdOf(data) {
  const id = str(data && data.eventId).trim();
  if (!id || id.length > 128 || id.includes("/")) throw bad("رقم الحملة غير صالح.");
  return id;
}

function cleanRules(raw) {
  if (!Array.isArray(raw) || raw.length === 0 || raw.length > MAX_RULES) throw bad("قواعد الحملة غير صالحة.");
  let items = 0;
  const ids = new Set();
  const rules = raw.map((rule) => {
    if (!plainObject(rule)) throw bad("قاعدة غير صالحة.");
    const id = str(rule.id).trim();
    if (!id || id.length > 128 || ids.has(id)) throw bad("كل قاعدة لازم يكون ليها رقم مختلف.");
    ids.add(id);
    const list = (v) => (Array.isArray(v) ? v.map((x) => str(x).slice(0, 300)) : []);
    const out = { id, selectedBarcodes: list(rule.selectedBarcodes), selectedProductNames: list(rule.selectedProductNames) };
    items += out.selectedBarcodes.length + out.selectedProductNames.length;
    return out;
  });
  if (items > MAX_ITEMS) throw bad(`عدد المنتجات أكبر من الحد (${MAX_ITEMS}).`);
  return rules;
}

async function saveCampaignProductSetHandler(db, request, nowMs = Date.now()) {
  if (!isStaff(request.auth)) throw new HttpsError("permission-denied", "حفظ منتجات الحملة متاح للإدارة فقط.");
  const data = plainObject(request.data) ? request.data : {};
  const eventId = eventIdOf(data);
  const mode = str(data.mode || "write");

  if (mode === "prune") {
    const snap = await db.collection("events").doc(eventId).get();
    const rules = snap.exists && Array.isArray((snap.data() || {}).promotionalRules) ? snap.data().promotionalRules : [];
    const keep = [...new Set(rules.filter(isSetBacked).map(setVersionOf))];
    const deleted = await pruneProductSetVersions(db, eventId, keep);
    return { ok: true, kept: keep, deleted };
  }
  if (mode !== "write") throw bad("وضع غير معروف.");

  const rules = cleanRules(data.rules);
  const started = Date.now();
  try {
    const result = await writeProductSetVersion(db, eventId, rules, { nowMs });
    return {
      ok: true,
      setVersion: result.setVersion,
      docCount: result.docCount,
      summaries: result.summaries,
      reports: result.reports,
      ms: Date.now() - started,
    };
  } catch (e) {
    if (e && e.reports) {
      throw new HttpsError("failed-precondition", "منتجات القاعدة اتغيرت أثناء الحفظ. جرّب تاني.", { reports: e.reports });
    }
    throw e;
  }
}

/** Lines one lookup answers now. The app is told it with the catalog (receipt_catalog.js). */
async function setLookupLines(db) {
  return (await scanSwitches(db)).wideSetLookup ? MAX_WIDE_LINES : MAX_LINES;
}

function cleanLines(raw, max = MAX_LINES) {
  if (!Array.isArray(raw)) throw bad("سطور الفاتورة غير صالحة.");
  return raw.slice(0, max).filter(plainObject).map((line) => ({
    barcode: str(line.barcode).slice(0, 64),
    name: str(line.name).slice(0, 300),
  }));
}

async function resolveReceiptProductSetsHandler(db, request) {
  if (!request.auth || !request.auth.uid) throw new HttpsError("unauthenticated", "سجّل الدخول الأول.");
  const data = plainObject(request.data) ? request.data : {};
  const eventId = eventIdOf(data);
  const asked = Array.isArray(data.lines) ? data.lines.length : 0;
  const lines = cleanLines(data.lines, asked > MAX_LINES ? await setLookupLines(db) : MAX_LINES);
  const snap = await db.collection("events").doc(eventId).get();
  if (!snap.exists) throw new HttpsError("not-found", "الحملة غير موجودة.");
  const event = snap.data() || {};
  if (event.isActive !== true && !isStaff(request.auth)) {
    throw new HttpsError("failed-precondition", "الحملة غير نشطة حالياً.");
  }
  if (!eventHasProductSets(event)) return { ok: true, rules: {}, reads: 0, lines: lines.length };
  const started = Date.now();
  let hydrated;
  try {
    hydrated = await hydrateEventProductSets(db, eventId, event, lines);
  } catch (e) {
    if (e instanceof ProductSetUnavailable) {
      throw new HttpsError("failed-precondition", "تعذر قراءة منتجات الحملة حالياً. حاول تاني بعد شوية.",
        { reason: "campaign_product_set_unavailable" });
    }
    throw e;
  }
  const rules = {};
  for (const rule of hydrated.promotionalRules) {
    if (!isSetBacked(rule)) continue;
    rules[str(rule.id)] = {
      productSetVersion: setVersionOf(rule),
      selectedBarcodes: rule.selectedBarcodes,
      selectedProductNames: rule.selectedProductNames,
    };
  }
  const reads = hydrated.productSetReads || 0;
  if (lines.length > MAX_LINES) {
    console.log(JSON.stringify({ severity: "INFO", fn: "wideSetLookup", eventId, lines: lines.length, queries: reads, ms: Date.now() - started }));
  }
  // `lines`: how many were looked up, so the app can tell a cut answer.
  return { ok: true, rules, reads, lines: lines.length };
}

module.exports = {
  saveCampaignProductSetHandler,
  resolveReceiptProductSetsHandler,
  setLookupLines,
  _testing: { cleanRules, cleanLines, isStaff, MAX_LINES, MAX_WIDE_LINES },
};
