const crypto = require("node:crypto");
const { FieldValue } = require("firebase-admin/firestore");

/**
 * Per-client fixed-window rate limiting backed by Firestore (M3).
 * One doc per (scope, client, window, bucket) in `rateLimits`; `expireAt`
 * is a Firestore TTL field so old buckets are deleted automatically.
 * Clients can never read/write this collection (see firestore.rules).
 */
const COLLECTION = "rateLimits";
const MINUTE = 60 * 1000;
const DAY = 24 * 60 * MINUTE;

const LIMITS = {
  gemini: [
    { name: "min", windowMs: MINUTE, max: 20 },
    { name: "day", windowMs: DAY, max: 200 },
  ],
  waha: [
    { name: "min", windowMs: MINUTE, max: 30 },
    { name: "day", windowMs: DAY, max: 500 },
  ],
  // wahaProxy session status / QR / screenshot / restart-start-stop-logout calls.
  // Kept separate from sending so the pairing dialog's polling can never lock an
  // admin out of restarting the session (and vice versa).
  wahaControl: [
    { name: "min", windowMs: MINUTE, max: 60 },
    { name: "day", windowMs: DAY, max: 3000 },
  ],
  // Server-side receipt duplicate checks (checkReceiptDuplicate callable).
  receiptCheck: [
    { name: "min", windowMs: MINUTE, max: 30 },
    { name: "day", windowMs: DAY, max: 300 },
  ],
  // Rep branch history (listBranchReceipts callable).
  branchReceipts: [
    { name: "min", windowMs: MINUTE, max: 30 },
    { name: "day", windowMs: DAY, max: 1500 },
  ],
  // TAG-382: the items of one receipt (listBranchReceipts with receiptId), so
  // opening receipts never uses up the list's own requests.
  branchReceiptItems: [
    { name: "min", windowMs: MINUTE, max: 60 },
    { name: "day", windowMs: DAY, max: 1500 },
  ],
  // TAG-220: gifts handed out per branch and day (branchGiftSpend callable).
  branchSpend: [
    { name: "min", windowMs: MINUTE, max: 30 },
    { name: "day", windowMs: DAY, max: 1500 },
  ],
  // TAG-71: campaign branches for all-branches campaigns (listCampaignBranches).
  campaignBranches: [
    { name: "min", windowMs: MINUTE, max: 20 },
    { name: "day", windowMs: DAY, max: 600 },
  ],
  // TAG-270: rep app sign-in lists and session check. Code attempts have their
  // own limits (rep_access.js).
  repDirectory: [
    { name: "min", windowMs: MINUTE, max: 20 },
    { name: "day", windowMs: DAY, max: 300 },
  ],
  repStatus: [
    { name: "min", windowMs: MINUTE, max: 20 },
    { name: "day", windowMs: DAY, max: 600 },
  ],
  repCodesAdmin: [
    { name: "min", windowMs: MINUTE, max: 60 },
    { name: "day", windowMs: DAY, max: 2000 },
  ],
  // TAG-319: invitation page (open/status), sign-up requests, and the super
  // admin's people actions.
  portalJoin: [
    { name: "min", windowMs: MINUTE, max: 30 },
    { name: "day", windowMs: DAY, max: 500 },
  ],
  portalJoinSubmit: [
    { name: "min", windowMs: MINUTE, max: 6 },
    { name: "day", windowMs: DAY, max: 40 },
  ],
  // TAG-328: a new password by phone code, and deleting the own account.
  portalSelf: [
    { name: "min", windowMs: MINUTE, max: 6 },
    { name: "day", windowMs: DAY, max: 40 },
  ],
  portalPeopleAdmin: [
    { name: "min", windowMs: MINUTE, max: 60 },
    { name: "day", windowMs: DAY, max: 2000 },
  ],
  // TAG-324: the app asks for the person's companies on every start and
  // return, and once per switch. Password tries have login_throttle.js.
  portalSession: [
    { name: "min", windowMs: MINUTE, max: 30 },
    { name: "day", windowMs: DAY, max: 1000 },
  ],
  // TAG-323: what a branch marketing user reads (marketingView callable).
  marketingView: [
    { name: "min", windowMs: MINUTE, max: 60 },
    { name: "day", windowMs: DAY, max: 3000 },
  ],
  // Winner WhatsApp sends (sendWinnerWhatsApp) per uid/IP and per company.
  branchAlloc: [
    { name: "min", windowMs: MINUTE, max: 20 },
    { name: "day", windowMs: DAY, max: 500 },
  ],
  winnerWa: [
    { name: "min", windowMs: MINUTE, max: 10 },
    { name: "day", windowMs: DAY, max: 200 },
  ],
  winnerWaCompany: [
    { name: "min", windowMs: MINUTE, max: 60 },
    { name: "day", windowMs: DAY, max: 3000 },
  ],
  // Inbound WhatsApp messages per sender phone (wahaWebhook).
  wahaSender: [
    { name: "min", windowMs: MINUTE, max: 10 },
    { name: "day", windowMs: DAY, max: 150 },
  ],
};

class RateLimitError extends Error {
  constructor(scope, window, retryAfterSec) {
    super(`Rate limit exceeded (${scope}/${window}). Retry in ${retryAfterSec}s.`);
    this.code = 429;
    this.scope = scope;
    this.window = window;
    this.retryAfterSec = retryAfterSec;
  }
}

function hash(value) {
  return crypto.createHash("sha256").update(String(value)).digest("hex").slice(0, 32);
}

/** First client IP: X-Forwarded-For (set by Google front end) or socket. */
function clientIp(rawRequest) {
  if (!rawRequest) return "";
  const xff = rawRequest.headers && rawRequest.headers["x-forwarded-for"];
  if (typeof xff === "string" && xff.trim()) return xff.split(",")[0].trim();
  return rawRequest.ip || (rawRequest.socket && rawRequest.socket.remoteAddress) || "";
}

/**
 * Client key: Firebase Auth uid when present (reps get an anonymous uid on
 * public links), else a hash of the client IP. App Check `sub` is the app id,
 * shared by every device, so it is not used as a key.
 */
function clientKey({ uid, rawRequest }) {
  if (uid) return "uid:" + uid;
  const ip = clientIp(rawRequest);
  return "ip:" + hash(ip || "unknown");
}

function windowRefs({ db, scope, key, now, windows }) {
  const keyHash = hash(key);
  return windows.map((w) => {
    const bucket = Math.floor(now / w.windowMs);
    return {
      w,
      bucket,
      ref: db.collection(COLLECTION).doc(`${scope}_${keyHash}_${w.name}_${bucket}`),
    };
  });
}

const countOf = (snap) => (snap.exists ? Number((snap.data() || {}).count) || 0 : 0);

/** Throws RateLimitError when any window is already at its max. */
function assertBelowMax(scope, refs, counts, now) {
  for (let i = 0; i < refs.length; i++) {
    if (counts[i] >= refs[i].w.max) {
      const resetAt = (refs[i].bucket + 1) * refs[i].w.windowMs;
      throw new RateLimitError(scope, refs[i].w.name, Math.max(1, Math.ceil((resetAt - now) / 1000)));
    }
  }
}

const counterDoc = (scope, r, count) => ({
  scope,
  window: r.w.name,
  count,
  expireAt: new Date((r.bucket + 1) * r.w.windowMs + r.w.windowMs),
});

/**
 * The same counters without a transaction (TAG-237), for read-only calls: the
 * caller reads [refs] together with its own documents, checks them, then adds
 * one. Calls at the same moment never fail each other as they do in
 * consumeRateLimit, so a burst can pass the max by the calls already running.
 * Not for anything that writes, sends or costs money.
 */
function softRateLimit({ db, scope, key, now = Date.now() }) {
  const windows = LIMITS[scope];
  if (!db || !windows) throw new Error("softRateLimit: missing db or scope");
  const refs = windowRefs({ db, scope, key, now, windows });
  return {
    refs: refs.map((r) => r.ref),
    check: (snaps) => assertBelowMax(scope, refs, snaps.map(countOf), now),
    add: () => {
      const batch = db.batch();
      for (const r of refs) batch.set(r.ref, counterDoc(scope, r, FieldValue.increment(1)), { merge: true });
      return batch.commit();
    },
  };
}

/**
 * Atomically increments every window counter for `key`; throws RateLimitError
 * if any window is already at its max (no increment happens then).
 */
async function consumeRateLimit({ db, scope, key, now = Date.now(), limits }) {
  const windows = limits || LIMITS[scope];
  if (!db || !windows) throw new Error("consumeRateLimit: missing db or scope");
  const refs = windowRefs({ db, scope, key, now, windows });

  return db.runTransaction(async (tx) => {
    const snaps = await Promise.all(refs.map((r) => tx.get(r.ref)));
    const counts = snaps.map(countOf);
    assertBelowMax(scope, refs, counts, now);
    refs.forEach((r, i) => tx.set(r.ref, counterDoc(scope, r, counts[i] + 1)));
    return refs.map((r, i) => ({ window: r.w.name, remaining: r.w.max - counts[i] - 1 }));
  });
}

module.exports = { LIMITS, COLLECTION, RateLimitError, clientKey, clientIp, consumeRateLimit, softRateLimit, hash };
