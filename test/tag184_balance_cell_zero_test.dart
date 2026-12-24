// TAG-184: a 0 the user puts in a balance cell stays 0. Before, every rebuild
// took it for "not loaded yet" and wrote the saved balance back.
import 'package:al_mraay/core/services/firebase_service.dart';
import 'package:al_mraay/core/services/e2e_semantics.dart';
import 'package:al_mraay/features/admin/domain/event_model.dart';
import 'package:al_mraay/features/company_portal/presentation/branch_stock_balances_screen.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late FakeFirebaseFirestore db;

  List<Map<String, dynamic>> rows(int quantity) => [
        AllocatedPrize(
          giftId: 'g1',
          name: 'كوب',
          allocatedQuantity: quantity,
          remainingQuantity: quantity,
          branchId: 'b1',
          branchName: 'فرع سموحة',
        ).toMap(),
      ];

  Future<void> save(int quantity) => db.collection('events').doc('e1').update({'allocatedPrizes': rows(quantity)});

  /// [slug] differs per test: the screen keeps a static cache per company.
  Future<void> open(WidgetTester tester, String slug, {int quantity = 5}) async {
    tester.view.physicalSize = const Size(1400, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    db = FakeFirebaseFirestore();
    await db.collection('company_gifts').doc('g1').set({
      'giftName': 'كوب',
      'companySlug': slug,
      'targetCompany': 'شركة',
      'giftType': 'product',
    });
    await db.collection('events').doc('e1').set({
      ...EventModel(
        id: 'e1',
        eventName: 'حملة',
        targetCompany: 'شركة',
        companySlug: slug,
        minimumSpend: 0,
        requiredProducts: const [],
        branchIds: const ['b1'],
        branchNames: const ['فرع سموحة'],
      ).toFirestore(),
      'allocatedPrizes': rows(quantity),
    });
    await tester.pumpWidget(ProviderScope(
      overrides: [firestoreProvider.overrideWithValue(db)],
      child: MaterialApp(
        home: Scaffold(body: BranchStockBalancesScreen(lockedCompanySlug: slug, initialEventId: 'e1')),
      ),
    ));
    await tester.pumpAndSettle();
  }

  final cell = find.descendant(
    of: find.byWidgetPredicate((w) => w is Semantics && w.properties.identifier == E2eIds.balanceCell),
    matching: find.byType(TextField),
  );
  String text(WidgetTester tester) => tester.widget<TextField>(cell.first).controller!.text;

  Future<void> redraw(WidgetTester tester) async {
    tester.element(find.byType(BranchStockBalancesScreen)).markNeedsBuild();
    await tester.pumpAndSettle();
  }

  for (final zero in ['0', '٠']) {
    testWidgets('typing $zero stays 0', (tester) async {
      await open(tester, 'typed-${zero.codeUnitAt(0)}');
      expect(text(tester), '5');
      await tester.enterText(cell.first, zero);
      await tester.pumpAndSettle();
      await redraw(tester);
      expect(text(tester), '0');
    });
  }

  for (final (name, label) in [('item', 'تصفير الصنف'), ('all', 'تصفير كل الأرصدة (0)')]) {
    testWidgets('«$label» stays 0', (tester) async {
      await open(tester, 'zero-$name');
      await tester.ensureVisible(find.text(label));
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
      await redraw(tester);
      expect(text(tester), '0');
    });
  }

  testWidgets('the -10 chip down to 0 stays 0', (tester) async {
    await open(tester, 'chip');
    await tester.tap(find.text('بطاقات الفروع'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('-10').first);
    await tester.tap(find.text('-10').first);
    await tester.pumpAndSettle();
    await redraw(tester);
    expect(text(tester), '0');
  });

  testWidgets('an untouched cell follows the server, an edited one does not', (tester) async {
    await open(tester, 'follow', quantity: 0);
    expect(text(tester), '0');
    await save(5);
    await tester.pumpAndSettle();
    expect(text(tester), '5', reason: 'stock that arrived later');

    await tester.enterText(cell.first, '0');
    await tester.pumpAndSettle();
    await save(4);
    await tester.pumpAndSettle();
    expect(text(tester), '0', reason: 'the edit is not lost');

    await save(0);
    await tester.pumpAndSettle();
    await save(3);
    await tester.pumpAndSettle();
    expect(text(tester), '3', reason: 'saved as 0, then changed by someone else');
  });
}
