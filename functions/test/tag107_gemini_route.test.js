"use strict";

const test = require("node:test");
const assert = require("node:assert");
const {
  DEFAULT_FALLBACK_MODEL,
  DEFAULT_HEDGE_AFTER_MS,
  parseRouteSettings,
  loadRouteSettings,
  resetRouteSettingsCacheForTest,
  routeModel,
  isReceiptScanRequest,
  adaptGenerationConfig,
  hedgedCall,
} = require("../gemini_route");

const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

/** A fake model call: resolves (or rejects) after ms unless aborted. */
function fakeCall(plan, log = []) {
  return (model, signal) => new Promise((resolve, reject) => {
    log.push(model);
    const p = plan[model];
    const t = setTimeout(() => (p.error ? reject(p.error) : resolve(`answer:${model}`)), p.ms);
    signal.addEventListener("abort", () => {
      clearTimeout(t);
      log.push(`abort:${model}`);
      reject(new Error("aborted"));
    });
  });
}

test("defaults when ai_engine has no routing fields", () => {
  const s = parseRouteSettings({ fast_tier_model: "gemini-3.8-flash" });
  assert.deepStrictEqual(s, { overrides: {}, fallback: DEFAULT_FALLBACK_MODEL, hedgeAfterMs: DEFAULT_HEDGE_AFTER_MS });
  assert.deepStrictEqual(parseRouteSettings(null), s);
});

test("overrides, fallback and hedge delay are read and cleaned", () => {
  const s = parseRouteSettings({
    server_model_overrides: { "gemini-3.7-flash": "gemini-3.6-flash", "bad name": "gemini-x", "gemini-3.8-pro": "drop table" },
    server_fallback_model: "models/gemini-2.5-flash",
    server_hedge_after_ms: 0,
  });
  assert.deepStrictEqual(s.overrides, { "gemini-3.7-flash": "gemini-3.6-flash" });
  assert.strictEqual(s.fallback, "gemini-2.5-flash");
  assert.strictEqual(s.hedgeAfterMs, 0);
  assert.strictEqual(parseRouteSettings({ server_hedge_after_ms: -5 }).hedgeAfterMs, DEFAULT_HEDGE_AFTER_MS);
  assert.strictEqual(routeModel("gemini-3.7-flash", s), "gemini-3.6-flash");
  assert.strictEqual(routeModel("gemini-3.8-pro", s), "gemini-3.8-pro");
});

test("settings are cached for a minute and failures fall back to defaults", async () => {
  resetRouteSettingsCacheForTest();
  let reads = 0;
  const db = { collection: () => ({ doc: () => ({ get: async () => { reads += 1; return { exists: true, data: () => ({ server_hedge_after_ms: 5000 }) }; } }) }) };
  assert.strictEqual((await loadRouteSettings(db, 1000)).hedgeAfterMs, 5000);
  await loadRouteSettings(db, 30000);
  assert.strictEqual(reads, 1);
  await loadRouteSettings(db, 62000);
  assert.strictEqual(reads, 2);

  resetRouteSettingsCacheForTest();
  const broken = { collection: () => ({ doc: () => ({ get: async () => { throw new Error("offline"); } }) }) };
  assert.strictEqual((await loadRouteSettings(broken, 0)).hedgeAfterMs, DEFAULT_HEDGE_AFTER_MS);
  resetRouteSettingsCacheForTest();
});

test("thinking config follows the target model family", () => {
  const g3 = { temperature: 0, thinkingConfig: { thinkingLevel: "low" } };
  assert.deepStrictEqual(adaptGenerationConfig(g3, "gemini-2.5-flash").thinkingConfig, { thinkingBudget: 1024 });
  assert.strictEqual(adaptGenerationConfig(g3, "gemini-3.6-flash"), g3);
  const g2 = { thinkingConfig: { thinkingBudget: 1024 } };
  assert.deepStrictEqual(adaptGenerationConfig(g2, "gemini-3.6-flash").thinkingConfig, { thinkingLevel: "low" });
  assert.strictEqual(adaptGenerationConfig({ temperature: 0 }, "gemini-2.5-flash").thinkingConfig, undefined);
  // gemini-helium rejects thinkingBudget (400), so it must get thinkingLevel.
  assert.deepStrictEqual(adaptGenerationConfig(g2, "gemini-helium").thinkingConfig, { thinkingLevel: "low" });
  assert.strictEqual(adaptGenerationConfig(g3, "gemini-helium"), g3);
});

test("fast primary answers alone, no hedge", async () => {
  const log = [];
  const r = await hedgedCall(fakeCall({ A: { ms: 5 }, B: { ms: 5 } }, log), { primary: "A", fallback: "B", hedgeAfterMs: 50 });
  assert.deepStrictEqual(r, { value: "answer:A", model: "A", hedged: false });
  await sleep(70);
  assert.deepStrictEqual(log, ["A"]);
});

test("slow primary: fallback starts after the delay and wins; primary is aborted", async () => {
  const log = [];
  const r = await hedgedCall(fakeCall({ A: { ms: 500 }, B: { ms: 10 } }, log), { primary: "A", fallback: "B", hedgeAfterMs: 20 });
  assert.deepStrictEqual(r, { value: "answer:B", model: "B", hedged: true });
  assert.deepStrictEqual(log, ["A", "B", "abort:A"]);
});

test("primary still wins if it answers before the fallback", async () => {
  const log = [];
  const r = await hedgedCall(fakeCall({ A: { ms: 40 }, B: { ms: 500 } }, log), { primary: "A", fallback: "B", hedgeAfterMs: 20 });
  assert.strictEqual(r.model, "A");
  assert.strictEqual(r.hedged, true);
  assert.deepStrictEqual(log, ["A", "B", "abort:B"]);
});

test("an early primary error is returned as before (no hedge)", async () => {
  const log = [];
  const err = Object.assign(new Error("bad thinking"), { code: "invalid-argument" });
  await assert.rejects(
    hedgedCall(fakeCall({ A: { ms: 5, error: err }, B: { ms: 5 } }, log), { primary: "A", fallback: "B", hedgeAfterMs: 50 }),
    (e) => e === err,
  );
  await sleep(70);
  assert.deepStrictEqual(log, ["A"]);
});

test("after the hedge, one failure waits for the other call", async () => {
  const errA = new Error("A failed");
  const r = await hedgedCall(fakeCall({ A: { ms: 30, error: errA }, B: { ms: 60 } }), { primary: "A", fallback: "B", hedgeAfterMs: 20 });
  assert.strictEqual(r.model, "B");
  const errB = new Error("B failed");
  const r2 = await hedgedCall(fakeCall({ A: { ms: 80 }, B: { ms: 5, error: errB } }), { primary: "A", fallback: "B", hedgeAfterMs: 20 });
  assert.strictEqual(r2.model, "A");
});

test("both fail: the primary's error is thrown", async () => {
  const errA = Object.assign(new Error("timeout"), { code: "deadline-exceeded" });
  const errB = new Error("B failed");
  await assert.rejects(
    hedgedCall(fakeCall({ A: { ms: 60, error: errA }, B: { ms: 5, error: errB } }), { primary: "A", fallback: "B", hedgeAfterMs: 20 }),
    (e) => e === errA,
  );
});

test("hedge off (0) never calls the fallback", async () => {
  const log = [];
  const r = await hedgedCall(fakeCall({ A: { ms: 40 }, B: { ms: 1 } }, log), { primary: "A", fallback: "B", hedgeAfterMs: 0 });
  assert.strictEqual(r.model, "A");
  assert.deepStrictEqual(log, ["A"]);
});

// --- Handler level: geminiGenerate with a fake Firestore and fetch ---------
const { createGeminiGenerate } = require("../gemini_generate");
const { resetRouteSettingsCacheForTest: resetCache } = require("../gemini_route");

function fakeDb(aiEngine) {
  const doc = (path) => ({
    get: async () => (path === "system_settings/ai_engine" && aiEngine
      ? { exists: true, data: () => aiEngine }
      : { exists: false, data: () => undefined }),
  });
  return {
    collection: (c) => ({ doc: (id) => ({ ...doc(`${c}/${id}`), id }) }),
    runTransaction: async (fn) => fn({ get: async () => ({ exists: false }), set: () => {} }),
  };
}

async function runHandler({ aiEngine, plan, data }) {
  resetCache();
  const calls = [];
  const realFetch = global.fetch;
  global.fetch = (url, opts) => {
    const model = decodeURIComponent(url.split("/models/")[1].split(":")[0]);
    calls.push({ model, body: JSON.parse(opts.body) });
    const p = plan[model] || { ms: 1, status: 200 };
    return new Promise((resolve, reject) => {
      const t = setTimeout(() => resolve({
        ok: (p.status || 200) < 300,
        status: p.status || 200,
        text: async () => JSON.stringify(p.body || { candidates: [{ content: { parts: [{ text: `{"from":"${model}"}` }] } }] }),
      }), p.ms);
      opts.signal.addEventListener("abort", () => { clearTimeout(t); reject(Object.assign(new Error("aborted"), { name: "AbortError" })); });
    });
  };
  try {
    const fn = createGeminiGenerate({
      geminiApiKey: { value: () => "test-key" },
      callableOptions: { region: "us-central1" },
      getDb: () => fakeDb(aiEngine),
    });
    const result = await fn.run({
      app: { appId: "x" },
      auth: { uid: "rep-1", token: {} },
      rawRequest: { ip: "1.2.3.4", headers: {} },
      data: data || {
        model: "gemini-3.7-flash",
        tier: "receipt_fast",
        contents: [{ role: "user", parts: [{ text: "read" }] }],
        generationConfig: { temperature: 0, thinkingConfig: { thinkingLevel: "low" } },
      },
    });
    return { result, calls };
  } finally {
    global.fetch = realFetch;
    resetCache();
  }
}

test("handler: no routing fields -> calls the requested model only", async () => {
  const { result, calls } = await runHandler({ aiEngine: { fast_tier_model: "gemini-3.8-flash" }, plan: {} });
  assert.deepStrictEqual(calls.map((c) => c.model), ["gemini-3.7-flash"]);
  assert.strictEqual(result.servedBy, "gemini-3.7-flash");
  assert.strictEqual(result.hedged, false);
  assert.ok(result.response.candidates);
});

test("handler: override sends the rep's request to the configured model", async () => {
  const { result, calls } = await runHandler({
    aiEngine: { server_model_overrides: { "gemini-3.7-flash": "gemini-2.5-flash" } },
    plan: {},
  });
  assert.deepStrictEqual(calls.map((c) => c.model), ["gemini-2.5-flash"]);
  assert.deepStrictEqual(calls[0].body.generationConfig.thinkingConfig, { thinkingBudget: 1024 });
  assert.strictEqual(result.servedBy, "gemini-2.5-flash");
});

test("handler: a slow flash call is hedged with the fallback model", async () => {
  const { result, calls } = await runHandler({
    aiEngine: { server_hedge_after_ms: 30, server_fallback_model: "gemini-3.6-flash" },
    plan: { "gemini-3.7-flash": { ms: 2000 }, "gemini-3.6-flash": { ms: 10 } },
  });
  assert.deepStrictEqual(calls.map((c) => c.model), ["gemini-3.7-flash", "gemini-3.6-flash"]);
  assert.strictEqual(result.servedBy, "gemini-3.6-flash");
  assert.strictEqual(result.hedged, true);
});

test("handler: non-flash models (deep audit) are never hedged", async () => {
  const { result, calls } = await runHandler({
    aiEngine: { server_hedge_after_ms: 10 },
    plan: { "gemini-3.8-pro": { ms: 80 } },
    data: { model: "gemini-3.8-pro", contents: [{ role: "user", parts: [{ text: "audit" }] }] },
  });
  assert.deepStrictEqual(calls.map((c) => c.model), ["gemini-3.8-pro"]);
  assert.strictEqual(result.hedged, false);
});

test("handler: an upstream 400 is still invalid-argument (app retries without thinking)", async () => {
  await assert.rejects(
    runHandler({ aiEngine: null, plan: { "gemini-3.7-flash": { ms: 1, status: 400, body: { error: { message: "thinking not supported" } } } } }),
    (e) => e.code === "invalid-argument" && /thinking/.test(e.message),
  );
});

test("receipt reads are recognised by tier or by the receipt schema (2.0.196)", () => {
  assert.strictEqual(isReceiptScanRequest({ tier: "receipt_fast" }), true);
  const schema = { type: "OBJECT", properties: { isValid: {}, receiptNumber: {}, extractedProducts: {} } };
  assert.strictEqual(isReceiptScanRequest({ generationConfig: { responseSchema: schema } }), true);
  assert.strictEqual(isReceiptScanRequest({ generationConfig: { responseSchema: { type: "OBJECT", properties: { products: {} } } } }), false);
  assert.strictEqual(isReceiptScanRequest({ model: "gemini-3.7-flash" }), false);
  assert.strictEqual(isReceiptScanRequest(null), false);
});

test("handler: helper services (no tier, no receipt schema) keep their model and are never hedged", async () => {
  const { result, calls } = await runHandler({
    aiEngine: { server_model_overrides: { "gemini-3.7-flash": "gemini-3.6-flash" }, server_hedge_after_ms: 10 },
    plan: { "gemini-3.7-flash": { ms: 60 } },
    data: { model: "gemini-3.7-flash", contents: [{ role: "user", parts: [{ text: "match branch" }] }] },
  });
  assert.deepStrictEqual(calls.map((c) => c.model), ["gemini-3.7-flash"]);
  assert.strictEqual(result.hedged, false);
});

test("handler: an old app's receipt read (schema, no tier) is rerouted", async () => {
  const { calls } = await runHandler({
    aiEngine: { server_model_overrides: { "gemini-3.7-flash": "gemini-3.6-flash" } },
    plan: {},
    data: {
      model: "gemini-3.7-flash",
      contents: [{ role: "user", parts: [{ text: "read" }] }],
      generationConfig: { responseSchema: { type: "OBJECT", properties: { isValid: {}, receiptNumber: {}, extractedProducts: {} } } },
    },
  });
  assert.deepStrictEqual(calls.map((c) => c.model), ["gemini-3.6-flash"]);
});

test("handler: no hedge when the fallback is the primary itself", async () => {
  const { result, calls } = await runHandler({
    aiEngine: { server_model_overrides: { "gemini-3.7-flash": "gemini-3.6-flash" }, server_hedge_after_ms: 10 },
    plan: { "gemini-3.6-flash": { ms: 60 } },
  });
  assert.deepStrictEqual(calls.map((c) => c.model), ["gemini-3.6-flash"]);
  assert.strictEqual(result.hedged, false);
});

// --- TAG-111: explicit tier wins over the receipt schema --------------------
const { receiptScanKind, requestTierLabel } = require("../gemini_route");
const RECEIPT_SCHEMA = { type: "OBJECT", properties: { isValid: {}, receiptNumber: {}, extractedProducts: {} } };

test("TAG-111: receipt_deep with the receipt schema is not a fast scan", () => {
  assert.strictEqual(receiptScanKind({ tier: "receipt_deep", generationConfig: { responseSchema: RECEIPT_SCHEMA } }), null);
  assert.strictEqual(isReceiptScanRequest({ tier: "receipt_deep", generationConfig: { responseSchema: RECEIPT_SCHEMA } }), false);
  assert.strictEqual(receiptScanKind({ tier: "receipt_fast" }), "receipt_fast");
  assert.strictEqual(receiptScanKind({ generationConfig: { responseSchema: RECEIPT_SCHEMA } }), "receipt_schema");
  assert.strictEqual(receiptScanKind({ tier: "something_new", generationConfig: { responseSchema: RECEIPT_SCHEMA } }), null);
});

test("TAG-111: log label shows the real tier", () => {
  assert.strictEqual(requestTierLabel({ tier: "receipt_fast" }), "receipt_fast");
  assert.strictEqual(requestTierLabel({ tier: "receipt_deep" }), "receipt_deep");
  assert.strictEqual(requestTierLabel({ generationConfig: { responseSchema: RECEIPT_SCHEMA } }), "receipt_schema");
  assert.strictEqual(requestTierLabel({ model: "gemini-3.7-flash" }), "other");
  assert.strictEqual(requestTierLabel({ tier: "Bad Tier!" }), "other");
});

test("handler TAG-111: a deep-audit fallback on gemini-3.7-flash is neither rerouted nor hedged", async () => {
  const { result, calls } = await runHandler({
    aiEngine: { server_model_overrides: { "gemini-3.7-flash": "gemini-3.6-flash" }, server_hedge_after_ms: 10 },
    plan: { "gemini-3.7-flash": { ms: 60 } },
    data: {
      model: "gemini-3.7-flash",
      tier: "receipt_deep",
      contents: [{ role: "user", parts: [{ text: "audit" }] }],
      generationConfig: { responseSchema: RECEIPT_SCHEMA },
    },
  });
  assert.deepStrictEqual(calls.map((c) => c.model), ["gemini-3.7-flash"]);
  assert.strictEqual(result.hedged, false);
});
