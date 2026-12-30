import 'dart:math' as math;

import 'package:al_mraay/core/services/game_audio_service.dart';
import 'package:al_mraay/core/theme/app_theme.dart';
import 'package:al_mraay/features/games/presentation/choose_gift_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/admin_look.dart';

/// TAG-361: every label of «اختر هديتك» reads on its own background, light and
/// dark (4.5 for text, 3 for icons), measured on the widgets themselves.

double _contrast(Color a, Color b) {
  final l = [a.computeLuminance(), b.computeLuminance()];
  return (l.reduce(math.max) + 0.05) / (l.reduce(math.min) + 0.05);
}

/// The colours painted behind [e]: each box colour or gradient end over what is under it.
List<Color> _behind(Element e, Color page) {
  final layers = <List<Color>>[];
  e.visitAncestorElements((a) {
    final w = a.widget;
    if (w is DecoratedBox && w.position == DecorationPosition.background) {
      final d = w.decoration;
      if (d is BoxDecoration) {
        if (d.gradient != null) {
          layers.add(d.gradient!.colors);
        } else if (d.color != null) {
          layers.add([d.color!]);
        }
      }
    }
    if (w is Material && w.color != null && w.type != MaterialType.transparency) layers.add([w.color!]);
    return w is! Scaffold;
  });
  var under = [page];
  for (final layer in layers.reversed) {
    under = [for (final c in layer) for (final u in under) Color.alphaBlend(c, u)];
  }
  return under;
}

List<String> _faults(WidgetTester tester) {
  final page = Theme.of(tester.element(find.byType(Scaffold).first)).scaffoldBackgroundColor;
  final faults = <String>[];
  for (final e in find.descendant(of: find.byType(SingleChildScrollView), matching: find.byType(RichText)).evaluate()) {
    final span = (e.widget as RichText).text;
    final color = span.style?.color;
    final text = span.toPlainText().trim();
    if (color == null || text.isEmpty) continue;
    // An icon is a one-character text in the icon font.
    final icon = span.style?.fontFamily?.contains('MaterialIcons') ?? false;
    for (final bg in _behind(e, page)) {
      final c = _contrast(Color.alphaBlend(color, bg), bg);
      if (c < (icon ? 3 : 4.5)) faults.add('${icon ? 'icon' : text}: ${c.toStringAsFixed(2)}');
    }
  }
  return faults;
}

class _Silent extends Fake implements GameAudioService {
  @override
  Future<void> noSuchMethod(Invocation invocation) async {}
}

void main() {
  setUpAll(loadCairo);

  test('the light page, which the rep link opens in, keeps its white', () {
    final cs = AppTheme.lightTheme.colorScheme;
    expect([cs.onPrimary, cs.onTertiary, cs.surfaceContainerLowest], everyElement(Colors.white));
  });

  for (final dark in [false, true]) {
    for (final width in [390.0, 1200.0]) {
      testWidgets('choose your gift reads, ${width.toInt()} ${dark ? 'dark' : 'light'}', (tester) async {
        tester.view.physicalSize = Size(width, 1400);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(ProviderScope(
          overrides: [gameAudioServiceProvider.overrideWithValue(_Silent())],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: dark ? ThemeMode.dark : ThemeMode.light,
            home: const ChooseGiftScreen(
              totalChances: 2,
              isDemo: true,
              prizes: ['لانش بوكس', 'زجاجة مياه', 'مقلمة', 'كيس مكرونة', 'شنطة', 'مج'],
            ),
          ),
        ));
        await settleAdmin(tester);
        expect(find.textContaining('زجاجة مياه'), findsWidgets);
        expect(_faults(tester), isEmpty, reason: 'nothing picked');
        await tester.tap(find.text('لانش بوكس').first);
        await settleAdmin(tester);
        expect(_faults(tester), isEmpty, reason: 'one gift picked');
      });
    }
  }
}
