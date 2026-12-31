const { analyzeReceiptWithGateway } = require("./gemini_gateway");
const { RECEIPT_VERIFICATION_MODEL, GEMINI_UPSTREAM_TIMEOUT_MS } = require("./ai_models");
const { receiptDayCandidates } = require("./campaign_eligibility");
const { withoutLabel } = require("./receipt_duplicate_check");

/** The printed date as text, or "" when no day can be read from it. */
function printedDate(raw) {
  const text = String(raw == null ? "" : raw).trim().slice(0, 40);
  return receiptDayCandidates(text).length ? text : "";
}

/**
 * Gemini callback shared by the analyzeReceipt callable and the WhatsApp webhook.
 * This is the functions-side verifier (gateway cache, rate limit, and this request).
 * Flutter prompts stay in AiReceiptService and go through geminiGenerate; they are
 * not copied here.
 */
async function callGeminiForReceipt({ apiKey, imagePayload, branches, products, imageHash }) {
  let mimeType = "image/jpeg";
  let base64Data = imagePayload;
  if (typeof imagePayload === "string" && imagePayload.startsWith("data:")) {
    const match = imagePayload.match(/^data:([^;]+);base64,(.+)$/s);
    if (match) {
      mimeType = match[1];
      base64Data = match[2];
    }
  }

  const prompt =
    "You are a retail receipt OCR assistant for Tashil Gift. " +
    "Extract structured fields and decide if the receipt is valid for the campaign. " +
    "Known branches: " + JSON.stringify(branches || []) + ". " +
    "Eligible products: " + JSON.stringify(products || []) + ". " +
    "If the receipt prints a composite number like 295/8/211/220726 (trans/pos/store/ddmmyy, usually under the barcode), " +
    "receiptNumber is that whole number, never the short Trans number alone. " +
    "If only the short number is printed, return it without the word Trans. " +
    "receiptDate is the purchase date printed on the receipt, day first, as dd/mm/yyyy in English digits. " +
    "If the date is missing or not clearly readable, receiptDate is an empty string; never guess it. " +
    "branchDetected is the branch printed on the receipt, written as in Known branches when it is one of them, " +
    "or an empty string when it is not printed; never guess it. " +
    "Respond with ONLY compact JSON keys: isValid (bool), receiptNumber, receiptDate, storeChainDetected, " +
    "branchDetected, isBranchMatched (bool), message.";

  const url =
    "https://generativelanguage.googleapis.com/v1beta/models/" +
    RECEIPT_VERIFICATION_MODEL +
    ":generateContent?key=" +
    encodeURIComponent(apiKey);

  const response = await fetch(url, {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify({
      contents: [
        {
          role: "user",
          parts: [
            { text: prompt },
            { inline_data: { mime_type: mimeType, data: base64Data } },
          ],
        },
      ],
      generationConfig: { temperature: 0.1, maxOutputTokens: 1024 },
    }),
    // 2.0.150+211: never hang on a slow upstream call.
    signal: AbortSignal.timeout(GEMINI_UPSTREAM_TIMEOUT_MS),
  });

  if (!response.ok) {
    const errBody = await response.text();
    const error = new Error("Gemini HTTP " + response.status + ": " + errBody.slice(0, 300));
    error.code = response.status;
    throw error;
  }

  const payload = await response.json();
  const text =
    (((payload || {}).candidates || [])[0] || {}).content?.parts
      ?.map((p) => p.text || "")
      .join("") || "";
  const jsonMatch = text.match(/\{[\s\S]*\}/);
  if (jsonMatch) {
    try {
      const parsed = JSON.parse(jsonMatch[0]);
      return {
        isValid: parsed.isValid === true,
        receiptNumber: withoutLabel(parsed.receiptNumber || ("EXT-" + imageHash.substring(0, 8).toUpperCase())),
        receiptDate: printedDate(parsed.receiptDate),
        storeChainDetected: String(parsed.storeChainDetected || ""),
        branchDetected: String(parsed.branchDetected || ""),
        isBranchMatched: parsed.isBranchMatched === true,
        confidence: typeof parsed.confidence === "number" ? parsed.confidence : null,
        message: String(parsed.message || "تم التحليل عبر Gemini Gateway"),
      };
    } catch (_) {
      // fall through
    }
  }

  return {
    isValid: false,
    receiptNumber: "EXT-" + imageHash.substring(0, 8).toUpperCase(),
    receiptDate: "",
    storeChainDetected: "",
    branchDetected: "",
    isBranchMatched: false,
    message: "تعذر تفسير رد Gemini",
    rawText: text.slice(0, 500),
  };
}

/**
 * Same return value analyzeReceipt sends to the app:
 * { cached, cacheKey, latencyMs, result }.
 * `apiKey` is GEMINI_API_KEY. Without it the call fails closed.
 */
async function verifyReceiptImage({
  db,
  campaignId,
  imagePayload,
  forceRefresh = false,
  apiKey,
  rateLimitKey,
  callGeminiModelFn,
}) {
  const modelFn = callGeminiModelFn || (async ({ branches, products, imageHash }) => {
    if (!apiKey) {
      const error = new Error("GEMINI_API_KEY secret is not configured on the server.");
      error.code = "failed-precondition";
      throw error;
    }
    return callGeminiForReceipt({
      apiKey,
      imagePayload,
      branches,
      products,
      imageHash,
    });
  });

  return analyzeReceiptWithGateway({
    db,
    campaignId,
    imagePayload,
    forceRefresh,
    rateLimitKey,
    callGeminiModelFn: modelFn,
  });
}

module.exports = {
  callGeminiForReceipt,
  verifyReceiptImage,
};
