import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:flutter/foundation.dart';

class WebResizedImage {
  final Uint8List bytes;
  final int width;
  final int height;
  const WebResizedImage(this.bytes, this.width, this.height);
}

extension type _ResizeResult._(JSObject _) implements JSObject {
  external JSUint8Array get bytes;
  external int get width;
  external int get height;
}

@JS('tashilResizeReceiptImage')
external JSFunction? get _resizeFn;

@JS('tashilResizeReceiptImage')
external JSPromise<_ResizeResult?> _resize(
  JSUint8Array bytes,
  int maxW,
  int maxH,
  int quality,
  double contrast,
  double brightness,
);

@JS('document')
external JSObject? get _document;

/// TAG-124: path of the resizer script (web/receipt_resizer.js).
const String receiptResizerScriptPath = '/receipt_resizer.js';

Future<bool>? _resizerLoad;

/// TAG-124: makes sure `window.tashilResizeReceiptImage` exists. index.html
/// loads the script itself; on any other shell (the sharePreview fallback
/// page, or if that tag failed) the script is added once here. Resolves
/// false if it still is not there, and the caller falls back to Dart.
Future<bool> ensureReceiptResizerLoaded({
  Duration timeout = const Duration(seconds: 5),
}) {
  if (_resizeFn != null) return Future.value(true);
  final pending = _resizerLoad;
  if (pending != null) return pending;
  final future = _injectResizerScript(timeout);
  _resizerLoad = future;
  // A failed load may be retried on the next scan.
  future.then((ok) {
    if (!ok) _resizerLoad = null;
  });
  return future;
}

Future<bool> _injectResizerScript(Duration timeout) async {
  try {
    final doc = _document;
    if (doc == null) return false;
    final done = Completer<void>();
    final script = doc.callMethod<JSObject>('createElement'.toJS, 'script'.toJS);
    script['src'] = receiptResizerScriptPath.toJS;
    script['async'] = true.toJS;
    script['onload'] = ((JSAny? _) {
      if (!done.isCompleted) done.complete();
    }).toJS;
    script['onerror'] = ((JSAny? _) {
      if (!done.isCompleted) done.complete();
    }).toJS;
    final head = doc['head'] as JSObject?;
    if (head == null) return false;
    head.callMethod<JSAny?>('appendChild'.toJS, script);
    await done.future.timeout(timeout, onTimeout: () {});
  } catch (e) {
    debugPrint('[web_image_resizer] could not load the resizer script: $e');
  }
  return _resizeFn != null;
}

/// Decode/resize/contrast/JPEG-encode with the browser (web/receipt_resizer.js).
/// Handles HEIC on iOS Safari and EXIF orientation, avoids the slow pure-Dart
/// decode on the main thread. Returns null if unavailable or it failed.
Future<WebResizedImage?> resizeReceiptInBrowser(
  Uint8List bytes, {
  required int maxWidth,
  required int maxHeight,
  required int quality,
  required double contrast,
  required double brightness,
}) async {
  try {
    if (_resizeFn == null && !await ensureReceiptResizerLoaded()) return null;
    final r = await _resize(
      bytes.toJS,
      maxWidth,
      maxHeight,
      quality,
      contrast,
      brightness,
    ).toDart;
    if (r == null) return null;
    final out = r.bytes.toDart;
    if (out.isEmpty) return null;
    return WebResizedImage(out, r.width, r.height);
  } catch (e) {
    debugPrint('[web_image_resizer] browser resize failed: $e');
    return null;
  }
}
