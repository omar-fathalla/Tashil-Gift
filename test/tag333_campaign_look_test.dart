import 'dart:async';
import 'dart:io';

import 'package:al_mraay/core/services/firebase_service.dart';
import 'package:al_mraay/core/theme/admin_theme.dart';
import 'package:al_mraay/core/theme/app_theme.dart';
import 'package:al_mraay/features/admin/domain/event_model.dart';
import 'package:al_mraay/features/admin/presentation/admin_dashboard_screen.dart';
import 'package:al_mraay/features/admin/presentation/create_event_screen.dart';
import 'package:al_mraay/features/admin/presentation/widgets/campaign_drafts_sheet.dart';
import 'package:al_mraay/features/admin/presentation/widgets/campaign_try_receipt_dialog.dart';
import 'package:al_mraay/features/admin/presentation/widgets/portal_credentials_dialog.dart';
import 'package:al_mraay/features/admin/presentation/widgets/smart_branch_batch_importer_dialog.dart';
import 'package:al_mraay/features/admin/presentation/widgets/voucher_serials_management_dialog.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// TAG-333: the campaigns page and the five steps of the campaign editor in the
/// admin look, at phone and desktop widths, with nothing cut.

/// The real Cairo, so an overflow here is one a person would see.
Future<void> _loadCairo() async {
  const weights = {'Regular': 'regular', 'Medium': '500', 'SemiBold': '600', 'Bold': '700', 'ExtraBold': '800'};
  for (final MapEntry(key: file, value: name) in weights.entries) {
    final bytes = File('assets/fonts/cairo_static/Cairo-$file.ttf').readAsBytesSync();
    for (final family in ['Cairo_$name', if (file == 'Regular') 'Cairo']) {
      await (FontLoader(family)..addFont(Future.value(ByteData.sublistView(bytes)))).load();
    }
  }
}

const _branches = ['سموحة', 'سيدي بشر', 'المعادي'];
const _items = ['شوكولاتة تجريبية 40 جم', 'بسكويت تجريبي 60 جم'];

Future<FakeFirebaseFirestore> _world() async {
  final db = FakeFirebaseFirestore();
  final now = DateTime.now();
  await db.collection('companies').doc('nour').set({'name': 'شركة النور', 'slug': 'nour', 'logoUrl': ''});
  await db.collection('retail_chains').doc('c1').set({'name': 'سلسلة تجريبية', 'slug': 'demo'});
  for (final (i, b) in _branches.indexed) {
    await db.collection('branches').doc('b$i').set({
      'retailChainId': 'c1',
      'retailChainName': 'سلسلة تجريبية',
      'branchName': b,
      'branchCode': '${211 + i}',
    });
  }
  for (final (i, p) in _items.indexed) {
    await db.collection('company_products').doc('p$i').set({
      'companySlug': 'nour',
      'companyName': 'شركة النور',
      'productName': p,
      'barcode': '622000000000$i',
    });
  }
  await db.collection('company_gifts').doc('v50').set({
    'companySlug': 'nour',
    'companyName': 'شركة النور',
    'giftName': 'فاوتشر 50 جنيه',
    'giftType': 'voucher',
    'unitValue': 50,
    'totalQuantity': 100,
    'availableQuantity': 60,
  });
  await db.collection('events').doc('e1').set({
    'eventName': 'عرض الصيف الكبير',
    'companySlug': 'nour',
    'targetCompany': 'شركة النور',
    'isActive': true,
    'gameType': 'wheel',
    'minimumSpend': 345,
    'isAllBranches': false,
    'retailChainId': 'c1',
    'retailChainName': 'سلسلة تجريبية',
    'branchIds': ['b0', 'b1', 'b2'],
    'branchNames': _branches,
    'requiredProducts': _items,
    'allowMultipleChances': true,
    'allowComplementaryReceipts': true,
    'enableWhatsAppWinnerNotification': true,
    'startDate': Timestamp.fromDate(now.subtract(const Duration(days: 3))),
    'endDate': Timestamp.fromDate(now.add(const Duration(days: 9))),
    'allocatedPrizes': [
      for (final (i, b) in _branches.indexed)
        {
          'giftId': 'v50',
          'name': 'فاوتشر 50 جنيه',
          'giftType': 'voucher',
          'unitValue': 50,
          'branchId': 'b$i',
          'branchName': b,
          'allocatedQuantity': 20,
          'remainingQuantity': 12,
        },
    ],
    'promotionalRules': [
      for (final n in [1, 2])
        {
          'id': 'r$n',
          'title': 'شريحة $n',
          'conditionType': 'by_spend',
          'minSpend': 345.0 * n,
          'rewardType': 'voucher',
          'rewardValue': 'فاوتشر ${50 * n} جنيه',
          'selectedProductNames': _items,
          'selectedProductBarcodes': ['6220000000000', '6220000000001'],
          'matchBrandWords': false,
          'linkedGifts': [
            {'giftId': 'v50', 'giftName': 'فاوتشر 50 جنيه', 'name': 'فاوتشر 50 جنيه', 'giftType': 'voucher', 'unitValue': 50, 'quantity': n},
          ],
        },
    ],
  });
  return db;
}

Future<void> _open(WidgetTester tester, double width, bool dark, {required bool editor}) async {
  tester.view.physicalSize = Size(width, 3200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final db = await _world();
  final event = EventModel.fromFirestore(await db.collection('events').doc('e1').get());
  await tester.pumpWidget(ProviderScope(
    key: UniqueKey(),
    overrides: [
      firestoreProvider.overrideWithValue(db),
      firebaseAuthProvider.overrideWithValue(MockFirebaseAuth(signedIn: true, mockUser: MockUser(uid: 'admin1'))),
      isAdminProvider.overrideWithValue(true),
      isSuperAdminProvider.overrideWithValue(true),
    ],
    child: MaterialApp(
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: dark ? ThemeMode.dark : ThemeMode.light,
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: AdminTheme(child: editor ? CreateEventScreen(eventToEdit: event) : const AdminDashboardScreen()),
      ),
    ),
  ));
  await _settle(tester);
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 15; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 5)));
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// The layout errors since the last call, without the ink hint of a debug build
/// that this page always raised.
List<String> _problems(List<FlutterErrorDetails> seen) {
  final out = [
    for (final d in seen)
      if (!d.exceptionAsString().contains('ListTile background color or ink splashes'))
        d.toString().split('\n').where((l) => l.contains('overflowed') || l.contains('.dart:')).take(3).join(' '),
  ];
  seen.clear();
  return out;
}

/// Opens each window from the editor and returns what overflowed in it.
Future<List<String>> _windows(WidgetTester tester, double width, bool dark) async {
  final seen = <FlutterErrorDetails>[];
  final before = FlutterError.onError;
  FlutterError.onError = seen.add;
  final problems = <String>[];
  Future<void> check(String name, FutureOr<void> Function() open) async {
    seen.clear();
    await open();
    await _settle(tester);
    expect(find.byType(ModalBarrier).evaluate().length, greaterThan(1), reason: '$name did not open');
    problems.addAll(_problems(seen).map((p) => '$name: $p'));
    Navigator.of(tester.element(find.byType(CreateEventScreen)), rootNavigator: true).popUntil((r) => r.isFirst);
    await _settle(tester);
  }

  try {
    await _open(tester, width, dark, editor: true);
    final context = tester.element(find.byType(CreateEventScreen));
    final event = tester.widget<CreateEventScreen>(find.byType(CreateEventScreen)).eventToEdit!;
    await check('products', () => tester.tap(find.text('تعديل الأصناف')));
    await check('voucher cards', () => unawaited(VoucherSerialsManagementDialog.show(context, event)));
    await check('branch import', () => unawaited(SmartBranchBatchImporterDialog.show(
              context: context,
              existingChains: const [],
              existingBranches: const [],
            )));
    await check('drafts', () => unawaited(CampaignDraftsSheet.show(context)));
    await check('try a receipt', () => unawaited(CampaignTryReceiptDialog.show(context, event)));
    await check(
        'logins',
        () => unawaited(PortalCredentialsDialog.show(context, companySlug: 'nour', companyName: 'شركة النور', event: event)));
    await tester.tap(find.byKey(const ValueKey('campaign-step-3')));
    await _settle(tester);
    await check('rule', () => tester.tap(find.byIcon(Icons.edit_note_rounded).hitTestable().first));
  } finally {
    FlutterError.onError = before;
  }
  return problems;
}

void main() {
  setUpAll(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    await _loadCairo();
  });
  setUp(() => SharedPreferences.setMockInitialValues({}));

  for (final width in [360.0, 720.0, 1440.0]) {
    for (final dark in [false, true]) {
      final look = '${width.toInt()} ${dark ? 'dark' : 'light'}';

      testWidgets('campaign editor, all steps: $look', (tester) async {
        final seen = <FlutterErrorDetails>[];
        final before = FlutterError.onError;
        FlutterError.onError = seen.add;
        final problems = <String>[];
        try {
          await _open(tester, width, dark, editor: true);
          problems.addAll(_problems(seen).map((p) => 'step 0: $p'));
          for (var step = 1; step < 5; step++) {
            await tester.tap(find.byKey(ValueKey('campaign-step-$step')));
            await _settle(tester);
            problems.addAll(_problems(seen).map((p) => 'step $step: $p'));
          }
        } finally {
          FlutterError.onError = before;
        }
        expect(problems, isEmpty);
        expect(find.byType(CreateEventScreen), findsOneWidget);
      });

      testWidgets('windows of the editor: $look', (tester) async {
        expect(await _windows(tester, width, dark), isEmpty);
      });

      testWidgets('campaigns page: $look', (tester) async {
        final seen = <FlutterErrorDetails>[];
        final before = FlutterError.onError;
        FlutterError.onError = seen.add;
        List<String> problems;
        try {
          await _open(tester, width, dark, editor: false);
          problems = _problems(seen);
        } finally {
          FlutterError.onError = before;
        }
        expect(problems, isEmpty);
        expect(find.text('عرض الصيف الكبير'), findsWidgets);
      });
    }
  }
}
