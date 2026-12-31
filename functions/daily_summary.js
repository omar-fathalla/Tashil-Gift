/**
 * TAG-263: one ready summary per campaign, branch and day, so the brand portal
 * does not download every receipt to add it up.
 *
 * `daily_campaign_branch_sales/{v2_...}` holds the totals the portal reads.
 * `daily_summary_receipts/{receiptId}` (server only) holds what one receipt
 * has already added. [applyReceipt] is the only writer of both: it takes the
 * receipt's old part out and puts the current one in, so the same event twice,
 * events out of order, a delete, a branch change or a recount all end in the
 * same totals. It never writes a receipt, a campaign or stock.
 *
 * What counts, for every screen:
 *  - accepted: [isValidInvoice], the portal's own rule;
 *  - sales: target_company_total, else total_value (0 stays 0);
 *  - dayType "receipt": the printed date, else the upload day; "upload": the
 *    upload day. Cairo time. Neither known: "nodate", never today;
 *  - dayType "shopper" (TAG-377): who bought at that branch on the printed day,
 *    for the count of different customers. Codes only, never a phone number;
 *    complete only when the campaign's state document says rev >= 2;
 *  - branch: as PortalBranchIndex.branchOf (portal_branch_filter.dart). Not
 *    certain: its own document ("unknown"), never a guess.
 * The gift and branch rules are the Dart ones: test/fixtures/daily_summary_cases.json.
 */
const crypto = require("node:crypto");
const { toMillis, cairoDayKey, westernDigits } = require("./campaign_eligibility");

const SUMMARIES = "daily_campaign_branch_sales";
const PARTS = "daily_summary_receipts";
const RECEIPTS = "receipts_transactions";
const SETTINGS = "system_settings/daily_summary";
const SCHEMA = 2;
/** Raise it when [contribution] changes: the daily check then counts every receipt again. */
const REV = 2;
const SWITCH_TTL_MS = 30000;
const PAGE = 500;
const POOL = 10;

// Never a whole receipt: an old one can hold its photo (TAG-215).
const RECEIPT_FIELDS = [
  "campaignId",
  "status", "is_valid", "isValid", "is_fraud", "unfulfilled_conditions",
  "target_company_total", "total_value", "extracted_products", "analysis_duration_seconds",
  "receipt_date", "receiptDate", "dateStr", "timestamp", "claimed_at", "created_at", "date",
  "branch_id", "branchId", "receipt_number", "receiptNumber",
  "canonical_branch", "branch_detected", "branch_name", "branchName", "branch",
  "store_chain_detected", "retail_chain", "retail_chain_name",
  "claimed_gifts", "linkedGifts", "linked_gifts", "prizes_won", "prize_won", "prizeName", "gift_name",
  "voucher_value", "voucherValue",
  ...["customerPhone", "customer_phone", "userPhone", "phoneNumber", "phone_number"],
  "customer_removed_at", "customer_code",
];
const EVENT_FIELDS = [
  "companySlug", "eventName", "branchIds", "branchNames", "isAllBranches", "retailChainId", "allocatedPrizes",
];

const s = (v) => String(v ?? "").trim();
const first = (data, keys) => {
  for (const k of keys) {
    const v = s(data[k]);
    if (v) return v;
  }
  return "";
};
const number = (map, keys) => {
  for (const k of keys) if (typeof map[k] === "number" && Number.isFinite(map[k])) return map[k];
  return null;
};
const list = (v) => (Array.isArray(v) ? v : []);
const maps = (v) => list(v).filter((x) => x && typeof x === "object" && !Array.isArray(x));
const round = (n) => Math.round(n * 100) / 100;

// ---------------------------------------------------------------- the receipt

function isValidInvoice(d) {
  const open = list(d.unfulfilled_conditions).length > 0;
  if (d.is_valid === true || d.status === "accepted" || d.isValid === true) return true;
  const refused = d.is_valid === false || d.isValid === false || d.is_fraud === true ||
    ["rejected", "fraud", "deleted"].includes(d.status);
  return !refused && !open;
}

function salesOf(d) {
  const v = d.target_company_total ?? d.total_value;
  return typeof v === "number" && Number.isFinite(v) ? v : 0;
}

const isoDay = (y, m, d) => {
  const real = new Date(Date.UTC(y, m - 1, d));
  if (y < 2000 || y > 2100 || real.getUTCMonth() !== m - 1 || real.getUTCDate() !== d) return "";
  return real.toISOString().slice(0, 10);
};

function uploadDay(d) {
  for (const raw of [d.timestamp, d.claimed_at, d.created_at, d.date]) {
    if (raw == null || raw === "") continue;
    const ms = typeof raw === "string" ? Date.parse(raw) : toMillis(raw);
    if (!Number.isFinite(ms) || ms == null) continue;
    const k = cairoDayKey(ms);
    return isoDay(Math.floor(k / 10000), Math.floor((k % 10000) / 100), k % 100) || "nodate";
  }
  return "nodate";
}

function receiptDay(d) {
  const raw = westernDigits(first(d, ["receipt_date", "receiptDate", "dateStr"]));
  let m = /^(\d{4})[-/](\d{1,2})[-/](\d{1,2})(?!\d)/.exec(raw);
  if (m) return isoDay(+m[1], +m[2], +m[3]) || uploadDay(d);
  m = /^(\d{1,2})[-/](\d{1,2})[-/](\d{4})(?!\d)/.exec(raw);
  return (m && isoDay(+m[3], +m[2], +m[1])) || uploadDay(d);
}

// VoucherText (voucher_text.dart).
const VOUCHER_VALUES = [
  /(?:فئة|بقيمة|قيمة|بمبلغ|قسيمة|فواتشر|فاوتشر|فوتشر|كوبون|كارت)\s*(\d+(?:\.\d+)?)/,
  /(\d+(?:\.\d+)?)\s*(?:ج\.?م|جنيه|ج|egp|le|pound)/i,
];
const SIZE_UNITS = ["مل", "ml", "جم", "gm", "g", "kg", "كجم", "كيلو", "لتر", "liter", "l", "سم", "cm", "حبة", "قطعة", "pcs"];

function voucherValueIn(name) {
  const text = westernDigits(name).replace(/[٫،]/g, ".").toLowerCase();
  const value = (x) => {
    const v = Number(x);
    return x && v > 0 && v <= 50000 ? v : 0;
  };
  for (const p of VOUCHER_VALUES) {
    const m = p.exec(text);
    const v = m && value(m[1]);
    if (v) return v;
  }
  for (const m of text.matchAll(/(\d+(?:\.\d+)?)\s*([a-zA-Z\u0600-\u06FF]*)/g)) {
    if (SIZE_UNITS.some((u) => m[2].startsWith(u))) continue;
    const v = value(m[1]);
    if (v) return v;
  }
  return 0;
}

const VOUCHER_WORDS = ["فواتشر", "فاوتشر", "فوتشر", "voucher", "قسيمة", "كوبون", "coupon", "مشتريات", "shopping"];
const isVoucherText = (text) => VOUCHER_WORDS.some((w) => text.toLowerCase().includes(w));

/** The gifts of an accepted receipt, as DailySalesAggregationService counts them. */
function giftsOf(d) {
  const read = (g, fallback) => {
    const name = first(g, ["giftName", "gift_name", "name"]);
    const giftId = first(g, ["giftId", "gift_id"]);
    const key = giftId || name || fallback;
    const count = Math.trunc(number(g, ["quantity", "count"]) ?? 1);
    const label = name || key;
    const voucher = g.isVoucher === true || g.is_voucher === true ||
      first(g, ["giftType", "gift_type"]).toLowerCase() === "voucher" || isVoucherText(label);
    const saved = number(g, ["unitValue", "unit_value"]) || 0;
    return { key, giftId, name: label, type: voucher ? "voucher" : "gift", unitValue: saved > 0 ? saved : voucherValueIn(label), count };
  };
  const won = (name) => {
    if (!name || ["null", "لم يفز", "لا توجد هدية"].includes(name)) return null;
    const unitValue = voucherValueIn(name);
    return { key: name, giftId: "", name, type: isVoucherText(name) ? "voucher" : "gift", unitValue, count: 1, totalValue: unitValue };
  };

  let gifts = maps(d.claimed_gifts).map((g) => {
    const gift = read(g, "gift");
    const total = g.totalValue ?? g.total_value;
    return { ...gift, totalValue: typeof total === "number" && total > 0 ? total : gift.count * gift.unitValue };
  });
  if (!gifts.length) {
    gifts = maps(d.linkedGifts ?? d.linked_gifts)
      .filter((g) => first(g, ["giftName", "gift_name", "name"]))
      .map((g) => read(g, ""))
      .filter((g) => g.count > 0)
      .map((g) => ({ ...g, totalValue: g.count * g.unitValue }));
  }
  if (!gifts.length) gifts = list(d.prizes_won).map((p) => won(s(p))).filter(Boolean);
  if (!gifts.length) gifts = [won(s(d.prize_won ?? d.prizeName ?? d.gift_name))].filter(Boolean);

  const alone = d.voucher_value ?? d.voucherValue;
  const vouchers = gifts.reduce((n, g) => n + (g.type === "voucher" ? g.totalValue : 0), 0);
  if (typeof alone === "number" && alone > 0 && !vouchers) {
    const name = `فواتشر ${Math.trunc(alone)} جنيه`;
    gifts.push({ key: name, giftId: "", name, type: "voucher", unitValue: alone, count: 1, totalValue: alone });
  }
  return gifts;
}

// ----------------------------------------------------------------- the branch

const CHAIN_PHRASES = [
  "اسواق فتح الله للجمله", "اسواق فتح الله", "فتح الله للجمله", "فتح الله", "جمله ماركت", "بيت الجمله",
  "خير زمان", "هايبر وان", "سوبر ماركت", "fatha..a", "fathalla",
];
const CHAIN_WORDS = new Set([
  "اسواق", "سوق", "فتح", "الله", "للجمله", "كارفور", "سبينس", "زهران", "كازيون", "بيم", "هايبر", "سوبر",
  "ماركت", "سلسله", "فرع", "مفرع", "fathalla", "fatha", "gomla", "carrefour", "spinneys", "store", "branch", "pos",
]);

/** CompanyGiftsService.normalizeBranchToken. */
function branchToken(raw) {
  let t = String(raw).toLowerCase()
    .replace(/[\u064B-\u065F\u0670\u0640]/g, "")
    .replace(/[أإآ]/g, "ا").replace(/ة/g, "ه").replace(/ى/g, "ي").replace(/ؤ/g, "و").replace(/ئ/g, "ي")
    .replace(/\s*\([^)]*\)|\s*\[[^\]]*\]/g, " ");
  for (const p of CHAIN_PHRASES) t = t.split(p).join(" ");
  return t.replace(/[^\w\s\u0600-\u06FF]/g, " ").split(/\s+/).filter((w) => w && !CHAIN_WORDS.has(w)).join(" ");
}

function sameName(a, b) {
  const x = s(a).toLowerCase(), y = s(b).toLowerCase();
  if (!x || !y) return false;
  if (x === y) return true;
  const c = branchToken(a);
  return !!c && c === branchToken(b);
}

const only = (options, test) => {
  const hits = options.filter(test);
  return hits.length === 1 ? hits[0] : null;
};

function addOption(options, rawId, rawName) {
  const id = s(rawId), name = s(rawName);
  if (!id && !name) return;
  if (id && options.some((o) => o.id.toLowerCase() === id.toLowerCase())) return;
  if (!name) {
    options.push({ id, name: id });
    return;
  }
  const same = options.filter((o) => sameName(o.name, name));
  if (!id) {
    if (!same.length) options.push({ id: "", name });
    return;
  }
  const noId = same.filter((o) => !o.id);
  if (noId.length === 1) noId[0].id = id;
  else options.push({ id, name });
}

// EventModel._deduplicateStrings.
const dedupe = (v) => [...new Set(list(v).map(s).filter(Boolean))];
const usesWholeChain = (ev) => (ev.isAllBranches ?? true) === true || !dedupe(ev.branchNames).length;

/**
 * The branches of campaign [ev]. [chain] is the chain's branches ({id, name})
 * for a campaign that runs in all of them, or null when they are not known.
 */
function branchOptions(ev, chain = null) {
  const options = [];
  const ids = dedupe(ev.branchIds);
  dedupe(ev.branchNames).forEach((name, i) => addOption(options, ids[i] ?? "", name));
  const whole = usesWholeChain(ev);
  if (whole) for (const b of chain || []) addOption(options, b.id, b.name);
  for (const p of maps(ev.allocatedPrizes)) addOption(options, p.branchId, p.branchName);
  return { options, open: whole && !chain };
}

/** StoreCodeBranchResolver.campaignBranchIndex. */
function byStoreCode(receiptNumber, options) {
  const segs = westernDigits(receiptNumber).trim().split(/[/\-\\\s]+/).filter(Boolean);
  if (segs.length < 3 || !/^\d{6,8}$/.test(segs[segs.length - 1])) return null;
  const code = segs[segs.length - 2];
  if (!/^\d{1,6}$/.test(code)) return null;
  return only(options, ({ id }) => {
    const tail = westernDigits(id.slice(id.lastIndexOf("_") + 1));
    return id === code || id.endsWith(`_${code}`) || (/(\d+)$/.exec(tail) || [])[1] === code;
  });
}

const evidenceOf = (d) => ({
  id: first(d, ["branch_id", "branchId"]),
  number: first(d, ["receipt_number", "receiptNumber"]),
  name: first(d, ["canonical_branch", "branch_detected", "branch_name", "branchName", "branch"]),
});

/** PortalBranchIndex._resolve: {id, name}, or null when it is not certain. */
function resolveBranch({ options, open }, { id, number: receiptNumber, name }) {
  const byName = (n) => (n ? only(options, (o) => sameName(o.name, n)) : null);
  if (id) {
    const hit = only(options, (o) => o.id.toLowerCase() === id.toLowerCase()) || byName(id);
    if (hit) return hit;
    if (open) return { id, name: name || id };
    const named = byName(name);
    return named && !named.id ? named : null;
  }
  const hit = byStoreCode(receiptNumber, options) || byName(name);
  if (hit) return hit;
  return open && name && !options.some((o) => sameName(o.name, name)) ? { id: "", name } : null;
}

const branchKeyOf = (branch) => {
  if (!branch) return "unknown";
  if (branch.id) return encodeURIComponent(branch.id.toLowerCase());
  return `n-${crypto.createHash("sha1").update(branchToken(branch.name) || branch.name).digest("hex").slice(0, 12)}`;
};

/** Changes only when the campaign's branches change, not with its stock. */
function branchSignature(ev) {
  if (!ev) return "";
  const { options } = branchOptions(ev);
  const rows = options.map((o) => `${o.id}~${o.name}`).sort();
  return JSON.stringify([s(ev.companySlug).toLowerCase(), usesWholeChain(ev), s(ev.retailChainId), rows]);
}

// ----------------------------------------------------------- what one receipt adds

const ID_PREFIX = { receipt: "v2", upload: "v2u", shopper: "v2s" };
const summaryId = (dayType, campaignId, branchKey, day) => `${ID_PREFIX[dayType]}_${campaignId}_${branchKey}_${day}`;

/** A code for the customer inside one campaign, or "" with no phone. The phone cannot be found from it without [key]. */
function shopperOf(d, campaignId, key) {
  // TAG-366: the phone is gone, a code that belongs to nobody stays for the count.
  if (d.customer_removed_at) return s(d.customer_code).slice(0, 12);
  const phone = s(d.customerPhone ?? d.customer_phone ?? d.userPhone ?? d.phoneNumber ?? d.phone_number);
  if (!key || !phone || phone === "null") return "";
  return crypto.createHmac("sha256", key).update(`${campaignId}|${phone}`).digest("hex").slice(0, 12);
}

/** Everything one receipt adds to the summary (pure). [campaign] = {id, companySlug, options, open, shopperKey}. */
function contribution(d, campaign) {
  const evidence = evidenceOf(d);
  const branch = resolveBranch(campaign, evidence);
  const accepted = isValidInvoice(d);
  const seconds = round(Math.max(0, number(d, ["analysis_duration_seconds"]) || 0));
  const part = { accepted, sales: 0, units: 0, seconds, chain: "", shopper: "", gifts: [], products: [] };
  if (accepted) {
    part.shopper = shopperOf(d, campaign.id, campaign.shopperKey);
    part.sales = round(salesOf(d));
    part.chain = first(d, ["store_chain_detected", "retail_chain", "retail_chain_name"]);
    part.gifts = giftsOf(d).map((g) => ({ ...g, totalValue: round(g.totalValue) }));
    for (const p of maps(d.extracted_products)) {
      const quantity = typeof p.quantity === "number" ? Math.trunc(p.quantity) : 1;
      part.units += quantity;
      const name = s(p.name ?? p.product_name ?? p.item_name);
      if (!name) continue;
      const price = p.price ?? p.unit_price;
      part.products.push({
        name, barcode: s(p.barcode), isTarget: p.isTargetCompany === true, quantity,
        totalSales: round((typeof price === "number" ? price : 0) * quantity),
      });
    }
  }
  return {
    rev: REV,
    campaignId: campaign.id,
    companySlug: campaign.companySlug,
    evidence,
    branchKey: branchKeyOf(branch),
    branchId: branch ? branch.id : "",
    branchName: branch ? branch.name : "",
    receiptDay: receiptDay(d),
    uploadDay: uploadDay(d),
    part,
  };
}

/** The summary documents a contribution belongs to: {id: header}. */
function targetsOf(c) {
  const out = {};
  const days = [["receipt", c.receiptDay], ["upload", c.uploadDay]];
  if (c.part.shopper) days.push(["shopper", c.receiptDay]);
  for (const [dayType, dateStr] of days) {
    out[summaryId(dayType, c.campaignId, c.branchKey, dateStr)] = {
      schema: SCHEMA, dayType, dateStr, campaignId: c.campaignId, companySlug: c.companySlug,
      branchKey: c.branchKey, branchId: c.branchId, branchName: c.branchName,
    };
  }
  return out;
}

const COUNTS = [
  "receiptsCount", "invoicesCount", "rejectedCount", "totalSalesAmount", "totalUnits", "totalGiftsCount",
  "totalVouchersValue", "acceptedDurationSum", "acceptedDurationCount", "rejectedDurationSum", "rejectedDurationCount",
];

/** Adds (sign 1) or takes out (sign -1) rows of a list; a row nobody is on any more goes. */
function mergeRows(rows, added, sign, keyOf, sums) {
  const byKey = new Map(list(rows).map((r) => [keyOf(r), { ...r }]));
  for (const a of added) {
    const k = keyOf(a);
    const row = byKey.get(k) || { ...a, ...Object.fromEntries(sums.map((f) => [f, 0])), rows: 0 };
    for (const f of sums) row[f] = round(row[f] + sign * a[f]);
    row.rows += sign;
    if (row.rows === 0) byKey.delete(k);
    else byKey.set(k, row);
  }
  return [...byKey.entries()].sort((a, b) => (a[0] < b[0] ? -1 : 1)).map(([, r]) => r);
}

const giftRow = (g) => JSON.stringify([g.key, g.giftId, g.name, g.type, g.unitValue]);
const productRow = (p) => JSON.stringify([p.name, p.barcode, p.isTarget]);
const chainRow = (c) => c.name;

/** [doc] with one receipt's [part] added or taken out (pure). */
function addPart(doc, part, sign, dayType) {
  if (dayType === "shopper") {
    const shoppers = { ...doc.shoppers };
    const times = (shoppers[part.shopper] || 0) + sign;
    if (times === 0) delete shoppers[part.shopper];
    else shoppers[part.shopper] = times;
    return { receiptsCount: (doc.receiptsCount || 0) + sign, shoppers };
  }
  const out = { ...doc };
  for (const f of COUNTS) out[f] = out[f] || 0;
  const add = (f, n) => { out[f] = round(out[f] + sign * n); };
  add("receiptsCount", 1);
  const side = part.accepted ? "accepted" : "rejected";
  if (part.seconds) {
    add(`${side}DurationSum`, part.seconds);
    add(`${side}DurationCount`, 1);
  }
  if (part.accepted) {
    add("invoicesCount", 1);
    add("totalSalesAmount", part.sales);
    add("totalUnits", part.units);
    for (const g of part.gifts) {
      add("totalGiftsCount", g.count);
      if (g.type === "voucher") add("totalVouchersValue", g.totalValue);
    }
  } else {
    add("rejectedCount", 1);
  }
  // The upload-day documents stay small: the page that reads them shows no lists.
  if (dayType === "receipt") {
    out.gifts = mergeRows(out.gifts, part.gifts, sign, giftRow, ["count", "totalValue"]);
    out.products = mergeRows(out.products, part.products, sign, productRow, ["quantity", "totalSales"]);
    out.chains = mergeRows(out.chains, part.chain ? [{ name: part.chain, invoicesCount: 1, totalSalesAmount: part.sales }] : [],
      sign, chainRow, ["invoicesCount", "totalSalesAmount"]);
  }
  return out;
}

// ------------------------------------------------------------------- Firestore

/** One order for the times of a receipt's versions, down to the microsecond. */
const versionOf = (ts) => `${String(ts.seconds).padStart(12, "0")}.${String(ts.nanoseconds).padStart(9, "0")}`;

/** The branch names as the campaign editor writes them (company_manager_portal_screen.dart). */
async function chainBranches(db, retailChainId) {
  const ids = s(retailChainId).split(/[,،]/).map(s).filter(Boolean).slice(0, 30);
  if (!ids.length) return null;
  const snap = await db.collection("branches").where("retailChainId", "in", ids).select("branchName", "city").get();
  return snap.docs.map((d) => ({ id: d.id, name: s(d.data().branchName), city: s(d.data().city) }))
    .filter((b) => b.name)
    .map(({ id, name, city }) => ({ id, name: city && !name.includes(city) && !name.includes("(") ? `${name} (${city})` : name }));
}

const shopperKeys = new WeakMap();
/**
 * The secret behind the customer codes, kept where only the server reads.
 * Made once, on the first write; a comparison ([create] false) never makes it.
 */
async function shopperKey(db, create) {
  if (shopperKeys.has(db)) return shopperKeys.get(db);
  const ref = db.collection(PARTS).doc("_shopper_key");
  let snap = await ref.get();
  if (!snap.exists) {
    if (!create) return "";
    // Two servers at once: the first one's key stays.
    await ref.create({ key: crypto.randomBytes(32).toString("hex") }).catch(() => {});
    snap = await ref.get();
  }
  const { key } = snap.data();
  shopperKeys.set(db, key);
  return key;
}

/** The campaign as [contribution] needs it, or null when it does not exist. */
async function loadCampaign(db, campaignId, { create = true } = {}) {
  if (!campaignId || campaignId.includes("/")) return null;
  const [[snap], key] = await Promise.all([
    db.getAll(db.collection("events").doc(campaignId), { fieldMask: EVENT_FIELDS }),
    shopperKey(db, create),
  ]);
  if (!snap.exists) return null;
  const ev = snap.data();
  const chain = usesWholeChain(ev) ? await chainBranches(db, ev.retailChainId) : null;
  return { id: campaignId, companySlug: s(ev.companySlug).toLowerCase(), shopperKey: key, ...branchOptions(ev, chain) };
}

// Only this field: the screens, the backfill and the comparison all ask by it.
const campaignIdOf = (d) => s(d.campaignId);
const sameContribution = (a, b) => {
  const bare = ({ version, ...rest }) => JSON.stringify(rest, Object.keys(flatKeys(rest)).sort());
  return bare(a) === bare(b);
};
function flatKeys(v, out = {}) {
  if (Array.isArray(v)) v.forEach((x) => flatKeys(x, out));
  else if (v && typeof v === "object") for (const k of Object.keys(v)) { out[k] = 1; flatKeys(v[k], out); }
  return out;
}

const turns = new WeakMap();
/**
 * Runs [work] after the works of the same [key] started before it in this
 * process. Receipts of one branch write one document: many transactions at
 * once on it wait for each other's locks until they time out.
 */
function inTurn(db, key, work) {
  if (!turns.has(db)) turns.set(db, new Map());
  const last = turns.get(db);
  const mine = (last.get(key) || Promise.resolve()).then(work);
  const settled = mine.catch(() => {}).then(() => {
    if (last.get(key) === settled) last.delete(key);
  });
  last.set(key, settled);
  return mine;
}

/**
 * Brings the summary up to date with receipt [receiptId] as it is now.
 *
 * The receipt is read before the transaction, not in it: a lock on it could
 * hold up the claim that is paying the customer. `version` keeps the order
 * instead: a reading older than the one already counted changes nothing.
 * Pass [campaign] (from [loadCampaign]) to skip reading it for every receipt.
 */
async function applyReceipt(db, receiptId, { campaign } = {}) {
  const [snap] = await db.getAll(db.collection(RECEIPTS).doc(receiptId), { fieldMask: RECEIPT_FIELDS });
  const version = versionOf(snap.exists ? snap.updateTime : snap.readTime);
  const data = snap.exists ? snap.data() : null;
  const campaignId = data ? campaignIdOf(data) : "";
  const home = campaign && campaign.id === campaignId ? campaign : await loadCampaign(db, campaignId);
  const next = data && home && home.companySlug ? contribution(data, home) : null;

  return inTurn(db, `${campaignId}|${next ? next.branchKey : ""}`, () => db.runTransaction(async (tx) => {
    const partRef = db.collection(PARTS).doc(receiptId);
    const saved = await tx.get(partRef);
    const old = saved.exists ? saved.data() : null;
    if (old && old.version > version) return "newer";
    const prev = old && !old.gone ? old : null;
    if (next && prev && sameContribution(prev, next)) {
      if (prev.version !== version) tx.update(partRef, { version });
      return "same";
    }
    if (!next && !prev && old) return "same";

    const before = prev ? targetsOf(prev) : {};
    const after = next ? targetsOf(next) : {};
    const ids = [...new Set([...Object.keys(before), ...Object.keys(after)])];
    const refs = ids.map((id) => db.collection(SUMMARIES).doc(id));
    const docs = refs.length ? await tx.getAll(...refs) : [];
    ids.forEach((id, i) => {
      const header = after[id] || before[id];
      let doc = docs[i].exists ? docs[i].data() : {};
      if (before[id]) doc = addPart(doc, prev.part, -1, header.dayType);
      if (after[id]) doc = addPart(doc, next.part, 1, header.dayType);
      if (doc.receiptsCount > 0) tx.set(refs[i], { ...doc, ...header, updatedAt: new Date() });
      else tx.delete(refs[i]);
    });
    // A receipt that is gone leaves its time, so a late older reading cannot bring it back.
    tx.set(partRef, next ? { ...next, version } : { gone: true, version, campaignId: prev ? prev.campaignId : campaignId });
    return next ? "counted" : "removed";
  }));
}

async function withRetry(work, { attempts = 4, wait = (ms) => new Promise((r) => setTimeout(r, ms)) } = {}) {
  for (let attempt = 1; ; attempt++) {
    try {
      return await work();
    } catch (e) {
      if (attempt >= attempts) throw e;
      // Not the same wait for all, or those that met on a lock meet again.
      await wait(500 * 2 ** attempt * (0.5 + Math.random()));
    }
  }
}

async function pool(items, work) {
  const queue = [...items];
  await Promise.all(Array.from({ length: Math.min(POOL, queue.length) }, async () => {
    while (queue.length) await work(queue.shift());
  }));
}

/** Every document of [query], page by page. */
async function eachDoc(query, visit) {
  let last = null;
  for (;;) {
    const q = query.orderBy("__name__").limit(PAGE);
    const snap = await (last ? q.startAfter(last) : q).get();
    snap.docs.forEach(visit);
    if (snap.size < PAGE) return;
    last = snap.docs[snap.size - 1];
  }
}

const switches = new WeakMap();
/** Off when it is missing. A failed read throws: the caller tries again. */
async function writeOn(db) {
  const hit = switches.get(db);
  if (hit && Date.now() - hit.at < SWITCH_TTL_MS) return hit.on;
  const snap = await db.doc(SETTINGS).get();
  const on = snap.exists && (snap.data() || {}).write === true;
  switches.set(db, { on, at: Date.now() });
  return on;
}

const stateRef = (db, campaignId) => db.collection(SUMMARIES).doc(`state_${campaignId}`);
/** `ready` lets the screens read the summary of a campaign; `rev` is the rule every receipt in it was counted by. */
async function setReady(db, campaignId, companySlug, ready, reason = "") {
  await stateRef(db, campaignId).set({ campaignId, companySlug, kind: "state", ready, reason, rev: ready ? REV : 0, updatedAt: new Date() });
}

/** Counts again the receipts whose branch is another one now that the campaign's branches changed. */
async function reassignBranches(db, campaignId) {
  const campaign = await loadCampaign(db, campaignId);
  const moved = [];
  await eachDoc(db.collection(PARTS).where("campaignId", "==", campaignId)
    .select("gone", "evidence", "branchKey", "branchName", "companySlug"), (doc) => {
    const c = doc.data();
    if (c.gone) return;
    const branch = campaign && resolveBranch(campaign, c.evidence);
    if (!campaign || campaign.companySlug !== c.companySlug || branchKeyOf(branch) !== c.branchKey ||
        (branch ? branch.name : "") !== c.branchName) moved.push(doc.id);
  });
  await pool(moved, (id) => withRetry(() => applyReceipt(db, id, { campaign })));
  return moved.length;
}

/** Counts every receipt that was missed, changed since, or counted under an older rule. */
async function repairCampaign(db, campaignId) {
  const campaign = await loadCampaign(db, campaignId);
  if (!campaign) return 0;
  const parts = new Map();
  await eachDoc(db.collection(PARTS).where("campaignId", "==", campaignId).select("gone", "version", "rev", "evidence", "branchKey", "branchName"),
    (doc) => parts.set(doc.id, doc.data()));
  const todo = [];
  await eachDoc(db.collection(RECEIPTS).where("campaignId", "==", campaignId).select("campaignId"), (doc) => {
    const c = parts.get(doc.id);
    parts.delete(doc.id);
    const branch = c && !c.gone && resolveBranch(campaign, c.evidence);
    if (!c || c.gone || c.rev !== REV || c.version < versionOf(doc.updateTime) ||
        branchKeyOf(branch) !== c.branchKey || (branch ? branch.name : "") !== c.branchName) todo.push(doc.id);
  });
  for (const [id, c] of parts) if (!c.gone) todo.push(id);
  await pool(todo, (id) => withRetry(() => applyReceipt(db, id, { campaign })));
  return todo.length;
}

/** Adds receipt [d] to [out], a summary kept in memory: Map of id to document (pure). */
function count(out, d, campaign) {
  const c = contribution(d, campaign);
  for (const [id, header] of Object.entries(targetsOf(c))) {
    out.set(id, { ...addPart(out.get(id) || {}, c.part, 1, header.dayType), ...header });
  }
  return out;
}

/** Forgets what was counted for a campaign (its state document too). Only while writing is off. */
async function resetCampaign(db, campaignId) {
  const refs = [];
  for (const col of [PARTS, SUMMARIES]) {
    await eachDoc(db.collection(col).where("campaignId", "==", campaignId).select("schema", "kind"), (doc) => {
      // An old summary written by the app before this one is not ours to delete.
      if (col === PARTS || doc.data().schema === SCHEMA || doc.data().kind === "state") refs.push(doc.ref);
    });
  }
  for (let i = 0; i < refs.length; i += 400) {
    const batch = db.batch();
    refs.slice(i, i + 400).forEach((r) => batch.delete(r));
    await batch.commit();
  }
  return refs.length;
}

// While a chain's branch list is not known the name comes from each receipt, so it is not compared.
const comparable = ({ updatedAt, branchName, ...doc }) => JSON.stringify(doc, Object.keys(flatKeys(doc)).sort());

/** Saved summary against the receipts (reads only): the ids that differ, and both totals. */
async function compareCampaign(db, campaignId) {
  const campaign = await loadCampaign(db, campaignId, { create: false });
  if (!campaign) throw new Error(`campaign ${campaignId} does not exist`);
  const expected = new Map();
  await eachDoc(db.collection(RECEIPTS).where("campaignId", "==", campaignId).select(...RECEIPT_FIELDS),
    (doc) => count(expected, doc.data(), campaign));
  const saved = new Map();
  await eachDoc(db.collection(SUMMARIES).where("campaignId", "==", campaignId), (doc) => {
    if (doc.data().schema === SCHEMA) saved.set(doc.id, doc.data());
  });
  const different = [...new Set([...expected.keys(), ...saved.keys()])]
    .filter((id) => !expected.has(id) || !saved.has(id) || comparable(expected.get(id)) !== comparable(saved.get(id)));
  const totals = (docs) => {
    const t = { docs: docs.size, receipts: 0, accepted: 0, sales: 0, gifts: 0, vouchers: 0 };
    for (const d of docs.values()) {
      if (d.dayType !== "receipt") continue;
      t.receipts += d.receiptsCount;
      t.accepted += d.invoicesCount;
      t.sales = round(t.sales + d.totalSalesAmount);
      t.gifts += d.totalGiftsCount;
      t.vouchers = round(t.vouchers + d.totalVouchersValue);
    }
    return t;
  };
  return { campaignId, companySlug: campaign.companySlug, different, receipts: totals(expected), summary: totals(saved) };
}

/** Repairs, then compares. Receipts keep arriving, so a difference gets two more tries. */
async function checkCampaign(db, campaignId, { wait = (ms) => new Promise((r) => setTimeout(r, ms)) } = {}) {
  let repaired = 0;
  for (let attempt = 1; ; attempt++) {
    repaired += await repairCampaign(db, campaignId);
    const result = await compareCampaign(db, campaignId);
    if (!result.different.length || attempt >= 3) return { ...result, repaired };
    await wait(10000);
  }
}

/** The daily run: every open or shown campaign; one that still differs stops being shown. */
async function dailyCheck(db, options) {
  if (!(await writeOn(db))) return [];
  const open = await db.collection("events").where("isActive", "==", true).select("companySlug").get();
  const shown = await db.collection(SUMMARIES).where("kind", "==", "state").get();
  const ready = new Map(shown.docs.filter((d) => d.data().ready === true).map((d) => [d.data().campaignId, d.data().rev]));
  const out = [];
  for (const id of new Set([...open.docs.map((d) => d.id), ...ready.keys()])) {
    try {
      const r = await checkCampaign(db, id, options);
      if (r.different.length && ready.has(id)) await setReady(db, id, r.companySlug, false, "daily check found a difference");
      // Every receipt is now counted by this rule: the screens may read what it added.
      else if (!r.different.length && ready.has(id) && ready.get(id) !== REV) await setReady(db, id, r.companySlug, true);
      console.log(JSON.stringify({
        severity: r.different.length ? "ERROR" : "INFO", fn: "dailySummaryCheck", campaignId: id, repaired: r.repaired,
        different: r.different.length, sample: r.different.slice(0, 5), receipts: r.receipts, summary: r.summary,
      }));
      out.push(r);
    } catch (e) {
      console.error(JSON.stringify({ severity: "ERROR", fn: "dailySummaryCheck", campaignId: id, message: String((e && e.message) || e) }));
      out.push({ campaignId: id, failed: true });
    }
  }
  return out;
}

module.exports = {
  SUMMARIES, PARTS, SETTINGS, REV,
  isValidInvoice, receiptDay, uploadDay, giftsOf, voucherValueIn, branchToken, sameName, branchOptions, resolveBranch, branchSignature,
  contribution, count, versionOf, writeOn, setReady, stateRef,
  applyReceipt, withRetry, reassignBranches, repairCampaign, resetCampaign, compareCampaign, checkCampaign, dailyCheck,
};
