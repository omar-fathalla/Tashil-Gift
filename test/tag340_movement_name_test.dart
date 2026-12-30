import 'package:al_mraay/core/localization/app_strings.dart';
import 'package:al_mraay/core/localization/locale_provider.dart';
import 'package:al_mraay/core/services/firebase_service.dart';
import 'package:al_mraay/features/company_portal/presentation/company_prizes_stock_report_screen.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _longName = 'سارة عبد الرحمن محمد إبراهيم الشافعي من فريق العمليات';
var _companies = 0;

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 60));
  }
}

/// Opens the movements ledger with one movement for each of [actors].
Future<void> _openLedger(
  WidgetTester tester,
  List<Map<String, String>> actors, {
  String language = 'ar',
  Size size = const Size(1280, 3200),
}) async {
  // The older rows of this screen overflow with the wide test font.
  final original = FlutterError.onError;
  FlutterError.onError = (d) {
    if (!d.toString().contains('A RenderFlex overflowed by')) original?.call(d);
  };
  addTearDown(() => FlutterError.onError = original);
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final db = FakeFirebaseFirestore();
  final slug = 'tag340co${++_companies}';
  await db.collection('events').doc('$slug-a').set({
    'eventName': 'حملة',
    'companySlug': slug,
    'targetCompany': slug,
    'branchNames': ['سموحة'],
    'branchIds': ['b1'],
    'isActive': true,
    'allocatedPrizes': [
      {'giftId': 'g1', 'giftName': 'مج', 'branchId': 'b1', 'branchName': 'سموحة', 'allocatedQuantity': 4, 'remainingQuantity': 4},
    ],
  });
  for (var i = 0; i < actors.length; i++) {
    await db.collection('gift_stock_movements').doc('m$i').set({
      'companySlug': slug,
      'giftId': 'g1',
      'giftName': 'هدية $i',
      'movementType': 'adjustment_add',
      'quantityChange': 1,
      'timestamp': Timestamp.fromDate(DateTime(2026, 12, 30, 12, i)),
      ...actors[i],
    });
  }
  await tester.pumpWidget(ProviderScope(
    overrides: [
      firestoreProvider.overrideWithValue(db),
      localeProvider.overrideWith((ref) => Locale(language)),
    ],
    child: MaterialApp(
      home: Scaffold(
        body: CompanyPrizesStockReportScreen(
            lockedCompanySlug: slug, lockedCompanyName: slug, isEmbedded: true, isReadOnly: true),
      ),
    ),
  ));
  await _settle(tester);
  final tab = find.textContaining(language == 'ar' ? 'حركات' : 'Movements').first;
  await tester.ensureVisible(tab);
  await tester.tap(tab);
  await _settle(tester);
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('an e-mail is never the shown name; other names stay as they are', () {
    for (final code in ['ar', 'en', 'hi']) {
      final strings = AppStrings(code);
      expect(strings.movementActor('ops@example.com'), isNot(contains('@')));
      expect(strings.movementActor('ops@example.com'), isNotEmpty);
      expect(strings.movementActor('  '), '');
      expect(strings.movementActor(' سارة '), 'سارة');
      expect(strings.movementActor('مدير الشركة'), 'مدير الشركة');
    }
  });

  testWidgets('each card says who made the movement', (tester) async {
    await _openLedger(tester, [
      {'performedBy': 'سارة تجربة'},
      {'performedBy': ''},
      {'performedBy': 'ops@example.com'},
      {'performedBy': 'مدير الشركة'},
      {'userName': 'اسم قديم'},
    ]);
    expect(find.textContaining('هدية 1'), findsOneWidget);
    expect(find.text('بواسطة: سارة تجربة'), findsOneWidget);
    expect(find.text('بواسطة: حساب من غير اسم'), findsOneWidget);
    expect(find.text('بواسطة: مدير الشركة'), findsOneWidget);
    expect(find.text('بواسطة: اسم قديم'), findsOneWidget);
    expect(find.textContaining('بواسطة:'), findsNWidgets(4));
    expect(find.textContaining('@'), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('the search finds a name, and not a hidden e-mail', (tester) async {
    await _openLedger(tester, [
      {'performedBy': 'سارة تجربة'},
      {'performedBy': 'ops@example.com'},
    ]);
    final search = find.byType(TextField).first;
    await tester.enterText(search, 'سارة');
    await _settle(tester);
    expect(find.textContaining('بواسطة:'), findsOneWidget);
    expect(find.text('بواسطة: سارة تجربة'), findsOneWidget);
    await tester.enterText(search, 'example');
    await _settle(tester);
    expect(find.textContaining('بواسطة:'), findsNothing);
    await tester.enterText(search, 'من غير اسم');
    await _settle(tester);
    expect(find.text('بواسطة: حساب من غير اسم'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  for (final code in ['ar', 'en', 'hi']) {
    testWidgets('a long name stays inside a 320 card ($code)', (tester) async {
      await _openLedger(tester, [
        {'performedBy': _longName},
      ], language: code, size: const Size(320, 4000));
      final name = find.text(AppStrings(code).movementBy(_longName));
      expect(name, findsOneWidget);
      final box = tester.getRect(name);
      expect(box.left, greaterThanOrEqualTo(0));
      expect(box.right, lessThanOrEqualTo(320));
      await tester.pumpWidget(const SizedBox());
    });
  }
}
