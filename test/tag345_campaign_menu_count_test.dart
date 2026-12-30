// TAG-345: with one campaign picked only its receipts are loaded, so the
// campaign lists show no number for the others instead of a false zero.
import 'package:al_mraay/core/services/firebase_service.dart';
import 'package:al_mraay/core/services/live_data_freshness.dart';
import 'package:al_mraay/core/services/newest_first_source.dart';
import 'package:al_mraay/features/validation/domain/campaign_menu_count.dart';
import 'package:al_mraay/features/validation/presentation/invoices_log_screen.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Source extends LiveQuerySource {
  @override
  Stream<QuerySnapshot> watchNewest(Query query) => query.snapshots();
  @override
  Stream<QuerySnapshot> watch(Query query) => query.snapshots();
  @override
  Future<void> reconnect(FirebaseFirestore firestore) async {}
}

const _slug = 'menu345';

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 14; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

Future<void> _open(WidgetTester tester, {String? campaign, bool portal = true}) async {
  final original = FlutterError.onError;
  FlutterError.onError = (details) {
    // Drawing notes of the old layout, not what this file checks.
    final text = details.toString();
    if (text.contains('A RenderFlex overflowed by') || text.contains('ink splashes may be invisible')) return;
    original?.call(details);
  };
  addTearDown(() => FlutterError.onError = original);
  tester.view.physicalSize = const Size(1400, 3000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final db = FakeFirebaseFirestore();
  for (final (id, count) in [('a', 2), ('b', 5)]) {
    await db.collection('events').doc('$_slug-$id').set({
      'eventName': 'حملة $id',
      'companySlug': _slug,
      'targetCompany': _slug,
      'branchIds': ['b1'],
      'branchNames': ['سموحة'],
      'isActive': true,
    });
    for (var i = 0; i < count; i++) {
      await db.collection('receipts_transactions').doc('$id$i').set({
        'campaignId': '$_slug-$id',
        'companySlug': _slug,
        'targetCompany': _slug,
        'status': 'accepted',
        'is_valid': true,
        'receipt_number': '$id$i',
        'timestamp': Timestamp.fromDate(DateTime.now()),
        'target_company_total': 100.0,
        'branch_id': 'b1',
        'branch_detected': 'سموحة',
        'extracted_products': const [],
      });
    }
  }
  await tester.pumpWidget(ProviderScope(
    overrides: [
      firestoreProvider.overrideWithValue(db),
      liveQuerySourceProvider.overrideWithValue(_Source()),
    ],
    child: MaterialApp(
      home: InvoicesLogScreen(
        lockedCompanySlug: portal ? _slug : null,
        lockedCompanyName: portal ? _slug : null,
        initialEventId: campaign,
        isEmbedded: portal,
      ),
    ),
  ));
  await _settle(tester);
}

Future<void> _close(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 40));
}

Finder _menu(String text) => find.descendant(of: find.byType(MenuItemButton), matching: find.text(text));
Finder _dialog(String text) => find.descendant(of: find.byType(BottomSheet), matching: find.textContaining(text));

Future<void> _openMenu(WidgetTester tester) async {
  await tester.tap(find.byIcon(Icons.campaign_rounded).first);
  await _settle(tester);
}

Future<void> _openDialog(WidgetTester tester) async {
  await tester.tap(find.text('بحث متقدم وتصفية شاملة...'));
  await _settle(tester);
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    WholeListSizes.clear();
  });

  test('a number shows only for what is loaded', () {
    int? count(String selected, String? campaign) =>
        campaignMenuCount(selectedCampaignId: selected, campaignId: campaign, loaded: 7);
    expect(count('all', null), 7);
    expect(count('all', 'a'), 7);
    expect(count('a', 'a'), 7);
    expect(count('a', 'b'), isNull);
    expect(count('a', null), isNull);
  });

  for (final portal in [true, false]) {
    final place = portal ? 'portal' : 'admin';

    testWidgets('$place, one campaign picked: no zero for the other, no total for all', (tester) async {
      await _open(tester, campaign: '$_slug-a', portal: portal);
      await _openMenu(tester);
      expect(_menu('2 فاتورة'), findsOneWidget);
      expect(_menu('0 فاتورة'), findsNothing);
      await _openDialog(tester);
      expect(_dialog('حملة b'), findsWidgets);
      expect(_dialog('2 فاتورة'), findsOneWidget);
      expect(_dialog('0 فاتورة'), findsNothing);
      await _close(tester);
    });

    testWidgets('$place, all campaigns: every line has its number', (tester) async {
      await _open(tester, portal: portal);
      await _openMenu(tester);
      for (final n in [7, 2, 5]) {
        expect(_menu('$n فاتورة'), findsOneWidget);
      }
      await _openDialog(tester);
      for (final n in [7, 2, 5]) {
        expect(_dialog('$n فاتورة'), findsOneWidget);
      }
      await _close(tester);
    });
  }

  testWidgets('the speed card names no engine', (tester) async {
    await _open(tester);
    expect(find.text('زمن فحص الفاتورة'), findsOneWidget);
    expect(find.textContaining('Gemini'), findsNothing);
    await _close(tester);
  });
}
