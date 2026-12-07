// TAG-129: the HTML boot splash (web/index.html and the sharePreview
// fallback in functions/share_preview.js) is drawn before Flutter loads, so
// its colours are plain hex. This test keeps them equal to the scheme the app
// opens with (light, from AppTheme.defaultSeedColor) and keeps the progress
// bar on the roles Flutter's M3 2024 LinearProgressIndicator uses.
import 'dart:io';

import 'package:al_mraay/core/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, String> _rootVars(String source) {
  final root = RegExp(r':root \{([^}]*)\}').firstMatch(source);
  expect(root, isNotNull, reason: 'missing :root block');
  return {
    for (final m in RegExp(r'--(md-[a-z-]+): (#[0-9A-F]{6});')
        .allMatches(root!.group(1)!))
      m.group(1)!: m.group(2)!,
  };
}

String _hex(Color c) =>
    '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';

void main() {
  final scheme = ColorScheme.fromSeed(
    seedColor: AppTheme.defaultSeedColor,
    brightness: Brightness.light,
  );
  final expected = <String, Color>{
    'md-primary': scheme.primary,
    'md-on-primary': scheme.onPrimary,
    'md-surface': scheme.surface,
    'md-on-surface': scheme.onSurface,
    'md-on-surface-variant': scheme.onSurfaceVariant,
    'md-secondary-container': scheme.secondaryContainer,
    'md-surface-container': scheme.surfaceContainer,
  };

  for (final path in ['web/index.html', 'functions/share_preview.js']) {
    test('$path splash colours are the app light scheme', () {
      final source = File(path).readAsStringSync();
      final vars = _rootVars(source);
      expect(vars.keys.toSet(), expected.keys.toSet());
      for (final e in expected.entries) {
        expect(vars[e.key], _hex(e.value), reason: e.key);
      }
      // Fallback hex lines (for browsers without CSS variables) use only
      // these colours.
      final style = RegExp(r'<style>([\s\S]*?)</style>').firstMatch(source)!;
      final allowed = expected.values.map(_hex).toSet();
      for (final m in RegExp(r'#[0-9A-Fa-f]{6}\b').allMatches(style.group(1)!)) {
        expect(allowed, contains(m.group(0)!.toUpperCase()));
      }
    });
  }

  test('manifest background is the splash surface', () {
    final manifest = File('web/manifest.json').readAsStringSync();
    expect(manifest, contains('"background_color": "${_hex(scheme.surface)}"'));
  });

  testWidgets('M3 2024 linear progress paints primary on secondaryContainer',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(
          colorScheme: scheme,
          // Same opt-in as lib/core/design/app_theme.dart.
          // ignore: deprecated_member_use
          progressIndicatorTheme: const ProgressIndicatorThemeData(year2023: false),
        ),
        home: const Scaffold(
          body: Center(
            child: SizedBox(width: 160, child: LinearProgressIndicator(value: 0.5)),
          ),
        ),
      ),
    );
    // Compare as ARGB ints: Paint.color and the scheme can be different
    // Color instances for the same value.
    final colors = <int>{};
    expect(
      find.byType(LinearProgressIndicator),
      paints
        ..everything((Symbol method, List<dynamic> args) {
          for (final a in args) {
            if (a is Paint) colors.add(a.color.toARGB32());
          }
          return true;
        }),
    );
    expect(colors, contains(scheme.primary.toARGB32()));
    expect(colors, contains(scheme.secondaryContainer.toARGB32()));
  });
}
