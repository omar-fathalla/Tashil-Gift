import 'package:al_mraay/core/localization/locale_provider.dart';
import 'package:al_mraay/core/services/firebase_service.dart';
import 'package:al_mraay/features/admin/presentation/widgets/branch_stock_alerts_banner.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _host(FakeFirebaseFirestore db) => ProviderScope(
      overrides: [
        firestoreProvider.overrideWithValue(db),
        localeProvider.overrideWith((ref) => const Locale('ar')),
      ],
      child: const MaterialApp(home: Scaffold(body: BranchStockAlertsBanner())),
    );

void main() {
  group('TAG-152 BranchStockAlert', () {
    test('parses the trigger document and sorts the emptiest branch first', () {
      final a = BranchStockAlert.fromMap('E__b1', {
        'eventName': 'مهرجان السعادة',
        'branchName': 'سموحة',
        'remaining': 7,
        'threshold': 10,
      });
      expect(a.branchName, 'سموحة');
      expect(a.remaining, 7);
      final b = BranchStockAlert.fromMap('E__b2', {'eventId': 'E', 'branchKey': 'b2', 'remaining': 0});
      expect(b.branchName, 'b2');
      expect(b.eventName, 'E');
      expect(BranchStockAlert.sorted([a, b]).map((x) => x.id), ['E__b2', 'E__b1']);
    });

    test('threshold input: whole numbers of 1 or more only', () {
      expect(parseLowStockThreshold('10'), 10);
      expect(parseLowStockThreshold(' 5 '), 5);
      expect(parseLowStockThreshold('0'), isNull);
      expect(parseLowStockThreshold('-3'), isNull);
      expect(parseLowStockThreshold('abc'), isNull);
      expect(parseLowStockThreshold(''), isNull);
    });
  });

  group('TAG-152 BranchStockAlertsBanner', () {
    testWidgets('hidden when no alert is open', (tester) async {
      final db = FakeFirebaseFirestore();
      await db.doc('branch_stock_alerts/E__b1').set({'status': 'resolved', 'remaining': 20});
      await tester.pumpWidget(_host(db));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('branch-stock-alerts-banner')), findsNothing);
    });

    testWidgets('lists open alerts and saves a new limit', (tester) async {
      final db = FakeFirebaseFirestore();
      await db.doc('branch_stock_alerts/E__b1').set({
        'status': 'open',
        'eventName': 'مهرجان السعادة',
        'branchName': 'سموحة',
        'remaining': 4,
        'threshold': 10,
      });
      await tester.pumpWidget(_host(db));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('branch-stock-alerts-banner')), findsOneWidget);
      expect(find.text('1 فرع رصيد الهدايا فيه قليل'), findsOneWidget);
      expect(find.text('مهرجان السعادة · فرع سموحة: باقي 4 هدية'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('branch-stock-threshold-button')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const ValueKey('branch-stock-threshold-field')), '5');
      await tester.tap(find.text('حفظ'));
      await tester.pumpAndSettle();
      final saved = await db.doc(kStockAlertSettingsPath).get();
      expect(saved.data()?['lowBranchStockThreshold'], 5);
    });
  });
}
