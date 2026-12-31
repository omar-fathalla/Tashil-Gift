"use strict";

/**
 * TAG-165: one paper receipt, two numbers.
 *
 * Fathalla prints `trans/pos/store/ddmmyy` (18/13/250/211226) under the
 * barcode and `Trans:18` next to it. The scan sometimes returns only the
 * short one, so the same paper became two documents and was paid twice.
 *
 * A receipt number is one of:
 *   full     trans/pos/store/ddmmyy - names one receipt on its own;
 *   partial  trans/pos/store        - the same number with the day cut off;
 *   short    digits only            - the trans, with no till, store or day.
 *
 * Different forms are linked only for the same campaign, branch and day, and
 * never when both name a till and the tills differ. With no certain branch
 * or day there is no link: a real customer is never refused on a guess.
 *
 * TAG-225: one exception. The same trans and day on another branch, when one
 * number prints no store (its branch was only guessed), is the same paper if
 * the company total and every line are the same too, and there are at least two
 * (findMisreadTwin). Another till is always another paper, even with the same
 * lines: of 19 stored pairs whose photos were compared, 16 were two customers.
 *
 * TAG-230: a number read from right to left is turned round first (asPrinted).
 *
 * TAG-234: a till counter restarts, so one full number can be printed twice on
 * one day (337/7/268 at 01:11 and at 21:58). anotherPrint tells the two papers
 * apart by the printed time and the lines; anything missing is the same paper.
 *
 * Known limits of the lookup by document id (siblingDocIds). They matter only
 * for a receipt with no claim lock: accepted and not played yet, or claimed
 * before the locks existed. The lock itself uses the parsed number, so it
 * covers every form below.
 *   - tills above MAX_POS, zero-padded parts (18/01/250), an 8-digit date or
 *     "-" separators are not looked up;
 *   - a short number does not look up `partial` ones (a partial does look up
 *     the short and the full);
 *   - a branch id that does not end with the store code has no store, so a
 *     short number there finds only the lock.
 */
const { HttpsError } = require("firebase-functions/v2/https");
const { campaignWindow, receiptDayCandidates, westernDigits } = require("./campaign_eligibility");
const {
  componentReceiptNumbers, storedComponents, deterministicDocId, labelledDocId, normalizeReceiptNumber, isRedeemed,
} = require("./receipt_duplicate_check");

const LOCKS = "receipt_claim_locks";
const DUPLICATE_RECEIPT = "duplicate_receipt";
const DUPLICATE_RECEIPT_MESSAGE = "الفاتورة دي اتصرفت قبل كده برقم تاني لنفس البون، ومفيش هدية تانية عليها.";
/** Tills looked up by id when only the trans is known. */
const MAX_POS = 60;
/** Most receipt documents one lookup reads, whatever the upload holds. */
const MAX_SIBLING_READS = 300;
const MAX_LINES = 80;
/** Documents read by each exact-number query of a staff lookup. */
const MAX_SAME_NUMBER = 50;

const trimZeros = (s) => s.replace(/^0+(?=\d)/, "");

/** {kind, trans, pos?, store?, day?} or null when the number has another shape. */
function parseReceiptNumber(raw) {
  const s = westernDigits(normalizeReceiptNumber(raw));
  if (/^\d{1,6}$/.test(s)) return { kind: "short", trans: trimZeros(s) };
  const part = /^(\d{1,6})[/\\-](\d{1,3})[/\\-](\d{1,6})$/.exec(s);
  if (part) return { kind: "partial", trans: trimZeros(part[1]), pos: trimZeros(part[2]), store: trimZeros(part[3]) };
  const m = /^(\d{1,6})[/\\-](\d{1,3})[/\\-](\d{1,6})[/\\-](\d{2})(\d{2})(\d{2}|20\d{2})$/.exec(s);
  if (!m) return null;
  const year = m[6].length === 2 ? `20${m[6]}` : m[6];
  // Day first, as printed; an impossible day is not this format.
  const days = receiptDayCandidates(`${year}/${m[5]}/${m[4]}`);
  if (days.length !== 1) return null;
  return { kind: "full", trans: trimZeros(m[1]), pos: trimZeros(m[2]), store: trimZeros(m[3]), day: days[0] };
}

/** Branch ids named by the campaign: its own list and its stock rows. */
function campaignBranchIds(event) {
  const rows = Array.isArray(event && event.allocatedPrizes) ? event.allocatedPrizes : [];
  const all = (Array.isArray(event && event.branchIds) ? event.branchIds : [])
    .concat(rows.map((p) => p && p.branchId));
  return [...new Set(all.map((id) => String(id || "").trim()).filter(Boolean))];
}

/** The campaign branch id that ends with the printed store code, or "". */
function branchIdOfStore(event, store) {
  const ids = campaignBranchIds(event).filter((id) => storeOfBranchId(id) === store);
  return ids.length === 1 ? ids[0] : "";
}

/** False only when the campaign lists its branches by id and this is not one of them. */
function campaignMayUseBranch(event, branch) {
  const ids = campaignBranchIds(event);
  return (event && event.isAllBranches === true) || !ids.length || ids.includes(branch);
}

/** `fathalla_250` -> `250`; "" when the id does not end with a store code. */
function storeOfBranchId(branchId) {
  const m = /(?:^|_)(\d{1,6})$/.exec(String(branchId || "").trim());
  return m ? trimZeros(m[1]) : "";
}

/**
 * The one purchase day of a printed date, or "". 05/12/26 can be read two
 * ways: only days inside the campaign count, and day-first (Egypt) wins.
 */
function dayOfPrintedDate(raw, event) {
  const days = receiptDayCandidates(raw);
  const w = campaignWindow(event);
  const inside = (list) => list.filter((d) =>
    (w.firstKey == null || d >= w.firstKey) && (w.lastKey == null || d <= w.lastKey))[0] || "";
  if (inside(days) || w.firstKey == null) return inside(days);
  // A year misread before the campaign: the claim accepts the campaign's year
  // (purchaseDateVerdict), so the same day is used here.
  const year = Math.floor(w.firstKey / 10000);
  return inside(days.filter((d) => d < w.firstKey).map((d) => year * 10000 + (d % 10000)));
}

/**
 * TAG-230: a number read from right to left (212/2/90 for 90/2/212). Only
 * when the campaign has no store 90 and 212 is the store of the receipt's own
 * branch. Read as printed, it met the real receipt 212/2/212 of that branch
 * and day under one key, and that customer was refused.
 */
function asPrinted(event, p, branchId) {
  const own = String(branchId || "").trim();
  // A campaign that lists no branches proves nothing about the store.
  if (!p.store || p.store === p.trans || !own || branchIdOfStore(event, p.trans) !== own) return p;
  if (campaignBranchIds(event).some((id) => storeOfBranchId(id) === p.store)) return p;
  return { ...p, trans: p.store, store: p.trans, reversed: true };
}

/**
 * Identity of every physical number in an upload. `branchId` and
 * `receiptDate` are the receipt's own; what the number itself says wins.
 */
function receiptIdentities({ event, campaignId, numbers, branchId, receiptDate }) {
  const out = [];
  for (const n of numbers) {
    const parsed = parseReceiptNumber(n);
    if (!parsed) continue;
    const p = asPrinted(event, parsed, branchId);
    const branch = (p.store && branchIdOfStore(event, p.store)) || String(branchId || "").trim();
    const day = p.day || dayOfPrintedDate(receiptDate, event);
    if (!branch || !day) continue;
    const clean = (v) => String(v).trim().replace(/[/\\?%*:|"<>\s.]/g, "-");
    const lockId = `${clean(campaignId)}_${clean(branch)}_${day}_${p.trans}`;
    out.push({ ...p, branch, day, lockId });
  }
  return out;
}

/** Identities of a stored receipt document. */
function identitiesOfDoc(event, campaignId, d) {
  return receiptIdentities({
    event, campaignId, numbers: storedComponents(d), branchId: d && d.branch_id, receiptDate: d && d.receipt_date,
  });
}

/** Whether two identities under the same lock can be the same paper. */
function linked(a, b) {
  if (a.lockId !== b.lockId) return false;
  if (a.pos && b.pos) return a.pos === b.pos;
  // Two short numbers: the exact-number checks own that case.
  return !!(a.pos || b.pos);
}

function linesOf(d) {
  return (Array.isArray(d && d.extracted_products) ? d.extracted_products : []).slice(0, MAX_LINES)
    .map((l) => ({
      barcode: String((l && l.barcode) || "").trim(),
      net: Math.round((Number(l && l.price) || 0) * (Number(l && l.quantity) || 1) * 100),
    }))
    .filter((l) => l.barcode || l.net > 0);
}

/** How many lines of `few` are in `many` (same barcode or same amount), each used once. */
function sharedLines(few, many) {
  const left = many.slice();
  let shared = 0;
  for (const l of few) {
    const i = left.findIndex((m) => (l.barcode && l.barcode === m.barcode) || (l.net > 0 && l.net === m.net));
    if (i === -1) continue;
    left.splice(i, 1);
    shared++;
  }
  return shared;
}

function companyTotal(d) {
  const v = d && (d.target_company_total != null ? d.target_company_total : d.total_value);
  const n = v == null || v === "" ? NaN : Number(v);
  return Number.isFinite(n) && n > 0 ? n : null;
}

/**
 * True only when the two reads cannot be one paper: a different company
 * total AND fewer than half of the lines in common (same barcode or same
 * amount). A short number does not say which till printed it, so trans 18 of
 * till 1 and trans 18 of till 13 meet here. Missing data is never "different".
 */
function clearlyDifferent(a, b) {
  const ta = companyTotal(a);
  const tb = companyTotal(b);
  if (ta == null || tb == null || Math.abs(ta - tb) <= 1) return false;
  const la = linesOf(a);
  const lb = linesOf(b);
  if (!la.length || !lb.length) return false;
  const [few, many] = la.length <= lb.length ? [la, lb] : [lb, la];
  return sharedLines(few, many) * 2 < few.length;
}

/** Two prints of one number are at least this far apart (TAG-234). */
const MIN_PRINT_GAP_MIN = 120;
/** A paper printed this long after a record was saved cannot be that record's. */
const SAVED_MARGIN_MIN = 15;

/** Minutes of a 24-hour "HH:MM" (seconds ignored), or null. */
function printMinutes(raw) {
  const m = typeof raw === "string" ? /^(\d{1,2}):(\d{2})(?::\d{2})?$/.exec(westernDigits(raw).trim()) : null;
  if (!m || Number(m[1]) > 23 || Number(m[2]) > 59) return null;
  return Number(m[1]) * 60 + Number(m[2]);
}

const CAIRO = new Intl.DateTimeFormat("en-GB", {
  timeZone: "Africa/Cairo", hourCycle: "h23",
  year: "numeric", month: "2-digit", day: "2-digit", hour: "2-digit", minute: "2-digit",
});
const wallMinutes = (y, m, d, minutes) => Date.UTC(y, m - 1, d) / 60000 + minutes;
function cairoWallMinutes(ms) {
  const p = Object.fromEntries(CAIRO.formatToParts(new Date(ms)).map((x) => [x.type, Number(x.value)]));
  return wallMinutes(p.year, p.month, p.day, p.hour * 60 + p.minute);
}

/** The latest moment the record is known to have been written, or null. */
function savedMs(d, createTime) {
  const ms = [d && d.timestamp, createTime].map((v) => {
    if (v && typeof v.toMillis === "function") return v.toMillis();
    return v instanceof Date ? v.getTime() : null;
  }).filter(Number.isFinite);
  return ms.length ? Math.max(...ms) : null;
}

/**
 * TAG-234: true only when two records of the very same full number are proven
 * to be two papers: their totals and lines are clearlyDifferent AND
 *   - both printed times are known and two hours or more apart, or
 *   - only one is known, and it is later than the moment the other record was
 *     saved (both in Cairo time, with a margin).
 * A combined upload, a short number or anything missing is never "another".
 * `createTimes` are the documents' own creation times, when known.
 */
function anotherPrint(a, b, createTimes = []) {
  const numbers = [a, b].map((d) => storedComponents(d));
  if (numbers.some((n) => n.length !== 1)) return false;
  const [pa, pb] = numbers.map((n) => parseReceiptNumber(n[0]));
  if (!pa || !pb || pa.kind !== "full" || pb.kind !== "full") return false;
  if (["trans", "pos", "store", "day"].some((k) => pa[k] !== pb[k])) return false;
  if (!clearlyDifferent(a, b)) return false;
  const times = [printMinutes(a.receipt_time), printMinutes(b.receipt_time)];
  if (times[0] != null && times[1] != null) return Math.abs(times[0] - times[1]) >= MIN_PRINT_GAP_MIN;
  const known = times[0] != null ? 0 : 1;
  if (times[known] == null) return false;
  const saved = savedMs(known === 0 ? b : a, createTimes[1 - known]);
  if (saved == null) return false;
  const printed = wallMinutes(Math.floor(pa.day / 10000), Math.floor(pa.day / 100) % 100, pa.day % 100, times[known]);
  return printed > cairoWallMinutes(saved) + SAVED_MARGIN_MIN;
}

/** What anotherPrint compares, kept in the lock by the first claim. */
function printOf(d) {
  return {
    receipt_time: printMinutes(d.receipt_time) == null ? "" : String(d.receipt_time).trim(),
    target_company_total: companyTotal(d),
    extracted_products: linesOf(d).map((l) => ({ barcode: l.barcode, price: l.net / 100, quantity: 1 })),
  };
}

/**
 * A stored receipt as it was when it was paid. An operations user may edit a
 * receipt later; that must not turn a paid paper into "another" one. A claim
 * made before the lock kept this never had a printed time.
 */
function asPaid(id, d, locks) {
  const entry = locks.map((l) => l.receipts[id]).find(Boolean);
  return entry ? { ...d, receipt_time: "", ...(entry.print || {}) } : d;
}

/**
 * TAG-234: the document that holds (or should hold) this paper. Normally the
 * fixed id. When that document is another print of the number, the paper has
 * its own `<id>_tHHMM`; a minute read differently still finds it.
 * `paper` has the fields of a stored receipt. Returns {ref, snap, reused}.
 * TAG-398: an app that still sends "Trans:203" (`rawNumber`) saved it under
 * that name, so its own document is looked up there too.
 */
async function resolvePaperDoc({ db, campaignId, receiptNumber, rawNumber = receiptNumber, paper, get = (x) => x.get() }) {
  const receipts = db.collection("receipts_transactions");
  const base = deterministicDocId(campaignId, receiptNumber);
  const ref = receipts.doc(base);
  const snap = await get(ref);
  const labelled = labelledDocId(campaignId, rawNumber);
  if (!snap.exists && labelled !== base) {
    const labelledSnap = await get(receipts.doc(labelled));
    if (labelledSnap.exists) return { ref: receipts.doc(labelled), snap: labelledSnap, reused: false };
  }
  if (!paper || !snap.exists || !anotherPrint(paper, snap.data() || {}, [null, snap.createTime])) {
    return { ref, snap, reused: false };
  }
  const same = await get(receipts.where("campaignId", "==", campaignId)
    .where("receipt_number", "==", receiptNumber).limit(MAX_SAME_NUMBER));
  const own = same.docs.find((doc) => doc.id.startsWith(`${base}_t`)
    && !anotherPrint(paper, doc.data() || {}, [null, doc.createTime]));
  if (own) return { ref: receipts.doc(own.id), snap: own, reused: true };
  const minutes = printMinutes(paper.receipt_time);
  // The older record has the time and this read has none: nothing to save under.
  if (minutes == null) return { ref, snap, reused: false };
  const two = (n) => String(n).padStart(2, "0");
  const ownRef = receipts.doc(`${base}_t${two(Math.floor(minutes / 60))}${two(minutes % 60)}`);
  return { ref: ownRef, snap: await get(ownRef), reused: true };
}

/** Fewest lines that can tell one paper from another customer's (TAG-225). */
const MIN_SAME_LINES = 2;
/** Receipts with one company total read by the content lookup (TAG-225). */
const MAX_SAME_TOTAL = 300;

/**
 * TAG-225: every line of one read is in the other, with the same quantity and
 * unit price, and no barcode that disagrees (a barcode missing on one side is
 * the same line). One line is not enough: two customers buy the same single
 * item on one day.
 */
function sameLines(a, b) {
  const lines = (d) => (Array.isArray(d && d.extracted_products) ? d.extracted_products : []).slice(0, MAX_LINES)
    .map((l) => ({
      barcode: String((l && l.barcode) || "").trim(),
      price: Math.round((Number(l && l.price) || 0) * 100),
      quantity: Number(l && l.quantity) || 1,
    }));
  const la = lines(a);
  const left = lines(b);
  if (la.length < MIN_SAME_LINES || la.length !== left.length) return false;
  const matches = (l, m) => l.price > 0 && l.price === m.price && l.quantity === m.quantity;
  // Equal barcodes first, so a line without one does not take their place.
  const rest = la.filter((l) => {
    const i = left.findIndex((m) => l.barcode && l.barcode === m.barcode && matches(l, m));
    if (i !== -1) left.splice(i, 1);
    return i === -1;
  });
  return rest.every((l) => {
    const i = left.findIndex((m) => (!l.barcode || !m.barcode) && matches(l, m));
    if (i !== -1) left.splice(i, 1);
    return i !== -1;
  });
}

/**
 * TAG-225: two numbers of one day and trans on different branches, where one
 * prints no store, so its branch was picked by name and may be wrong. Two
 * printed stores, or two tills, are two papers. Only asked together with
 * sameLines and equal totals.
 */
function mayBeMisread(a, b) {
  return a.day === b.day && a.trans === b.trans && a.branch !== b.branch && !a.store !== !b.store;
}

/** Document ids where the other forms of this number would be stored, lowest till first. */
function siblingDocIds(campaignId, id) {
  const store = id.store || storeOfBranchId(id.branch);
  const two = (n) => String(n).padStart(2, "0");
  const date = two(id.day % 100) + two(Math.floor(id.day / 100) % 100) + two(Math.floor(id.day / 10000) % 100);
  const full = (pos) => `${id.trans}/${pos}/${store}/${date}`;
  // TAG-230: the same paper saved under its number read backwards.
  const backwards = `${store}/${id.pos}/${id.trans}/${date}`;
  let numbers = [];
  if (id.pos) numbers = [id.trans, ...(store ? [full(id.pos), `${id.trans}/${id.pos}/${store}`, backwards] : [])];
  else if (store) numbers = Array.from({ length: MAX_POS }, (_, i) => full(i + 1));
  // TAG-398: records saved before the label was dropped from the number.
  const labelled = id.pos || store ? [labelledDocId(campaignId, `Trans:${id.trans}`)] : [];
  return [...labelled, ...numbers.map((n) => deterministicDocId(campaignId, n))];
}

/**
 * TAG-207: whether two receipts of one campaign that carry the very same
 * number are one paper. A refused attempt has its own random document id, so
 * it can share the number of the accepted one. A full number names the paper;
 * a short or partial one needs the same day (and branch, when the number has
 * no store) known on both sides; any other shape is refused only by a
 * day or branch that differs. A full number printed twice is two (TAG-234).
 */
function sameNumberPaper(event, a, b, createTime) {
  if (anotherPrint(a, b, [null, createTime])) return null;
  const clean = (n) => westernDigits(n).replace(/\s+/g, "");
  const theirs = storedComponents(b).map(clean);
  const shared = storedComponents(a).map(clean).filter((n) => /\d/.test(n) && theirs.includes(n));
  if (!shared.length) return null;
  const parsed = shared.map(parseReceiptNumber);
  if (parsed.some((p) => p && p.kind === "full")) return { certain: true };
  const same = (x, y) => (x && y ? x === y : null);
  const day = same(dayOfPrintedDate(a.receipt_date, event), dayOfPrintedDate(b.receipt_date, event));
  const branch = same(String(a.branch_id || "").trim(), String(b.branch_id || "").trim());
  if (day === false || branch === false || clearlyDifferent(a, b)) return null;
  const enough = parsed.some((p) => !p || (day && (p.store || branch)));
  return enough ? { certain: false } : null;
}

/** At most `max` ids, taken in turn from each list so no number is starved. */
function takeInTurn(lists, max) {
  const out = new Set();
  const longest = Math.max(0, ...lists.map((l) => l.length));
  for (let i = 0; i < longest; i++) {
    for (const list of lists) {
      if (out.size >= max) return out;
      if (i < list.length) out.add(list[i]);
    }
  }
  return out;
}

/**
 * Other stored receipts that are the same paper as this one, first match
 * first. `getAll(refs)` reads documents (plain or inside a transaction).
 * Looks at the claim lock and at the documents themselves: the lock exists
 * only after a claim, the documents also cover a receipt accepted but not
 * played yet and receipts claimed before the locks existed. Two reads round
 * trips, at most `maxReads` receipts plus the ones named by the locks.
 */
async function findSamePaper({
  db, getAll, event, campaignId, receiptId, receipt, identities, accept, maxReads = MAX_SIBLING_READS,
}) {
  if (!identities.length) return { locks: [], hit: null, hits: [] };
  const receipts = db.collection("receipts_transactions");
  const lockIds = [...new Set(identities.map((i) => i.lockId))];
  const lockSnaps = await getAll(lockIds.map((id) => db.collection(LOCKS).doc(id)));
  const locks = lockSnaps.map((s, i) => ({
    id: lockIds[i], receipts: (s.exists && (s.data() || {}).receipts) || {},
  }));
  const ids = new Set(locks.flatMap((lock) => Object.keys(lock.receipts)));
  takeInTurn(identities.map((i) => siblingDocIds(campaignId, i)), maxReads).forEach((id) => ids.add(id));
  ids.delete(receiptId);
  if (!ids.size) return { locks, hit: null, hits: [] };
  const snaps = await getAll([...ids].map((id) => receipts.doc(id)));
  const hits = [];
  for (const snap of snaps) {
    if (!snap.exists) continue;
    const d = snap.data() || {};
    if (String(d.campaignId || d.event_id || "") !== campaignId || !accept(d)) continue;
    const others = identitiesOfDoc(event, campaignId, d);
    const pairs = identities.flatMap((a) => others.filter((b) => linked(a, b)).map((b) => [a, b]));
    if (!pairs.length) continue;
    // Same till on both numbers is certain; a missing till, or a store read
    // differently (TAG-230), is not.
    const certain = pairs.some(([a, b]) => a.pos && b.pos && (!a.store || !b.store || a.store === b.store));
    if (!certain && clearlyDifferent(receipt, d)) continue;
    if (certain && anotherPrint(receipt, asPaid(snap.id, d, locks), [null, snap.createTime])) continue;
    hits.push({ id: snap.id, data: d, certain });
  }
  return { locks, hit: hits[0] || null, hits };
}

/**
 * TAG-225: a stored receipt that is this paper saved on a wrong branch, found
 * by content: the document ids and the lock both hold the branch, so they
 * cannot find it. One query on the campaign and the company total (only the
 * compared fields: a receipt can hold a photo, TAG-215). Never certain.
 */
async function findMisreadTwin({ db, getQuery, event, campaignId, receiptId, receipt, identities, accept }) {
  const total = companyTotal(receipt);
  // Without two lines on this side nothing can match; no read is spent.
  if (total == null || !identities.length || !sameLines(receipt, receipt)) return null;
  const found = await getQuery(db.collection("receipts_transactions")
    .where("campaignId", "==", campaignId).where("target_company_total", "==", total)
    .select("receipt_number", "component_receipt_numbers", "branch_id", "receipt_date", "extracted_products")
    .limit(MAX_SAME_TOTAL));
  for (const { id } of found.docs.filter((snap) => {
    if (snap.id === receiptId || !sameLines(receipt, snap.data())) return false;
    const others = identitiesOfDoc(event, campaignId, snap.data());
    return identities.some((a) => others.some((b) => mayBeMisread(a, b)));
  })) {
    const data = (await db.collection("receipts_transactions").doc(id).get()).data() || {};
    if (accept(data)) return { id, data, certain: false };
  }
  return null;
}

/**
 * TAG-207: findSamePaper plus every document that carries the very same
 * number. For staff only: a rep's own save already meets the exact number
 * through its fixed document id and checkReceiptDuplicate.
 * `getQuery(q)` runs a query (plain or inside a transaction).
 */
async function findPaperCopies({ getQuery, ...lookup }) {
  const { db, event, campaignId, receiptId, receipt, accept } = lookup;
  const { locks, hits } = await findSamePaper(lookup);
  const numbers = storedComponents(receipt);
  if (!numbers.length) return { locks, hits };
  const receipts = db.collection("receipts_transactions");
  const queries = [...new Set([String(receipt.receipt_number || ""), ...numbers])].filter(Boolean)
    .map((n) => receipts.where("campaignId", "==", campaignId).where("receipt_number", "==", n).limit(MAX_SAME_NUMBER));
  queries.push(receipts.where("component_receipt_numbers", "array-contains-any", numbers).limit(MAX_SAME_NUMBER));
  const seen = new Set([receiptId, ...hits.map((h) => h.id)]);
  for (const snap of (await Promise.all(queries.map((q) => getQuery(q)))).flatMap((r) => r.docs)) {
    if (seen.has(snap.id)) continue;
    seen.add(snap.id);
    const d = snap.data() || {};
    if (String(d.campaignId || d.event_id || "") !== campaignId || !accept(d)) continue;
    const same = sameNumberPaper(event, receipt, asPaid(snap.id, d, locks), snap.createTime);
    if (same) hits.push({ id: snap.id, data: d, certain: same.certain });
  }
  return { locks, hits };
}

/**
 * Claim-side guard, called inside the claim transaction before any write.
 * Returns the lock writes to make with the claim. A receipt that already
 * started its own claim keeps its remaining rounds. TAG-207: staff are refused
 * too. An admin who rechecks a refused photo of a paper that was accepted and
 * played under another document would pay it twice; what is left of the paper's
 * chances belongs to the document that started the claim.
 */
async function guardClaim({ db, tx, event, eventId, receiptId, receipt, staff, claimed }) {
  const identities = identitiesOfDoc(event, eventId, receipt);
  if (!identities.length && !staff) return [];
  const lookup = {
    db, event, campaignId: eventId, receiptId, receipt, identities, accept: claimed,
    getAll: (refs) => (tx.getAll ? tx.getAll(...refs) : Promise.all(refs.map((r) => tx.get(r)))),
    getQuery: (q) => tx.get(q),
  };
  const { locks, hits } = staff ? await findPaperCopies(lookup) : await findSamePaper(lookup);
  // Read outside the transaction: many receipts share one total, and locking
  // them would make the claims of other branches wait (TAG-218).
  const misread = hits.length ? null : await findMisreadTwin({ ...lookup, getQuery: (q) => q.get() });
  if (misread) hits.push(misread);
  if (hits.length) {
    throw new HttpsError("failed-precondition", DUPLICATE_RECEIPT_MESSAGE, { reason: DUPLICATE_RECEIPT, certain: hits[0].certain });
  }
  return locks.map((lock) => {
    const own = identities.find((i) => i.lockId === lock.id);
    return {
      ref: db.collection(LOCKS).doc(lock.id),
      data: {
        campaignId: eventId, branch: own.branch, day: own.day, trans: own.trans,
        receipts: { ...lock.receipts, [receiptId]: {
          kind: own.kind, ...(own.pos ? { pos: own.pos } : {}), ...(own.kind === "full" ? { print: printOf(receipt) } : {}),
        } },
      },
    };
  });
}

/** Check-side lookup (no transaction): an accepted or claimed twin, or null. */
async function findAcceptedTwin({
  db, event, campaignId, receiptNumber, branchId, receiptDate, receiptTime = "", lines, total, maxReads,
  receiptId = deterministicDocId(campaignId, receiptNumber),
}) {
  const identities = receiptIdentities({
    event, campaignId, numbers: componentReceiptNumbers(receiptNumber), branchId, receiptDate,
  }).filter((i) => campaignMayUseBranch(event, i.branch));
  const lookup = {
    db, event, campaignId, receiptId,
    receipt: { receipt_number: receiptNumber, receipt_time: receiptTime, extracted_products: lines, target_company_total: total },
    identities, accept: isRedeemed, maxReads,
    getAll: (refs) => db.getAll(...refs), getQuery: (q) => q.get(),
  };
  const { hit } = await findSamePaper(lookup);
  return hit || findMisreadTwin(lookup);
}

module.exports = {
  LOCKS, DUPLICATE_RECEIPT, DUPLICATE_RECEIPT_MESSAGE,
  parseReceiptNumber, receiptIdentities, clearlyDifferent, dayOfPrintedDate, linesOf, sharedLines,
  anotherPrint, resolvePaperDoc, identitiesOfDoc, findPaperCopies, guardClaim, findAcceptedTwin,
};
