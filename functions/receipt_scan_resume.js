"use strict";

/**
 * TAG-118: lets a rep's receipt scan survive a locked phone screen.
 *
 * When the screen locks mid-scan the browser drops the callable connection,
 * but geminiGenerate keeps running and finishes. The app sends a random
 * `scanId` per scan run; the server keeps the finished answer for a short
 * time under a key bound to (uid, scanId, exact request). When the page comes
 * back it re-sends the SAME request with the SAME scanId and gets the stored
 * answer without a second model call.
 *
 * A new upload, a retake (2.0.171 near miss) or the silent session retry
 * always carries a new scanId, so a stored answer is never reused for it.
 *
 * Everything here is fail-open: a Firestore problem never fails a scan, it
 * only means the scan runs exactly like before this ticket.
 */

const crypto = require("node:crypto");
const { HttpsError } = require("firebase-functions/v2/https");

const COLLECTION = "receipt_scan_results";
const RESUMABLE_TIERS = new Set(["receipt_fast", "receipt_deep"]);
const SCAN_ID_PATTERN = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

/** How long a finished answer can be picked up again. */
const RESULT_TTL_MS = 15 * 60 * 1000;
/** A pending marker older than this belongs to a call that is long gone. */
const PENDING_FRESH_MS = 60 * 1000;
/** Extra time past the model deadline for the first call to write `done`. */
const PENDING_GRACE_MS = 3000;
/**
 * The app gives up on a callable after 45s (`callableTimeout`); a waiting
 * request must answer before that.
 */
const CLIENT_BUDGET_MS = 42000;
const POLL_INTERVAL_MS = 1000;
/** Stay well under Firestore's 1 MiB document limit (UTF-8 bytes: Arabic is 2 bytes a letter). */
const MAX_STORED_BYTES = 900 * 1024;

/**
 * The scan id of a request that may be resumed, or null.
 * Only explicit receipt tiers with a well-formed uuid qualify (TAG-118 note 3).
 */
function resumeScanId(data) {
  if (!data || typeof data !== "object") return null;
  if (!RESUMABLE_TIERS.has(data.tier)) return null;
  const id = data.scanId;
  if (typeof id !== "string" || id.length !== 36 || !SCAN_ID_PATTERN.test(id)) return null;
  return id.toLowerCase();
}

/** The request without its scanId: what the model actually sees. */
function requestWithoutScanId(data) {
  const copy = { ...data };
  delete copy.scanId;
  return copy;
}

/**
 * sha256 over uid + scanId + the exact request. Another rep, another scan,
 * another image or another prompt all give a different key.
 */
function scanResultKey(uid, scanId, data) {
  const requestHash = crypto.createHash("sha256").update(JSON.stringify(requestWithoutScanId(data))).digest("hex");
  return crypto.createHash("sha256").update(`${uid}\n${scanId}\n${requestHash}`).digest("hex");
}

/** Only what the app reads: the text parts of the first candidate. */
function slimResponse(response) {
  const candidates = response && Array.isArray(response.candidates) ? response.candidates : [];
  const first = candidates[0];
  const parts = first && first.content && Array.isArray(first.content.parts) ? first.content.parts : [];
  const textParts = parts.filter((p) => p && typeof p.text === "string").map((p) => ({ text: p.text }));
  return { candidates: [{ content: { parts: textParts } }] };
}

/**
 * Pure: what a stored document means for this caller right now.
 * @returns {{state: "none"} | {state: "done", response: object, servedBy: string|null}
 *   | {state: "pending", createdAtMs: number}}
 */
function classifyStored(doc, uid, nowMs, pendingFreshMs = PENDING_FRESH_MS) {
  if (!doc || typeof doc !== "object") return { state: "none" };
  if (doc.uid !== uid) return { state: "none" };
  const createdAtMs = Number(doc.createdAtMs) || 0;
  if (doc.status === "done") {
    const expiresAtMs = Number(doc.expiresAtMs) || 0;
    if (expiresAtMs <= nowMs || !doc.response) return { state: "none" };
    return { state: "done", response: doc.response, servedBy: doc.servedBy || null };
  }
  if (doc.status === "pending" && nowMs - createdAtMs < pendingFreshMs) {
    return { state: "pending", createdAtMs };
  }
  return { state: "none" };
}

function sleep(ms) {
  return new Promise((resolve) => setTimeout(resolve, ms));
}

/**
 * @param {object} deps
 * @param {FirebaseFirestore.Firestore} deps.db
 * @param {() => number} [deps.now]
 * @param {(ms: number) => Promise<void>} [deps.wait]
 * @param {(ms: number) => any} [deps.toTimestamp] Firestore Timestamp for the TTL field.
 * @param {string} [deps.fn] the function's name in the logs
 * @param {(response: object) => object} [deps.slim] what is stored of an answer
 * @param {number} [deps.pendingFreshMs]
 * @param {number} [deps.clientBudgetMs]
 */
function createScanResume({
  db, now = Date.now, wait = sleep, toTimestamp = null,
  fn = "geminiGenerate", slim = slimResponse, pendingFreshMs = PENDING_FRESH_MS, clientBudgetMs = CLIENT_BUDGET_MS,
}) {
  const ref = (key) => db.collection(COLLECTION).doc(key);

  /** Drop the pending marker after a failed call. Never throws. */
  async function clearPending(key) {
    try {
      await ref(key).delete();
    } catch (err) {
      console.warn(JSON.stringify({ fn, event: "scan_resume_clear_failed", code: err && err.code }));
    }
  }

  /** Read the stored state. Throws on Firestore errors (caller fails open). */
  async function lookup(key, uid) {
    const snap = await ref(key).get();
    return classifyStored(snap.exists ? snap.data() : null, uid, now(), pendingFreshMs);
  }

  /**
   * Atomically claim the key for this call. Returns "claimed" when this call
   * should run the model, or the existing state ("done"/"pending").
   * Throws on Firestore errors (caller fails open).
   */
  async function claim(key, uid) {
    return db.runTransaction(async (tx) => {
      const snap = await tx.get(ref(key));
      const t = now();
      const existing = classifyStored(snap.exists ? snap.data() : null, uid, t, pendingFreshMs);
      if (existing.state !== "none") return existing;
      if (snap.exists && snap.data() && snap.data().uid !== uid) {
        // Cannot happen (uid is in the key) - never overwrite another rep's doc.
        return { state: "foreign" };
      }
      tx.set(ref(key), {
        uid,
        status: "pending",
        createdAtMs: t,
        expiresAtMs: t + RESULT_TTL_MS,
        ...(toTimestamp ? { expiresAt: toTimestamp(t + RESULT_TTL_MS) } : {}),
      });
      return { state: "claimed" };
    });
  }

  /**
   * Wait for the first call of this scan to finish, without calling the model.
   * Answers before the app's callable gives up.
   */
  async function waitForPending(key, uid, createdAtMs, requestStartedAtMs, modelTimeoutMs) {
    const until = Math.min(createdAtMs + modelTimeoutMs + PENDING_GRACE_MS, requestStartedAtMs + clientBudgetMs);
    while (now() < until) {
      await wait(Math.min(POLL_INTERVAL_MS, Math.max(0, until - now())));
      let state;
      try {
        state = await lookup(key, uid);
      } catch (_) {
        continue; // keep trying until the deadline
      }
      if (state.state === "done") return state;
      if (state.state !== "pending") break; // first call failed and cleared its marker
    }
    throw new HttpsError("unavailable", "The scan did not finish; please try again.");
  }

  /** Store the finished answer. Never throws. */
  async function storeDone(key, uid, response, servedBy) {
    try {
      const stored = slim(response);
      if (Buffer.byteLength(JSON.stringify(stored), "utf8") > MAX_STORED_BYTES) {
        console.warn(JSON.stringify({ fn, event: "scan_resume_store_skipped", reason: "too_large" }));
        await clearPending(key);
        return;
      }
      const t = now();
      await ref(key).set({
        uid,
        status: "done",
        response: stored,
        servedBy: servedBy || null,
        createdAtMs: t,
        expiresAtMs: t + RESULT_TTL_MS,
        ...(toTimestamp ? { expiresAt: toTimestamp(t + RESULT_TTL_MS) } : {}),
      });
    } catch (err) {
      console.warn(JSON.stringify({ fn, event: "scan_resume_store_failed", code: err && err.code }));
      // Free a waiting resume right away instead of letting it wait ~41s.
      await clearPending(key);
    }
  }

  return { fn, lookup, claim, waitForPending, storeDone, clearPending };
}

/**
 * Runs one geminiGenerate request with scan resume around it.
 *
 * Order (TAG-118 note 4): the caller has already checked App Check, auth and
 * the payload. Here: cache read (a finished answer skips the rate limit) ->
 * rate limit -> atomic claim -> model call -> store.
 *
 * @param {object} p
 * @param {string} p.uid
 * @param {object} p.data request data (with scanId)
 * @param {object|null} p.resume createScanResume() result, or null when no db
 * @param {() => Promise<void>} p.consumeRateLimit
 * @param {() => Promise<{value: object, model: string, hedged: boolean}>} p.callModel
 * @param {number} p.modelTimeoutMs
 * @param {() => number} [p.now]
 * @returns {Promise<{response: object, servedBy: string, hedged: boolean, resumed?: boolean}>}
 */
async function runWithScanResume({ uid, data, resume, consumeRateLimit, callModel, modelTimeoutMs, now = Date.now }) {
  const startedAt = now();
  const scanId = resume ? resumeScanId(data) : null;
  const fn = (resume && resume.fn) || "geminiGenerate";
  const plain = async () => {
    const outcome = await callModel();
    return { response: outcome.value, servedBy: outcome.model, hedged: outcome.hedged };
  };
  if (!scanId) {
    await consumeRateLimit();
    return plain();
  }

  const key = scanResultKey(uid, scanId, data);
  const resumed = (state) => {
    console.log(JSON.stringify({ fn, event: "scan_resumed", tier: data.tier, ms: now() - startedAt }));
    return { response: state.response, servedBy: state.servedBy, hedged: false, resumed: true };
  };

  let cacheOk = true;
  try {
    const found = await resume.lookup(key, uid);
    if (found.state === "done") return resumed(found);
  } catch (err) {
    cacheOk = false;
    console.warn(JSON.stringify({ fn, event: "scan_resume_read_failed", code: err && err.code }));
  }

  await consumeRateLimit();

  if (!cacheOk) return plain();

  let claimed;
  try {
    claimed = await resume.claim(key, uid);
  } catch (err) {
    console.warn(JSON.stringify({ fn, event: "scan_resume_claim_failed", code: err && err.code }));
    return plain();
  }
  if (claimed.state === "done") return resumed(claimed);
  if (claimed.state === "pending") {
    const done = await resume.waitForPending(key, uid, claimed.createdAtMs, startedAt, modelTimeoutMs);
    return resumed(done);
  }
  if (claimed.state !== "claimed") return plain();

  let outcome;
  try {
    outcome = await callModel();
  } catch (err) {
    await resume.clearPending(key);
    throw err;
  }
  await resume.storeDone(key, uid, outcome.value, outcome.model);
  return { response: outcome.value, servedBy: outcome.model, hedged: outcome.hedged };
}

module.exports = {
  COLLECTION,
  MAX_STORED_BYTES,
  RESULT_TTL_MS,
  PENDING_FRESH_MS,
  CLIENT_BUDGET_MS,
  resumeScanId,
  requestWithoutScanId,
  scanResultKey,
  slimResponse,
  classifyStored,
  createScanResume,
  runWithScanResume,
};
