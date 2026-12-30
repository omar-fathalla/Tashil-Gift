// TAG-320: web/join.html is plain HTML, so its colours are hex. They must stay
// the light scheme of the rep app (baselineSeed), the look Mohamed approved.
import 'dart:io';

import 'package:al_mraay/core/design/color_schemes.dart' show baselineSeed;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

String _hex(Color c) =>
    '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';

void main() {
  test('join page colours are the baseline light scheme', () {
    final scheme = ColorScheme.fromSeed(seedColor: baselineSeed);
    final expected = <String, String>{
      'primary': _hex(scheme.primary),
      'on-primary': _hex(scheme.onPrimary),
      'primary-container': _hex(scheme.primaryContainer),
      'on-primary-container': _hex(scheme.onPrimaryContainer),
      'surface': _hex(scheme.surface),
      'surface-lowest': _hex(scheme.surfaceContainerLowest),
      'on-surface': _hex(scheme.onSurface),
      'on-surface-variant': _hex(scheme.onSurfaceVariant),
      'outline': _hex(scheme.outline),
      'error': _hex(scheme.error),
      'error-container': _hex(scheme.errorContainer),
      'on-error-container': _hex(scheme.onErrorContainer),
    };
    final source = File('web/join.html').readAsStringSync();
    final style = RegExp(r'<style>([\s\S]*?)</style>').firstMatch(source)!.group(1)!;
    final vars = {
      for (final m in RegExp(r'--md-([a-z-]+): (#[0-9A-F]{6});').allMatches(style))
        m.group(1)!: m.group(2)!,
    };
    expect(vars, expected);
    // No other colour anywhere in the page.
    final hexes = RegExp(r'#[0-9A-Fa-f]{6}\b').allMatches(source).map((m) => m.group(0)!);
    expect(hexes.toSet().difference(expected.values.toSet()), isEmpty);
  });
}
