import 'package:al_mraay/core/localization/app_strings.dart';
import 'package:al_mraay/core/services/branch_stock_gate.dart';
import 'package:al_mraay/features/client_portal/presentation/widgets/chances_cancelled_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' as kit;

void main() {
  const cap = ChanceCap(granted: 1, cancelled: 1);

  /// Same order as the upload screen: notice, then the game route.
  Future<void> open(WidgetTester tester, {String lang = 'ar'}) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [
          kit.DefaultMaterialLocalizations.delegate,
        ],
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                await showChancesCancelledDialog(
                  context,
                  strings: AppStrings.fromLocale(lang),
                  cap: cap,
                );
                if (!context.mounted) return;
                await Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const Scaffold(body: Text('GAME')),
                  ),
                );
              },
              child: const Text('scan'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('scan'));
    await tester.pumpAndSettle();
  }

  testWidgets('the game opens only after the rep closes the notice', (tester) async {
    await open(tester);
    expect(find.text('اتلغت فرصة واحدة لعدم وجود رصيد هدايا'), findsOneWidget);
    expect(
      find.text('الفاتورة تستحق فرصتين، ورصيد الفرع يكفي فرصة واحدة بس.'),
      findsOneWidget,
    );
    expect(find.text('GAME'), findsNothing);

    // A tap outside does not skip the notice.
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    expect(find.text('GAME'), findsNothing);

    await tester.tap(find.byKey(const ValueKey('chances_cancelled_ok')));
    await tester.pumpAndSettle();
    expect(find.text('GAME'), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);
    expect(find.byType(kit.AlertDialog), findsNothing);
  });

  testWidgets('system back still opens the game', (tester) async {
    await open(tester);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('GAME'), findsOneWidget);
  });

  testWidgets('English and Hindi reps see it too', (tester) async {
    await open(tester, lang: 'en');
    expect(find.text('1 chance cancelled: no gift stock'), findsOneWidget);
    expect(find.text('OK'), findsOneWidget);
    final hi = AppStrings.fromLocale('hi');
    expect(hi.repChancesCancelledTitle(2), contains('2'));
    expect(hi.repChancesCancelledBody(earned: 3, granted: 1), contains('3'));
  });

  test('«فرع» is not repeated in the out-of-stock line', () {
    final ar = AppStrings.fromLocale('ar');
    const rest = 'مفيهوش رصيد هدايا وبرجاء إدخال رصيد.';
    expect(ar.repBranchNoStock('سموحة'), 'فرع سموحة $rest');
    expect(ar.repBranchNoStock('  فرع سموحة '), 'فرع سموحة $rest');
    expect(ar.repBranchNoStock('الفرع الرئيسي'), 'الفرع الرئيسي $rest');
    expect(ar.repBranchNoStock('فرعون مول'), 'فرع فرعون مول $rest');
  });

  test('Arabic counts use English digits', () {
    final ar = AppStrings.fromLocale('ar');
    expect(ar.repChancesCancelledTitle(3), contains('3 فرص'));
    expect(ar.repChancesCancelledTitle(11), contains('11 فرصة'));
  });
}
