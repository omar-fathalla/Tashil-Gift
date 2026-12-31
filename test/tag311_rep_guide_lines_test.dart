// TAG-311: in the rep app's guide a chain is a closed row that opens its
// branches, and the condition is a list with one product per line. The web
// link keeps its own text.
import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:al_mraay/core/design/app_localizations.dart' show WesternDigitsMaterialLocalizations;
import 'package:al_mraay/core/localization/app_strings.dart';
import 'package:al_mraay/core/localization/locale_provider.dart';
import 'package:al_mraay/core/services/firebase_service.dart';
import 'package:al_mraay/core/services/retail_chains_service.dart';
import 'package:al_mraay/core/widgets/rep_app_scope.dart';
import 'package:al_mraay/features/admin/domain/event_model.dart';
import 'package:al_mraay/features/admin/domain/retail_chain_model.dart';
import 'package:al_mraay/features/client_portal/presentation/widgets/campaign_brief_dialog.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart' as legacy;
import 'package:flutter/services.dart' show FontLoader;
import 'package:flutter_localizations/flutter_localizations.dart' as fl;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

final _ar = AppStrings('ar');

PromotionalRuleItem _rule({
  String type = 'by_spend',
  String trigger = '',
  double? max,
  int quantity = 1,
  List<String> names = const [],
  List<String>? barcodes,
  List<String> brands = const [],
  ProductSetSummary? set,
  ProductScope? scope,
}) =>
    PromotionalRuleItem(
      id: 'r',
      ruleTitle: 'Offer',
      conditionType: type,
      triggerProduct: trigger,
      minQuantity: quantity,
      minSpend: 100,
      maxSpend: max,
      requiredBrands: brands,
      selectedProductNames: names,
      selectedBarcodes: barcodes ?? [for (var i = 0; i < names.length; i++) '$i'],
      productSet: set,
      productScope: scope,
      rewardType: 'free_product',
      rewardValue: 'Mug',
    );

RuleConditionLines? _lines(PromotionalRuleItem r) => ruleConditionLines(_ar, r, 'ج.م');

EventModel _event({
  String chain = 'Alpha',
  List<String> ids = const [],
  List<String> branches = const [],
  bool all = false,
  PromotionalRuleItem? rule,
  List<PromotionalRuleItem>? rules,
}) =>
    EventModel(
      id: 'ev',
      eventName: 'Winter',
      targetCompany: 'Co',
      companySlug: 'co',
      minimumSpend: 100,
      startDate: DateTime.utc(2026, 12, 1),
      endDate: DateTime.utc(2027, 1, 9),
      retailChainName: chain,
      branchIds: ids,
      branchNames: branches,
      isAllBranches: all,
      promotionalRules: rules ?? [rule ?? _rule(names: const ['P1', 'P2', 'P3'])],
    );

class _LateBranches extends Fake implements RetailChainsService {
  final done = Completer<List<BranchModel>>();

  @override
  Future<List<BranchModel>> getCampaignBranches({
    List<String> branchIds = const [],
    String retailChainId = '',
  }) =>
      done.future;
}

Future<void> _show(
  WidgetTester t,
  EventModel event, {
  bool app = true,
  String lang = 'ar',
  Size size = const Size(412, 2600),
  double textScale = 1,
  RetailChainsService? chains,
}) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      overrides: [
        firestoreProvider.overrideWithValue(FakeFirebaseFirestore()),
        localeProvider.overrideWith((ref) => Locale(lang)),
        if (chains != null) retailChainsServiceProvider.overrideWithValue(chains),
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
        builder: (context, c) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
          child: app ? RepAppScope(child: c!) : c!,
        ),
        home: legacy.Scaffold(body: CampaignBriefDialog(event: event)),
      ),
    ),
  );
  await t.pumpAndSettle();
}

Future<void> _tap(WidgetTester t, Finder f) async {
  await t.ensureVisible(f);
  await t.pumpAndSettle();
  await t.tap(f);
  await t.pumpAndSettle();
}

void main() {
  setUpAll(() async {
    final bytes = File('assets/fonts/cairo/Cairo-Variable.ttf').readAsBytesSync();
    for (final weight in ['regular', '500', '600', '700', '800', '900']) {
      await (FontLoader('Cairo_$weight')..addFont(Future.value(ByteData.sublistView(bytes)))).load();
    }
  });

  group('condition lines', () {
    test('amount, range, pieces', () {
      expect(_lines(_rule(names: ['P']))!.amount, 'اشتري بـ 100 ج.م أو أكتر');
      expect(_lines(_rule(names: ['P'], max: 139))!.amount, 'اشتري بـ 100 لحد 139 ج.م');
      String pieces(int n) => _lines(_rule(type: 'by_quantity', quantity: n, names: ['P']))!.amount;
      expect(pieces(1), 'اشتري قطعة واحدة');
      expect(pieces(2), 'اشتري قطعتين');
      expect(pieces(3), 'اشتري 3 قطع');
      expect(pieces(12), 'اشتري 12 قطعة');
    });

    test('a comma inside a name does not split it, and the joined text is not repeated', () {
      final l = _lines(_rule(trigger: 'شاي، 100 جم، قهوة', names: ['شاي، 100 جم', 'قهوة']))!;
      expect(l.items, ['شاي، 100 جم', 'قهوة']);
      expect(l.listTitle, 'من الأصناف دي:');
      final counted = _lines(_rule(trigger: '4 صنف محدد من الكتالوج', names: ['a', 'b', 'c', 'd']))!;
      expect(counted.listTitle, 'من الأصناف دي:');
    });

    test('the admin\'s own words stay over the list', () {
      expect(_lines(_rule(trigger: 'شامبو كلير', names: ['P1', 'P2']))!.listTitle, 'من شامبو كلير:');
    });

    test('one name per barcode, brands are not products', () {
      final r = _rule(
        names: ['15225', 'Clear 360', 'Clar 36O', 'Dove'],
        barcodes: ['1', '1', '1', '2'],
        brands: ['Unilever'],
      );
      expect(_lines(r)!.items, ['Clear 360', 'Dove']);
      expect(ruleProductNames(_rule(names: ['A', 'B', 'A'], barcodes: ['1'])), ['A', 'B']);
    });

    test('a combo lists its brands together', () {
      final l = _lines(_rule(type: 'combo_spend', brands: ['Signal', 'Closeup'], names: ['P1']))!;
      expect(l.listTitle, 'لازم مع بعض:');
      expect(l.items, ['Signal', 'Closeup']);
    });

    test('nothing to list keeps the one sentence', () {
      expect(_lines(_rule()), isNull);
      expect(_lines(_rule(trigger: 'Clear 360')), isNull);
      expect(_lines(_rule(names: ['P'], scope: const ProductScope())), isNull);
      expect(
        _lines(_rule(names: ['P'], set: const ProductSetSummary(version: 'v1', barcodeCount: 900))),
        isNull,
      );
    });
  });

  testWidgets('chains are closed, and each opens its own branches', (t) async {
    final chains = _LateBranches();
    final ids = [for (var i = 0; i < 60; i++) 'b$i'];
    await _show(
      t,
      _event(chain: 'Alpha, Beta, Gamma', ids: ids, branches: [for (var i = 0; i < 60; i++) 'Branch $i.']),
      chains: chains,
    );
    chains.done.complete([
      for (var i = 0; i < 60; i++)
        BranchModel(
          id: 'b$i',
          retailChainId: 'c${i % 3}',
          retailChainName: ['Alpha', 'Beta', 'Gamma'][i % 3],
          branchName: 'Branch $i.',
        ),
    ]);
    await t.pumpAndSettle();
    expect(find.text('20 فرع'), findsNWidgets(3));
    expect(find.textContaining('Branch '), findsNothing);
    await _tap(t, find.text('Alpha'));
    expect(find.text('Branch 0.'), findsOneWidget);
    expect(find.text('Branch 57.'), findsOneWidget);
    expect(find.text('Branch 1.'), findsNothing);
    await _tap(t, find.text('Alpha'));
    expect(find.textContaining('Branch '), findsNothing);
  });

  testWidgets('an open chain stays open when the branch docs arrive', (t) async {
    final chains = _LateBranches();
    await _show(
      t,
      _event(chain: 'Alpha, Beta', ids: ['b0', 'b1'], branches: ['Alpha Smouha', 'Beta Agami']),
      chains: chains,
    );
    await _tap(t, find.text('Alpha'));
    expect(find.text('Alpha Smouha'), findsOneWidget);
    chains.done.complete([
      BranchModel(id: 'b0', retailChainId: 'a', retailChainName: 'Alpha', branchName: 'Alpha Smouha'),
      BranchModel(id: 'b1', retailChainId: 'b', retailChainName: 'Beta', branchName: 'Beta Agami'),
    ]);
    await t.pumpAndSettle();
    expect(find.text('Alpha Smouha'), findsOneWidget);
    expect(find.text('Beta Agami'), findsNothing);
  });

  testWidgets('one branch opens too; all branches has no arrow', (t) async {
    await _show(t, _event(branches: ['Smouha']));
    expect(find.text('فرع واحد'), findsOneWidget);
    expect(find.text('Smouha'), findsNothing);
    await _tap(t, find.text('Alpha'));
    expect(find.text('Smouha'), findsOneWidget);

    await _show(t, _event(branches: ['Smouha'], all: true));
    expect(find.text(_ar.repGuideAllBranches), findsOneWidget);
    expect(find.byType(ExpansionTile), findsNothing);
  });

  testWidgets('three products are all shown; 109 show five and a button', (t) async {
    await _show(t, _event());
    expect(find.text('اشتري بـ 100 ج.م أو أكتر'), findsOneWidget);
    for (final p in ['P1', 'P2', 'P3']) {
      expect(find.text(p), findsOneWidget);
    }
    expect(find.byType(TextButton), findsNothing);

    await _show(t, _event(rule: _rule(names: [for (var i = 1; i <= 109; i++) 'P$i'])));
    expect(find.text('P5'), findsOneWidget);
    expect(find.text('P6'), findsNothing);
    await _tap(t, find.text('الكل (109)'));
    expect(find.text('P109'), findsOneWidget);
    await _tap(t, find.text('أقل'));
    expect(find.text('P6'), findsNothing);
  });

  testWidgets('two offers with the same id open their lists one by one', (t) async {
    await _show(
      t,
      _event(rules: [
        _rule(names: [for (var i = 1; i <= 7; i++) 'A$i']),
        _rule(names: [for (var i = 1; i <= 8; i++) 'B$i']),
      ]),
    );
    await _tap(t, find.text('الكل (7)'));
    expect(find.text('A7'), findsOneWidget);
    expect(find.text('B8'), findsNothing);
    expect(find.text('الكل (8)'), findsOneWidget);
  });

  testWidgets('the web link keeps its one line of branches and its sentence', (t) async {
    await _show(
      t,
      _event(branches: ['Smouha', 'Agami'], rule: _rule(trigger: 'P1، P2', names: ['P1', 'P2'])),
      app: false,
    );
    expect(find.byType(ExpansionTile), findsNothing);
    expect(find.text('Smouha • Agami'), findsOneWidget);
    expect(find.text('بقيمة 100 ج.م أو أكثر من (P1، P2)'), findsOneWidget);
  });

  for (final lang in ['ar', 'en', 'hi']) {
    testWidgets('360 px and 200% text fit ($lang)', (t) async {
      final s = AppStrings(lang);
      await _show(
        t,
        _event(
          chain: 'A chain with a rather long name',
          branches: ['A branch with a rather long name in a far away city', 'Agami'],
          rule: _rule(names: [for (var i = 1; i <= 7; i++) 'A product with a long name number $i 100 g']),
        ),
        lang: lang,
        size: const Size(360, 780),
        textScale: 2,
      );
      expect(t.takeException(), isNull);
      await _tap(t, find.text('A chain with a rather long name'));
      await _tap(t, find.text(s.repGuideShowAll(7)));
      expect(find.text(s.repGuideShowLess), findsOneWidget);
      expect(t.takeException(), isNull);
      if (lang != 'ar') {
        final arabic = RegExp(r'[\u0600-\u06FF]');
        expect(
          [for (final w in t.widgetList<Text>(find.byType(Text))) if (arabic.hasMatch(w.data ?? '')) w.data],
          isEmpty,
        );
      }
    });
  }

  // TAG-318: a long gift name wraps under the reward line.
  for (final app in [true, false]) {
    for (final (lang, name) in [
      ('ar', 'طقم هدايا تجربة كبير فيه مج وشنطة وقلم ونوت بوك وعلبة شوكولاتة بالبندق 200 جم'),
      ('en', 'Large trial gift set with a mug, a bag, a pen, a notebook and a 200 g hazelnut chocolate box'),
    ]) {
      testWidgets('a long gift name is shown whole (app: $app, $lang)', (t) async {
        PromotionalRuleItem gifts(String gift) =>
            _rule(names: ['P1']).copyWith(linkedGifts: [LinkedGiftAllocation(giftId: 'g', giftName: gift)]);
        const size = Size(360, 2600);
        await _show(t, _event(rule: gifts('Cup')), app: app, lang: lang, size: size, textScale: 1.3);
        final oneLine = t.getSize(find.text('Cup')).height;
        await _show(t, _event(rule: gifts(name)), app: app, lang: lang, size: size, textScale: 1.3);
        expect(t.takeException(), isNull);
        final text = find.text(name);
        final box = t.getRect(text);
        expect(box.left, greaterThanOrEqualTo(0));
        expect(box.right, lessThanOrEqualTo(360));
        expect(box.height, greaterThan(oneLine));
      });
    }
  }

  // TAG-381: gifts are list items, one under the other, never side by side.
  // Numbers only where the customer gets every gift (a direct gift).
  const names = ['Pen', 'Bag', 'Cup'];
  PromotionalRuleItem giftRule({String? game, List<String> gifts = names}) => _rule(names: ['P1']).copyWith(
        gameType: game,
        linkedGifts: [
          for (final n in gifts) LinkedGiftAllocation(giftId: n, giftName: n, quantity: n == 'Bag' ? 2 : 1),
        ],
      );
  for (final app in [true, false]) {
    for (final lang in ['ar', 'en']) {
      for (final (game, direct) in [
        (null, false),
        ('wheel', false),
        ('scratch', false),
        ('chooseGift', false),
        ('directGift', true),
      ]) {
        testWidgets('each gift has its own line (app: $app, $lang, $game)', (t) async {
          await _show(t, _event(rule: giftRule(game: game)), app: app, lang: lang, size: const Size(393, 2600));
          expect(t.takeException(), isNull);
          final rows = [
            for (final n in names) t.getRect(find.text(direct ? '${n == 'Bag' ? 2 : 1} × $n' : n)),
          ];
          expect(find.textContaining('×'), direct ? findsNWidgets(3) : findsNothing);
          for (var i = 1; i < rows.length; i++) {
            expect(rows[i].top, greaterThanOrEqualTo(rows[i - 1].bottom));
            expect(
              lang == 'ar' ? rows[i].right : rows[i].left,
              moreOrLessEquals(lang == 'ar' ? rows[0].right : rows[0].left),
            );
          }
        });
      }
    }
  }

  testWidgets('one gift named like the reward is written once', (t) async {
    await _show(t, _event(rule: giftRule(gifts: ['Mug'])), app: true);
    expect(find.text('Mug'), findsOneWidget);
  });
}
