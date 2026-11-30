/**
 * TAG-38 (C-02 phase 2): campaign edit save on the server.
 *
 * The admin app used to run the edit as a client transaction. It now sends
 * what the admin changed and the server applies it in one transaction:
 *  * only editor-owned fields are accepted (isActive, portal toggles,
 *    spendLadderMode, stock counters ... can never be written from here);
 *  * stock rows are rebuilt from the stored rows read in the transaction
 *    (same merge as CampaignEditSave.mergeAllocationsForEdit in the app), so
 *    claims made while the page was open are kept;
 *  * stockRev: every stock-allocation write bumps it (this save, branch
 *    balances, settlement; claims do not). When the admin changed stock and
 *    stockRev moved since the page was opened, someone else re-allocated the
 *    stock meanwhile and the save is refused instead of overwriting it;
 *  * products / prompt go to events/{id}/content like the app does (TAG-62).
 */
const { HttpsError } = require("firebase-functions/v2/https");
const { FieldValue, Timestamp } = require("firebase-admin/firestore");
const {
  INLINE_LIMIT_BYTES,
  bytes,
  planContentWrite,
  withCampaignContent,
  CampaignContentUnavailable,
  PROMPT_LIMIT_BYTES,
} = require("./campaign_content");
const { BLOCK_BYTES, documentBytes } = require("./firestore_doc_size");
const ps = require("./product_set");

const STAFF_ROLES = new Set(["super_admin", "admin"]);
const MAX_PAYLOAD_CHARS = 9000000;
const MAX_ROWS = 5000;

/** EventModel.campaignEditorOwnedFields minus allocatedPrizes (merged separately). */
const EDITOR_FIELDS = new Set([
  "eventName", "targetCompany", "companySlug", "companyLogoUrl", "minimumSpend",
  "requiredProducts", "customPrompt", "welcomeTitle", "welcomeMessage", "termsAndConditions",
  "startDate", "endDate", "gameType", "retailChainId", "retailChainName", "branchIds",
  "branchNames", "isAllBranches", "allowMultipleChances", "multiplierBasis",
  "maxChancesPerReceipt", "promotionalIdea", "aiValidationSummary", "promotionalRules",
  "requireVoucherSerials", "voucherSerialMode", "allowComplementaryReceipts",
  "enableWhatsAppWinnerNotification", "hasCustomAgencyCredentials", "customAgencyUsername",
  "customAgencyPassword", "customAgencyCredentialVersion",
]);
const DATE_FIELDS = new Set(["startDate", "endDate"]);

const STOCK_MOVED =
  "أرصدة الهدايا في الحملة اتعدّلت من شاشة تانية بعد ما فتحت الصفحة. " +
  "افتح الحملة من جديد عشان تشوف الأرصدة الحالية وعدّل تاني. لم يتغير أي شيء في الحملة.";

class EditRejected extends Error {
  constructor(message) {
    super(message);
    this.name = "EditRejected";
  }
}

// ------------------------------------------------------------ stock merge
// Port of CampaignEditSave (lib/features/admin/domain/campaign_edit_save.dart).
// Parity: test/fixtures/campaign_edit_merge_cases.json runs on both sides.

const s = (v) => (v == null ? "" : String(v));
const int = (v) => {
  const n = Number(v);
  return Number.isFinite(n) ? Math.trunc(n) : 0;
};

const VOUCHER_WORDS = ["فواتشر", "فوتشر", "قسيمة", "قسائم", "كارت مشتريات", "كوبون", "voucher", "coupon"];

/** The fields of AllocatedPrize.fromMap the merge reads (name self-heal included). */
function prize(raw) {
  const data = raw && typeof raw === "object" ? raw : {};
  let name = s(data.name).trim();
  const clean = name.toLowerCase();
  const voucherName = VOUCHER_WORDS.some((w) => clean.includes(w));
  const declared = s(data.giftType);
  const type = declared ? declared : (voucherName ? "voucher" : "product");
  const unit = type === "voucher" || voucherName ? Number(data.unitValue) || 0 : 0;
  const giftId = s(data.giftId).trim();
  const rawId = !name ||
    (name === giftId && /^[a-zA-Z0-9_-]{15,35}$/.test(name)) ||
    /^[a-zA-Z0-9]{18,30}$/.test(name);
  if (rawId) {
    if (type === "voucher" || unit > 0) {
      const v = unit === Math.round(unit) ? Math.round(unit) : unit;
      name = unit > 0 ? `فواتشر ${v} جنيه` : "كارت فواتشر مشتريات";
    } else {
      name = "هدية ترويجية مميزة";
    }
  }
  return {
    giftId,
    name,
    allocatedQuantity: int(data.allocatedQuantity),
    remainingQuantity: int(data.remainingQuantity),
    branchId: s(data.branchId),
    branchName: s(data.branchName),
  };
}

function rowKey(p) {
  const b = p.branchId ? p.branchId : p.branchName.trim().toLowerCase();
  const g = p.giftId ? p.giftId : p.name.trim().toLowerCase();
  return `${b}_${g}`;
}

const consumed = (p) => Math.max(0, p.allocatedQuantity - p.remainingQuantity);
const sameGift = (stored, draft) => stored.giftId === draft.giftId || stored.name === draft.giftId;
const isGeneral = (p) => !p.branchId && !p.branchName.trim();
const sameBranch = (stored, draft) =>
  stored.branchId === draft.branchId ||
  (!!draft.branchName.trim() && stored.branchName.trim() === draft.branchName.trim());

function matchRows(list, drafts) {
  const result = drafts.map(() => -1);
  const used = new Set();
  const pass = (accepts, eligible) => {
    for (let j = 0; j < drafts.length; j++) {
      if (result[j] >= 0) continue;
      const d = drafts[j];
      if (eligible && !eligible(d)) continue;
      for (let i = 0; i < list.length; i++) {
        if (used.has(i) || !accepts(list[i], d)) continue;
        result[j] = i;
        used.add(i);
        break;
      }
    }
  };
  pass((p, d) => rowKey(p) === rowKey(d));
  pass((p, d) => sameGift(p, d) && (!d.branchId || sameBranch(p, d)));
  pass(sameGift, (d) => isGeneral(d) || !list.some((p) => sameGift(p, d) && sameBranch(p, d)));
  return result;
}

function label(p) {
  const branch = p.branchName.trim() ? p.branchName.trim() : (p.branchId ? p.branchId : "كل الفروع");
  return `"${p.name}" في "${branch}"`;
}

/**
 * Stock rows to write, or null when the admin changed no quantity and no row.
 * [opened] / [draft] are the rows as the app sends them (AllocatedPrize.toMap);
 * [currentRaw] is the stored list read in the transaction.
 * Throws EditRejected (Arabic) when a total drops below what was handed out
 * or a row with handed-out stock is removed.
 */
function mergeAllocationsForEdit({ opened, draft, currentRaw }) {
  const openedRows = (opened || []).map(prize);
  const draftRaw = [];
  const seen = new Set();
  for (const raw of draft || []) {
    const key = rowKey(prize(raw));
    if (seen.has(key)) continue;
    seen.add(key);
    draftRaw.push(raw);
  }
  const draftRows = draftRaw.map(prize);

  const openedOf = matchRows(openedRows, draftRows);
  const usedOpened = new Set(openedOf.filter((o) => o >= 0));
  let changed = false;
  draftRows.forEach((d, j) => {
    const o = openedOf[j];
    if (o >= 0) {
      if (openedRows[o].allocatedQuantity !== d.allocatedQuantity) changed = true;
    } else if (d.allocatedQuantity > 0) {
      changed = true;
    }
  });
  const removedOpened = openedRows.map((_, i) => i).filter((i) => !usedOpened.has(i));
  if (removedOpened.some((i) => openedRows[i].allocatedQuantity > 0)) changed = true;
  if (!changed) return null;

  const stored = (currentRaw || []).map((r) => (r && typeof r === "object" ? r : {}));
  const current = stored.map(prize);
  const currentOf = matchRows(current, draftRows);
  const usedCurrent = new Set(currentOf.filter((c) => c >= 0));
  const out = [];
  const problems = [];
  draftRows.forEach((d, j) => {
    const c = currentOf[j];
    if (c < 0) {
      out.push(Object.assign({}, draftRaw[j], { remainingQuantity: d.allocatedQuantity }));
      return;
    }
    const cur = current[c];
    const o = openedOf[j];
    if (o >= 0 && openedRows[o].allocatedQuantity === d.allocatedQuantity) {
      out.push(Object.assign({}, stored[c]));
      return;
    }
    const used = consumed(cur);
    if (d.allocatedQuantity < used) {
      problems.push(`${label(cur)}: الكمية الجديدة ${d.allocatedQuantity} أقل من المصروف فعلاً ${used}`);
      return;
    }
    const remaining = cur.remainingQuantity + (d.allocatedQuantity - cur.allocatedQuantity);
    out.push(Object.assign({}, draftRaw[j], { remainingQuantity: remaining < 0 ? 0 : remaining }));
  });

  const removedKeys = new Set(removedOpened.map((i) => rowKey(openedRows[i])));
  current.forEach((cur, i) => {
    if (usedCurrent.has(i)) return;
    if (removedKeys.has(rowKey(cur))) {
      if (consumed(cur) > 0) problems.push(`${label(cur)}: لا يمكن حذف هدية تم صرف ${consumed(cur)} منها`);
      return;
    }
    out.push(Object.assign({}, stored[i]));
  });

  if (problems.length) {
    throw new EditRejected(
      "لم يتم حفظ التعديل لأن أرصدة الهدايا لا تسمح بذلك:\n" +
      problems.map((e) => `• ${e}`).join("\n") +
      "\nلم يتغير أي شيء في الحملة.",
    );
  }
  return out;
}

// ------------------------------------------------------------ request

function assertStaff(auth) {
  const provider = auth && auth.token && auth.token.firebase && auth.token.firebase.sign_in_provider;
  const role = auth && auth.token ? auth.token.role : null;
  if (!auth || !auth.uid || provider === "anonymous" || !STAFF_ROLES.has(role)) {
    throw new HttpsError("permission-denied", "تعديل الحملة متاح للإدارة فقط.");
  }
}

const bad = (msg) => new HttpsError("invalid-argument", msg);
const plainObject = (v) => !!v && typeof v === "object" && !Array.isArray(v);

function rows(value, name) {
  if (value == null) return [];
  if (!Array.isArray(value) || value.length > MAX_ROWS || !value.every(plainObject)) {
    throw bad(`${name} غير صالحة.`);
  }
  return value;
}

/** Editor fields from the request, dates as Timestamps. Unknown keys are refused. */
function cleanFields(fields) {
  if (fields == null) return {};
  if (!plainObject(fields)) throw bad("بيانات التعديل غير صالحة.");
  const out = {};
  for (const [key, value] of Object.entries(fields)) {
    if (!EDITOR_FIELDS.has(key)) throw bad(`الحقل ${key} لا يتعدل من صفحة الحملة.`);
    if (DATE_FIELDS.has(key)) {
      if (value == null) out[key] = null;
      else if (Number.isFinite(Number(value))) out[key] = Timestamp.fromMillis(Number(value));
      else throw bad(`التاريخ ${key} غير صالح.`);
    } else if (key === "requiredProducts") {
      if (!Array.isArray(value)) throw bad("قائمة المنتجات غير صالحة.");
      out[key] = value.map((x) => String(x));
    } else if (key === "customPrompt") {
      out[key] = s(value);
    } else {
      out[key] = value;
    }
  }
  return out;
}

/**
 * Content write for an edit (mirrors CampaignContentRepository.planForEdit):
 * null when products and prompt are unchanged and the stored inline copy is
 * small enough to stay. [full] is the stored campaign with its content.
 */
function planContentForEdit(fields, currentData, full) {
  const changed = "requiredProducts" in fields || "customPrompt" in fields;
  const hasInline = "requiredProducts" in currentData || "customPrompt" in currentData;
  const storedProducts = Array.isArray(currentData.requiredProducts) ? currentData.requiredProducts.map(String) : [];
  const storedPrompt = typeof currentData.customPrompt === "string" ? currentData.customPrompt : "";
  const tooLarge = hasInline && bytes(storedProducts) + bytes(storedPrompt) > INLINE_LIMIT_BYTES;
  if (!changed && !tooLarge) return null;
  const products = "requiredProducts" in fields ? fields.requiredProducts :
    (Array.isArray(full.requiredProducts) ? full.requiredProducts.map(String) : []);
  const prompt = "customPrompt" in fields ? fields.customPrompt :
    (typeof full.customPrompt === "string" ? full.customPrompt : "");
  if (bytes(prompt) > PROMPT_LIMIT_BYTES) {
    throw new EditRejected("تعليمات الذكاء الاصطناعي أكبر من الحد المسموح (حوالي 900 كيلوبايت). اختصرها وجرّب تاني.\nلم يتغير أي شيء في الحملة.");
  }
  return planContentWrite({
    products,
    prompt,
    version: int(currentData.contentVersion) + 1,
    previousChunks: int(currentData.contentChunks),
    ts: FieldValue.serverTimestamp(),
  });
}

/**
 * TAG-99 (1A): refuse an edit that makes the campaign doc bigger once it is
 * above BLOCK_BYTES (1,000 KiB, Firestore's limit is 1 MiB), with a clear
 * message instead of the generic write error (TAG-50). An edit that does not
 * grow an already-large doc is allowed, so it can still be trimmed.
 * Same rule as CampaignDocSize in the app.
 */
function assertDocSize(path, current, patch, deleteFields) {
  const next = Object.assign({}, current);
  for (const [k, v] of Object.entries(patch)) next[k] = v;
  for (const k of deleteFields) delete next[k];
  const before = documentBytes(path, current);
  const after = documentBytes(path, next);
  if (after > BLOCK_BYTES && after > before) {
    throw new EditRejected(
      `حجم الحملة بعد التعديل حوالي ${Math.round(after / 1024)} كيلوبايت، وده فوق الحد الآمن ` +
      "(1000 كيلوبايت من حد Firestore 1 ميجا). قلّل المنتجات المختارة في القواعد وجرّب تاني.\n" +
      "لم يتغير أي شيء في الحملة.",
    );
  }
}

const UPDATE_ADMIN =
  "الحملة دي فيها قواعد منتجاتها محفوظة على السيرفر، ونسخة صفحة الإدارة دي قديمة. " +
  "حدّث الصفحة (Ctrl+Shift+R) وافتح الحملة تاني.\nلم يتغير أي شيء في الحملة.";

/**
 * TAG-101: product-set rules in an edit. Returns the rules to store (each
 * product-set rule's summary copied from its meta doc, which the server
 * wrote) and the new productSetRuleIds marker, or null when the edit does
 * not touch promotionalRules. Throws EditRejected for:
 *  * a rule with both shapes (version + inline lists);
 *  * a campaign mixing product-set rules and rules with inline lists (the
 *    pool / ladder grouping would no longer be the same on both sides);
 *  * a rule the stored campaign has as product-set (same id, by its rule or
 *    the marker) that comes back with neither a version nor lists: an old
 *    editor dropped the fields, and the rule would read as "whole company";
 *  * a version whose meta doc is missing, incomplete, of another version, or
 *    whose hash / digest differ from the rule (reads are tx reads).
 */
async function planProductSetRules(db, tx, ref, fields, current) {
  if (!("promotionalRules" in fields)) return null;
  const rules = fields.promotionalRules;
  if (!Array.isArray(rules)) throw bad("قواعد الحملة غير صالحة.");
  const storedRules = Array.isArray(current.promotionalRules) ? current.promotionalRules.filter(Boolean) : [];
  const storedConverted = new Set([
    ...(Array.isArray(current.productSetRuleIds) ? current.productSetRuleIds.map((x) => String(x).trim()) : []),
    ...storedRules.filter(ps.isProductSetRule).map((r) => String(r.id || "").trim()),
  ].filter(Boolean));
  const converted = rules.filter(ps.isProductSetRule);
  for (const rule of rules) {
    if (!plainObject(rule)) throw bad("قواعد الحملة غير صالحة.");
    const id = String(rule.id || "").trim();
    if (ps.isProductSetRule(rule) && ps.hasInlineLists(rule)) {
      throw new EditRejected(`القاعدة «${rule.ruleTitle || id}» فيها المنتجات مرتين (على السيرفر وجوه الحملة). افتح الحملة من جديد.\nلم يتغير أي شيء في الحملة.`);
    }
    if (id && storedConverted.has(id) && !ps.isProductSetRule(rule) && !ps.hasInlineLists(rule)) {
      throw new EditRejected(`القاعدة «${rule.ruleTitle || id}» رجعت من غير منتجاتها المحفوظة على السيرفر، ` +
        "وده كان هيخليها تنطبق على كل منتجات الشركة. حدّث الصفحة وافتح الحملة تاني.\nلم يتغير أي شيء في الحملة.");
    }
  }
  if (converted.length && rules.some((r) => !ps.isProductSetRule(r) && ps.hasInlineLists(r))) {
    throw new EditRejected("كل قواعد الحملة اللي فيها منتجات لازم تتحفظ بنفس الطريقة (على السيرفر). احفظ من آخر نسخة من صفحة الإدارة.\nلم يتغير أي شيء في الحملة.");
  }
  const metas = new Map();
  for (const rule of converted) {
    const v = String(rule.productSetVersion);
    if (!ps.validSetVersion(v)) throw bad("رقم نسخة منتجات القاعدة غير صالح.");
    if (!metas.has(v)) metas.set(v, await ps.readMeta(db, ref.id, v, { tx }));
  }
  const out = rules.map((rule) => {
    if (!ps.isProductSetRule(rule)) return rule;
    let summary;
    try {
      summary = ps.assertMetaMatches(rule, metas.get(String(rule.productSetVersion)));
    } catch (e) {
      if (e instanceof ps.ProductSetUnavailable) {
        throw new EditRejected(`منتجات القاعدة «${rule.ruleTitle || rule.id}» مش محفوظة كاملة على السيرفر (${e.reason}). احفظ تاني.\nلم يتغير أي شيء في الحملة.`);
      }
      throw e;
    }
    const clean = Object.assign({}, rule);
    delete clean.selectedBarcodes;
    delete clean.selectedProductNames;
    delete clean.selectedProductIds;
    for (const key of ps.SUMMARY_KEYS) if (key in summary) clean[key] = summary[key];
    return clean;
  });
  return { rules: out, marker: converted.map((r) => String(r.id).trim()).filter(Boolean).sort() };
}

/**
 * @param {object} db  Firestore (Admin SDK)
 * @param {{auth: object, data: object, rawRequest?: object}} request
 */
async function saveCampaignEditHandler(db, request) {
  assertStaff(request.auth);
  const data = plainObject(request.data) ? request.data : {};
  if (JSON.stringify(data).length > MAX_PAYLOAD_CHARS) throw bad("بيانات التعديل كبيرة جدًا.");
  const eventId = s(data.eventId);
  if (!eventId || eventId.length > 128 || eventId.includes("/")) throw bad("رقم الحملة غير صالح.");
  const fields = cleanFields(data.fields);
  const opened = rows(data.openedPrizes, "أرصدة الحملة");
  const draft = rows(data.draftPrizes, "أرصدة الحملة");
  const openedStockRev = int(data.openedStockRev);
  const saveToken = s(data.saveToken).slice(0, 200);
  const ref = db.collection("events").doc(eventId);

  let wroteStock = false;
  try {
    await db.runTransaction(async (tx) => {
      wroteStock = false;
      const snap = await tx.get(ref);
      if (!snap.exists) throw new EditRejected("الحملة غير موجودة أو تم حذفها، ولم يتم حفظ التعديل.");
      const current = snap.data() || {};
      // TAG-101: an editor that cannot read product-set rules never saves
      // a campaign that has (or gets) them.
      const usesSets = ps.campaignUsesProductSets(current) ||
        (Array.isArray(fields.promotionalRules) && fields.promotionalRules.some(ps.isProductSetRule));
      if (usesSets && !ps.clientSupportsProductSets(data)) throw new EditRejected(UPDATE_ADMIN);
      const productSets = await planProductSetRules(db, tx, ref, fields, current);
      const prizes = mergeAllocationsForEdit({
        opened,
        draft,
        currentRaw: Array.isArray(current.allocatedPrizes) ? current.allocatedPrizes : [],
      });
      if (prizes && int(current.stockRev) !== openedStockRev) throw new EditRejected(STOCK_MOVED);

      // Stored content is read only when one of products / prompt changed
      // and the other has to be rewritten next to it.
      const changedContent = "requiredProducts" in fields || "customPrompt" in fields;
      const both = "requiredProducts" in fields && "customPrompt" in fields;
      const full = changedContent && !both ? await withCampaignContent(db, eventId, current, { tx }) : current;
      const content = planContentForEdit(fields, current, full);

      const patch = Object.assign({}, fields);
      if (productSets) {
        patch.promotionalRules = productSets.rules;
        if (productSets.marker.length) patch.productSetRuleIds = productSets.marker;
        else if ("productSetRuleIds" in current) patch.productSetRuleIds = FieldValue.delete();
      }
      if (prizes) {
        patch.allocatedPrizes = prizes;
        patch.stockRev = FieldValue.increment(1);
        wroteStock = true;
      }
      if (content) {
        Object.assign(patch, content.eventFields);
        for (const key of content.deleteFields) patch[key] = FieldValue.delete();
      }
      assertDocSize(ref.path, current, patch, content ? content.deleteFields : []);
      patch.updatedAt = FieldValue.serverTimestamp();
      patch.updatedBy = request.auth.uid;
      if (saveToken) patch.lastSaveToken = saveToken;
      tx.update(ref, patch);
      if (content) {
        const col = ref.collection("content");
        for (const [id, doc] of Object.entries(content.docs)) tx.set(col.doc(id), doc);
        for (const id of content.deletes) tx.delete(col.doc(id));
      }
    });
  } catch (e) {
    if (e instanceof EditRejected) throw new HttpsError("failed-precondition", e.message);
    if (e instanceof CampaignContentUnavailable) {
      throw new HttpsError("failed-precondition", "تعذر قراءة منتجات الحملة المحفوظة. جرّب تاني بعد شوية.");
    }
    throw e;
  }
  return { ok: true, stockChanged: wroteStock };
}

module.exports = {
  saveCampaignEditHandler,
  mergeAllocationsForEdit,
  matchRows,
  cleanFields,
  planContentForEdit,
  planProductSetRules,
  assertDocSize,
  EditRejected,
  EDITOR_FIELDS,
  STOCK_MOVED,
};
