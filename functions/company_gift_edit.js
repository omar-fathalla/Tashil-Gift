"use strict";
/**
 * TAG-268: an admin edits or deletes a gift of the company's catalog.
 *
 * The page used to read each campaign of the company and write its whole
 * allocatedPrizes list back, so a gift handed out in between lost its
 * deduction. Here the gift and every campaign that refers to it change in one
 * transaction: a claim (or a fold of stock_used) that lands in between makes
 * it start over from the new numbers, and a failure changes nothing.
 *
 * Counts still waiting in stock_used are moved onto the rows in the same
 * write: they are keyed by the gift of the row, and a rename of a row without
 * a gift id (or a removed row) would leave them without a row.
 */
const { HttpsError } = require("firebase-functions/v2/https");
const { FieldValue } = require("firebase-admin/firestore");
const { normalizePrizeText } = require("./security_functions")._testing;
const { readUsed, takeUsedOff, clearUsed } = require("./stock_used");
const { assertAdmin } = require("./receipt_delete");
const { syncAvailable } = require("./branch_allocations");
const { campaignWindow } = require("./campaign_eligibility");

const EVENT_FIELDS = ["companySlug", "eventName", "isActive", "startDate", "endDate", "allocatedPrizes", "promotionalRules"];
/** Removed rows kept in the stock log, so that the old balances can be read back. */
const MAX_LOGGED_ROWS = 400;

const GIFT_IN_STARTED_CAMPAIGN = "gift_in_started_campaign";

const s = (v) => (v === undefined || v === null ? "" : String(v)).trim();
const num = (v) => Number(v) || 0;
const list = (v) => (Array.isArray(v) ? v : []);
const isMap = (v) => v !== null && typeof v === "object" && !Array.isArray(v);
const bad = (message) => new HttpsError("invalid-argument", message);

/**
 * TAG-100: does a stored reference (stock row, rule link) mean this gift? The
 * id decides. The name only for a reference without an id, and only when the
 * whole normalized names are equal. Same as LinkedGiftCleanup.refersTo.
 */
function refersTo(gift, refId, refName) {
  const id = s(refId);
  if (id) return id === gift.id;
  if (!gift.allowName) return false;
  const name = normalizePrizeText(refName);
  return name !== "" && name === normalizePrizeText(gift.name);
}

/** The rule label the editor stores: «2x اسم», joined by « + ». */
const linksLabel = (links) => links.filter(isMap)
  .map((g) => (num(g.quantity) > 1 ? `${Math.trunc(num(g.quantity))}x ${s(g.giftName)}` : s(g.giftName))).join(" + ");

/** [data] with the new name / picture of the gift, or null when it does not refer to it. */
function editGiftIn(data, gift, change) {
  let changed = false;
  const edit = (item, nameKey) => {
    const out = Object.assign({}, item);
    if (change.name) out[nameKey] = change.name;
    if (change.removeImage) delete out.imageUrl;
    else if (change.imageUrl) out.imageUrl = change.imageUrl;
    if (out[nameKey] === item[nameKey] && out.imageUrl === item.imageUrl) return item;
    changed = true;
    return out;
  };
  const allocatedPrizes = list(data.allocatedPrizes).map((p) =>
    (isMap(p) && refersTo(gift, p.giftId, p.name) ? edit(p, "name") : p));
  const promotionalRules = list(data.promotionalRules).map((rule) => {
    if (!isMap(rule)) return rule;
    const out = Object.assign({}, rule);
    if (Array.isArray(rule.linkedGifts)) {
      out.linkedGifts = rule.linkedGifts.map((g) =>
        (isMap(g) && refersTo(gift, g.giftId, g.giftName) ? edit(g, "giftName") : g));
    }
    if (Array.isArray(rule.rewardOptions)) {
      out.rewardOptions = rule.rewardOptions.map((o) => {
        if (!isMap(o) || !refersTo(gift, o.giftId, o.giftName)) return o;
        const next = edit(o, "giftName");
        // A label the admin wrote stays; one that only repeats the name follows it.
        return next !== o && change.name && s(o.label) && s(o.label) === s(o.giftName)
          ? Object.assign({}, next, { label: change.name }) : next;
      });
    }
    // The stored label follows the names when it was made from them.
    if (change.name && s(rule.linkedGiftName)) {
      const links = list(rule.linkedGifts);
      if (links.length ? s(rule.linkedGiftName) === linksLabel(links) :
        refersTo(gift, rule.linkedGiftId, rule.linkedGiftName)) {
        const label = links.length ? linksLabel(out.linkedGifts) : change.name;
        if (label !== rule.linkedGiftName) {
          out.linkedGiftName = label;
          changed = true;
        }
      }
    }
    return out;
  });
  return changed ? { allocatedPrizes, promotionalRules } : null;
}

/**
 * [data] without the gift, or null when it does not refer to it. A rule stays
 * while a gift is left in it, and goes only when this was its last one. Same
 * as LinkedGiftCleanup used to do on the page (TAG-100), and the choices of a
 * rule (rewardOptions) too.
 */
function removeGiftFrom(data, gift) {
  const removed = [];
  let changed = false;
  const allocatedPrizes = list(data.allocatedPrizes).filter((p) => {
    if (!isMap(p) || !refersTo(gift, p.giftId, p.name)) return true;
    removed.push(p);
    changed = true;
    return false;
  });
  const before = list(data.promotionalRules);
  const promotionalRules = [];
  for (const rule of before) {
    if (!isMap(rule)) {
      promotionalRules.push(rule);
      continue;
    }
    const links = list(rule.linkedGifts), options = list(rule.rewardOptions);
    const keptLinks = links.filter((g) => !(isMap(g) && refersTo(gift, g.giftId, g.giftName)));
    const keptOptions = options.filter((o) => !(isMap(o) && refersTo(gift, o.giftId, o.giftName)));
    const legacy = !links.length && refersTo(gift, rule.linkedGiftId, rule.linkedGiftName);
    if (keptLinks.length === links.length && keptOptions.length === options.length && !legacy) {
      promotionalRules.push(rule);
      continue;
    }
    changed = true;
    if (!keptLinks.length && !keptOptions.length) continue; // its last gift
    const out = Object.assign({}, rule);
    if (options.length) out.rewardOptions = keptOptions;
    if (links.length || legacy) {
      if (links.length) out.linkedGifts = keptLinks;
      const first = keptLinks.find(isMap);
      out.linkedGiftId = first ? s(first.giftId) : "";
      out.linkedGiftName = linksLabel(keptLinks);
    }
    promotionalRules.push(out);
  }
  return changed ? {
    allocatedPrizes, promotionalRules, removed,
    lostAllRules: before.length > 0 && promotionalRules.length === 0,
  } : null;
}

/** The gift as stored now. Without a company, campaigns are matched by id only. */
function storedGift(snap) {
  const data = snap.data() || {};
  const slug = s(data.companySlug).toLowerCase();
  return { id: snap.id, name: s(data.giftName || data.name), slug, allowName: slug !== "" };
}

/** The campaigns that may refer to the gift. Read inside [tx], so a new or edited one counts. */
async function campaignsOf(db, tx, gift) {
  const events = db.collection("events");
  const query = gift.slug ? events.where("companySlug", "==", gift.slug) : events;
  return (await tx.get(query.select(...EVENT_FIELDS))).docs;
}

/**
 * Runs [plan] on every campaign, with what it handed out already taken off its
 * rows, and returns the ones it changes. Reads only.
 */
async function planEvents(db, tx, docs, plan) {
  const out = [];
  for (const doc of docs) {
    const data = doc.data() || {};
    if (!plan(data)) continue;
    const pending = await readUsed(db, tx, doc.id);
    const result = plan(Object.assign({}, data, { allocatedPrizes: takeUsedOff(data.allocatedPrizes, pending).rows }));
    out.push({ doc, data, pending, result });
  }
  return out;
}

function writeEvent(tx, { doc, data, pending, result }, extra = {}) {
  const patch = Object.assign({ stockRev: FieldValue.increment(1) }, extra);
  // A field the campaign does not have is not created.
  if (Array.isArray(data.allocatedPrizes)) patch.allocatedPrizes = result.allocatedPrizes;
  if (Array.isArray(data.promotionalRules)) patch.promotionalRules = result.promotionalRules;
  tx.update(doc.ref, patch);
  clearUsed(tx, doc.id, pending);
}

async function updateGift(db, { giftId, change }) {
  const ref = db.collection("company_gifts").doc(giftId);
  return db.runTransaction(async (tx) => {
    const snap = await tx.get(ref);
    if (!snap.exists) throw new HttpsError("not-found", "الهدية دي مش موجودة في الكتالوج. حدّث الصفحة.");
    const gift = storedGift(snap);
    const plans = change.name || change.imageUrl || change.removeImage ?
      await planEvents(db, tx, await campaignsOf(db, tx, gift), (data) => editGiftIn(data, gift, change)) : [];
    const patch = {};
    if (change.name) Object.assign(patch, { giftName: change.name, name: change.name });
    if (change.unitValue !== undefined) patch.unitValue = change.unitValue;
    if (change.removeImage) patch.imageUrl = FieldValue.delete();
    else if (change.imageUrl) patch.imageUrl = change.imageUrl;
    tx.update(ref, patch);
    for (const p of plans) writeEvent(tx, p);
    return { campaigns: plans.map((p) => p.doc.id) };
  }, { maxAttempts: 10 });
}

/**
 * TAG-364: a campaign that has opened, running or over, can have handed the gift
 * out. Its rows are the only place the reports read the allocation from, so the
 * gift stays while it is in one. Not certain that it has not opened: it has.
 */
function hasOpened(event, nowMs) {
  const { opensAtMs } = campaignWindow(event);
  return opensAtMs == null || opensAtMs <= nowMs;
}

function refuseOpened(plans, nowMs) {
  const opened = plans.filter((p) => hasOpened(p.data, nowMs) || p.pending.length > 0 ||
    // Its dates were moved after gifts went out.
    p.result.removed.some((row) => num(row.remainingQuantity) < num(row.allocatedQuantity)));
  if (!opened.length) return;
  const names = opened.map((p) => `«${s(p.data.eventName) || p.doc.id}»`);
  const more = names.length > 5 ? ` و${names.length - 5} كمان` : "";
  throw new HttpsError("failed-precondition",
    `الهدية دي مستخدمة في حملة بدأت: ${names.slice(0, 5).join("، ")}${more}. مسحها كان هيشيل رصيدها واللي اتصرف منها من التقارير. ` +
    "لو عايز توقف صرفها، خلّي رصيدها صفر من شاشة أرصدة الفروع.",
    { reason: GIFT_IN_STARTED_CAMPAIGN, campaigns: opened.map((p) => p.doc.id).slice(0, 50) });
}

async function deleteGift(db, { giftId, uid, performedBy = "", nowMs = Date.now() }) {
  const ref = db.collection("company_gifts").doc(giftId);
  const result = await db.runTransaction(async (tx) => {
    const snap = await tx.get(ref);
    // Another tab was first: nothing is removed or logged a second time.
    if (!snap.exists) return { deleted: false, campaigns: [], stopped: [] };
    const gift = storedGift(snap);
    const docs = await campaignsOf(db, tx, gift);
    const plans = await planEvents(db, tx, docs, (data) => removeGiftFrom(data, gift));
    refuseOpened(plans, nowMs);

    for (const p of plans) {
      // TAG-100 / TAG-115: a campaign with no rule left gives gifts without a
      // condition, so it is switched off and marked paused.
      writeEvent(tx, p, p.result.lostAllRules ? {
        isActive: false, pausedManually: true, statusReason: "gift_deleted",
        statusUpdatedAt: FieldValue.serverTimestamp(), statusUpdatedBy: uid,
      } : {});
    }
    tx.delete(ref);
    const rows = plans.flatMap((p) => p.result.removed.map((row) => ({
      eventId: p.doc.id, branchId: s(row.branchId), branchName: s(row.branchName),
      allocatedQuantity: num(row.allocatedQuantity), remainingQuantity: num(row.remainingQuantity),
    })));
    tx.set(db.collection("gift_stock_movements").doc(), {
      companySlug: gift.slug, giftId, giftName: gift.name || "هدية محذوفة", movementType: "gift_deleted",
      quantityChange: 0, previousTotal: 0, newTotal: 0, previousAvailable: 0, newAvailable: 0,
      reference: "حذف صنف نهائياً",
      notes: "تم حذف الصنف ومسح كافة مخصصاته وتبعياته من كافة الفعاليات والحملات",
      performedBy, timestamp: FieldValue.serverTimestamp(),
      removedRows: rows.slice(0, MAX_LOGGED_ROWS), removedRowsCount: rows.length,
    });
    return {
      deleted: true, slug: gift.slug, campaigns: plans.map((p) => p.doc.id),
      stopped: plans.filter((p) => p.result.lostAllRules).map((p) => p.doc.id),
    };
  }, { maxAttempts: 10 });

  const { slug, ...answer } = result;
  if (slug) {
    // The gift is gone already, so a failure here is never told as a failed delete.
    await syncAvailable(db, slug).catch((e) => console.error("deleteGift: available quantities not synced", e));
  }
  return answer;
}

function cleanId(v) {
  const id = typeof v === "string" ? v.trim() : "";
  if (!id || id.length > 300 || id.includes("/")) throw bad("giftId is required.");
  return id;
}

function cleanChange(data) {
  const text = (key, max) => {
    const v = data[key];
    if (v === undefined || v === null) return "";
    if (typeof v !== "string" || v.trim().length > max) throw bad(`${key} is invalid.`);
    return v.trim();
  };
  const change = { name: text("giftName", 300), imageUrl: text("imageUrl", 2000), removeImage: data.removeImage === true };
  if (change.imageUrl && !/^https:\/\//.test(change.imageUrl) && process.env.FUNCTIONS_EMULATOR !== "true") {
    throw bad("imageUrl is invalid.");
  }
  if (data.unitValue !== undefined && data.unitValue !== null) {
    const v = data.unitValue;
    if (typeof v !== "number" || !Number.isFinite(v) || v < 0 || v > 1e7) throw bad("unitValue is invalid.");
    change.unitValue = v;
  }
  if (!change.name && !change.imageUrl && !change.removeImage && change.unitValue === undefined) {
    throw bad("nothing to change.");
  }
  return change;
}

const log = (fn, fields) => console.log(JSON.stringify(Object.assign({ severity: "INFO", fn }, fields)));

async function updateCompanyGiftHandler(db, request) {
  assertAdmin(request.auth, "تعديل الهدايا متاح للأدمن بس.");
  const data = request.data || {};
  const giftId = cleanId(data.giftId);
  const change = cleanChange(data);
  const result = await updateGift(db, { giftId, change });
  log("updateCompanyGift", { giftId, uid: request.auth.uid, campaigns: result.campaigns });
  return Object.assign({ ok: true }, result);
}

async function deleteCompanyGiftHandler(db, request) {
  assertAdmin(request.auth, "مسح الهدايا متاح للأدمن بس.");
  const giftId = cleanId((request.data || {}).giftId);
  const result = await deleteGift(db, {
    giftId, uid: request.auth.uid,
    performedBy: s(request.auth.token.email).slice(0, 200) || request.auth.uid,
  });
  log("deleteCompanyGift", Object.assign({ giftId, uid: request.auth.uid }, result));
  return Object.assign({ ok: true }, result);
}

module.exports = {
  updateCompanyGiftHandler, deleteCompanyGiftHandler, updateGift, deleteGift, editGiftIn, removeGiftFrom, hasOpened,
  GIFT_IN_STARTED_CAMPAIGN,
};
