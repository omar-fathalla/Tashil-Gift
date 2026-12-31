"use strict";

/**
 * TAG-308: the callable companySpellings (admins), the only writer of
 * company_product_spellings besides scripts/company_spellings.js.
 *
 *   {action: "list", companySlug, barcode}  the item's spellings
 *   {action: "add", companySlug, barcode, spelling, chain, campaignId, confirm}
 *   {action: "setActive", companySlug, barcode, spelling, active, confirm}
 *
 * A spelling counts at once in every running campaign of the company that
 * reads the list, so "add" and "setActive: true" first answer
 * `{needsConfirm: true, campaigns: [names]}` and write only with `confirm`.
 */
const { HttpsError } = require("firebase-functions/v2/https");
const { FieldValue } = require("firebase-admin/firestore");
const { assertStaff } = require("./campaign_dry_run")._testing;
const { norm } = require("./consuming_spend_ladder");
const { barcodeDocId, isSetBacked, setVersionOf, SUBCOLLECTION } = require("./product_set");
const { loadCatalog } = require("./receipt_catalog");
const { SPELLINGS, SPELLINGS_META, catalogSlugs, spellingDocId, spellingSlug, usesCompanySpellings } = require("./company_spellings");

const MAX_CHARS = 200;
const text = (v) => String(v == null ? "" : v).trim();
const bad = (message) => new HttpsError("invalid-argument", message);
const refused = (message, reason) => new HttpsError("failed-precondition", message, { reason });

/** Pure: why [spelling] cannot stand for [barcode] in this catalog, or null. */
function spellingProblem({ spelling, barcode, items }) {
  const key = norm(spelling);
  if (key.length < 3 || !/\p{L}/u.test(key)) return { reason: "not_a_name", message: "اكتب الاسم زي ما طلع في القراية، بحروف." };
  if (!items.some((p) => text(p.barcode) === barcode)) return { reason: "no_item", message: "الصنف ده مش في كتالوج الشركة." };
  const named = items.filter((p) => norm(p.productName) === key);
  if (named.some((p) => text(p.barcode) === barcode)) return { reason: "own_name", message: "ده اسم الصنف نفسه، مش محتاج يتضاف." };
  if (named.length) return { reason: "other_item", message: `ده اسم صنف تاني: ${text(named[0].productName)}` };
  return null;
}

const itemName = (items, barcode) => text((items.find((p) => text(p.barcode) === barcode) || {}).productName) || barcode;

/** Pure: an inline rule that has this very name next to another barcode. */
function nameOnOtherBarcode(event, key, barcode) {
  for (const rule of Array.isArray(event.promotionalRules) ? event.promotionalRules : []) {
    const names = Array.isArray(rule && rule.selectedProductNames) ? rule.selectedProductNames : [];
    const codes = Array.isArray(rule && rule.selectedBarcodes) ? rule.selectedBarcodes : [];
    if (names.length !== codes.length) continue;
    const at = names.findIndex((n, i) => norm(n) === key && text(codes[i]) && text(codes[i]) !== barcode);
    if (at >= 0) return text(codes[at]);
  }
  return null;
}

/** Whether a rule of the campaign lists [barcode], inline or in its product set. */
async function listsBarcode(db, eventId, event, barcode) {
  const rules = Array.isArray(event.promotionalRules) ? event.promotionalRules : [];
  if (rules.some((r) => (Array.isArray(r && r.selectedBarcodes) ? r.selectedBarcodes : []).some((b) => text(b) === barcode))) return true;
  const col = db.collection("events").doc(eventId).collection(SUBCOLLECTION);
  const versions = [...new Set(rules.filter(isSetBacked).map(setVersionOf))];
  const found = await Promise.all(versions.map((v) => col.doc(barcodeDocId(v, barcode)).get()));
  return found.some((s) => s.exists);
}

/** The running campaigns of the company that read the list. */
async function readingCampaigns(db, companySlug) {
  const snap = await db.collection("events").where("companySlug", "in", catalogSlugs(companySlug)).get();
  return snap.docs.map((d) => ({ id: d.id, event: d.data() || {} }))
    .filter(({ event }) => event.isActive === true && usesCompanySpellings(event));
}

async function companySpellingsHandler(db, request) {
  assertStaff(request.auth, "كتابات أسماء الأصناف متاحة للإدارة فقط.");
  const data = request.data && typeof request.data === "object" ? request.data : {};
  const slug = spellingSlug(data.companySlug);
  const barcode = text(data.barcode);
  if (!slug || slug.length > 100 || !barcode || barcode.length > 64) throw bad("بيانات الصنف ناقصة.");
  const col = db.collection(SPELLINGS);

  if (data.action === "list") {
    const snap = await col.where("companySlug", "==", slug).where("barcode", "==", barcode).get();
    return {
      spellings: snap.docs.map((d) => d.data()).map((d) => ({ spelling: d.spelling, active: d.active === true }))
        .sort((a, b) => Number(b.active) - Number(a.active) || (a.spelling < b.spelling ? -1 : 1)),
    };
  }
  if (data.action !== "add" && data.action !== "setActive") throw bad("طلب غير معروف.");
  const spelling = text(data.spelling).replace(/\s+/g, " ");
  if (!spelling || spelling.length > MAX_CHARS || !norm(spelling)) throw bad("اكتب الاسم زي ما طلع في القراية.");
  const turningOn = data.action === "add" || data.active === true;

  let items = [];
  if (turningOn) {
    items = (await loadCatalog(db, catalogSlugs(slug))).items;
    const problem = spellingProblem({ spelling, barcode, items });
    if (problem) throw refused(problem.message, problem.reason);
    const reading = await readingCampaigns(db, slug);
    for (const { event } of reading) {
      const other = nameOnOtherBarcode(event, norm(spelling), barcode);
      if (other) throw refused(`الاسم ده مكتوب في حملة «${text(event.eventName)}» لصنف تاني: ${itemName(items, other)}`, "other_item");
    }
    if (data.confirm !== true) {
      const lists = await Promise.all(reading.map(({ id, event }) => listsBarcode(db, id, event, barcode)));
      return { needsConfirm: true, campaigns: reading.filter((_, i) => lists[i]).map(({ event }) => text(event.eventName)) };
    }
  }

  const ref = col.doc(spellingDocId(slug, spelling));
  const who = request.auth.uid;
  return db.runTransaction(async (tx) => {
    const snap = await tx.get(ref);
    const stored = snap.exists ? snap.data() || {} : null;
    if (stored && text(stored.barcode) !== barcode) {
      if (!turningOn) throw refused("الاسم ده متسجل على صنف تاني.", "other_item");
      // One spelling, one item: the other item's must be deleted by hand, not taken over.
      throw refused(`الاسم ده متسجل${stored.active === true ? "" : " (موقوف)"} على صنف تاني: ${itemName(items, text(stored.barcode))}`, "other_item");
    }
    if (!stored && data.action === "setActive") throw new HttpsError("not-found", "الاسم ده مش متسجل.");
    if (stored && (stored.active === true) === turningOn) return { ok: true, changed: false };
    if (stored) {
      tx.update(ref, { active: turningOn, changedBy: who, changedAt: FieldValue.serverTimestamp() });
    } else {
      tx.create(ref, {
        companySlug: slug, spelling, normSpelling: norm(spelling), barcode, chain: text(data.chain).slice(0, 100),
        campaignId: text(data.campaignId).slice(0, 128), addedBy: who, addedAt: FieldValue.serverTimestamp(), active: true,
      });
    }
    tx.set(db.collection(SPELLINGS_META).doc(slug), { version: FieldValue.increment(1), updatedAt: FieldValue.serverTimestamp() }, { merge: true });
    return { ok: true, changed: true };
  });
}

module.exports = { companySpellingsHandler, spellingProblem };
