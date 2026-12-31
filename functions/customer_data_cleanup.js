"use strict";

/**
 * TAG-366: the privacy page promises that what identifies a customer goes at
 * most 12 months after the offer ends.
 *
 * From every receipt of such a campaign the customer's name, phone and photos
 * go; the number, date, lines, totals and gifts stay, so the reports and the
 * stock keep their numbers. The receipt's old versions (`history`), photos
 * still waiting in `pending_photos`, and WhatsApp messages of the campaign go
 * the same way. `marketing_contacts` is not part of a campaign and is not
 * touched here.
 *
 * OFF until `privacy_cleanup/_switch` says otherwise. Clients can neither read
 * nor write that collection; functions/scripts/customer_data_cleanup.js does:
 *  - "count": writes what would go to `privacy_cleanup/_report`, nothing else;
 *  - "delete": really removes it.
 *
 * A campaign is touched only when it is stopped, has an end date, and 12
 * months have passed since that day. It is read again inside the transaction
 * of every receipt, so a campaign that was reopened or extended a moment ago is
 * left alone. A receipt or photo younger than 12 months stays, whatever the
 * campaign says. So does a receipt with `privacy_hold: true` (open complaint).
 */
const crypto = require("node:crypto");
const { FieldValue, FieldPath } = require("firebase-admin/firestore");
const { campaignWindow, cairoMidnightMs, toMillis, westernDigits } = require("./campaign_eligibility");
const { safeDocId } = require("./waha_webhook");

const STATE = "privacy_cleanup";
const SWITCH_DOC = "_switch";
const REPORT_DOC = "_report";
const RECEIPTS = "receipts_transactions";
const MODES = new Set(["count", "delete"]);
const KEEP_MONTHS = 12;
const DAY_MS = 24 * 60 * 60 * 1000;
/** A campaign with receipts on hold is looked at again this often. */
const RECHECK_MS = 7 * DAY_MS;
// Small pages: an old receipt can still hold its photo (TAG-215).
const PAGE = 25;
const MAX_RECEIPTS_PER_RUN = 4000;
const MAX_RUN_MS = 8 * 60 * 1000;
const POOL = 8;

const PHONE_FIELDS = ["customerPhone", "customer_phone", "userPhone", "phoneNumber", "phone_number", "phone"];
/** Everything on a receipt that says who the customer is or shows their paper. */
const PERSONAL_FIELDS = [
  ...PHONE_FIELDS, "customerName", "customer_name", "whatsapp_recipient_phone",
  // A WhatsApp message id carries the sender's number.
  "waha_message_id", "whatsapp_message_id",
  "image_url", "image_urls", "storage_path", "storage_paths", "photo_upload",
];

const str = (v) => (v == null ? "" : String(v).trim());
const list = (v) => (Array.isArray(v) ? v : []);
const has = (data, key) => Object.prototype.hasOwnProperty.call(data, key);

/** The campaign's last day in Cairo, "2026-01-31", or "" when it has none. */
function lastDayOf(event) {
  const key = campaignWindow(event || {}).lastKey;
  return key == null ? "" : String(key).replace(/^(\d{4})(\d\d)(\d\d)$/, "$1-$2-$3");
}

/** When the data of [event] may go, or null while it may not be known. */
function dueAtMs(event) {
  const lastDay = lastDayOf(event);
  if (!lastDay) return null;
  const [y, m, d] = lastDay.split("-").map(Number);
  const after = new Date(Date.UTC(y, m - 1 + KEEP_MONTHS, d + 1));
  return cairoMidnightMs(after.getUTCFullYear(), after.getUTCMonth() + 1, after.getUTCDate());
}

function isDue(event, nowMs) {
  if (!event || event.isActive === true) return false;
  const due = dueAtMs(event);
  return due != null && nowMs >= due;
}

/** Stopped and past its last day; a deleted campaign too. */
function isOver(event, nowMs) {
  if (!event) return true;
  const { cutoffMs } = campaignWindow(event);
  return event.isActive !== true && cutoffMs != null && nowMs >= cutoffMs;
}

/** The same day 12 months ago: anything newer is recent. */
function recentSinceMs(nowMs) {
  const d = new Date(nowMs);
  d.setUTCMonth(d.getUTCMonth() - KEEP_MONTHS);
  return d.getTime();
}

function pathFromUrl(url, bucketName) {
  try {
    const u = new URL(url);
    const m = /^\/v0\/b\/([^/]+)\/o\/(.+)$/.exec(u.pathname);
    return u.hostname === "firebasestorage.googleapis.com" && m && m[1] === bucketName ? decodeURIComponent(m[2]) : "";
  } catch {
    return "";
  }
}

/**
 * The photo files [data] points to. The rep's phone wrote these paths, so only
 * a file under the company's own receipts folder counts.
 */
function photoPaths(data, bucketName) {
  const slug = str(data.companySlug);
  const paths = [
    data.storage_path, ...list(data.storage_paths), ...list(data.recount && data.recount.photoPaths),
    ...[data.image_url, ...list(data.image_urls)].map((u) => pathFromUrl(str(u), bucketName)),
  ].map(str).filter(Boolean);
  return [...new Set(paths)].filter((p) => slug && !slug.includes("/")
    && p.startsWith(`receipts/${slug}/`) && !p.split("/").includes(".."));
}

const phoneOf = (data) => PHONE_FIELDS.map((k) => str(data[k])).find((p) => p && p !== "null") || "";

/** The write that takes the customer out of [data]; null when nothing is there. */
function withoutCustomer(data) {
  const patch = {};
  for (const key of PERSONAL_FIELDS) if (has(data, key)) patch[key] = FieldValue.delete();
  if (data.recount && has(data.recount, "photoPaths")) patch["recount.photoPaths"] = FieldValue.delete();
  if (str(data.submittedByUid).startsWith("whatsapp:")) patch.submittedByUid = "whatsapp:removed";
  return Object.keys(patch).length ? patch : null;
}

async function pool(items, work) {
  const out = new Array(items.length);
  let next = 0;
  await Promise.all(Array.from({ length: Math.min(POOL, items.length) }, async () => {
    while (next < items.length) {
      const i = next++;
      out[i] = await work(items[i], i);
    }
  }));
  return out;
}

const notFound = (e) => Number(e && e.code) === 404;

/** True when any receipt still points to the file, in any campaign. */
async function photoInUse(db, bucket, path) {
  const link = `https://firebasestorage.googleapis.com/v0/b/${bucket.name}/o/${encodeURIComponent(path)}`;
  const receipts = db.collection(RECEIPTS);
  const found = await Promise.all([
    receipts.where("storage_path", "==", path),
    receipts.where("storage_paths", "array-contains", path),
    receipts.where("recount.photoPaths", "array-contains", path),
    // An old receipt can carry only the link.
    receipts.where("image_url", ">=", link).where("image_url", "<", `${link}\uf8ff`),
  ].map((q) => q.limit(1).select().get()));
  return found.some((s) => !s.empty);
}

/** Deletes the files in [paths] nobody uses any more. Returns those to try again. */
async function deletePhotos({ db, bucket, paths, totals, log }) {
  const failed = [];
  await pool(paths, async (path) => {
    try {
      // A shared photo goes with the last receipt that uses it.
      if (await photoInUse(db, bucket, path)) return;
      await bucket.file(path).delete({ ignoreNotFound: true });
      totals.photos++;
    } catch (e) {
      failed.push(path);
      log.error("customer photo not deleted", { error: str((e && e.message) || e) });
    }
  });
  return failed;
}

/**
 * Takes the customer out of [docs] (receipts). The files are written to
 * [stateRef] before the receipts lose their paths, so a run that stops in the
 * middle leaves nothing behind that the next one cannot find.
 *
 * [allow](event, receipt) is asked on fresh data inside each transaction.
 * [keepNewerThanMs]: a photo younger than this keeps its receipt whole.
 */
async function cleanReceipts({ db, bucket, docs, stateRef, allow, codeOf, keepNewerThanMs, totals, log }) {
  const ready = (await pool(docs, async (doc) => {
    try {
      const history = (await doc.ref.collection("history").get()).docs;
      const paths = [...new Set([doc, ...history].flatMap((d) => photoPaths({
        companySlug: doc.data().companySlug, ...d.data(),
      }, bucket.name)))];
      if (keepNewerThanMs != null) {
        const ages = await Promise.all(paths.map((p) => bucket.file(p).getMetadata()
          .then(([m]) => Date.parse(m.timeCreated), (e) => { if (notFound(e)) return 0; throw e; })));
        // An unreadable date counts as recent.
        if (ages.some((ms) => !(ms < keepNewerThanMs))) { totals.recent++; return null; }
      }
      return { doc, history, paths };
    } catch (e) {
      totals.failed++;
      log.error("receipt not checked", { receiptId: doc.id, error: str((e && e.message) || e) });
      return null;
    }
  })).filter(Boolean);

  const files = [...new Set(ready.flatMap((r) => r.paths))];
  if (files.length) await stateRef.set({ files: FieldValue.arrayUnion(...files) }, { merge: true });

  await pool(ready, async ({ doc, history }) => {
    try {
      const pending = (await doc.ref.collection("pending_photos").select().get()).docs;
      const done = await db.runTransaction(async (tx) => {
        const fresh = await tx.get(doc.ref);
        if (!fresh.exists) return false;
        const data = fresh.data();
        const eventId = str(data.campaignId) || str(data.event_id);
        const event = eventId && !eventId.includes("/") ? await tx.get(db.collection("events").doc(eventId)) : null;
        if (!allow(event && event.exists ? event.data() : null, data)) return false;
        const phone = phoneOf(data);
        tx.update(doc.ref, {
          ...withoutCustomer(data),
          customer_removed_at: FieldValue.serverTimestamp(),
          // Counts different customers without saying who (daily_summary.js).
          ...(phone ? { customer_code: codeOf(eventId, phone) } : {}),
        });
        for (const h of history) {
          const patch = withoutCustomer(h.data());
          if (patch) tx.update(h.ref, patch);
        }
        for (const p of pending) tx.delete(p.ref);
        return true;
      });
      if (done) totals.receipts++;
      else totals.kept++;
      if (done) await deleteWhatsappTraces(db, doc.data());
    } catch (e) {
      totals.failed++;
      log.error("receipt not cleaned", { receiptId: doc.id, error: str((e && e.message) || e) });
    }
  });
  await finishFiles({ db, bucket, stateRef, files, totals, log });
}

/** A receipt that kept its photo still points to it, so [deletePhotos] leaves it. */
async function finishFiles({ db, bucket, stateRef, files, totals, log }) {
  if (!files.length) return;
  const failed = await deletePhotos({ db, bucket, paths: files, totals, log });
  totals.failed += failed.length;
  const gone = files.filter((p) => !failed.includes(p));
  if (gone.length) await stateRef.set({ files: FieldValue.arrayRemove(...gone) }, { merge: true });
}

async function deleteWhatsappTraces(db, receipt) {
  for (const id of [receipt.waha_message_id, receipt.whatsapp_message_id].map(str).filter(Boolean)) {
    for (const name of ["whatsapp_inbound_messages", "whatsapp_message_status", "whatsapp_outbox"]) {
      await db.collection(name).doc(safeDocId(id)).delete();
    }
  }
}

/** The fields the decision needs, for a page that only counts. */
const COUNT_FIELDS = [
  "campaignId", "event_id", "companySlug", "timestamp", "privacy_hold", "customer_removed_at",
  "storage_path", "storage_paths",
];

/** Receipts of one campaign, page by page; very old ones carry only `event_id`. */
async function* receiptPages(db, eventId, fields) {
  for (const key of ["campaignId", "event_id"]) {
    let last = null;
    for (;;) {
      let q = db.collection(RECEIPTS).where(key, "==", eventId).orderBy(FieldPath.documentId())
        .limit(fields ? 300 : PAGE);
      if (fields) q = q.select(...fields);
      if (last) q = q.startAfter(last);
      const page = await q.get();
      yield page.docs.filter((d) => {
        const r = d.data();
        return key === "campaignId" || !str(r.campaignId);
      });
      if (page.empty) break;
      last = page.docs[page.docs.length - 1];
    }
  }
}

/** "done", "held", "recent" or "clean" (= to be cleaned). */
function stateOf(receipt, nowMs) {
  if (receipt.customer_removed_at) return "done";
  if (receipt.privacy_hold === true) return "held";
  const at = toMillis(receipt.timestamp);
  return at != null && at >= recentSinceMs(nowMs) ? "recent" : "clean";
}

const messagesOf = (db, eventId) => ["whatsapp_inbound_messages", "whatsapp_sender_links"]
  .map((name) => db.collection(name).where("campaignId", "==", eventId));

/**
 * [docs] and every other receipt of the same customers in the campaign, in
 * pages. Their codes change together: a customer half with the phone and half
 * with the code would count as two in the portal, for a day when the run stops
 * in between.
 */
async function* customerPages(db, eventId, docs) {
  const seen = new Set(docs.map((d) => d.id));
  const others = [];
  const asked = new Set();
  await pool(docs, async (d) => {
    const data = d.data();
    const key = PHONE_FIELDS.find((k) => str(data[k]) && str(data[k]) !== "null");
    if (!key || asked.has(`${key}|${data[key]}`)) return;
    asked.add(`${key}|${data[key]}`);
    const same = await db.collection(RECEIPTS).where("campaignId", "==", eventId).where(key, "==", data[key]).select().get();
    for (const o of same.docs) if (!seen.has(o.id)) { seen.add(o.id); others.push(o.ref); }
  });
  yield docs;
  for (let i = 0; i < others.length; i += PAGE) {
    yield (await db.getAll(...others.slice(i, i + PAGE))).filter((d) => d.exists);
  }
}

async function countCampaign(db, event) {
  const out = { receipts: 0, photos: 0, held: 0, recent: 0, done: 0, messages: 0 };
  const photos = new Set();
  for await (const docs of receiptPages(db, event.id, COUNT_FIELDS)) {
    for (const d of docs) {
      const state = stateOf(d.data(), event.nowMs);
      out[state === "clean" ? "receipts" : state]++;
      if (state === "clean") photoPaths(d.data(), "").forEach((p) => photos.add(p));
    }
  }
  out.photos = photos.size;
  for (const q of messagesOf(db, event.id)) out.messages += (await q.count().get()).data().count;
  return out;
}

async function cleanCampaign({ db, bucket, event, nowMs, untilMs, budget, totals, log }) {
  const stateRef = db.collection(STATE).doc(event.id);
  const saved = (await stateRef.get()).data() || {};
  const lastDay = lastDayOf(event);
  if (saved.lastDay === lastDay && (saved.doneAt || saved.nextAtMs > nowMs)) return;
  // The codes of one campaign share a salt that goes when the campaign is done:
  // after that nobody can tell which phone a code came from.
  const salt = saved.salt || crypto.randomBytes(32).toString("hex");
  await stateRef.set({ lastDay, salt, doneAt: null, nextAtMs: 0 }, { merge: true });
  const codeOf = (_, phone) => crypto.createHmac("sha256", salt).update(phone).digest("hex").slice(0, 12);
  const allow = (freshEvent, receipt) => isDue(freshEvent, nowMs) && stateOf(receipt, nowMs) === "clean";
  const mine = { receipts: 0, photos: 0, held: 0, recent: 0, done: 0, kept: 0, failed: 0 };
  const add = () => { for (const k of Object.keys(mine)) totals[k] = (totals[k] || 0) + mine[k]; };

  await finishFiles({ db, bucket, stateRef, files: list(saved.files), totals: mine, log });
  for await (const docs of receiptPages(db, event.id)) {
    if (Date.now() > untilMs || budget.left <= 0) { totals.unfinished = true; add(); return; }
    const todo = [];
    for (const d of docs) {
      const state = stateOf(d.data(), nowMs);
      if (state === "clean") todo.push(d);
      else mine[state]++;
    }
    // Finished once started, over the limit too: no customer is left in halves.
    for await (const some of customerPages(db, event.id, todo)) {
      const now = some.filter((d) => stateOf(d.data(), nowMs) === "clean");
      budget.left -= now.length;
      await cleanReceipts({
        db, bucket, docs: now, stateRef, allow, codeOf, keepNewerThanMs: recentSinceMs(nowMs), totals: mine, log,
      });
    }
  }

  const fresh = await db.collection("events").doc(event.id).get();
  if (!isDue(fresh.data(), nowMs)) { add(); return; }
  for (const q of messagesOf(db, event.id)) {
    for (const d of (await q.select().get()).docs) await d.ref.delete();
  }
  await deleteLeftoverPhotos({ db, bucket, event, nowMs, totals: mine, log });
  add();
  const open = mine.held + mine.recent + mine.kept + mine.failed > 0;
  await stateRef.set(open
    ? { nextAtMs: nowMs + (mine.failed ? 0 : RECHECK_MS) }
    : { doneAt: FieldValue.serverTimestamp(), salt: FieldValue.delete(), files: FieldValue.delete() }, { merge: true });
}

/** Photos in the campaign's own folder that no receipt points to (their receipt was deleted). */
async function deleteLeftoverPhotos({ db, bucket, event, nowMs, totals, log }) {
  const slug = str(event.companySlug);
  if (!slug || slug.includes("/") || event.id.includes("/")) return;
  const [files] = await bucket.getFiles({ prefix: `receipts/${slug}/${event.id}/` });
  const old = files.filter((f) => Date.parse((f.metadata && f.metadata.timeCreated) || "") < recentSinceMs(nowMs));
  totals.failed += (await deletePhotos({ db, bucket, paths: old.map((f) => f.name), totals, log })).length;
}

/** "count", "delete", or "off" for anything else, an error included. */
async function readMode(db) {
  try {
    const snap = await db.collection(STATE).doc(SWITCH_DOC).get();
    const mode = snap.exists ? snap.data().mode : null;
    return MODES.has(mode) ? mode : "off";
  } catch {
    return "off";
  }
}

async function runCustomerDataCleanup({
  db, bucket, nowMs = Date.now(), maxReceipts = MAX_RECEIPTS_PER_RUN, maxRunMs = MAX_RUN_MS, log = console,
}) {
  const mode = await readMode(db);
  if (mode === "off") return { mode };
  const events = (await db.collection("events").select("eventName", "companySlug", "isActive", "startDate", "endDate").get())
    .docs.map((d) => ({ ...d.data(), id: d.id }));
  const due = events.filter((e) => isDue(e, nowMs)).sort((a, b) => dueAtMs(a) - dueAtMs(b));
  const totals = { mode, campaigns: due.length };

  if (mode === "count") {
    const campaigns = [];
    for (const event of due) {
      campaigns.push({
        id: event.id, name: str(event.eventName), lastDay: lastDayOf(event),
        ...await countCampaign(db, { ...event, nowMs }),
      });
    }
    for (const c of campaigns) for (const k of ["receipts", "photos", "held", "recent", "done"]) totals[k] = (totals[k] || 0) + c[k];
    await db.collection(STATE).doc(REPORT_DOC).set({
      at: FieldValue.serverTimestamp(), totals, campaigns,
      // Kept for ever unless someone gives them an end date.
      noEndDate: events.filter((e) => dueAtMs(e) == null).map((e) => ({ id: e.id, name: str(e.eventName) })),
    });
    return totals;
  }

  const budget = { left: maxReceipts };
  const untilMs = Date.now() + maxRunMs;
  for (const event of due) {
    if (Date.now() > untilMs || budget.left <= 0) { totals.unfinished = true; break; }
    try {
      await cleanCampaign({ db, bucket, event, nowMs, untilMs, budget, totals, log });
    } catch (e) {
      totals.failed = (totals.failed || 0) + 1;
      log.error("campaign customer data cleanup failed", { eventId: event.id, error: str((e && e.message) || e) });
    }
  }
  return totals;
}

// ------------------------------------------------------- one customer's request

/** The ways one Egyptian mobile is stored; other numbers only as typed. */
function phoneForms(raw) {
  const digits = westernDigits(str(raw)).replace(/\D/g, "");
  const m = /^(?:0020|20|0)?(1[0125]\d{8})$/.exec(digits);
  if (!m) return digits.length >= 8 ? [digits, `+${digits}`] : [];
  return [`0${m[1]}`, `20${m[1]}`, `+20${m[1]}`, `0020${m[1]}`, m[1]];
}

/**
 * What a customer asked to be deleted, by phone, in any campaign that is over:
 * stopped and past its last day. A paused campaign can start again, so its
 * receipts wait like those of a running one, and so do those of a stopped
 * campaign with no end date (give it one first). Receipts on hold stay.
 * Reads only unless [apply]. Never returns the phone or the name.
 */
async function removeOneCustomer({ db, bucket, phone, apply = false, nowMs = Date.now(), log = console }) {
  const forms = phoneForms(phone);
  if (!forms.length) throw new Error("not a phone number");
  const found = new Map();
  for (const key of PHONE_FIELDS) {
    const snap = await db.collection(RECEIPTS).where(key, "in", forms).get();
    for (const d of snap.docs) found.set(d.id, d);
  }
  const captures = (await db.collection("receipt_inbox").where("customerPhone", "in", forms).get()).docs;
  const events = new Map();
  for (const d of [...found.values(), ...captures]) {
    const id = str(d.data().campaignId) || str(d.data().event_id);
    if (id && !id.includes("/") && !events.has(id)) events.set(id, (await db.collection("events").doc(id).get()).data() || null);
  }
  const allow = (event, receipt) => receipt.privacy_hold !== true && isOver(event, nowMs);
  const eventOf = (d) => events.get(str(d.data().campaignId) || str(d.data().event_id));
  const docs = [...found.values()].filter((d) => allow(eventOf(d), d.data()));
  // A receipt that stays keeps the record of its photo too.
  const kept = new Set([...found.values()].filter((d) => !docs.includes(d)).map((d) => str(d.data().capture_id)));
  const inbox = captures.filter((d) => isOver(eventOf(d), nowMs) && !kept.has(d.id));
  const extra = [];
  for (const form of forms) extra.push(await db.collection("whatsapp_sender_links").doc(form).get());
  const messages = (await db.collection("whatsapp_inbound_messages").where("phone", "in", forms).select().get()).docs;
  const contacts = (await db.collection("marketing_contacts").where("cleanPhone", "in", forms).select().get()).docs;
  const others = [...extra.filter((s) => s.exists), ...messages, ...contacts];
  const out = {
    applied: apply, receipts: docs.length, waiting: found.size - docs.length,
    inbox: inbox.length, inboxWaiting: captures.length - inbox.length,
    marketingContacts: contacts.length, whatsapp: others.length - contacts.length,
  };
  if (!apply) return out;

  const codes = new Map();
  const codeOf = (eventId) => {
    if (!codes.has(eventId)) codes.set(eventId, crypto.randomBytes(6).toString("hex"));
    return codes.get(eventId);
  };
  const totals = { receipts: 0, photos: 0, recent: 0, kept: 0, failed: 0 };
  const stateRef = db.collection(STATE).doc("_request");
  const left = list(((await stateRef.get()).data() || {}).files);
  await finishFiles({ db, bucket, stateRef, files: left, totals, log });
  for (let i = 0; i < docs.length; i += PAGE) {
    await cleanReceipts({ db, bucket, docs: docs.slice(i, i + PAGE), stateRef, allow, codeOf, totals, log });
  }
  for (const d of inbox) {
    // The photos first: while the record is there, the next run finds them.
    const slug = str(d.data().companySlug);
    const [photos] = slug && !slug.includes("/")
      ? await bucket.getFiles({ prefix: `receipts/${slug}/inbox/${d.id}_part` }) : [[]];
    const failed = await deletePhotos({ db, bucket, paths: photos.map((f) => f.name), totals, log });
    totals.failed += failed.length;
    if (!failed.length) await d.ref.delete();
  }
  for (const d of others) await d.ref.delete();
  return { ...out, ...totals, waiting: out.waiting + totals.kept };
}

module.exports = {
  STATE, SWITCH_DOC, REPORT_DOC, KEEP_MONTHS,
  dueAtMs, isDue, isOver, stateOf, photoPaths, withoutCustomer, phoneForms, readMode, runCustomerDataCleanup, removeOneCustomer,
};
