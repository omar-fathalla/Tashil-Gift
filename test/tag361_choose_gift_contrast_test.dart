import 'package:al_mraay/core/services/game_audio_service.dart';
import 'package:al_mraay/core/theme/app_theme.dart';
import 'package:al_mraay/features/games/presentation/choose_gift_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/admin_look.dart';
import 'support/contrast.dart';

/// TAG-361: every label of «اختر هديتك» reads on its own background, light and
/// dark (4.5 for text, 3 for icons), measured on the widgets themselves.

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
        expect(contrastFaults(tester, find.byType(SingleChildScrollView)), isEmpty, reason: 'nothing picked');
        await tester.tap(find.text('لانش بوكس').first);
        await settleAdmin(tester);
        expect(contrastFaults(tester, find.byType(SingleChildScrollView)), isEmpty, reason: 'one gift picked');
      });
    }
  }
}
