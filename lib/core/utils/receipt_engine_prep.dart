import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;

import 'receipt_image_calibrator.dart';

/// TAG-301: the scan image of the rep app, prepared by the Flutter engine
/// (the same code on Android and iPhone). Same limits, contrast, brightness
/// and JPEG encoder as [ReceiptImageCalibrator]; only opening, turning and
/// shrinking the photo is faster. Any failure runs the calibrator instead.
Future<CalibratedImageResult> prepareReceiptInApp(Uint8List raw) async {
  final watch = Stopwatch()..start();
  try {
    final done = await _prepareWithEngine(raw);
    if (done.jpeg.isNotEmpty) {
      // As the calibrator does: never send more bytes than the photo itself.
      final smaller = done.jpeg.lengthInBytes < raw.lengthInBytes;
      final bytes = smaller ? done.jpeg : raw;
      return CalibratedImageResult(
        bytes: bytes,
        originalSize: raw.lengthInBytes,
        calibratedSize: bytes.lengthInBytes,
        width: done.width,
        height: done.height,
        duration: watch.elapsed,
        mimeType: smaller ? 'image/jpeg' : sniffImageMimeType(raw),
      );
    }
  } catch (e) {
    debugPrint('[ReceiptEnginePrep] failed, using the calibrator: $e');
  }
  return ReceiptImageCalibrator.calibrateReceiptBytes(raw);
}

/// Fits [width] x [height] into 1400 x 1600, keeping the shape. A smaller
/// photo stays as it is.
({int width, int height}) receiptTargetSize(int width, int height) {
  final scale = math.min(1.0, math.min(1400 / width, 1600 / height));
  if (scale == 1.0) return (width: width, height: height);
  return (width: (width * scale).round(), height: (height * scale).round());
}

Future<({Uint8List jpeg, int width, int height})> _prepareWithEngine(
  Uint8List raw,
) async {
  final codec = await ui.instantiateImageCodecWithSize(
    await ui.ImmutableBuffer.fromUint8List(raw),
    getTargetSize: (w, h) {
      final to = receiptTargetSize(w, h);
      return ui.TargetImageSize(width: to.width, height: to.height);
    },
  );
  ui.Image? opened;
  ui.Image? toned;
  try {
    opened = (await codec.getNextFrame()).image;
    toned = await _tone(opened);
    final rgba = await toned.toByteData();
    if (rgba == null) throw StateError('no pixels');
    final width = toned.width;
    final height = toned.height;
    final jpeg = await compute(_encode, (
      rgba: rgba.buffer.asUint8List(rgba.offsetInBytes, rgba.lengthInBytes),
      width: width,
      height: height,
    ));
    return (jpeg: jpeg, width: width, height: height);
  } finally {
    opened?.dispose();
    toned?.dispose();
    codec.dispose();
  }
}

/// Brightness 1.05 then contrast 1.25 around mid grey, as `img.adjustColor`.
Future<ui.Image> _tone(ui.Image image) async {
  const contrast = 1.25;
  const scale = contrast * 1.05;
  const offset = 0.5 * (1 - contrast) * 255;
  final recorder = ui.PictureRecorder();
  ui.Canvas(recorder).drawImage(
    image,
    ui.Offset.zero,
    ui.Paint()
      ..blendMode = ui.BlendMode.src
      ..colorFilter = const ui.ColorFilter.matrix([
        scale, 0, 0, 0, offset, //
        0, scale, 0, 0, offset,
        0, 0, scale, 0, offset,
        0, 0, 0, 1, 0,
      ]),
  );
  final picture = recorder.endRecording();
  try {
    return await picture.toImage(image.width, image.height);
  } finally {
    picture.dispose();
  }
}

Uint8List _encode(({Uint8List rgba, int width, int height}) p) => img.encodeJpg(
  img.Image.fromBytes(
    width: p.width,
    height: p.height,
    bytes: p.rgba.buffer,
    bytesOffset: p.rgba.offsetInBytes,
    numChannels: 4,
  ),
  quality: 78,
);

/// TAG-301: photos prepared as soon as they are taken, one after another so
/// a receipt of several photos never opens them all in memory at once.
class ReceiptPrepQueue {
  ReceiptPrepQueue({this.prepare = prepareReceiptInApp});

  final Future<CalibratedImageResult> Function(Uint8List raw) prepare;
  final Map<String, Future<CalibratedImageResult?>> _ready = {};
  Future<void> _last = Future.value();

  /// Starts [path], or gives the one already started. Null when it failed or
  /// was removed before its turn.
  Future<CalibratedImageResult?> start(String path, Uint8List raw) =>
      _ready[path] ?? _enqueue(path, raw);

  Future<CalibratedImageResult?> _enqueue(String path, Uint8List raw) {
    final done = Completer<CalibratedImageResult?>();
    _ready[path] = done.future;
    _last = _last.then((_) async {
      CalibratedImageResult? result;
      try {
        if (identical(_ready[path], done.future)) result = await prepare(raw);
      } catch (e) {
        debugPrint('[ReceiptPrepQueue] failed: $e');
      }
      done.complete(result);
    });
    return done.future;
  }

  void remove(String path) => _ready.remove(path);
  void clear() => _ready.clear();
}
