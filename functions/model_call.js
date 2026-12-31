"use strict";

/**
 * One generateContent call, shared by geminiGenerate and scanReceipt
 * (TAG-273): the body goes to [target], with its thinking setting adapted when
 * the target is not the model the body was written for. Returns what
 * hedgedCall (gemini_route.js) runs: (target, hedgeSignal) => the parsed answer.
 *
 * @param {object} p
 * @param {string} p.apiKey
 * @param {string} p.model the model [body] was written for
 * @param {object} p.body
 * @param {() => AbortSignal} p.deadline
 */
const { HttpsError } = require("firebase-functions/v2/https");
const { GEMINI_UPSTREAM_TIMEOUT_MS } = require("./ai_models");
const { adaptGenerationConfig } = require("./gemini_route");

function modelCaller({ apiKey, model, body, deadline, fn = "geminiGenerate", timeoutMs = GEMINI_UPSTREAM_TIMEOUT_MS }) {
  return async (target, hedgeSignal) => {
    const targetBody = target === model
      ? body
      : { ...body, ...(body.generationConfig ? { generationConfig: adaptGenerationConfig(body.generationConfig, target) } : {}) };
    const url =
      "https://generativelanguage.googleapis.com/v1beta/models/" +
      encodeURIComponent(target) +
      ":generateContent?key=" +
      encodeURIComponent(apiKey);

    let response;
    try {
      response = await fetch(url, {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify(targetBody),
        signal: AbortSignal.any([deadline(), hedgeSignal]),
      });
    } catch (err) {
      if (deadline().aborted) {
        console.warn(`${fn} upstream timeout after ${timeoutMs}ms (model ${target})`);
        throw new HttpsError("deadline-exceeded", "Gemini did not answer in time.");
      }
      if (hedgeSignal.aborted) throw new HttpsError("cancelled", "Superseded by the other model.");
      console.error(`${fn} network error:`, err);
      throw new HttpsError("unavailable", "Failed to reach Gemini API.");
    }

    let responseText;
    try {
      responseText = await response.text();
    } catch (err) {
      if (deadline().aborted) {
        console.warn(`${fn} upstream timeout after ${timeoutMs}ms (model ${target})`);
        throw new HttpsError("deadline-exceeded", "Gemini did not answer in time.");
      }
      throw new HttpsError("unavailable", "Gemini response was cut off.");
    }
    let parsed;
    try {
      parsed = JSON.parse(responseText);
    } catch (_) {
      parsed = { rawText: responseText.slice(0, 500) };
    }

    if (!response.ok) {
      const message =
        (parsed && parsed.error && parsed.error.message) ||
        `Gemini HTTP ${response.status}`;
      console.error(`${fn} upstream error:`, response.status, message, `(model ${target})`);
      if (response.status === 429) {
        throw new HttpsError("resource-exhausted", message);
      }
      if (response.status === 400) {
        throw new HttpsError("invalid-argument", message);
      }
      throw new HttpsError("internal", message);
    }
    return parsed;
  };
}

module.exports = { modelCaller };
