import 'dart:math' as math;

import 'package:al_mraay/core/design/color_schemes.dart' show baselineSeed;
import 'package:al_mraay/core/services/game_audio_service.dart';
import 'package:al_mraay/core/theme/app_theme.dart';
import 'package:al_mraay/features/games/presentation/winner_celebration_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/admin_look.dart';

/// TAG-375: the voucher's value and the medal of the win message read on their
/// own gradient, in the app's colours and the web link's, light and dark.

double _contrast(Color a, Color b) {
  final l = [a.computeLuminance(), b.computeLuminance()];
  return (l.reduce(math.max) + 0.05) / (l.reduce(math.min) + 0.05);
}

/// The colours of the nearest gradient behind [e].
List<Color> _gradientBehind(Element e) {
  List<Color>? colors;
  e.visitAncestorElements((a) {
    final d = a.widget is DecoratedBox ? (a.widget as DecoratedBox).decoration : null;
    if (d is BoxDecoration && d.gradient != null) colors = d.gradient!.colors;
    return colors == null;
  });
  return colors!;
}

class _Silent extends Fake implements GameAudioService {
  @override
  Future<void> noSuchMethod(Invocation invocation) async {}
}

void main() {
  setUpAll(loadCairo);

  for (final (name, seed) in [('app', baselineSeed), ('web', AppTheme.defaultSeedColor)]) {
    for (final dark in [false, true]) {
      testWidgets('the win message reads, $name ${dark ? 'dark' : 'light'}', (tester) async {
        tester.view.physicalSize = const Size(411, 1400);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(ProviderScope(
          overrides: [gameAudioServiceProvider.overrideWithValue(_Silent())],
          child: MaterialApp(
            theme: AppTheme.getLightTheme(seedColor: seed),
            darkTheme: AppTheme.getDarkTheme(seedColor: seed),
            themeMode: dark ? ThemeMode.dark : ThemeMode.light,
            home: Scaffold(
              body: WinnerCelebrationDialog(
                prizeName: 'فاوتشر 150 ج.م',
                isVoucher: true,
                unitValue: 150,
                onNextCustomer: () {},
              ),
            ),
          ),
        ));
        await tester.pump(const Duration(milliseconds: 700));

        final coin = find.byIcon(Icons.payments_rounded);
        final value = find.descendant(
          of: find.ancestor(of: coin, matching: find.byType(Row)).first,
          matching: find.byType(RichText),
        );
        final parts = value.evaluate().toList();
        expect(parts, hasLength(2), reason: 'the coin and the value');
        for (final e in parts) {
          final span = (e.widget as RichText).text;
          for (final behind in _gradientBehind(e)) {
            expect(
              _contrast(span.style!.color!, behind),
              greaterThanOrEqualTo(4.5),
              reason: span.toPlainText(),
            );
          }
        }

        final cs = Theme.of(tester.element(coin)).colorScheme;
        final medal = find.byIcon(Icons.workspace_premium_rounded);
        final behind = _gradientBehind(tester.element(medal));
        final colour = tester.widget<Icon>(medal).color!;
        if (dark) {
          expect([for (final b in behind) _contrast(colour, b)], everyElement(greaterThanOrEqualTo(3)));
        } else {
          // As it was: the web link opens in it.
          expect(colour, Colors.white);
          expect(behind, [cs.primaryContainer, cs.primary, cs.onPrimaryFixedVariant]);
        }
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(seconds: 5));
      });
    }
  }
}
