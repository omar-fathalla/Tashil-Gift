// TAG-124: moved out of web/index.html (code unchanged) so the rep page can
// load it on any HTML shell (index.html or the sharePreview fallback); see
// lib/core/utils/web_image_resizer_web.dart (ensureReceiptResizerLoaded).
// 2.0.148+209: browser-native receipt resize (lib/core/utils/web_image_resizer_web.dart).
// Decodes with the browser (so iOS Safari HEIC/HEIF and EXIF orientation work),
// scales to fit maxW x maxH, applies the same brightness-then-contrast math as
// package:image adjustColor, and encodes JPEG. Resolves null on any failure so
// Dart falls back to the pure-Dart calibrator.
window.tashilResizeReceiptImage = async function (bytes, maxW, maxH, quality, contrast, brightness) {
  let url = null;
  try {
    const blob = new Blob([bytes]);
    let src = null, w = 0, h = 0;
    if (typeof createImageBitmap === 'function') {
      try {
        src = await createImageBitmap(blob, { imageOrientation: 'from-image' });
        w = src.width; h = src.height;
      } catch (_) { src = null; }
    }
    if (!src) {
      url = URL.createObjectURL(blob);
      src = await new Promise(function (res, rej) {
        const im = new Image();
        im.onload = function () { res(im); };
        im.onerror = rej;
        im.src = url;
      });
      w = src.naturalWidth; h = src.naturalHeight;
    }
    if (!w || !h) return null;
    const scale = Math.min(1, maxW / w, maxH / h);
    const tw = Math.max(1, Math.round(w * scale));
    const th = Math.max(1, Math.round(h * scale));
    let canvas, ctx;
    if (typeof OffscreenCanvas === 'function') {
      canvas = new OffscreenCanvas(tw, th);
      ctx = canvas.getContext('2d');
    }
    if (!ctx) {
      canvas = document.createElement('canvas');
      canvas.width = tw; canvas.height = th;
      ctx = canvas.getContext('2d');
    }
    if (!ctx) return null;
    ctx.imageSmoothingEnabled = true;
    ctx.imageSmoothingQuality = 'high';
    ctx.drawImage(src, 0, 0, tw, th);
    if (src.close) { try { src.close(); } catch (_) {} }
    if (contrast !== 1 || brightness !== 1) {
      const c = Math.max(0, Math.min(2, contrast));
      const inv = 1 - c;
      const b = Math.max(0, brightness);
      const data = ctx.getImageData(0, 0, tw, th);
      const d = data.data;
      for (let i = 0; i < d.length; i += 4) {
        for (let k = 0; k < 3; k++) {
          let v = (d[i + k] / 255) * b;
          v = 0.5 * inv + v * c;
          d[i + k] = v <= 0 ? 0 : v >= 1 ? 255 : Math.round(v * 255);
        }
      }
      ctx.putImageData(data, 0, 0);
    }
    const q = quality / 100;
    let out;
    if (canvas.convertToBlob) {
      out = await canvas.convertToBlob({ type: 'image/jpeg', quality: q });
    } else {
      out = await new Promise(function (res) { canvas.toBlob(res, 'image/jpeg', q); });
    }
    if (!out) return null;
    const buf = new Uint8Array(await out.arrayBuffer());
    canvas.width = 0; canvas.height = 0; // release canvas memory early (iOS Safari)
    return { bytes: buf, width: tw, height: th };
  } catch (e) {
    console.warn('tashilResizeReceiptImage failed', e);
    return null;
  } finally {
    if (url) URL.revokeObjectURL(url);
  }
};
