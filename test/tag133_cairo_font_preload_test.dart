import 'dart:async';

import 'package:al_mraay/core/theme/cairo_font_preload.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('preloads the weights the first screens use', () {
    expect(kCairoPreloadWeights, <FontWeight>[
      FontWeight.w400,
      FontWeight.w500,
      FontWeight.w600,
      FontWeight.w700,
    ]);
    expect(FontWeight.bold, FontWeight.w700);
    expect(kCairoPreloadTimeout, const Duration(seconds: 3));
  });

  test('waits for the pending fonts', () async {
    var done = false;
    await awaitCairoFonts(pending: () async {
      await Future<void>.delayed(const Duration(milliseconds: 20));
      done = true;
      return <void>[];
    });
    expect(done, isTrue);
  });

  test('a font that never arrives holds start-up only until the timeout', () async {
    final sw = Stopwatch()..start();
    await awaitCairoFonts(
      pending: () => Completer<List<void>>().future,
      timeout: const Duration(milliseconds: 50),
    );
    expect(sw.elapsed, lessThan(const Duration(seconds: 2)));
  });

  test('a failed font fetch does not stop start-up', () async {
    await awaitCairoFonts(pending: () => Future<List<void>>.error(Exception('blocked')));
  });
}
