import 'package:al_mraay/core/services/game_audio_service.dart';
import 'package:al_mraay/core/theme/app_theme.dart';
import 'package:al_mraay/features/games/presentation/winner_celebration_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/admin_look.dart';
import 'support/contrast.dart';

class _Silent extends Fake implements GameAudioService {
  @override
  Future<void> noSuchMethod(Invocation invocation) async {}
}

/// TAG-375: the voucher value and the trophy of the win message read in dark
/// mode, and light mode keeps its white.
void main() {
  setUpAll(loadCairo);

  for (final dark in [false, true]) {
    testWidgets('the voucher value reads, ${dark ? 'dark' : 'light'}', (tester) async {
      tester.view.physicalSize = const Size(390, 1400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(ProviderScope(
        overrides: [gameAudioServiceProvider.overrideWithValue(_Silent())],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: dark ? ThemeMode.dark : ThemeMode.light,
          home: Scaffold(
            body: WinnerCelebrationDialog(prizeName: 'فاوتشر 150 جنيه', isVoucher: true, unitValue: 150, onNextCustomer: () {}),
          ),
        ),
      ));
      await settleAdmin(tester);

      final value = find.textContaining('بقيمة 150');
      expect(value, findsOneWidget);
      final badge = find.ancestor(of: value, matching: find.byType(Row)).first;
      expect(find.descendant(of: badge, matching: find.byIcon(Icons.payments_rounded)), findsOneWidget);
      expect(contrastFaults(tester, badge), isEmpty);
      if (dark) {
        expect(contrastFaults(tester, find.byIcon(Icons.workspace_premium_rounded)), isEmpty);
        expect(contrastFaults(tester, find.byType(WinnerCelebrationDialog)), isEmpty);
      } else {
        expect(tester.widget<Text>(value).style!.color, Colors.white);
        expect(tester.widget<Icon>(find.byIcon(Icons.workspace_premium_rounded)).color, Colors.white);
      }
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 10));
    });
  }
}
