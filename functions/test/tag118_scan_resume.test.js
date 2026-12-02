"use strict";

const test = require("node:test");
const assert = require("node:assert");
const {
  COLLECTION,
  MAX_STORED_BYTES,
  RESULT_TTL_MS,
  PENDING_FRESH_MS,
  CLIENT_BUDGET_MS,
  resumeScanId,
  scanResultKey,
  slimResponse,
  classifyStored,
  createScanResume,
  runWithScanResume,
} = require("../receipt_scan_resume");

const SCAN = "3f2a9c1e-7b4d-4e8a-9f10-2c3d4e5f6a7b";
const UID = "rep-uid-1";
const MODEL_TIMEOUT = 38000;

function req(extra = {}) {
  return {
    model: "gemini-x-flash",
    tier: "receipt_fast",
    scanId: SCAN,
    contents: [{ role: "user", parts: [{ text: "read this" }, { inlineData: { mimeType: "image/jpeg", data: "AAAA" } }] }],
    ...extra,
  };
}

const GEMINI_JSON = {
  candidates: [{ content: { parts: [{ text: "{\"ok\":1}" }, { thought: true, text: "x" }, { inlineData: {} }] }, finishReason: "STOP" }],
  usageMetadata: { totalTokenCount: 10 },
};

/** In-memory Firestore stand-in with a fake clock. */
function fakeWorld({ failGet = false, failTx = false, failSet = false, failDelete = false } = {}) {
  const store = new Map();
  let t = 1_000_000;
  const clock = { now: () => t, advance: (ms) => { t += ms; } };
  const docRef = (id) => ({
    id,
    async get() {
      if (failGet) throw Object.assign(new Error("get failed"), { code: "unavailable" });
      return { exists: store.has(id), data: () => store.get(id) };
    },
    async set(v) {
      if (failSet) throw Object.assign(new Error("set failed"), { code: "invalid-argument" });
      store.set(id, v);
    },
    async delete() {
      if (failDelete) throw new Error("delete failed");
      store.delete(id);
    },
  });
  const db = {
    collection(name) {
      assert.strictEqual(name, COLLECTION);
      return { doc: docRef };
    },
    async runTransaction(fn) {
      if (failTx) throw Object.assign(new Error("tx failed"), { code: "aborted" });
      const writes = [];
      const tx = {
        get: (ref) => ref.get(),
        set: (ref, v) => writes.push([ref.id, v]),
      };
      const out = await fn(tx);
      for (const [id, v] of writes) store.set(id, v);
      return out;
    },
  };
  const wait = async (ms) => clock.advance(ms);
  return { store, clock, db, wait };
}

function harness(opts = {}) {
  const w = fakeWorld(opts);
  const resume = createScanResume({ db: w.db, now: w.clock.now, wait: opts.wait || w.wait });
  const calls = { model: 0, rate: 0 };
  const run = (data, { uid = UID, modelImpl } = {}) => runWithScanResume({
    uid,
    data,
    resume,
    now: w.clock.now,
    modelTimeoutMs: MODEL_TIMEOUT,
    consumeRateLimit: async () => { calls.rate += 1; },
    callModel: async () => {
      calls.model += 1;
      if (modelImpl) return modelImpl();
      return { value: GEMINI_JSON, model: "gemini-x-flash", hedged: false };
    },
  });
  return { ...w, resume, calls, run };
}

test("only receipt_fast / receipt_deep with a well-formed uuid are resumable", () => {
  assert.strictEqual(resumeScanId(req()), SCAN);
  assert.strictEqual(resumeScanId(req({ tier: "receipt_deep" })), SCAN);
  assert.strictEqual(resumeScanId(req({ tier: undefined })), null);
  assert.strictEqual(resumeScanId(req({ tier: "catalog" })), null);
  assert.strictEqual(resumeScanId(req({ scanId: "not-a-uuid" })), null);
  assert.strictEqual(resumeScanId(req({ scanId: SCAN + "0" })), null);
  assert.strictEqual(resumeScanId(req({ scanId: 42 })), null);
  assert.strictEqual(resumeScanId(null), null);
});

test("key changes with uid, scanId, image and prompt, but not with the scanId field itself", () => {
  const base = scanResultKey(UID, SCAN, req());
  assert.strictEqual(base, scanResultKey(UID, SCAN, req()));
  assert.notStrictEqual(base, scanResultKey("other-uid", SCAN, req()));
  assert.notStrictEqual(base, scanResultKey(UID, "aaaaaaaa-7b4d-4e8a-9f10-2c3d4e5f6a7b", req()));
  const otherImage = req({ contents: [{ role: "user", parts: [{ text: "read this" }, { inlineData: { mimeType: "image/jpeg", data: "BBBB" } }] }] });
  assert.notStrictEqual(base, scanResultKey(UID, SCAN, otherImage));
  const otherPrompt = req({ contents: [{ role: "user", parts: [{ text: "read that" }, { inlineData: { mimeType: "image/jpeg", data: "AAAA" } }] }] });
  assert.notStrictEqual(base, scanResultKey(UID, SCAN, otherPrompt));
});

test("slimResponse keeps only the first candidate's text parts", () => {
  assert.deepStrictEqual(slimResponse(GEMINI_JSON), { candidates: [{ content: { parts: [{ text: "{\"ok\":1}" }, { text: "x" }] } }] });
  assert.deepStrictEqual(slimResponse(null), { candidates: [{ content: { parts: [] } }] });
});

test("classifyStored: done, expired, foreign uid, fresh and stale pending", () => {
  const now = 5_000_000;
  assert.strictEqual(classifyStored({ uid: UID, status: "done", response: {}, expiresAtMs: now + 1 }, UID, now).state, "done");
  assert.strictEqual(classifyStored({ uid: UID, status: "done", response: {}, expiresAtMs: now }, UID, now).state, "none");
  assert.strictEqual(classifyStored({ uid: "x", status: "done", response: {}, expiresAtMs: now + 1 }, UID, now).state, "none");
  assert.strictEqual(classifyStored({ uid: UID, status: "pending", createdAtMs: now - PENDING_FRESH_MS + 1 }, UID, now).state, "pending");
  assert.strictEqual(classifyStored({ uid: UID, status: "pending", createdAtMs: now - PENDING_FRESH_MS }, UID, now).state, "none");
  assert.strictEqual(classifyStored(null, UID, now).state, "none");
});

test("first call runs the model and stores a slim done answer", async () => {
  const h = harness();
  const out = await h.run(req());
  assert.deepStrictEqual(out.response, GEMINI_JSON);
  assert.strictEqual(h.calls.model, 1);
  assert.strictEqual(h.calls.rate, 1);
  const doc = h.store.get(scanResultKey(UID, SCAN, req()));
  assert.strictEqual(doc.status, "done");
  assert.strictEqual(doc.uid, UID);
  assert.deepStrictEqual(doc.response, slimResponse(GEMINI_JSON));
  assert.strictEqual(doc.expiresAtMs - doc.createdAtMs, RESULT_TTL_MS);
});

test("resuming the same scan returns the stored answer with no model call and no rate limit", async () => {
  const h = harness();
  await h.run(req());
  h.clock.advance(20_000);
  const again = await h.run(req());
  assert.strictEqual(again.resumed, true);
  assert.deepStrictEqual(again.response, slimResponse(GEMINI_JSON));
  assert.strictEqual(h.calls.model, 1);
  assert.strictEqual(h.calls.rate, 1);
});

test("another rep, another image or a new scanId never gets the stored answer", async () => {
  const h = harness();
  await h.run(req());
  await h.run(req(), { uid: "other-uid" });
  await h.run(req({ contents: [{ role: "user", parts: [{ text: "other" }] }] }));
  await h.run(req({ scanId: "aaaaaaaa-7b4d-4e8a-9f10-2c3d4e5f6a7b" }));
  assert.strictEqual(h.calls.model, 4);
});

test("an expired answer is ignored and the scan runs again", async () => {
  const h = harness();
  await h.run(req());
  h.clock.advance(RESULT_TTL_MS + 1);
  const out = await h.run(req());
  assert.strictEqual(out.resumed, undefined);
  assert.strictEqual(h.calls.model, 2);
});

test("a failed model call is not stored and clears its pending marker", async () => {
  const h = harness();
  const boom = Object.assign(new Error("deadline"), { code: "deadline-exceeded" });
  await assert.rejects(h.run(req(), { modelImpl: async () => { throw boom; } }), boom);
  assert.strictEqual(h.store.size, 0);
  await h.run(req());
  assert.strictEqual(h.calls.model, 2);
});

test("without a scanId, or on another tier, behaviour is unchanged (no Firestore)", async () => {
  const h = harness({ failGet: true, failTx: true });
  await h.run(req({ scanId: undefined }));
  await h.run(req({ tier: "catalog" }));
  await h.run(req({ tier: undefined }));
  assert.strictEqual(h.calls.model, 3);
  assert.strictEqual(h.calls.rate, 3);
  assert.strictEqual(h.store.size, 0);
});

test("resume=null (no db) runs the plain path", async () => {
  let model = 0;
  const out = await runWithScanResume({
    uid: UID, data: req(), resume: null, modelTimeoutMs: MODEL_TIMEOUT,
    consumeRateLimit: async () => {},
    callModel: async () => { model += 1; return { value: GEMINI_JSON, model: "m", hedged: false }; },
  });
  assert.strictEqual(model, 1);
  assert.deepStrictEqual(out.response, GEMINI_JSON);
});

test("two calls with the same key at the same time: one model call, the other waits for it", async () => {
  const h = harness({ wait: async (ms) => { await new Promise((r) => setImmediate(r)); } });
  // Real-ish concurrency: the first call's model resolves only when released.
  let release;
  const gate = new Promise((r) => { release = r; });
  const first = h.run(req(), { modelImpl: async () => { await gate; return { value: GEMINI_JSON, model: "m", hedged: false }; } });
  // Let the first call claim the key.
  for (let i = 0; i < 5; i += 1) await new Promise((r) => setImmediate(r));
  const second = h.run(req());
  for (let i = 0; i < 5; i += 1) await new Promise((r) => setImmediate(r));
  release();
  const [a, b] = await Promise.all([first, second]);
  assert.strictEqual(h.calls.model, 1);
  assert.deepStrictEqual(a.response, GEMINI_JSON);
  assert.strictEqual(b.resumed, true);
  assert.deepStrictEqual(b.response, slimResponse(GEMINI_JSON));
});

test("waiting on a pending scan never calls the model and gives up before the app's 45s", async () => {
  const h = harness();
  const key = scanResultKey(UID, SCAN, req());
  h.store.set(key, { uid: UID, status: "pending", createdAtMs: h.clock.now(), expiresAtMs: h.clock.now() + RESULT_TTL_MS });
  const started = h.clock.now();
  await assert.rejects(h.run(req()), (e) => e.code === "unavailable");
  assert.strictEqual(h.calls.model, 0);
  const waited = h.clock.now() - started;
  assert.ok(waited <= CLIENT_BUDGET_MS, `waited ${waited}ms`);
  assert.ok(waited >= MODEL_TIMEOUT, `waited only ${waited}ms`);
});

test("waiting stops at the first call's deadline, not later", async () => {
  const h = harness();
  const key = scanResultKey(UID, SCAN, req());
  // First call started 30s ago: it ends by 38s + grace, so wait ~11s at most.
  h.store.set(key, { uid: UID, status: "pending", createdAtMs: h.clock.now() - 30_000, expiresAtMs: h.clock.now() + RESULT_TTL_MS });
  const started = h.clock.now();
  await assert.rejects(h.run(req()), (e) => e.code === "unavailable");
  assert.ok(h.clock.now() - started <= 12_000);
  assert.strictEqual(h.calls.model, 0);
});

test("waiting returns the answer once the first call stores it", async () => {
  const h = harness();
  const key = scanResultKey(UID, SCAN, req());
  h.store.set(key, { uid: UID, status: "pending", createdAtMs: h.clock.now(), expiresAtMs: h.clock.now() + RESULT_TTL_MS });
  let polls = 0;
  const resume = createScanResume({
    db: h.db, now: h.clock.now,
    wait: async (ms) => {
      h.clock.advance(ms);
      polls += 1;
      if (polls === 3) h.store.set(key, { uid: UID, status: "done", response: slimResponse(GEMINI_JSON), servedBy: "m", createdAtMs: h.clock.now(), expiresAtMs: h.clock.now() + RESULT_TTL_MS });
    },
  });
  let model = 0;
  const out = await runWithScanResume({
    uid: UID, data: req(), resume, now: h.clock.now, modelTimeoutMs: MODEL_TIMEOUT,
    consumeRateLimit: async () => {},
    callModel: async () => { model += 1; return { value: GEMINI_JSON, model: "m", hedged: false }; },
  });
  assert.strictEqual(out.resumed, true);
  assert.strictEqual(model, 0);
});

test("pending cleared by a failed first call -> unavailable without a model call", async () => {
  const h = harness();
  const key = scanResultKey(UID, SCAN, req());
  h.store.set(key, { uid: UID, status: "pending", createdAtMs: h.clock.now(), expiresAtMs: h.clock.now() + RESULT_TTL_MS });
  const resume = createScanResume({ db: h.db, now: h.clock.now, wait: async (ms) => { h.clock.advance(ms); h.store.delete(key); } });
  let model = 0;
  await assert.rejects(runWithScanResume({
    uid: UID, data: req(), resume, now: h.clock.now, modelTimeoutMs: MODEL_TIMEOUT,
    consumeRateLimit: async () => {},
    callModel: async () => { model += 1; return { value: GEMINI_JSON, model: "m", hedged: false }; },
  }), (e) => e.code === "unavailable");
  assert.strictEqual(model, 0);
  assert.ok(h.clock.now() - 1_000_000 < 5_000);
});

test("a stale pending marker (first call long gone) lets the scan run again", async () => {
  const h = harness();
  const key = scanResultKey(UID, SCAN, req());
  h.store.set(key, { uid: UID, status: "pending", createdAtMs: h.clock.now() - PENDING_FRESH_MS - 1, expiresAtMs: h.clock.now() + RESULT_TTL_MS });
  await h.run(req());
  assert.strictEqual(h.calls.model, 1);
  assert.strictEqual(h.store.get(key).status, "done");
});

test("fail-open: cache read failure -> normal scan", async () => {
  const h = harness({ failGet: true });
  const out = await h.run(req());
  assert.deepStrictEqual(out.response, GEMINI_JSON);
  assert.strictEqual(h.calls.model, 1);
  assert.strictEqual(h.calls.rate, 1);
});

test("fail-open: pending write (transaction) failure -> normal scan", async () => {
  const h = harness({ failTx: true });
  const out = await h.run(req());
  assert.deepStrictEqual(out.response, GEMINI_JSON);
  assert.strictEqual(h.calls.model, 1);
});

test("fail-open: done write failure still returns the answer", async () => {
  const h = harness({ failSet: true });
  const out = await h.run(req());
  assert.deepStrictEqual(out.response, GEMINI_JSON);
  assert.strictEqual(h.calls.model, 1);
});

test("fail-open: an answer too big to store is returned and the marker cleared", async () => {
  const h = harness();
  const huge = { candidates: [{ content: { parts: [{ text: "x".repeat(1024 * 1024) }] } }] };
  const out = await h.run(req(), { modelImpl: async () => ({ value: huge, model: "m", hedged: false }) });
  assert.strictEqual(out.response, huge);
  assert.strictEqual(h.store.size, 0);
});

test("fail-open: clearing the pending marker failing does not hide the model error", async () => {
  const h = harness({ failDelete: true });
  const boom = Object.assign(new Error("x"), { code: "internal" });
  await assert.rejects(h.run(req(), { modelImpl: async () => { throw boom; } }), boom);
});

test("rate limit error on the first call propagates and no model call happens", async () => {
  const w = fakeWorld();
  const resume = createScanResume({ db: w.db, now: w.clock.now, wait: w.wait });
  let model = 0;
  const limited = Object.assign(new Error("slow down"), { code: "resource-exhausted" });
  await assert.rejects(runWithScanResume({
    uid: UID, data: req(), resume, now: w.clock.now, modelTimeoutMs: MODEL_TIMEOUT,
    consumeRateLimit: async () => { throw limited; },
    callModel: async () => { model += 1; return { value: GEMINI_JSON, model: "m", hedged: false }; },
  }), limited);
  assert.strictEqual(model, 0);
  assert.strictEqual(w.store.size, 0);
});

test("done write failure clears pending so a waiting resume answers at once (no model call)", async () => {
  // set() fails (done write), delete() works.
  const h = harness({ failSet: true });
  await h.run(req());
  const key = scanResultKey(UID, SCAN, req());
  assert.strictEqual(h.store.has(key), false, "pending must be cleared");
  // A resume now finds nothing pending -> runs normally instead of waiting ~41s.
  const before = h.clock.now();
  await h.run(req());
  assert.strictEqual(h.clock.now() - before, 0);
});

test("pending cleared after a done write failure -> a waiter returns unavailable right away", async () => {
  const h = harness();
  const key = scanResultKey(UID, SCAN, req());
  h.store.set(key, { uid: UID, status: "pending", createdAtMs: h.clock.now(), expiresAtMs: h.clock.now() + RESULT_TTL_MS });
  const resume = createScanResume({ db: h.db, now: h.clock.now, wait: async (ms) => { h.clock.advance(ms); h.store.delete(key); } });
  const start = h.clock.now();
  await assert.rejects(resume.waitForPending(key, UID, start, start, 38000), (e) => e.code === "unavailable");
  assert.ok(h.clock.now() - start <= 1000);
});

test("size is measured in UTF-8 bytes: a big Arabic answer under the char limit is not stored", async () => {
  const h = harness();
  // ~600k Arabic letters = ~1.2 MB in UTF-8, but only ~600k JS chars.
  const arabic = { candidates: [{ content: { parts: [{ text: "ف".repeat(600 * 1024) }] } }] };
  assert.ok(JSON.stringify(arabic).length < MAX_STORED_BYTES);
  const out = await h.run(req(), { modelImpl: async () => ({ value: arabic, model: "m", hedged: false }) });
  assert.strictEqual(out.response, arabic);
  assert.strictEqual(h.store.size, 0);
});
