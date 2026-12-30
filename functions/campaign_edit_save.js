/**
 * TAG-38 (C-02 phase 2): campaign edit save on the server.
 *
 * The admin app used to run the edit as a client transaction. It now sends
 * what the admin changed and the server applies it in one transaction:
 *  * only editor-owned fields are accepted (isActive, portal toggles,
 *    spendLadderMode, stock counters ... can never be written from here);
 *  * stock rows are never written here (TAG-155): branch balances change
 *    from the balances screen only. openedPrizes / draftPrizes are still
 *    accepted from older bundles and ignored;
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
const { isSetBacked, hasInlineLists, setVersionOf, metaDocId, SUBCOLLECTION } = require("./product_set");
const { ALL_COMPANY_EXCEPT, hasBrandFallback, hasProductScope } = require("./product_scope");

const STAFF_ROLES = new Set(["super_admin", "admin"]);
const MAX_PAYLOAD_CHARS = 9000000;
const MAX_ROWS = 5000;
/** CampaignBranding.maxWheelLogos in the app. */
const MAX_WHEEL_LOGOS = 8;
const MAX_LOGO_URL_CHARS = 2000;
/** EventModel.maxAgencyNameLength in the app. */
const MAX_AGENCY_NAME = 80;

/** EventModel.campaignEditorOwnedFields minus allocatedPrizes (merged separately). */
const EDITOR_FIELDS = new Set([
  "eventName", "targetCompany", "companySlug", "companyLogoUrl", "minimumSpend",
  "brandColor", "wheelLogoUrls", "agencyName",
  "requiredProducts", "customPrompt", "welcomeTitle", "welcomeMessage", "termsAndConditions",
  "startDate", "endDate", "gameType", "retailChainId", "retailChainName", "branchIds",
  "branchNames", "isAllBranches", "allowMultipleChances", "multiplierBasis",
  "maxChancesPerReceipt", "promotionalIdea", "aiValidationSummary", "promotionalRules",
  "requireVoucherSerials", "voucherSerialMode", "allowComplementaryReceipts",
  "enableWhatsAppWinnerNotification",
]);
/**
 * TAG-70: the campaign's own agency user is written by setPortalCredentials
 * only. An old admin bundle still sends these on every save: refuse with a
 * reload hint instead of ignoring them (or writing a plaintext password).
 */
const PORTAL_CREDENTIAL_FIELDS = new Set([
  "hasCustomAgencyCredentials", "customAgencyUsername", "customAgencyPassword", "customAgencyCredentialVersion",
]);
const PORTAL_FIELDS_MOVED =
  "بيانات دخول بوابة العمليات الخاصة بالحملة بقت بتتحفظ من «بيانات الدخول» بس، والنسخة اللي فاتحها قديمة. " +
  "حدّث الصفحة (Reload) واحفظ تاني. لم يتغير أي شيء في الحملة.";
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

/** TAG-169: `#RRGGBB`, or empty to go back to the app colour. */
function cleanBrandColor(value) {
  if (value == null || value === "") return "";
  if (typeof value !== "string" || !/^#[0-9a-fA-F]{6}$/.test(value)) {
    throw bad("لون البراند غير صالح. اكتبه بالشكل #RRGGBB.");
  }
  return value.toUpperCase();
}

/** TAG-169: logos under the wheel; an empty list removes them all. */
function cleanWheelLogos(value) {
  if (value == null) return [];
  if (!Array.isArray(value)) throw bad("قائمة لوجوهات العجلة غير صالحة.");
  for (const url of value) {
    if (typeof url !== "string" || url.length > MAX_LOGO_URL_CHARS || !/^https:\/\/[^\s/]+\/\S+$/.test(url)) {
      throw bad("رابط لوجو من لوجوهات العجلة غير صالح.");
    }
  }
  // TAG-174: a repeated logo is dropped, like CampaignBranding.normalizeLogos.
  const logos = [...new Set(value)];
  if (logos.length > MAX_WHEEL_LOGOS) throw bad(`أقصى عدد لوجوهات العجلة ${MAX_WHEEL_LOGOS}.`);
  return logos;
}

/** TAG-323: the agency that runs the campaign; empty = no agency (the field is saved as ""). */
function cleanAgencyName(value) {
  if (value == null) return "";
  const name = typeof value === "string" ? value.replace(/\s+/g, " ").trim() : null;
  if (name === null || [...name].length > MAX_AGENCY_NAME) {
    throw bad(`اسم شركة الدعاية لازم ما يزيدش عن ${MAX_AGENCY_NAME} حرف.`);
  }
  return name;
}

/** Editor fields from the request, dates as Timestamps. Unknown keys are refused. */
function cleanFields(fields) {
  if (fields == null) return {};
  if (!plainObject(fields)) throw bad("بيانات التعديل غير صالحة.");
  const out = {};
  for (const [key, value] of Object.entries(fields)) {
    if (PORTAL_CREDENTIAL_FIELDS.has(key)) throw new HttpsError("failed-precondition", PORTAL_FIELDS_MOVED);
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
    } else if (key === "brandColor") {
      out[key] = cleanBrandColor(value);
    } else if (key === "wheelLogoUrls") {
      out[key] = cleanWheelLogos(value);
    } else if (key === "agencyName") {
      out[key] = cleanAgencyName(value);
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
 * TAG-101: a rule's products live in exactly one place. A set-backed rule
 * (productSetVersion) must carry no inline lists, and once one rule of a
 * campaign is set-backed no other rule may keep inline lists (pool grouping
 * compares the summary hash, never a hash with a list). The version must be
 * complete (its meta doc exists). Returns the versions to check.
 */
function productSetVersionsOf(rules) {
  if (!Array.isArray(rules)) return [];
  const backed = rules.filter((r) => plainObject(r) && isSetBacked(r));
  if (!backed.length) {
    if (rules.some((r) => plainObject(r) && typeof r.productSetVersion === "string" && r.productSetVersion)) {
      throw new EditRejected("رقم نسخة منتجات القاعدة غير صالح. لم يتغير أي شيء في الحملة.");
    }
    return [];
  }
  if (backed.some(hasInlineLists)) {
    throw new EditRejected("قاعدة فيها منتجات في مكانين (جوه الحملة وفي مجموعة المنتجات). لم يتغير أي شيء في الحملة.");
  }
  if (rules.some((r) => plainObject(r) && !isSetBacked(r) && hasInlineLists(r))) {
    throw new EditRejected("كل قواعد الحملة اللي فيها منتجات لازم تتحفظ بنفس الطريقة. لم يتغير أي شيء في الحملة.");
  }
  return [...new Set(backed.map(setVersionOf))];
}

const SCOPE_UNCHANGED = "لم يتغير أي شيء في الحملة.";

/**
 * TAG-128: checks the rules' productScope ("every company product except
 * rule X") before the write. [cleared] lists the rule ids whose scope the
 * admin removed on purpose (only the new editor sends it): an old editor that
 * does not know the field would drop it silently, so that edit is refused.
 * Mirrors CampaignEditSave.productScopeProblem in the app.
 */
function assertProductScopes({ rules, currentRules, spendLadderMode, cleared }) {
  if (!Array.isArray(rules)) return;
  const list = rules.filter(plainObject);
  const byId = new Map(list.map((r) => [s(r.id).trim(), r]));
  const scoped = list.filter(hasProductScope);
  if (scoped.length && spendLadderMode === "consuming") {
    throw new EditRejected(`قاعدة «كل منتجات الشركة ما عدا» مش متاحة في حملة الشرائح المتتالية لسه. ${SCOPE_UNCHANGED}`);
  }
  for (const rule of scoped) {
    const scope = rule.productScope;
    const title = s(rule.ruleTitle).trim() || s(rule.id);
    if (scope.type !== ALL_COMPANY_EXCEPT) {
      throw new EditRejected(`نوع نطاق المنتجات في القاعدة «${title}» غير معروف. ${SCOPE_UNCHANGED}`);
    }
    const ids = (Array.isArray(scope.excludeRuleIds) ? scope.excludeRuleIds : []).map((v) => s(v).trim()).filter(Boolean);
    const words = (Array.isArray(scope.brandWords) ? scope.brandWords : []).map((v) => s(v).trim()).filter(Boolean);
    if (!ids.length) throw new EditRejected(`القاعدة «${title}» لازم تحدد العرض اللي أصنافه مستثناة. ${SCOPE_UNCHANGED}`);
    if (!words.length) throw new EditRejected(`القاعدة «${title}» لازم يبقى فيها كلمات ماركات الشركة. ${SCOPE_UNCHANGED}`);
    for (const id of ids) {
      const other = byId.get(id);
      if (!other) throw new EditRejected(`القاعدة «${title}» بتستثني قاعدة مش موجودة (${id}). ${SCOPE_UNCHANGED}`);
      if (other === rule || id === s(rule.id).trim()) {
        throw new EditRejected(`القاعدة «${title}» مينفعش تستثني نفسها. ${SCOPE_UNCHANGED}`);
      }
      if (hasProductScope(other)) {
        throw new EditRejected(`القاعدة «${title}» بتستثني قاعدة هي كمان «كل منتجات الشركة ما عدا». ${SCOPE_UNCHANGED}`);
      }
    }
  }
  const clearedIds = new Set((Array.isArray(cleared) ? cleared : []).map((v) => s(v).trim()));
  for (const old of (Array.isArray(currentRules) ? currentRules : []).filter(plainObject)) {
    if (!hasProductScope(old)) continue;
    const id = s(old.id).trim();
    const next = byId.get(id);
    if (next && !hasProductScope(next) && !clearedIds.has(id)) {
      throw new EditRejected(
        "الصفحة دي نسخة قديمة ومش بتعرف نطاق «كل منتجات الشركة ما عدا» في القواعد. " +
        `حدّث الصفحة (Reload) وعدّل تاني. ${SCOPE_UNCHANGED}`,
      );
    }
  }
}

/**
 * TAG-159: checks the rules' brandFallback ("company products by brand when
 * the barcode and the name did not match") before the write: a non-combo
 * by_spend rule, brand words required, not in a consuming campaign. An old
 * editor that does not know the field would drop it silently, so dropping it
 * needs the rule id in [cleared]. Mirrors CampaignEditSave.brandFallbackProblem.
 */
/** The rule names products: inline barcodes/names or a product set. */
function ruleListsItems(rule) {
  const any = (v) => Array.isArray(v) && v.some((x) => s(x).trim());
  return isSetBacked(rule) || any(rule.selectedBarcodes) || any(rule.selectedProductNames);
}

function assertBrandFallbacks({ rules, currentRules, spendLadderMode, cleared }) {
  if (!Array.isArray(rules)) return;
  const list = rules.filter(plainObject);
  const byId = new Map(list.map((r) => [s(r.id).trim(), r]));
  const withFallback = list.filter(hasBrandFallback);
  if (withFallback.length && spendLadderMode === "consuming") {
    throw new EditRejected(`احتساب منتجات الشركة بالبراند مش متاح في حملة الشرائح المتتالية لسه. ${SCOPE_UNCHANGED}`);
  }
  for (const rule of withFallback) {
    const title = s(rule.ruleTitle).trim() || s(rule.id);
    if (rule.conditionType !== "by_spend") {
      throw new EditRejected(`احتساب المنتجات بالبراند في القاعدة «${title}» لقواعد الإنفاق بس. ${SCOPE_UNCHANGED}`);
    }
    if (hasProductScope(rule)) {
      throw new EditRejected(`القاعدة «${title}» مينفعش يبقى فيها «ما عدا» واحتساب بالبراند مع بعض. ${SCOPE_UNCHANGED}`);
    }
    // The brand is the third step after the rule's own items: no items, no fallback.
    if (!ruleListsItems(rule)) {
      throw new EditRejected(`القاعدة «${title}» لازم يبقى فيها أصناف (باركود أو اسم) قبل الاحتساب بالبراند. ${SCOPE_UNCHANGED}`);
    }
    const words = (Array.isArray(rule.brandFallback.brandWords) ? rule.brandFallback.brandWords : [])
      .map((v) => s(v).trim()).filter(Boolean);
    if (!words.length) throw new EditRejected(`القاعدة «${title}» لازم يبقى فيها كلمات ماركات الشركة. ${SCOPE_UNCHANGED}`);
  }
  const clearedIds = new Set((Array.isArray(cleared) ? cleared : []).map((v) => s(v).trim()));
  for (const old of (Array.isArray(currentRules) ? currentRules : []).filter(plainObject)) {
    if (!hasBrandFallback(old)) continue;
    const id = s(old.id).trim();
    const next = byId.get(id);
    if (next && !hasBrandFallback(next) && !clearedIds.has(id)) {
      throw new EditRejected(
        "الصفحة دي نسخة قديمة ومش بتعرف «احتساب منتجات الشركة بالبراند» في القواعد. " +
        `حدّث الصفحة (Reload) وعدّل تاني. ${SCOPE_UNCHANGED}`,
      );
    }
  }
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
  // Still validated (an old bundle sends them), never written (TAG-155).
  rows(data.openedPrizes, "أرصدة الحملة");
  rows(data.draftPrizes, "أرصدة الحملة");
  const saveToken = s(data.saveToken).slice(0, 200);
  const ref = db.collection("events").doc(eventId);

  let wroteStock = false;
  try {
    await db.runTransaction(async (tx) => {
      wroteStock = false;
      const snap = await tx.get(ref);
      if (!snap.exists) throw new EditRejected("الحملة غير موجودة أو تم حذفها، ولم يتم حفظ التعديل.");
      const current = snap.data() || {};
      // TAG-155: a campaign edit never writes stock. Branch balances change
      // from the balances screen only (updateBranchAllocations), so the rows
      // an editor sends are ignored. Before this, an editor that lost the
      // branch rows (branch step on "all branches", a stale page or draft)
      // replaced them with a general row or dropped them, and rows it re-added
      // started full. mergeAllocationsForEdit stays for the parity fixtures.
      const prizes = null;

      // Stored content is read only when one of products / prompt changed
      // and the other has to be rewritten next to it.
      const changedContent = "requiredProducts" in fields || "customPrompt" in fields;
      const both = "requiredProducts" in fields && "customPrompt" in fields;
      const full = changedContent && !both ? await withCampaignContent(db, eventId, current, { tx }) : current;
      const content = planContentForEdit(fields, current, full);

      if ("promotionalRules" in fields) {
        assertProductScopes({
          rules: fields.promotionalRules,
          currentRules: current.promotionalRules,
          spendLadderMode: current.spendLadderMode,
          cleared: data.productScopeCleared,
        });
        assertBrandFallbacks({
          rules: fields.promotionalRules,
          currentRules: current.promotionalRules,
          spendLadderMode: current.spendLadderMode,
          cleared: data.brandFallbackCleared,
        });
      }

      for (const version of productSetVersionsOf(fields.promotionalRules)) {
        const meta = await tx.get(ref.collection(SUBCOLLECTION).doc(metaDocId(version)));
        if (!meta.exists || !(meta.data() || {}).complete) {
          throw new EditRejected("منتجات القاعدة لسه ما اتحفظتش بالكامل. جرّب الحفظ تاني. لم يتغير أي شيء في الحملة.");
        }
      }

      const patch = Object.assign({}, fields);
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
  assertProductScopes,
  assertBrandFallbacks,
  mergeAllocationsForEdit,
  matchRows,
  cleanFields,
  planContentForEdit,
  assertDocSize,
  productSetVersionsOf,
  EditRejected,
  EDITOR_FIELDS,
  PORTAL_CREDENTIAL_FIELDS,
  PORTAL_FIELDS_MOVED,
  STOCK_MOVED,
};
