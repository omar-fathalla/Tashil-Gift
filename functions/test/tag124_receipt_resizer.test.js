// TAG-124: the browser receipt resizer lives in web/receipt_resizer.js so the
// rep page can load it on any HTML shell. Same code as the old inline copy.
const test = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");

const web = (f) => fs.readFileSync(path.join(__dirname, "../../web", f), "utf8");
const indexHtml = web("index.html");
const resizerJs = web("receipt_resizer.js");
const sharePreviewJs = fs.readFileSync(path.join(__dirname, "../share_preview.js"), "utf8");
const scriptTag = '<script src="/receipt_resizer.js" defer></script>';

test("index.html loads the resizer from the root and has no inline copy", () => {
  assert.equal(indexHtml.split(scriptTag).length - 1, 1);
  assert.equal(indexHtml.includes("window.tashilResizeReceiptImage ="), false);
  // TAG-123 markers are untouched.
  assert.ok(indexHtml.includes("<!-- share-meta:start"));
  assert.ok(indexHtml.includes("<!-- share-meta:end -->"));
});

test("the sharePreview fallback page loads the resizer too", () => {
  assert.ok(sharePreviewJs.includes(scriptTag));
});

test("receipt_resizer.js defines the function with the same limits math", () => {
  assert.match(resizerJs, /window\.tashilResizeReceiptImage = async function \(bytes, maxW, maxH, quality, contrast, brightness\)/);
  assert.ok(resizerJs.includes("imageOrientation: 'from-image'"));
  assert.ok(resizerJs.includes("const scale = Math.min(1, maxW / w, maxH / h);"));
  assert.ok(resizerJs.includes("ctx.imageSmoothingQuality = 'high';"));
  assert.ok(resizerJs.includes("const q = quality / 100;"));
  assert.ok(resizerJs.includes("type: 'image/jpeg'"));
  // Parses as plain script.
  new Function(resizerJs);
});

test("the Dart side loads the same path and keeps 1400x1600 / q78", () => {
  const dartWeb = fs.readFileSync(path.join(__dirname, "../../lib/core/utils/web_image_resizer_web.dart"), "utf8");
  assert.ok(dartWeb.includes("const String receiptResizerScriptPath = '/receipt_resizer.js';"));
  const calib = fs.readFileSync(path.join(__dirname, "../../lib/core/utils/receipt_image_calibrator.dart"), "utf8");
  const defaults = calib.match(/calibrateReceiptBytes\(\s*Uint8List rawBytes, \{([^}]*)\}/);
  assert.ok(defaults, "calibrateReceiptBytes defaults");
  for (const d of ["int maxWidth = 1400", "int maxHeight = 1600", "int quality = 78", "double contrast = 1.25", "double brightness = 1.05"]) {
    assert.ok(defaults[1].includes(d), d);
  }
  const screen = fs.readFileSync(path.join(__dirname, "../../lib/features/client_portal/presentation/client_receipt_upload_screen.dart"), "utf8");
  const prep = screen.match(/_receiptPrepFutures\[path\] \?\?= resizeReceiptInBrowser\(([^)]*)\)/);
  assert.ok(prep, "pick-time prep");
  for (const d of ["maxWidth: 1400", "maxHeight: 1600", "quality: 78", "contrast: 1.25", "brightness: 1.05"]) {
    assert.ok(prep[1].includes(d), d);
  }
});
