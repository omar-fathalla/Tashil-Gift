// TAG-279: short texts in the app's receipts log and guide, full translations
// in English and Hindi, and the web link's Arabic exactly as it was.
import 'package:al_mraay/core/constants/app_version_config.dart';
import 'package:al_mraay/core/design/app_localizations.dart' show WesternDigitsMaterialLocalizations;
import 'package:al_mraay/core/localization/app_strings.dart';
import 'package:al_mraay/core/localization/locale_provider.dart';
import 'package:al_mraay/core/services/firebase_service.dart';
import 'package:al_mraay/core/widgets/rep_app_scope.dart';
import 'package:al_mraay/features/admin/domain/event_model.dart';
import 'package:al_mraay/features/client_portal/domain/rep_branch_store.dart';
import 'package:al_mraay/features/client_portal/presentation/widgets/campaign_brief_dialog.dart';
import 'package:al_mraay/features/client_portal/presentation/widgets/promoter_invoices_dialog.dart';
import 'package:al_mraay/features/client_portal/presentation/widgets/receipt_issue_dialog.dart' show refusalTitles;
import 'package:al_mraay/features/client_portal/presentation/widgets/rep_app_menu.dart';
import 'package:al_mraay/features/company_portal/domain/portal_branch_filter.dart';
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
  startDate: DateTime.utc(2026, 12, 1),
  endDate: DateTime.utc(2027, 1, 9),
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

// TAG-289: a wheel offer, with branches named and with all of them.
EventModel _wheel({required bool allBranches, String chain = 'Fathalla'}) => EventModel(
      id: 'ev',
      eventName: 'Winter',
      targetCompany: 'Co',
      companySlug: 'co',
      minimumSpend: 100,
      startDate: DateTime.utc(2026, 12, 1),
      endDate: DateTime.utc(2027, 1, 9),
      retailChainName: chain,
      branchNames: const ['Smouha', 'Agami'],
      isAllBranches: allBranches,
      promotionalRules: [
        PromotionalRuleItem(
          id: 'w',
          ruleTitle: 'Offer w',
          conditionType: 'by_spend',
          triggerProduct: 'Clear 360',
          minSpend: 150,
          rewardType: 'game_spin',
          rewardValue: ' لفة على عجلة الحظ ',
        ),
      ],
    );

Future<void> _show(WidgetTester t, String lang, Widget child,
    {bool app = true, bool rows = true, bool ownBranch = false, List<String> reasons = const []}) async {
  SharedPreferences.setMockInitialValues({});
  if (ownBranch) await RepBranchStore().save(const PortalBranchOption(id: 'b1', name: 'Smouha'), RepBranchStore.indexFor([_event]), [_event]);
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
    await add('R3', {'is_valid': false, if (reasons.isNotEmpty) 'unfulfilled_conditions': reasons});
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

Future<void> _allDays(WidgetTester t, String lang, {bool app = true}) async {
  final label = AppStrings(lang).repLogAllDays(app: app);
  await _tap(t, app ? find.text(label) : find.widgetWithText(FilterChip, label).first);
}

void main() {
  for (final lang in ['ar', 'en', 'hi']) {
    for (final app in [true, false]) {
      testWidgets('log and guide have one language ($lang, app: $app)', (t) async {
        await _show(t, lang, PromoterInvoicesDialog(event: _event), app: app);
        _expectTranslated(t, lang);
        await _allDays(t, lang, app: app);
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
    // TAG-314: one row for the date, one for the status, nothing twice.
    expect(find.text('الكل'), findsNothing);
    expect(find.byType(FilterChip), findsNWidgets(2));
    expect(find.text('المقبولة 2'), findsOneWidget);
    expect(find.text('المرفوضة 1'), findsOneWidget);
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
    await _tap(t, find.text('المرفوضة 0'));
    expect(find.text('مفيش فواتير مرفوضة لسه'), findsOneWidget);
  });

  testWidgets('TAG-314: a status is chosen, and a second tap shows both again', (t) async {
    await _show(t, 'ar', PromoterInvoicesDialog(event: _event));
    await _allDays(t, 'ar');
    await _tap(t, find.text('المرفوضة 1'));
    expect(find.text('R3'), findsOneWidget);
    expect(find.text('R1'), findsNothing);
    expect(find.text('المبيعات'), findsNothing);
    await _tap(t, find.text('المقبولة 2'));
    expect(find.text('R3'), findsNothing);
    expect(find.text('R1'), findsOneWidget);
    await _tap(t, find.text('المقبولة 2'));
    for (final id in ['R1', 'R2', 'R3']) {
      expect(find.text(id), findsOneWidget);
    }
  });

  testWidgets('TAG-314: the date button carries the day and opens again', (t) async {
    await _show(t, 'ar', PromoterInvoicesDialog(event: _event));
    for (var i = 0; i < 2; i++) {
      await _tap(t, i == 0 ? find.text('تاريخ') : find.textContaining(RegExp(r'^\d\d/\d\d/\d{4}$')));
      await _tap(t, find.text('يوم واحد'));
      await _tap(t, find.descendant(of: find.byType(DatePickerDialog), matching: find.byType(TextButton)).last);
    }
    final now = DateTime.now();
    String two(int n) => '$n'.padLeft(2, '0');
    expect(find.text('${two(now.day)}/${two(now.month)}/${now.year}'), findsOneWidget);
    await _tap(t, find.text('النهارده'));
    expect(find.text('تاريخ'), findsOneWidget);
  });

  testWidgets('TAG-314: on the own branch its name is not written', (t) async {
    for (final app in [true, false]) {
      await _show(t, 'ar', PromoterInvoicesDialog(event: _event), app: app, ownBranch: true);
      await _allDays(t, 'ar', app: app);
      expect(find.text('R1'), findsOneWidget);
      expect(find.textContaining('Smouha'), app ? findsNothing : findsWidgets);
    }
  });

  for (final lang in ['ar', 'en', 'hi']) {
    testWidgets('TAG-314: search looks in the loaded receipts, then filters ($lang)', (t) async {
      final s = AppStrings(lang);
      await _show(t, lang, PromoterInvoicesDialog(event: _event));
      await _allDays(t, lang);
      await _tap(t, find.byType(SearchBar));
      await t.enterText(find.byType(TextField).last, 'x9');
      await t.pumpAndSettle();
      expect(find.text(s.repLogNoResults('x9')), findsOneWidget);
      _expectTranslated(t, lang);
      await t.enterText(find.byType(TextField).last, 'r2');
      await t.pumpAndSettle();
      expect(find.text(s.repLogResults(1)), findsOneWidget);
      await t.tap(find.widgetWithText(ListTile, 'R2').last);
      await t.pumpAndSettle();
      expect(find.text(s.repLogCount('1', app: true)), findsOneWidget);
      expect(find.text('R1'), findsNothing);
      _expectTranslated(t, lang);
      await _tap(t, find.byTooltip(s.repLogClear));
      expect(find.text('R1'), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  }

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
    await _allDays(t, 'ar', app: false);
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

  testWidgets('guide: branches, reward and dates in the app (TAG-289)', (t) async {
    for (final lang in ['ar', 'en', 'hi']) {
      final s = AppStrings(lang);
      for (final chain in ['Fathalla', '']) {
        await _show(t, lang, CampaignBriefDialog(event: _wheel(allBranches: true, chain: chain)));
        if (lang != 'ar') expect([for (final x in _texts(t)) if (_arabic.hasMatch(x)) x], isEmpty);
        expect(find.text(s.repGuideBranches(app: true)), findsOneWidget);
        expect(find.text(s.repGuideAllBranches), findsOneWidget, reason: '$lang «$chain»');
        expect(find.textContaining('Smouha'), findsNothing, reason: 'an old list under «all branches»');
        expect(find.text(s.repGuideGet(app: true)), findsOneWidget);
        expect(find.text(s.repGuideWheelSpin), findsOneWidget);
        expect(find.text(s.campaignGeneralConditions), findsNothing);
        expect(find.text('\u206601/12/2026\u2069'), findsOneWidget);
        expect(find.text('\u206609/01/2027\u2069'), findsOneWidget);
      }
      await _show(t, lang, CampaignBriefDialog(event: _wheel(allBranches: false)));
      // TAG-311: the chain is closed; its branches show on a tap, one per line.
      expect(find.text(s.repGuideBranchCount(2)), findsOneWidget);
      expect(find.text('Smouha'), findsNothing);
      await _tap(t, find.text('Fathalla'));
      expect(find.text('Smouha'), findsOneWidget);
      expect(find.text('Agami'), findsOneWidget);
    }
    await _show(t, 'ar', CampaignBriefDialog(event: _wheel(allBranches: true)), app: false);
    for (final x in [
      'الجهات والفروع المشاركة', '2026/12/01', '2027/01/09', 'Smouha • Agami',
      'الحد الأدنى لقيمة الفاتورة: 100 ج.م',
      'فحص الفواتير: يتم التدقيق آلياً بواسطة الذكاء الاصطناعي مع منع التكرار.',
    ]) {
      expect(find.text(x), findsOneWidget, reason: x);
    }
    expect(find.textContaining('المكافأة المستحقة'), findsOneWidget);
  });

  testWidgets('only the exact wheel text is translated, in the app (TAG-289, TAG-292)', (t) async {
    PromotionalRuleItem rule(String type, String value) => PromotionalRuleItem(
        id: 'x', ruleTitle: 'x', conditionType: 'by_spend', triggerProduct: '', rewardType: type, rewardValue: value);
    final en = AppStrings('en');
    expect(ruleRewardText(en, rule('game_spin', 'لفة على عجلة الحظ'), app: true), 'A spin of the prize wheel');
    expect(ruleRewardText(en, rule('free_product', 'لفة على عجلة الحظ'), app: true), 'A spin of the prize wheel');
    expect(ruleRewardText(en, rule('free_product', 'لفة على عجلة الحظ + شنطة'), app: true), 'لفة على عجلة الحظ + شنطة');
    expect(ruleRewardText(en, rule('game_spin', 'لفتين على العجلة'), app: true), 'لفتين على العجلة');
    expect(ruleRewardText(en, rule('game_spin', 'لفة على عجلة الحظ')), 'لفة على عجلة الحظ');
  });

  testWidgets('a saved refusal reason has the app language (TAG-289)', (t) async {
    const reasons = ['الفاتورة مكتوبة بخط اليد', 'إيصال يدوي', 'استوفت الحد الأدنى', 'سبب جديد'];
    for (final lang in ['en', 'hi']) {
      final s = AppStrings(lang);
      await _show(t, lang, PromoterInvoicesDialog(event: _event), reasons: reasons);
      await _allDays(t, lang);
      _expectTranslated(t, lang);
      expect(find.text('• ${s.repLogHandwritten}'), findsOneWidget);
      expect(find.text('• ${s.repLogNoReason}'), findsOneWidget);
    }
    for (final app in [true, false]) {
      await _show(t, 'ar', PromoterInvoicesDialog(event: _event), reasons: reasons, app: app);
      await _allDays(t, 'ar', app: app);
      for (final x in reasons) {
        expect(find.text('• $x'), findsOneWidget);
      }
    }
  });

  test('refusal titles by kind (TAG-289)', () {
    for (final lang in ['en', 'hi']) {
      final s = AppStrings(lang);
      for (final (reason, title) in [
        ('الفاتورة بها شطب', s.repLogTampered),
        ('الصورة من شاشة موبايل', s.repLogScreenPhoto),
        ('الصورة ليست فاتورة', s.repLogNotReceipt),
        ('الخط غير واضح', s.repLogUnreadable),
        ('الفاتورة غير كاملة', s.repLogIncomplete),
        ('تاريخ الفاتورة خارج الفترة', s.repLogOutOfDate),
        ('الفرع غير معتمد في الحملة', s.repLogWrongBranch),
        ('السلسلة غير معتمدة في الحملة', s.repLogWrongChain),
        ('إجمالي المشتريات أقل من الحد الأدنى', s.repLogNoReason),
        ('مفيش منتجات للشركة', s.repLogNoReason),
        // Known limit: the classifier goes by a word, so a reason that only
        // mentions the branch or the date gets that title.
        ('المنتجات مش موجودة في الفرع', s.repLogWrongBranch),
        ('المنتج ده مش محسوب في تاريخ العرض', s.repLogOutOfDate),
      ]) {
        expect(refusalTitles(s, [reason]), [title], reason: '$lang $reason');
        expect(_arabic.hasMatch(title), isFalse);
      }
    }
  });

  test('receipt counts (TAG-289)', () {
    String c(String lang, int n, {bool app = true}) => AppStrings(lang).repLogCount('$n', app: app);
    expect([for (final n in [0, 1, 2, 3, 11]) c('ar', n)], ['0 فاتورة', 'فاتورة واحدة', 'فاتورتين', '3 فواتير', '11 فاتورة']);
    expect([for (final n in [0, 1, 2, 3, 11]) c('en', n)], ['0 receipts', '1 receipt', '2 receipts', '3 receipts', '11 receipts']);
    expect([for (final n in [0, 1, 2, 3, 11]) c('hi', n)], ['0 रसीदें', '1 रसीद', '2 रसीदें', '3 रसीदें', '11 रसीदें']);
    expect(c('ar', 3, app: false), '3 فاتورة');
    for (final lang in ['en', 'hi']) {
      final s = AppStrings(lang);
      for (final x in [s.repInvoicesAction, s.repGuideInvoicesBtn, s.repGuideReceiptAuditCondition, s.repGuideMinInvoiceCondition(5, 'EGP')]) {
        expect(x.toLowerCase(), isNot(anyOf(contains('invoice'), contains('बिल'))));
      }
    }
  });

  testWidgets('TAG-314: sign out only after a branch code; dark mode is the last row', (t) async {
    for (final lang in ['ar', 'en', 'hi']) {
      final s = AppStrings(lang);
      for (final signOut in [null, () {}]) {
        await _show(
          t,
          lang,
          RepAppMenu(items: const [], onChangeBranch: () {}, onSignOut: signOut, byCompany: signOut == null),
        );
        expect(find.text(s.repSignOut), signOut == null ? findsNothing : findsOneWidget);
      }
      final dark = t.getRect(find.text(s.repMenuDarkMode));
      final version = t.getRect(find.byKey(const ValueKey('rep_menu_version')));
      for (final row in [s.repMenuSettings, s.repSignOut]) {
        expect(t.getRect(find.text(row)).bottom, lessThan(dark.top), reason: row);
      }
      expect(version.top, greaterThan(dark.bottom));
      final rtl = lang == 'ar';
      for (final row in [s.repMenuSettings, s.repSignOut]) {
        final r = t.getRect(find.text(row));
        expect(rtl ? version.right - r.right : version.left - r.left, closeTo(0, 1), reason: row);
      }
      expect(rtl ? version.right - dark.right : version.left - dark.left, closeTo(0, 1));
      expect(find.byTooltip(AppVersionConfig.fullBuildDisplay), findsOneWidget, reason: 'on a long press');
      expect(find.textContaining('Build'), findsNothing);
    }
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
