"use strict";

/**
 * TAG-107: server-side model routing and hedging for geminiGenerate.
 *
 * Reps are anonymous and cannot read system_settings/ai_engine, so the app
 * sends its hard-coded default model. The server reads the same document with
 * the Admin SDK and can:
 *  - replace a requested model (server_model_overrides: {"gemini-3.7-flash": "gemini-3.6-flash"}),
 *  - send a second request to a fallback model when the first one is slow
 *    (server_hedge_after_ms, default 15000; 0 turns hedging off) and return
 *    whichever answers first (server_fallback_model, default gemini-3.6-flash).
 * Without those fields the request model is used as before; only the hedge is
 * new, and it fires only after 15s with no answer.
 */

const DEFAULT_FALLBACK_MODEL = "gemini-3.6-flash";
const DEFAULT_HEDGE_AFTER_MS = 15000;
const SETTINGS_TTL_MS = 60 * 1000;
const MODEL_PATTERN = /^gemini-[\w.\-]+$/;

let cached = null; // { at, settings }

function cleanModel(v) {
  const s = String(v || "").trim().replace(/^models\//, "");
  return MODEL_PATTERN.test(s) ? s : "";
}

/** Pure: routing settings from the ai_engine document data (missing -> defaults). */
function parseRouteSettings(data) {
  const d = data || {};
  const overrides = {};
  const raw = d.server_model_overrides;
  if (raw && typeof raw === "object") {
    for (const [from, to] of Object.entries(raw)) {
      const f = cleanModel(from);
      const t = cleanModel(to);
      if (f && t) overrides[f] = t;
    }
  }
  const fallback = cleanModel(d.server_fallback_model) || DEFAULT_FALLBACK_MODEL;
  let hedgeAfterMs = DEFAULT_HEDGE_AFTER_MS;
  if (d.server_hedge_after_ms !== undefined && d.server_hedge_after_ms !== null) {
    const n = Number(d.server_hedge_after_ms);
    if (Number.isFinite(n) && n >= 0) hedgeAfterMs = Math.round(n);
  }
  return { overrides, fallback, hedgeAfterMs };
}

/** Reads system_settings/ai_engine at most once a minute; any failure -> defaults. */
async function loadRouteSettings(db, now = Date.now()) {
  if (cached && now - cached.at < SETTINGS_TTL_MS) return cached.settings;
  let settings;
  try {
    const snap = db ? await db.collection("system_settings").doc("ai_engine").get() : null;
    settings = parseRouteSettings(snap && snap.exists ? snap.data() : null);
  } catch (err) {
    console.warn("geminiGenerate: route settings unavailable, using defaults:", String((err && err.message) || err));
    settings = parseRouteSettings(null);
  }
  cached = { at: now, settings };
  return settings;
}

function resetRouteSettingsCacheForTest() {
  cached = null;
}

/**
 * Pure: true for a rep receipt read. New apps send tier "receipt_fast"; older
 * apps (2.0.196) are recognised by the receipt responseSchema. Helper services
 * (catalog, discovery, branch matcher, assistants) are neither and keep their
 * requested model with no hedge.
 */
function isReceiptScanRequest(data) {
  return receiptScanKind(data) !== null;
}

/**
 * Pure (TAG-111): "receipt_fast" when the app says so; "receipt_schema" for an
 * older app (no tier) whose request carries the receipt responseSchema; null
 * for anything else, including tier "receipt_deep" (forensic audit) and any
 * other explicit tier. An explicit tier always wins over the schema.
 */
function receiptScanKind(data) {
  if (!data || typeof data !== "object") return null;
  if (data.tier !== undefined && data.tier !== null && data.tier !== "") {
    return data.tier === "receipt_fast" ? "receipt_fast" : null;
  }
  const schema = data.generationConfig && data.generationConfig.responseSchema;
  const props = schema && schema.properties;
  return props && typeof props === "object" && props.receiptNumber && props.isValid && props.extractedProducts
    ? "receipt_schema"
    : null;
}

/** Pure: label for logs (no personal data). */
function requestTierLabel(data) {
  const kind = receiptScanKind(data);
  if (kind) return kind;
  return data && typeof data.tier === "string" && /^[a-z_]{1,32}$/.test(data.tier) ? data.tier : "other";
}

/** Pure: the model actually called for a requested model. */
function routeModel(requested, settings) {
  return (settings && settings.overrides && settings.overrides[requested]) || requested;
}

/**
 * Pure: generationConfig for [model]. Gemini 2.x takes thinkingBudget and 3.x
 * thinkingLevel (same mapping as the app's fastTierThinkingConfig), so a
 * rerouted request keeps a thinking setting the target model accepts.
 */
function adaptGenerationConfig(config, model) {
  if (!config || typeof config !== "object" || !config.thinkingConfig) return config;
  const tc = config.thinkingConfig;
  const is2 = /^gemini-2/.test(model);
  if (is2 && tc.thinkingLevel !== undefined && tc.thinkingBudget === undefined) {
    return { ...config, thinkingConfig: { thinkingBudget: 1024 } };
  }
  if (!is2 && tc.thinkingBudget !== undefined && tc.thinkingLevel === undefined) {
    return { ...config, thinkingConfig: { thinkingLevel: "low" } };
  }
  return config;
}

/**
 * Runs call(primary). If it has not settled after hedgeAfterMs, also runs
 * call(fallback) and resolves with the first success. An error from the
 * primary before the hedge starts is returned as before (no hedge). After the
 * hedge starts, a failure waits for the other call; if both fail, the
 * primary's error is thrown. Each call gets an AbortSignal; the loser is
 * aborted. The caller's own deadline (signal timeout) still bounds both.
 *
 * @param {(model: string, signal: AbortSignal) => Promise<any>} call
 * @returns {Promise<{ value: any, model: string, hedged: boolean }>}
 */
function hedgedCall(call, { primary, fallback, hedgeAfterMs, setTimer = setTimeout, clearTimer = clearTimeout }) {
  return new Promise((resolve, reject) => {
    const primaryCtl = new AbortController();
    let fallbackCtl = null;
    let settled = false;
    let hedged = false;
    let primaryErr = null;
    let fallbackErr = null;
    let pending = 1;
    let timer = null;

    const finish = (fn) => {
      if (settled) return;
      settled = true;
      if (timer) clearTimer(timer);
      fn();
    };
    const failIfDone = () => {
      if (pending > 0) return;
      finish(() => reject(primaryErr || fallbackErr));
    };

    call(primary, primaryCtl.signal).then(
      (value) => finish(() => {
        if (fallbackCtl) fallbackCtl.abort();
        resolve({ value, model: primary, hedged });
      }),
      (err) => {
        pending -= 1;
        primaryErr = err;
        if (!hedged) return finish(() => reject(err));
        failIfDone();
      },
    );

    if (hedgeAfterMs > 0 && fallback) {
      timer = setTimer(() => {
        timer = null;
        if (settled) return;
        hedged = true;
        pending += 1;
        fallbackCtl = new AbortController();
        call(fallback, fallbackCtl.signal).then(
          (value) => finish(() => {
            primaryCtl.abort();
            resolve({ value, model: fallback, hedged: true });
          }),
          (err) => {
            pending -= 1;
            fallbackErr = err;
            failIfDone();
          },
        );
      }, hedgeAfterMs);
    }
  });
}

module.exports = {
  DEFAULT_FALLBACK_MODEL,
  DEFAULT_HEDGE_AFTER_MS,
  parseRouteSettings,
  loadRouteSettings,
  resetRouteSettingsCacheForTest,
  routeModel,
  isReceiptScanRequest,
  receiptScanKind,
  requestTierLabel,
  adaptGenerationConfig,
  hedgedCall,
};
