import 'dart:typed_data';

import 'package:al_mraay/core/utils/receipt_image_calibrator.dart';
import 'package:al_mraay/core/utils/web_image_resizer.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

// TAG-124: the scan reuses the browser resize started at pick time, so the
// bytes sent are exactly the ones prepared then; without it, the calibrator
// runs as before with the same 1400x1600 / q78 limits.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // A detailed image, so the calibrated JPEG is smaller than the input
  // (the calibrator keeps the original when it is not).
  final source = img.Image(width: 2000, height: 3000);
  for (int y = 0; y < source.height; y++) {
    for (int x = 0; x < source.width; x++) {
      final v = (x * 7 + y * 13) % 256;
      source.setPixelRgb(x, y, v, (v * 3) % 256, (v * 5) % 256);
    }
  }
  final raw = Uint8List.fromList(img.encodeBmp(source));

  test('prepared bytes are sent as is', () async {
    final prepared = Uint8List.fromList(List.generate(500, (i) => i % 256));
    final r = await ReceiptImageCalibrator.reusePreparedOrCalibrate(
      raw,
      prepared: Future.value(WebResizedImage(prepared, 1067, 1600)),
    );
    expect(r.bytes, same(prepared));
    expect(r.width, 1067);
    expect(r.height, 1600);
    expect(r.mimeType, 'image/jpeg');
    expect(r.originalSize, raw.lengthInBytes);
  });

  for (final entry in <String, Future<WebResizedImage?>? Function()>{
    'no prep': () => null,
    'prep returned null': () => Future.value(null),
    'prep failed': () => Future.error(StateError('x')),
    'prep empty': () => Future.value(WebResizedImage(Uint8List(0), 1, 1)),
  }.entries) {
    test('${entry.key}: calibrator runs with the same limits', () async {
      final r = await ReceiptImageCalibrator.reusePreparedOrCalibrate(
        raw,
        prepared: entry.value(),
      );
      // 2000x3000 fitted into 1400x1600 keeps the aspect ratio.
      expect(r.height, 1600);
      expect(r.width, 1067);
      expect(r.mimeType, 'image/jpeg');
      final decoded = img.decodeJpg(r.bytes)!;
      expect(decoded.width, 1067);
      expect(decoded.height, 1600);
    });
  }
}
