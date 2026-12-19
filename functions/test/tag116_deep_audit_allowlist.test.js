"use strict";
// TAG-116: the deep-audit default moved to gemini-3.8-flash in the app, but
// gemini-3.8-pro stays allowed so old builds keep the same 404 -> client
// fallback path instead of an allowlist rejection.
const test = require("node:test");
const assert = require("node:assert/strict");
const { ALLOWED_MODEL_IDS, MODELS } = require("../ai_models");

test("allowlist still accepts gemini-3.8-pro", () => {
  assert.ok(ALLOWED_MODEL_IDS.includes("gemini-3.8-pro"));
});

test("allowlist accepts the new deep-audit default gemini-3.8-flash", () => {
  assert.equal(MODELS.GEMINI_38_FLASH, "gemini-3.8-flash");
  assert.ok(ALLOWED_MODEL_IDS.includes("gemini-3.8-flash"));
});

test("gemini-helium is allowed by the proxy for side-by-side trials", () => {
  assert.ok(ALLOWED_MODEL_IDS.includes("gemini-helium"));
  assert.strictEqual(MODELS.GEMINI_HELIUM, "gemini-helium");
});
