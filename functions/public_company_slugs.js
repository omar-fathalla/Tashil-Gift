/**
 * TAG-71: what a rep-link (anonymous) session may read.
 *
 * 1. public_company_slugs/{slug}: one doc per catalog slug of a company with
 *    at least one running campaign. Rules let anonymous sessions read
 *    company_products / company_products_meta only for those slugs. Only the
 *    server writes it (trigger on events/{id} + scripts/reconcile_public_company_slugs.js).
 * 2. listCampaignBranches: the branches of a running campaign that has no
 *    branchIds and no retailChainId (anonymous sessions can no longer list
 *    the whole branches collection). Same result as the app's
 *    RetailChainsService.getBranchesForEvent, reduced to the fields the
 *    receipt scan uses.
 */
const { HttpsError } = require("firebase-functions/v2/https");
const { FieldValue } = require("firebase-admin/firestore");
const { consumeRateLimit, clientKey, RateLimitError } = require("./rate_limit");

const COLLECTION = "public_company_slugs";
/**
 * Review 939789a0 note 1: the narrowed anonymous reads in firestore.rules
 * apply only while public_company_slugs/_ready exists. Without it anonymous
 * reads stay as before TAG-71, so a release can put rules, trigger and
 * Hosting live in any order. The reconcile script writes it (--enable-rules)
 * after the backfill and after the new Hosting is live; deleting it
 * (--disable-rules) is the rollback. Never a company slug.
 */
const SENTINEL_ID = "_ready";

/** Same as CompanyCatalogCache.catalogSlugs (lib/core/services/company_catalog_cache.dart). */
function catalogSlugs(companySlug) {
  const clean = String(companySlug == null ? "" : companySlug).trim().toLowerCase();
  if (clean === "512" || clean === "unilever" || clean === "يونيليفر") return ["512", "unilever"];
  if (!clean || clean.includes("/") || clean.length > 128 || clean === SENTINEL_ID) return [];
  return [clean];
}

/**
 * The one "running campaign" condition shared by the trigger, the reconcile
 * script, the callable and the prod count. Same defaults as EventModel
 * (isActive ?? true, isPromoterActive ?? isActive ?? true). Dates are not
 * checked: autoCloseExpiredCampaigns sets isActive=false after the end day.
 */
function isCampaignRunning(d) {
  if (!d) return false;
  const isActive = d.isActive == null ? true : d.isActive;
  const isPromoterActive = d.isPromoterActive == null ? isActive : d.isPromoterActive;
  return isActive === true && isPromoterActive === true;
}

/** Early exit: only these fields change the public slug set. */
function shouldRecompute(before, after) {
  if (!before || !after) return true; // create / delete
  for (const k of ["isActive", "isPromoterActive", "companySlug"]) {
    if (JSON.stringify(before[k] == null ? null : before[k]) !== JSON.stringify(after[k] == null ? null : after[k])) {
      return true;
    }
  }
  return false;
}

/** Slugs touched by one event write (old and new company). */
function affectedSlugs(before, after) {
  return [...new Set([
    ...catalogSlugs(before && before.companySlug),
    ...catalogSlugs(after && after.companySlug),
  ])];
}

/** slug -> sorted ids of running campaigns, from [{id, data}]. */
function runningSlugMap(events) {
  const map = new Map();
  for (const ev of events) {
    if (!isCampaignRunning(ev.data)) continue;
    for (const slug of catalogSlugs(ev.data.companySlug)) {
      if (!map.has(slug)) map.set(slug, []);
      map.get(slug).push(ev.id);
    }
  }
  for (const ids of map.values()) ids.sort();
  return map;
}

/**
 * Plan for the given slugs (or every slug when `onlySlugs` is null):
 * set a doc for running slugs, delete the rest. `existing` = Map slug -> data.
 */
function planPublicSlugs(events, existing, onlySlugs = null) {
  const running = runningSlugMap(events);
  const scope = onlySlugs ? new Set(onlySlugs) : new Set([...running.keys(), ...existing.keys()]);
  const set = [];
  const del = [];
  const skip = [];
  for (const slug of [...scope].sort()) {
    const ids = running.get(slug);
    const cur = existing.get(slug);
    if (ids && ids.length) {
      const same = cur && Array.isArray(cur.eventIds) && JSON.stringify(cur.eventIds) === JSON.stringify(ids);
      (same ? skip : set).push({ slug, eventIds: ids });
    } else if (cur) {
      del.push({ slug });
    } else {
      skip.push({ slug, eventIds: [] });
    }
  }
  return { set, delete: del, skip };
}

async function readAllEvents(db) {
  // Few hundred campaign docs at most; select() keeps the read small.
  const snap = await db.collection("events").select("isActive", "isPromoterActive", "companySlug").get();
  return snap.docs.map((d) => ({ id: d.id, data: d.data() || {} }));
}

async function readExisting(db, slugs) {
  const existing = new Map();
  if (slugs) {
    const snaps = await Promise.all(slugs.map((s) => db.collection(COLLECTION).doc(s).get()));
    snaps.forEach((s, i) => { if (s.exists) existing.set(slugs[i], s.data() || {}); });
  } else {
    const snap = await db.collection(COLLECTION).get();
    for (const d of snap.docs) {
      if (d.id !== SENTINEL_ID) existing.set(d.id, d.data() || {});
    }
  }
  return existing;
}

async function applyPlan(db, plan) {
  const writes = [];
  for (const { slug, eventIds } of plan.set) {
    writes.push(db.collection(COLLECTION).doc(slug).set({
      slug, eventIds, updatedAt: FieldValue.serverTimestamp(),
    }));
  }
  for (const { slug } of plan.delete) writes.push(db.collection(COLLECTION).doc(slug).delete());
  await Promise.all(writes);
}

function planChanges(plan) {
  return plan.set.length + plan.delete.length;
}

/**
 * Recomputes the given slugs from all events (idempotent; no slug/isActive query).
 *
 * Review 939789a0 note 2: no transaction on purpose (it would lock every
 * events doc that claims write to). Instead, after writing, read again and
 * re-apply until the plan is empty (at most `verifyRounds` writes, each one
 * checked by a fresh read; a warning if it is still not settled). Two triggers for
 * the same company racing (one campaign closes, one opens): each re-reads
 * after its own write, and the one that writes last re-reads after both
 * event writes are committed, so the doc ends right.
 */
async function recomputePublicSlugs(db, slugs, { verifyRounds = 3 } = {}) {
  const empty = { set: [], delete: [], skip: [], rounds: 0, settled: true };
  if (!slugs.length) return empty;
  // Up to `verifyRounds` writes; each write is followed by a fresh read, so
  // the last write is always checked. Returns the first plan (what changed)
  // plus rounds and whether the final read found nothing left to do.
  let first = null;
  let rounds = 0;
  let settled = false;
  for (;;) {
    const [events, existing] = await Promise.all([readAllEvents(db), readExisting(db, slugs)]);
    const plan = planPublicSlugs(events, existing, slugs);
    if (!first) first = plan;
    if (!planChanges(plan)) { settled = true; break; }
    if (rounds >= verifyRounds) {
      console.warn("[publicSlugs] still changing after verify rounds", {
        slugs, rounds, set: plan.set.map((r) => r.slug), delete: plan.delete.map((r) => r.slug),
      });
      break;
    }
    await applyPlan(db, plan);
    rounds += 1;
  }
  return { ...first, rounds, settled };
}

/** Full reconcile (script). dryRun by default. */
async function reconcilePublicSlugs(db, { apply = false } = {}) {
  const [events, existing] = await Promise.all([readAllEvents(db), readExisting(db, null)]);
  const plan = planPublicSlugs(events, existing, null);
  if (apply) await applyPlan(db, plan);
  return plan;
}

/** Writes (enable) or deletes (disable) the rules sentinel. */
async function setRulesSentinel(db, enabled) {
  const ref = db.collection(COLLECTION).doc(SENTINEL_ID);
  if (enabled) {
    await ref.set({ enabledAt: FieldValue.serverTimestamp(), note: "TAG-71 anonymous read scope on" });
  } else {
    await ref.delete();
  }
}

async function isRulesSentinelSet(db) {
  return (await db.collection(COLLECTION).doc(SENTINEL_ID).get()).exists;
}

// ---------------------------------------------------------------- branches

const BRANCH_LIMITS = { maxBranches: 5000 };

function toEnglishDigits(s) {
  return String(s)
    .replace(/[٠-٩]/g, (c) => String(c.charCodeAt(0) - 0x0660))
    .replace(/[۰-۹]/g, (c) => String(c.charCodeAt(0) - 0x06f0))
    .replace(/٫/g, ".")
    .replace(/،/g, ".");
}

const s = (v) => (v == null ? "" : String(v));

function signatureOf(data) {
  const sig = data.receiptSignature;
  return sig && typeof sig === "object" && !Array.isArray(sig) ? sig : null;
}

function createdMs(data) {
  const c = data.createdAt;
  if (c && typeof c.toMillis === "function") return c.toMillis();
  if (c instanceof Date) return c.getTime();
  return Date.UTC(2000, 0, 1);
}

/** The key two docs of the same branch share in RetailChainsService._deduplicateBranchList. */
function branchKey(d) {
  const chainId = s(d.retailChainId).trim().toLowerCase();
  const cleanCode = toEnglishDigits(s(d.branchCode).trim().toLowerCase());
  const cleanName = s(d.branchName).trim().toLowerCase();
  const sig = signatureOf(d);
  const storeId = sig ? toEnglishDigits(s(sig.storeId).trim().toLowerCase()) : "";
  // 'DEF' never matches after toLowerCase; kept so the result equals the app's.
  if (cleanCode && cleanCode !== "DEF" && cleanCode !== "0") return `${chainId}:code:${cleanCode}`;
  if (storeId) return `${chainId}:store:${storeId}`;
  return `${chainId}:name:${cleanName}`;
}

/** True when [cur] replaces [existing] as the doc that stands for the branch. */
function preferBranch(existing, cur) {
  const exHas = signatureOf(existing) != null;
  const curHas = signatureOf(cur) != null;
  if (exHas !== curHas) return curHas;
  return createdMs(cur) > createdMs(existing);
}

/** Same as RetailChainsService._deduplicateBranchList (incl. its 'DEF' check after lowercase). */
function dedupeBranches(list) {
  const unique = new Map();
  for (const b of list) {
    const key = branchKey(b.data);
    const existing = unique.get(key);
    if (!existing || preferBranch(existing.data, b.data)) unique.set(key, b);
  }
  const out = [...unique.values()];
  const name = (b) => s(b.data.branchName);
  out.sort((a, b) => (name(a) < name(b) ? -1 : name(a) > name(b) ? 1 : 0));
  return out;
}

/** Same as RetailChainsService.getBranchesForEvent, on [{id, data}] of all branches. */
function branchesForEvent(allRaw, { retailChainId = "", branchIds = [], branchNames = [] } = {}) {
  const all = dedupeBranches(allRaw);
  if (!all.length) return [];
  const chainIds = new Set(s(retailChainId).split(/[,،]/).map((x) => x.trim().toLowerCase()).filter(Boolean));
  const ids = new Set((branchIds || []).map((x) => s(x).trim().toLowerCase()).filter(Boolean));
  const names = new Set((branchNames || []).map((x) => s(x).trim().toLowerCase()).filter(Boolean));
  if (!chainIds.size && !ids.size && !names.size) return all;
  const filtered = all.filter((b) =>
    ids.has(b.id.trim().toLowerCase())
    || names.has(s(b.data.branchName).trim().toLowerCase())
    || chainIds.has(s(b.data.retailChainId).trim().toLowerCase()));
  return dedupeBranches(filtered.length ? filtered : all);
}

/** Only what the scan uses (registeredBranches + branch matching). No commercialReg. */
function projectBranch(b) {
  const d = b.data;
  const out = {
    id: b.id,
    branchName: s(d.branchName),
    branchCode: s(d.branchCode).trim(),
    retailChainId: s(d.retailChainId),
    retailChainName: s(d.retailChainName),
    city: s(d.city),
    address: s(d.address),
  };
  const sig = signatureOf(d);
  if (sig) {
    out.receiptSignature = {
      storeId: s(sig.storeId),
      receiptPattern: s(sig.receiptPattern),
      posNumberPattern: s(sig.posNumberPattern),
      taxNumber: s(sig.taxNumber),
      hotline: s(sig.hotline),
      headerKeywords: Array.isArray(sig.headerKeywords) ? sig.headerKeywords.map((k) => s(k)) : [],
    };
  }
  return out;
}

async function listCampaignBranchesHandler(db, request) {
  if (!request.app) throw new HttpsError("failed-precondition", "App Check token is required.");
  if (!request.auth || !request.auth.uid) throw new HttpsError("unauthenticated", "Sign-in is required.");
  const data = request.data || {};
  const eventId = typeof data.eventId === "string" ? data.eventId.trim() : "";
  if (!eventId || eventId.length > 128 || eventId.includes("/")) {
    throw new HttpsError("invalid-argument", "eventId is required.");
  }
  try {
    await consumeRateLimit({
      db,
      scope: "campaignBranches",
      key: clientKey({ uid: request.auth.uid, rawRequest: request.rawRequest }),
    });
  } catch (err) {
    if (err instanceof RateLimitError) throw new HttpsError("resource-exhausted", err.message);
    throw new HttpsError("unavailable", "Rate limit check unavailable.");
  }
  const evSnap = await db.collection("events").doc(eventId).get();
  if (!evSnap.exists) throw new HttpsError("not-found", "Campaign not found.");
  const ev = evSnap.data() || {};
  if (!isCampaignRunning(ev)) throw new HttpsError("permission-denied", "Campaign is not open to reps.");

  const snap = await db.collection("branches").limit(BRANCH_LIMITS.maxBranches).get();
  if (snap.size >= BRANCH_LIMITS.maxBranches) {
    // Review 939789a0 note 3: the app's getAllBranches has no limit; make a gap visible.
    console.warn("[listCampaignBranches] branches read hit the limit; result may differ from getAllBranches", {
      eventId, limit: BRANCH_LIMITS.maxBranches,
    });
  }
  const all = snap.docs.map((d) => ({ id: d.id, data: d.data() || {} }));
  const list = branchesForEvent(all, {
    retailChainId: ev.retailChainId,
    branchIds: Array.isArray(ev.branchIds) ? ev.branchIds : [],
    branchNames: Array.isArray(ev.branchNames) ? ev.branchNames : [],
  });
  return { branches: list.map(projectBranch) };
}

module.exports = {
  COLLECTION,
  SENTINEL_ID,
  setRulesSentinel,
  isRulesSentinelSet,
  catalogSlugs,
  isCampaignRunning,
  shouldRecompute,
  affectedSlugs,
  runningSlugMap,
  planPublicSlugs,
  recomputePublicSlugs,
  reconcilePublicSlugs,
  toEnglishDigits,
  branchKey,
  preferBranch,
  dedupeBranches,
  branchesForEvent,
  projectBranch,
  listCampaignBranchesHandler,
};
