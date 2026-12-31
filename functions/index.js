const { onCall, onRequest, HttpsError } = require("firebase-functions/v2/https");
const { onSchedule } = require("firebase-functions/v2/scheduler");
const { defineSecret } = require("firebase-functions/params");
const admin = require("./admin_sdk");
const { verifyReceiptImage } = require("./receipt_verification");
const { applyCampaignPrizeClaim } = require("./security_functions");
const { handleWahaWebhook } = require("./waha_webhook");
const { consumeRateLimit, clientKey, RateLimitError } = require("./rate_limit");
const { wahaRateLimitScope } = require("./waha_rate_scope");
const {
  updateWhatsappWebhookConfig,
  manageWhatsappSenderLink,
} = require("./whatsapp_webhook_admin");
const { handleSharePreview, SHARE_PREVIEW_MAX_INSTANCES } = require("./share_preview");
const { autoCloseExpiredCampaigns } = require("./auto_close_campaigns");
const { autoActivateCampaigns } = require("./auto_activate_campaigns");
const { notForPeople } = require("./caller_guard");

// Firebase Secrets (set via: firebase functions:secrets:set NAME)
const geminiApiKey = defineSecret("GEMINI_API_KEY");
const wahaApiKey = defineSecret("WAHA_API_KEY");
const wahaWebhookSecret = defineSecret("WAHA_WEBHOOK_SECRET");
const repCodeSecret = defineSecret("REP_CODE_SECRET");

// Production functions are already 2nd gen in us-central1 with 256MiB.
// These options keep a deploy as an in-place update of the same Cloud Run services.
const httpsOptions = {
  region: "us-central1",
  memory: "256MiB",
};
const callableOptions = {
  ...httpsOptions,
  enforceAppCheck: true,
};

// TAG-273: the scan rules read dates as the app does on a phone in Egypt.
if (process.env.FUNCTION_TARGET === "scanReceipt") process.env.TZ = "Africa/Cairo";

admin.initializeApp();
const db = admin.firestore();

// firebase.json regex rewrites send only real preview paths here, with the
// original path intact. Anything else that still reaches Cloud Run is 404.
// maxInstances bounds a path-fuzzing flood.
exports.sharePreview = onRequest(
  { ...httpsOptions, maxInstances: SHARE_PREVIEW_MAX_INSTANCES },
  (req, res) => handleSharePreview(req, res, db),
);

const { handleBootLog, BOOT_LOG_MAX_INSTANCES } = require("./boot_log");
/** TAG-249: log-only report of how long the page took to open. */
exports.logBootTime = onRequest(
  { ...httpsOptions, maxInstances: BOOT_LOG_MAX_INSTANCES },
  (req, res) => handleBootLog(req, res),
);

/**
 * Cloud Function: analyzeReceipt
 * Gateway cache, rate limit, and the shared Gemini callback in receipt_verification.js.
 * wahaWebhook calls the same verifyReceiptImage helper.
 */
exports.analyzeReceipt = onCall(
  // 2.0.150+211: not in the web scan path (WhatsApp / legacy only), so no minInstances.
  { ...callableOptions, secrets: [geminiApiKey], timeoutSeconds: 60 },
  notForPeople(async (request) => {
    if (!request.app) {
      throw new HttpsError("failed-precondition", "App Check token is required.");
    }
    const data = request.data || {};
    const { campaignId, imagePayload, forceRefresh } = data;
    if (!imagePayload) {
      throw new HttpsError("invalid-argument", "imagePayload is required");
    }

    const apiKey = geminiApiKey.value();
    if (!apiKey) {
      throw new HttpsError(
        "failed-precondition",
        "GEMINI_API_KEY secret is not configured on the server.",
      );
    }

    try {
      return await verifyReceiptImage({
        db,
        campaignId,
        imagePayload,
        forceRefresh: forceRefresh === true,
        apiKey,
        rateLimitKey: clientKey({
          uid: request.auth && request.auth.uid,
          rawRequest: request.rawRequest,
        }),
      });
    } catch (err) {
      console.error("Gemini gateway analysis failed:", err);
      if (err.code === 429) {
        throw new HttpsError("resource-exhausted", err.message);
      }
      throw new HttpsError("internal", err.message);
    }
  }),
);

const { checkReceiptDuplicateHandler } = require("./receipt_duplicate_check");
/**
 * Server-side duplicate check for a scanned receipt (Admin SDK). Anonymous reps
 * cannot read other users' receipts under firestore.rules; this returns only
 * {duplicate, existingStatus}.
 */
exports.checkReceiptDuplicate = onCall(callableOptions, notForPeople((request) =>
  checkReceiptDuplicateHandler(db, request)));

const { replaceReceiptHandler } = require("./receipt_replace");
/**
 * Rep re-upload of an existing receipt (2.0.149): rejected -> re-upload,
 * approved -> replace keeping claim fields; old version kept in history.
 */
exports.replaceReceipt = onCall(callableOptions, notForPeople((request) =>
  replaceReceiptHandler(db, request)));

const { recountReceiptHandler } = require("./receipt_recount");
/**
 * TAG-227: counts an accepted receipt again when the same device re-uploads it
 * and reads more (the first photo was misread). Off unless
 * system_settings/claims.recountMisreadReceipts is true.
 */
exports.recountReceipt = onCall(callableOptions, notForPeople((request) =>
  recountReceiptHandler(db, request, { bucket: admin.storage().bucket() })));

const { scanReceiptHandler } = require("./scan_receipt");
/**
 * TAG-273: reads and judges a rep's receipt with the app's own rules. Off
 * unless system_settings/scan_server.serverScan names the campaign.
 */
exports.scanReceipt = onCall(
  { ...callableOptions, secrets: [geminiApiKey], memory: "1GiB", timeoutSeconds: 120, concurrency: 20 },
  notForPeople((request) => scanReceiptHandler(db, request, { apiKey: () => geminiApiKey.value() })),
);

const { logReceiptSaveFailureHandler } = require("./receipt_save_failure_log");
/**
 * 2.0.155: log-only report of a failed rep receipt save (step + error code).
 * No App Check enforcement so failures caused by App Check are still logged.
 */
exports.logReceiptSaveFailure = onCall(httpsOptions, (request) =>
  logReceiptSaveFailureHandler(db, request));

const { listBranchReceiptsHandler } = require("./list_branch_receipts");
/** Rep branch history for one campaign, independent of the anonymous uid. */
exports.listBranchReceipts = onCall(callableOptions, notForPeople((request) =>
  listBranchReceiptsHandler(db, request)));

const { branchGiftSpendHandler } = require("./branch_gift_spend");
/** TAG-220: gifts handed out per branch and day, for the rep's balance window. Read only. */
exports.branchGiftSpend = onCall(callableOptions, notForPeople((request) =>
  branchGiftSpendHandler(db, request)));

const { sendWinnerWhatsAppHandler } = require("./winner_whatsapp");
exports.sendWinnerWhatsApp = onCall(
  { ...callableOptions, secrets: [wahaApiKey] },
  notForPeople((request) => sendWinnerWhatsAppHandler(db, request, wahaApiKey.value())),
);

const { dryRunCampaignEligibilityHandler } = require("./campaign_dry_run");
/** C-05: staff-only "try with receipt". Same eligibility check as a claim; never writes. */
exports.dryRunCampaignEligibility = onCall(callableOptions, notForPeople((request) =>
  dryRunCampaignEligibilityHandler(db, request)));

const { findAcceptedCopyHandler } = require("./receipt_accepted_copy");
/** TAG-207: staff-only, read-only: the accepted record of the same paper, before a recheck. */
exports.findAcceptedCopy = onCall(callableOptions, notForPeople((request) =>
  findAcceptedCopyHandler(db, request)));

const { deleteReceiptHandler } = require("./receipt_delete");
/** TAG-233: admin-only: deletes a receipt and returns its gifts to the branch stock in one transaction. */
exports.deleteReceipt = onCall(callableOptions, notForPeople((request) =>
  deleteReceiptHandler(db, request)));

const { updateCompanyGiftHandler, deleteCompanyGiftHandler } = require("./company_gift_edit");
/** TAG-268: admin-only: a catalog gift is edited or deleted together with the campaigns that use it, in one transaction. */
exports.updateCompanyGift = onCall({ ...callableOptions, memory: "512MiB" }, notForPeople((request) =>
  updateCompanyGiftHandler(db, request)));
exports.deleteCompanyGift = onCall({ ...callableOptions, memory: "512MiB" }, notForPeople((request) =>
  deleteCompanyGiftHandler(db, request)));

const { saveCampaignEditHandler } = require("./campaign_edit_save");
/** TAG-38: campaign edit save (admins). Stock merged from the stored rows; stockRev guards re-allocations. */
exports.saveCampaignEdit = onCall(callableOptions, notForPeople((request) =>
  saveCampaignEditHandler(db, request)));

const { saveCampaignProductSetHandler, resolveReceiptProductSetsHandler } = require("./campaign_product_set");
/** TAG-101: writes a campaign's rule product sets (events/{id}/products) as one version; admins only. */
exports.saveCampaignProductSet = onCall({ ...callableOptions, memory: "1GiB", timeoutSeconds: 540 }, notForPeople((request) =>
  saveCampaignProductSetHandler(db, request)));
/** TAG-101: members of each set-backed rule that a receipt's lines hit (the app's matcher input). */
exports.resolveReceiptProductSets = onCall(callableOptions, notForPeople((request) =>
  resolveReceiptProductSetsHandler(db, request)));

const { companySpellingsHandler } = require("./company_spellings_admin");
/** TAG-308: the company's list of item name spellings, for the catalog page; admins only. */
exports.companySpellings = onCall({ ...callableOptions, memory: "512MiB" }, notForPeople((request) =>
  companySpellingsHandler(db, request)));

const { resolveReceiptCatalogHandler } = require("./receipt_catalog");
/** TAG-157: catalog size, and the catalog products a receipt's lines can name (the phone no longer reads the catalog). */
exports.resolveReceiptCatalog = onCall({ ...callableOptions, memory: "512MiB" }, notForPeople((request) =>
  resolveReceiptCatalogHandler(db, request)));

// TAG-99 (1A): catalog version for the receipt page's catalog cache.
const { onDocumentCreated, onDocumentWritten } = require("firebase-functions/v2/firestore");
const { changedSlugs, bumpCatalogVersions } = require("./catalog_meta");
exports.onCompanyProductWritten = onDocumentWritten(
  // No platform retry policy: deploying one needs `firebase deploy --force`,
  // which our deploy workflows never pass. The bump retries in-process
  // instead; a bump that still fails only costs a stale catalog cache until
  // the next product write.
  { document: "company_products/{productId}", region: "us-central1", memory: "256MiB" },
  async (event) => {
    const before = event.data && event.data.before && event.data.before.exists ? event.data.before.data() : null;
    const after = event.data && event.data.after && event.data.after.exists ? event.data.after.data() : null;
    const slugs = changedSlugs(before, after);
    if (!slugs.length) return;
    for (let attempt = 1; ; attempt++) {
      try {
        await bumpCatalogVersions(db, slugs);
        return;
      } catch (e) {
        if (attempt >= 4) throw e;
        await new Promise((r) => setTimeout(r, 500 * 2 ** attempt));
      }
    }
  },
);

// TAG-71: public_company_slugs/{slug} (anonymous catalog read scope) follows
// the running campaigns. Early exit unless isActive/isPromoterActive/
// companySlug changed (claims write allocatedPrizes on every receipt).
const {
  shouldRecompute: shouldRecomputePublicSlugs,
  affectedSlugs: affectedPublicSlugs,
  recomputePublicSlugs,
  listCampaignBranchesHandler,
} = require("./public_company_slugs");
exports.onEventWrittenPublicSlugs = onDocumentWritten(
  { document: "events/{eventId}", region: "us-central1", memory: "256MiB" },
  async (event) => {
    const before = event.data && event.data.before && event.data.before.exists ? event.data.before.data() : null;
    const after = event.data && event.data.after && event.data.after.exists ? event.data.after.data() : null;
    if (!shouldRecomputePublicSlugs(before, after)) return;
    const slugs = affectedPublicSlugs(before, after);
    if (!slugs.length) return;
    for (let attempt = 1; ; attempt++) {
      try {
        await recomputePublicSlugs(db, slugs);
        return;
      } catch (e) {
        if (attempt >= 4) throw e;
        await new Promise((r) => setTimeout(r, 500 * 2 ** attempt));
      }
    }
  },
);
// TAG-152: low branch gift-stock alerts (branch_stock_alerts) for the admin.
// Early exit when allocatedPrizes / isActive / threshold did not change.
const { applyBranchStockAlerts, handleStockUsedWritten } = require("./branch_stock_alerts");
// TAG-277: the rep app's small copy of the campaign (rep_view.js) is kept by
// this trigger and onStockUsedWritten. It never throws.
const repView = require("./rep_view");
exports.onEventWrittenBranchStockAlerts = onDocumentWritten(
  { document: "events/{eventId}", region: "us-central1", memory: "256MiB" },
  async (event) => {
    const before = event.data && event.data.before && event.data.before.exists ? event.data.before.data() : null;
    const after = event.data && event.data.after && event.data.after.exists ? event.data.after.data() : null;
    await Promise.all([
      repView.onEventWritten(db, event.params.eventId, before, after),
      // An alert must never fail or retry the campaign write itself.
      applyBranchStockAlerts(db, admin, event.params.eventId, before, after)
        .catch((e) => console.error("branch stock alert failed", e)),
    ]);
  },
);

const { sweepStockUsed } = require("./stock_used");
/**
 * TAG-218: moves the gifts a claim counted on its branch's stock_used doc onto
 * events.allocatedPrizes a few seconds later, all branches in one write. No
 * platform retry policy (see onCompanyProductWritten); what a failed run
 * leaves is moved by the next claim's run.
 *
 * TAG-266: with branchStockLive on the counts stay where they are (the pages
 * read them) until sweepWaitingStock, unless a gift of the branch just ran
 * out. The low-stock alerts are then worked out here, from the real numbers.
 */
exports.onStockUsedWritten = onDocumentWritten(
  { document: "events/{eventId}/stock_used/{bucket}", region: "us-central1", memory: "256MiB", timeoutSeconds: 120 },
  async (event) => {
    const before = event.data && event.data.before && event.data.before.exists ? event.data.before.data() : null;
    const after = event.data && event.data.after && event.data.after.exists ? event.data.after.data() : null;
    await Promise.all([
      repView.onStockUsedWritten(db, event.params, after),
      handleStockUsedWritten(db, admin, event.params, before, after),
    ]);
  },
);

/** TAG-266: brings every campaign doc up to date with the gifts handed out since. */
exports.sweepWaitingStock = onSchedule(
  { region: "us-central1", schedule: "every 10 minutes", memory: "256MiB", timeoutSeconds: 300 },
  async () => {
    const totals = await sweepStockUsed(db);
    if (totals.units || totals.failed) console.log(JSON.stringify({ fn: "sweepWaitingStock", ...totals }));
    const corrected = await repView.sweepRepViews(db);
    if (corrected) console.log(JSON.stringify({ fn: "sweepRepViews", corrected }));
  },
);

// TAG-263: the ready totals per campaign, branch and day (daily_summary.js).
// Off until system_settings/daily_summary.write is true. It never writes the
// receipt or the campaign, so a failure here cannot stop a save or a claim.
const dailySummary = require("./daily_summary");
// Receipts of one branch are counted in turn, so the last of 150 saved at once
// waited 55 s on dev; the default limit is 60 s.
exports.onReceiptWrittenDailySummary = onDocumentWritten(
  { document: "receipts_transactions/{receiptId}", region: "us-central1", memory: "256MiB", timeoutSeconds: 300 },
  (event) => dailySummary.withRetry(async () => {
    if (await dailySummary.writeOn(db)) await dailySummary.applyReceipt(db, event.params.receiptId);
  }),
);
// TAG-273: judges each new receipt again with the app's rules on the server and
// logs the difference. Off until system_settings/scan_server.compare is true.
// It writes nothing, and a failure is only logged.
const scanCompare = require("./scan_compare");
exports.onReceiptCreatedScanCompare = onDocumentCreated(
  { document: "receipts_transactions/{receiptId}", region: "us-central1", memory: "512MiB", timeoutSeconds: 60 },
  (event) => scanCompare.compareNewReceipt(db, event.params.receiptId, event.data && event.data.data()),
);
// A receipt's branch can change without the receipt: the campaign's branch
// list decides it. Early exit unless that list changed (stock writes this
// document on every claim).
exports.onEventWrittenDailySummary = onDocumentWritten(
  { document: "events/{eventId}", region: "us-central1", memory: "256MiB", timeoutSeconds: 540 },
  async (event) => {
    const data = (side) => (event.data && event.data[side] && event.data[side].exists ? event.data[side].data() : null);
    const before = data("before");
    if (!before || dailySummary.branchSignature(before) === dailySummary.branchSignature(data("after"))) return;
    await dailySummary.withRetry(async () => {
      if (await dailySummary.writeOn(db)) await dailySummary.reassignBranches(db, event.params.eventId);
    });
  },
);
// Counts again any receipt an event was lost for, then compares with the
// receipts. A campaign that still differs goes back to reading its receipts.
exports.checkDailySummaries = onSchedule(
  { region: "us-central1", schedule: "30 4 * * *", timeZone: "Africa/Cairo", memory: "1GiB", timeoutSeconds: 1800 },
  async () => {
    await dailySummary.dailyCheck(db);
  },
);

/** TAG-71: branches of a running campaign with no branchIds/chain (anonymous reps). */
exports.listCampaignBranches = onCall(callableOptions, notForPeople((request) =>
  listCampaignBranchesHandler(db, request)));

// TAG-270: rep app sign-in with a branch code, and the super admin's codes page.
const {
  repSignInDirectoryHandler, repAccessHandler, setRepBranchCodeHandler,
} = require("./rep_access");
exports.repSignInDirectory = onCall(callableOptions, notForPeople((request) =>
  repSignInDirectoryHandler(db, request)));
exports.repAccess = onCall({ ...callableOptions, secrets: [repCodeSecret] }, notForPeople((request) =>
  repAccessHandler(db, request, { secret: repCodeSecret.value() })));
exports.setRepBranchCode = onCall(
  { ...callableOptions, secrets: [repCodeSecret], timeoutSeconds: 120 },
  notForPeople((request) => setRepBranchCodeHandler(db, request, { secret: repCodeSecret.value() })),
);

const { marketingViewHandler } = require("./marketing_view");
/** TAG-323: the only thing a branch marketing user reads: campaigns, receipts and gifts of their own branch. */
exports.marketingView = onCall({ ...callableOptions, memory: "512MiB" }, (request) =>
  marketingViewHandler(db, request));

const { updateBranchAllocationsHandler } = require("./branch_allocations");
/** Branch balances save + weekend settlement (company portal ops users and staff). */
// TAG-215: it reads every receipt of the campaign (only the fields it needs).
exports.updateBranchAllocations = onCall({ ...callableOptions, memory: "1GiB" }, notForPeople((request) =>
  updateBranchAllocationsHandler(db, request)));

// prod: tashil-gift hosts + gift.sw-point.com (unchanged); dev: the
// tashil-gift-dev site and its preview channels only (functions/env_config.js).
const { isWahaProxyOriginAllowed } = require("./env_config");
const WAHA_PROXY_ALLOWED_ROLES = new Set(["super_admin", "admin", "partner"]);

function applyWahaProxyCors(req, res) {
  const origin = req.headers.origin;
  if (isWahaProxyOriginAllowed(origin)) {
    res.set("Access-Control-Allow-Origin", origin);
    res.set("Vary", "Origin");
  }
  res.set("Access-Control-Allow-Methods", "GET, POST, PUT, DELETE, OPTIONS, PATCH");
  res.set(
    "Access-Control-Allow-Headers",
    "Content-Type, Authorization, Accept, X-Firebase-AppCheck",
  );
  res.set("Access-Control-Max-Age", "3600");
}

async function requireWahaProxyAuth(req, res) {
  const appCheckHeader = req.headers["x-firebase-appcheck"];
  if (!appCheckHeader || typeof appCheckHeader !== "string") {
    res.status(401).json({
      error: "UNAUTHENTICATED",
      message: "Missing X-Firebase-AppCheck header.",
    });
    return null;
  }
  try {
    await admin.appCheck().verifyToken(appCheckHeader);
  } catch (err) {
    console.warn("wahaProxy App Check rejected:", err && err.message);
    res.status(401).json({
      error: "UNAUTHENTICATED",
      message: "Invalid App Check token.",
    });
    return null;
  }

  const authHeader = req.headers.authorization || "";
  const match = /^Bearer\s+(.+)$/i.exec(authHeader);
  if (!match) {
    res.status(401).json({
      error: "UNAUTHENTICATED",
      message: "Missing Authorization Bearer Firebase ID token.",
    });
    return null;
  }

  let decoded;
  try {
    decoded = await admin.auth().verifyIdToken(match[1], true);
  } catch (err) {
    console.warn("wahaProxy ID token rejected:", err && err.message);
    res.status(401).json({
      error: "UNAUTHENTICATED",
      message: "Invalid Firebase ID token.",
    });
    return null;
  }

  if (decoded.firebase && decoded.firebase.sign_in_provider === "anonymous") {
    res.status(403).json({
      error: "PERMISSION_DENIED",
      message: "Anonymous users cannot use the WhatsApp proxy.",
    });
    return null;
  }

  const role = decoded.role ? String(decoded.role) : "";
  if (!WAHA_PROXY_ALLOWED_ROLES.has(role)) {
    res.status(403).json({
      error: "PERMISSION_DENIED",
      message: "WhatsApp proxy requires role super_admin, admin, or partner.",
    });
    return null;
  }

  return decoded;
}

/**
 * Cloud Function: wahaProxy
 * Secure HTTPS Reverse Proxy for WAHA (WhatsApp HTTP API).
 * Requires Firebase ID token (role: super_admin|admin|partner) + App Check.
 * Injects WAHA_API_KEY from Firebase Secrets — never trusts a client-supplied x-api-key.
 */
exports.wahaProxy = onRequest(
  { ...httpsOptions, secrets: [wahaApiKey], cors: false },
  async (req, res) => {
    applyWahaProxyCors(req, res);

    if (req.method === "OPTIONS") {
      return res.status(204).send("");
    }

    const authed = await requireWahaProxyAuth(req, res);
    if (!authed) {
      return;
    }

    try {
      const scope = wahaRateLimitScope(req.method, req.url || "/");
      await consumeRateLimit({ db, scope, key: clientKey({ uid: authed.uid, rawRequest: req }) });
    } catch (err) {
      if (err instanceof RateLimitError) {
        res.set("Retry-After", String(err.retryAfterSec));
        return res.status(429).json({ error: "RESOURCE_EXHAUSTED", message: err.message });
      }
      console.error("wahaProxy rate limit check failed:", err);
      return res.status(503).json({ error: "RATE_LIMIT_UNAVAILABLE", message: "Try again shortly." });
    }

    try {
      let targetUrl = req.url || "/";
      // Strip leading /waha if present in the rewrite path
      if (targetUrl.startsWith("/waha")) {
        targetUrl = targetUrl.substring(5);
      }
      if (!targetUrl.startsWith("/")) {
        targetUrl = "/" + targetUrl;
      }

      // Block path traversal or non-API paths
      if (targetUrl.includes("..") || !targetUrl.startsWith("/api/")) {
        return res.status(403).json({
          error: "FORBIDDEN_PROXY_PATH",
          message: "Only /api/* WAHA endpoints are permitted through the proxy.",
        });
      }

      const secretKey = wahaApiKey.value();
      if (!secretKey) {
        return res.status(500).json({
          error: "WAHA_SECRET_MISSING",
          message: "WAHA_API_KEY secret is not configured on the server.",
        });
      }

      // Backend host may still be overridden with WAHA_BACKEND_URL env; HTTPS default after C1 hardening.
      const backendUrl = (process.env.WAHA_BACKEND_URL || "https://waha.sw-point.com") + targetUrl;

      const forwardHeaders = {
        // Server-owned secret only — never forward client X-Api-Key / Authorization.
        "x-api-key": secretKey,
      };
      if (req.headers["accept"]) {
        forwardHeaders["accept"] = req.headers["accept"];
      }

      let bodyToSend;
      if (req.method !== "GET" && req.method !== "HEAD") {
        if (req.body && typeof req.body === "object" && !Buffer.isBuffer(req.body)) {
          bodyToSend = JSON.stringify(req.body);
          forwardHeaders["content-type"] = "application/json";
        } else if (req.rawBody) {
          bodyToSend = req.rawBody;
          forwardHeaders["content-type"] = req.headers["content-type"] || "application/json";
        } else if (req.body) {
          bodyToSend = req.body;
          forwardHeaders["content-type"] = req.headers["content-type"] || "application/json";
        }
      }

      const fetchRes = await fetch(backendUrl, {
        method: req.method,
        headers: forwardHeaders,
        body: bodyToSend,
      });

      res.status(fetchRes.status);
      const contentType = fetchRes.headers.get("content-type");
      if (contentType) {
        res.set("Content-Type", contentType);
      }

      const arrayBuffer = await fetchRes.arrayBuffer();
      return res.send(Buffer.from(arrayBuffer));
    } catch (err) {
      console.error("WAHA proxy error:", err);
      return res.status(502).json({
        error: "WAHA_PROXY_UNAVAILABLE",
        message: err.message || "Failed to connect to WAHA backend",
      });
    }
  },
);

const { createGeminiGenerate } = require("./gemini_generate");
exports.geminiGenerate = createGeminiGenerate({
  geminiApiKey,
  callableOptions,
  getDb: () => db,
});

Object.assign(exports, require("./security_functions"));
const partnerPortal = require("./partner_portal");
exports.partnerPortalInfo = partnerPortal.partnerPortalInfo;
exports.partnerPortalLogin = partnerPortal.partnerPortalLogin;

const { setPortalCredentialsHandler } = require("./portal_credentials_admin");
/**
 * TAG-70: staff-only writer of portal usernames/passwords (hashes in
 * portal_secrets). App Check monitored like the other portal callables: the
 * Android/iOS admin builds cannot mint tokens; staff claims + rate limit gate it.
 */
exports.setPortalCredentials = onCall(
  { region: "us-central1", memory: "512MiB", enforceAppCheck: false },
  (request) => setPortalCredentialsHandler(db, request, { auth: admin.auth() }),
);

// TAG-319: invitation links, sign-up requests and their approval. App Check is
// enforced on the public web page only; the super admin's calls are gated like
// setPortalCredentials, because the phone builds of the admin cannot mint tokens.
const { portalInviteHandler, portalJoinHandler } = require("./portal_join");
const { portalApprovalsHandler } = require("./portal_approvals");
const { isSelfAction, portalSelfHandler } = require("./portal_self");
const { portalInviteOrigin } = require("./env_config");
// 512MiB: a password hash takes 16 MB of its own, and calls share one instance (TAG-354).
const portalAdminOptions = { region: "us-central1", memory: "512MiB", enforceAppCheck: false };
exports.portalJoin = onCall(
  { region: "us-central1", memory: "512MiB", enforceAppCheck: true },
  (request) => (isSelfAction(request) ? portalSelfHandler : portalJoinHandler)(db, request, { auth: admin.auth() }),
);
// TAG-324: the app's sign-in for people with an account of their own.
const { portalSessionHandler } = require("./portal_session");
exports.portalSession = onCall({ ...callableOptions, memory: "512MiB" }, (request) =>
  portalSessionHandler(db, request, { auth: admin.auth() }));
exports.portalInvite = onCall(portalAdminOptions, (request) =>
  portalInviteHandler(db, request, { origin: portalInviteOrigin() }));
exports.portalApprovals = onCall(portalAdminOptions, (request) =>
  portalApprovalsHandler(db, request, { auth: admin.auth() }));

/**
 * Cloud Function: wahaWebhook
 * Server-to-server WAHA receiver. Auth is WAHA_WEBHOOK_SECRET (header + HMAC), not App Check.
 * Runs on the codebase runtime (nodejs22).
 */
exports.wahaWebhook = onRequest({
  region: "us-central1",
  memory: "256MiB",
  invoker: "public",
  secrets: [wahaWebhookSecret, wahaApiKey, geminiApiKey],
}, async (req, res) => {
  return handleWahaWebhook(req, res, {
    secret: wahaWebhookSecret.value(),
    apiKey: wahaApiKey.value(),
    db: admin.firestore(),
    baseUrl: process.env.WAHA_BACKEND_URL || "https://waha.sw-point.com",
    verifyReceiptImage: (input) => verifyReceiptImage(Object.assign({}, input, {
      apiKey: geminiApiKey.value(),
    })),
    applyCampaignPrizeClaim,
    serverTimestamp: () => admin.firestore.FieldValue.serverTimestamp(),
  });
});

/**
 * Daily campaign status sweep (Cairo 00:10, right after the day cutoff).
 *  1. auto-close: closes campaigns whose end date has passed; never reacts to
 *     stock levels and never sets pausedManually.
 *  2. auto-activate (TAG-18): turns on campaigns that are off, were not stopped
 *     by an admin (pausedManually !== true) and whose dates cover today.
 * Both run on the same tick (one Cloud Scheduler job, no extra cost). The
 * export name stays autoCloseExpiredCampaigns so a deploy updates the existing
 * function instead of deleting it. A failure in one step does not skip the other.
 */
exports.autoCloseExpiredCampaigns = onSchedule(
  {
    region: "us-central1",
    schedule: "10 0 * * *",
    timeZone: "Africa/Cairo",
    memory: "256MiB",
    timeoutSeconds: 120,
    // TAG-112: both steps are idempotent (each campaign is re-read in a
    // transaction), so a failed run is retried, spread over a few minutes.
    retryCount: 2,
    minBackoffSeconds: 60,
  },
  async () => {
    const failures = [];
    const steps = [
      ["autoCloseExpiredCampaigns", autoCloseExpiredCampaigns],
      ["autoActivateCampaigns", autoActivateCampaigns],
    ];
    for (const [name, step] of steps) {
      try {
        await step(db);
      } catch (err) {
        failures.push(name);
        console.error(JSON.stringify({ severity: "ERROR", fn: name, action: "failed", message: String((err && err.message) || err) }));
      }
    }
    if (failures.length) throw new Error(`campaign status sweep failed: ${failures.join(", ")}`);
  },
);

exports.updateWhatsappWebhookConfig = updateWhatsappWebhookConfig;
exports.manageWhatsappSenderLink = manageWhatsappSenderLink;

// TAG-221: a receipt photo whose Storage upload failed on the phone waits in
// receipts_transactions/{id}/pending_photos; the server moves it to Storage.
const { storePendingPhotosWithRetry, sweepPendingPhotos } = require("./receipt_photo_store");
exports.onReceiptPhotoPending = onDocumentCreated(
  { document: "receipts_transactions/{receiptId}/pending_photos/{photoId}", region: "us-central1", memory: "512MiB" },
  async (event) => {
    // All photos of a receipt are written in one batch: one run moves them all.
    const chunk = event.data && event.data.data();
    if (!chunk || chunk.chunk !== 0) return;
    await storePendingPhotosWithRetry({ db, bucket: admin.storage().bucket(), receiptId: event.params.receiptId });
  },
);

exports.sweepPendingReceiptPhotos = onSchedule(
  { region: "us-central1", schedule: "every 30 minutes", memory: "512MiB", timeoutSeconds: 300 },
  async () => {
    const totals = await sweepPendingPhotos({ db, bucket: admin.storage().bucket() });
    if (totals.receipts) console.log(JSON.stringify({ fn: "sweepPendingReceiptPhotos", ...totals }));
  },
);

// TAG-271: receipts photographed by the rep app. Customer data and photos go
// a week after their campaign ends.
const { cleanupReceiptInbox } = require("./receipt_inbox");
exports.cleanupReceiptInbox = onSchedule(
  { region: "us-central1", schedule: "30 3 * * *", timeZone: "Africa/Cairo", memory: "512MiB", timeoutSeconds: 540 },
  async () => {
    const totals = await cleanupReceiptInbox({ db, bucket: admin.storage().bucket() });
    if (totals.scanned || totals.photos) console.log(JSON.stringify({ fn: "cleanupReceiptInbox", ...totals }));
  },
);

// TAG-366: customer names, phones and receipt photos go 12 months after their
// campaign ended. Does nothing until privacy_cleanup/_switch turns it on.
const { runCustomerDataCleanup } = require("./customer_data_cleanup");
exports.cleanupCustomerData = onSchedule(
  { region: "us-central1", schedule: "50 3 * * *", timeZone: "Africa/Cairo", memory: "512MiB", timeoutSeconds: 900, maxInstances: 1 },
  async () => {
    const totals = await runCustomerDataCleanup({ db, bucket: admin.storage().bucket() });
    if (totals.mode !== "off") console.log(JSON.stringify({ fn: "cleanupCustomerData", ...totals }));
  },
);
