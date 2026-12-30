// TAG-279: short texts in the app's receipts log and guide, full translations
// in English and Hindi, and the web link's Arabic exactly as it was.
import 'package:al_mraay/core/design/app_localizations.dart' show WesternDigitsMaterialLocalizations;
import 'package:al_mraay/core/localization/app_strings.dart';
import 'package:al_mraay/core/localization/locale_provider.dart';
import 'package:al_mraay/core/services/firebase_service.dart';
import 'package:al_mraay/core/widgets/rep_app_scope.dart';
import 'package:al_mraay/features/admin/domain/event_model.dart';
import 'package:al_mraay/features/client_portal/presentation/widgets/campaign_brief_dialog.dart';
import 'package:al_mraay/features/client_portal/presentation/widgets/promoter_invoices_dialog.dart';
import 'package:al_mraay/features/client_portal/presentation/widgets/rep_app_menu.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/material.dart' as legacy;
import 'package:flutter_localizations/flutter_localizations.dart' as fl;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Names come from the data and are never translated. They are in English here,
// so any Arabic letter on an English or Hindi page is the page's own text.
PromotionalRuleItem _rule(String id, String trigger, {double? max}) => PromotionalRuleItem(
      id: id,
      ruleTitle: 'Offer $id',
      conditionType: 'by_spend',
      triggerProduct: trigger,
      minSpend: 150,
      maxSpend: max,
      rewardType: 'free_product',
      rewardValue: 'Mug',
    );

final _event = EventModel(
  id: 'ev',
  eventName: 'Winter',
  targetCompany: 'Co',
  companySlug: 'co',
  minimumSpend: 100,
  startDate: DateTime(2026, 12, 1),
  endDate: DateTime(2027, 1, 9),
  branchIds: const ['b1'],
  branchNames: const ['Smouha'],
  promotionalRules: [
    _rule('a', '5 صنف محدد من الكتالوج'),
    _rule('b', 'Clear 360'),
    _rule('c', '', max: 300),
  ],
);

final _yesterday = DateTime.now().subtract(const Duration(days: 1));
final _older = DateTime(_yesterday.year, _yesterday.month, _yesterday.day, 19, 52);

Future<void> _show(WidgetTester t, String lang, Widget child, {bool app = true, bool rows = true}) async {
  SharedPreferences.setMockInitialValues({});
  t.view.physicalSize = const Size(412, 2600);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final db = FakeFirebaseFirestore();
  if (rows) {
    Future<void> add(String id, Map<String, dynamic> more) => db.collection('receipts_transactions').doc(id).set({
          'campaignId': 'ev',
          'submittedByUid': 'rep',
          'companySlug': 'co',
          'timestamp': Timestamp.fromDate(_older),
          'receipt_number': id,
          'total_value': 300,
          'target_company_total': 220,
          'branch_id': 'b1',
          'branch_detected': 'Smouha',
          ...more,
        });
    await add('R1', {
      'is_valid': true,
      'prize_won': 'Mug',
      'voucher_serials': ['99'],
      'aiMessage': 'ok',
      'extracted_products': [
        {'quantity': 2, 'price': 110, 'total_price': 220},
      ],
    });
    await add('R2', {'is_valid': true, 'game_played': true});
    await add('R3', {'is_valid': false});
  }
  await t.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      overrides: [
        firestoreProvider.overrideWithValue(db),
        firebaseAuthProvider.overrideWithValue(
          MockFirebaseAuth(signedIn: true, mockUser: MockUser(uid: 'rep', isAnonymous: true)),
        ),
        isAdminProvider.overrideWithValue(false),
        localeProvider.overrideWith((ref) => Locale(lang)),
      ],
      child: legacy.MaterialApp(
        locale: Locale(lang),
        supportedLocales: const [Locale('ar'), Locale('en'), Locale('hi')],
        localizationsDelegates: const [
          WesternDigitsMaterialLocalizations.delegate,
          fl.GlobalMaterialLocalizations.delegate,
          fl.GlobalWidgetsLocalizations.delegate,
          fl.GlobalCupertinoLocalizations.delegate,
        ],
        builder: (_, c) => app ? RepAppScope(child: c!) : c!,
        home: legacy.Scaffold(body: child),
      ),
    ),
  );
  await t.pumpAndSettle();
}

List<String> _texts(WidgetTester t) => [
      for (final w in t.widgetList<Text>(find.byType(Text, skipOffstage: false)))
        w.data ?? w.textSpan?.toPlainText() ?? '',
      for (final w in t.widgetList<Tooltip>(find.byType(Tooltip))) w.message ?? '',
    ];

final _arabic = RegExp(r'[\u0600-\u06FF]');

void _expectTranslated(WidgetTester t, String lang) {
  if (lang == 'ar') return;
  final texts = _texts(t);
  expect([for (final s in texts) if (_arabic.hasMatch(s)) s], isEmpty);
  if (lang != 'hi') return;
  // What is left in English in Hindi: names, codes and numbers only.
  const names = {'Winter', 'Co', 'Smouha', 'Mug', 'EGP', 'Offer', 'Clear', 'AM', 'PM', 'ok'};
  expect(
    [
      for (final s in texts)
        for (final w in RegExp('[A-Za-z]{2,}').allMatches(s).map((m) => m[0]!))
          if (!names.contains(w)) '$w: $s',
    ],
    isEmpty,
  );
}

Future<void> _tap(WidgetTester t, Finder f) async {
  await t.ensureVisible(f);
  await t.pumpAndSettle();
  await t.tap(f);
  await t.pumpAndSettle();
}

Future<void> _allDays(WidgetTester t, String lang) async {
  await _tap(t, find.widgetWithText(FilterChip, AppStrings(lang).repLogAllDays).first);
}

void main() {
  for (final lang in ['ar', 'en', 'hi']) {
    for (final app in [true, false]) {
      testWidgets('log and guide have one language ($lang, app: $app)', (t) async {
        await _show(t, lang, PromoterInvoicesDialog(event: _event), app: app);
        _expectTranslated(t, lang);
        await _allDays(t, lang);
        for (final id in ['R1', 'R2', 'R3']) {
          expect(find.text(id), findsOneWidget);
        }
        await _tap(t, find.text('R1'));
        expect(find.textContaining(lang == 'ar' ? '440 ج.م' : '440 EGP'), findsOneWidget);
        _expectTranslated(t, lang);
        await _tap(t, find.text(AppStrings(lang).repLogDate(app: app)));
        _expectTranslated(t, lang);

        await _show(t, lang, CampaignBriefDialog(event: _event), app: app);
        if (app) _expectTranslated(t, lang);
        expect(find.textContaining('Clear 360'), findsOneWidget, reason: 'a real name stays');
        expect(t.takeException(), isNull);
      });
    }
  }

  testWidgets('short Arabic in the app', (t) async {
    await _show(t, 'ar', PromoterInvoicesDialog(event: _event));
    expect(find.text('مفيش فواتير في اليوم ده'), findsOneWidget);
    expect(find.text('رقم الفاتورة أو الموبايل'), findsOneWidget);
    expect(find.byKey(const Key('promoter_invoices_device_note')), findsNothing);
    await _allDays(t, 'ar');
    expect(find.text('3 فواتير'), findsOneWidget);
    expect(find.text('مقبولة'), findsNWidgets(2));
    expect(find.text('مرفوضة'), findsOneWidget);
    expect(find.text('سبب الرفض'), findsOneWidget);
    final time = _texts(t).firstWhere((s) => s.contains('52'));
    expect(time, matches(RegExp('^\u2066\\d\\d/\\d\\d/\\d{4}\u2069 · 7:52 م\$')));

    await _show(t, 'ar', CampaignBriefDialog(event: _event));
    for (final s in [
      'دليل الحملة', 'العروض', 'شغالة', 'لحد',
      'اشتري بـ 150 ج.م أو أكتر من أصناف العرض',
      'اشتري بـ 150 ج.م أو أكتر من Clear 360',
      'اشتري بـ 150 لحد 300 ج.م من أصناف العرض',
    ]) {
      expect(find.text(s), findsOneWidget, reason: s);
    }
  });

  testWidgets('the empty app log never says a branch has none when a filter hides them', (t) async {
    await _show(t, 'ar', PromoterInvoicesDialog(event: _event), rows: false);
    await _allDays(t, 'ar');
    expect(find.text('مفيش فواتير لسه'), findsOneWidget);
    await _tap(t, find.textContaining('المرفوضة ('));
    expect(find.text('مفيش فواتير مرفوضة لسه'), findsOneWidget);
  });

  testWidgets('the web link keeps its Arabic', (t) async {
    await _show(t, 'ar', PromoterInvoicesDialog(event: _event), app: false);
    for (final s in [
      'سجل فواتير الحملة ومدخلات الفروع',
      'تظهر فواتيرك المرفوعة من هذا الجهاز فقط (السجل محفوظ على هذا الجهاز)',
      'الفواتير المعروضة', '0 فاتورة', 'المبيعات',
      'بحث برقم الفاتورة، هاتف العميل، التاريخ، أو اسم العميل...',
      'اليوم', 'يوم / فترة...', 'المعتمدة (0)', 'المرفوضة (0)',
      'ستظهر جميع الفواتير التي يقوم المندوب برفعها وتدقيقها بالذكاء الاصطناعي هنا مباشرة.',
    ]) {
      expect(find.text(s), findsOneWidget, reason: s);
    }
    await _allDays(t, 'ar');
    await _tap(t, find.text('R1'));
    for (final s in [
      '3 فاتورة', '1 مرفوضة', 'مرفوضة وغير مقبولة', 'سبب الرفض وعدم الاستحقاق:',
      'الجائزة: Mug', 'تم السحب (1 فرص)', 'كروت الفواتشر: 99', 'ملاحظة الذكاء الاصطناعي: ok',
      'المنتجات المكتشفة في الفاتورة (1):', 'منتج', 'الكمية: 2 | السعر: 110 | السطر 220 ج.م',
      '• الفاتورة غير مطابقة لشروط الحملة أو تفتقر للمنتجات المؤهلة.',
    ]) {
      expect(find.text(s), findsOneWidget, reason: s);
    }
    expect(find.text('معتمدة ومقبولة'), findsNWidgets(2));
    expect(find.text('صافي الفاتورة 300.0'), findsNWidgets(3));

    await _show(t, 'ar', CampaignBriefDialog(event: _event), app: false);
    expect(find.text('بنود وشروط العروض الترويجية المعتمدة'), findsOneWidget);
    expect(find.text('بقيمة 150 ج.م أو أكثر من (5 صنف محدد من الكتالوج)'), findsOneWidget);
  });

  testWidgets('the menu names what the change opens', (t) async {
    for (final (lang, company, branch) in [
      ('ar', 'تغيير الشركة', 'تغيير الفرع'),
      ('en', 'Change company', 'Change branch'),
      ('hi', 'कंपनी बदलें', 'शाखा बदलें'),
    ]) {
      for (final byCompany in [true, false]) {
        await _show(t, lang, RepAppMenu(items: const [], onChangeBranch: () {}, byCompany: byCompany));
        expect(find.text(company), byCompany ? findsOneWidget : findsNothing);
        expect(find.text(branch), byCompany ? findsNothing : findsOneWidget);
      }
    }
  });

  test('capture page texts are translated', () {
    expect(AppStrings('hi').partOf(1, 2), 'भाग 1 / 2');
    expect(AppStrings('hi').repClearName, isNot(contains('Clear')));
    expect(AppStrings('hi').repClearPhone, isNot(contains('Clear')));
    expect(AppStrings('ar').partOf(1, 2), 'جزء 1 من 2');
  });
}
