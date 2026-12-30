// TAG-198: the rep's own branch on the receipt page. A helper only: it is
// remembered, shown with its stock, and compared with the receipt's branch.
import 'dart:io';

import 'package:al_mraay/core/design/app_localizations.dart';
import 'package:al_mraay/core/localization/app_strings.dart';
import 'package:al_mraay/core/localization/locale_provider.dart';
import 'package:al_mraay/core/services/campaign_branch_cache.dart';
import 'package:al_mraay/core/services/e2e_semantics.dart';
import 'package:al_mraay/core/services/firebase_service.dart';
import 'package:al_mraay/core/services/retail_chains_service.dart';
import 'package:al_mraay/core/utils/receipt_branch_resolver.dart';
import 'package:al_mraay/core/widgets/rep_app_scope.dart';
import 'package:al_mraay/features/admin/domain/event_model.dart';
import 'package:al_mraay/features/admin/domain/retail_chain_model.dart';
import 'package:al_mraay/features/client_portal/domain/rep_branch_store.dart';
import 'package:al_mraay/features/client_portal/domain/rep_app_host.dart';
import 'package:al_mraay/features/client_portal/presentation/client_receipt_upload_screen.dart';
import 'package:al_mraay/features/client_portal/presentation/widgets/campaign_gift_balance_dialog.dart';
import 'package:al_mraay/features/client_portal/presentation/widgets/promoter_invoices_dialog.dart';
import 'package:al_mraay/features/company_portal/domain/portal_branch_filter.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart' as kit;
import 'package:shared_preferences/shared_preferences.dart';

const _smouha = PortalBranchOption(id: 'fathalla_211', name: 'فرع سموحة');
const _mini = PortalBranchOption(id: 'fathalla_212', name: 'فرع سموحة ميني');
const _gleem = PortalBranchOption(id: 'fathalla_300', name: 'فرع جليم');

AllocatedPrize _row(int left, [PortalBranchOption? b]) => AllocatedPrize(
      giftId: 'g1',
      name: 'كوب',
      allocatedQuantity: 50,
      remainingQuantity: left,
      branchId: b?.id ?? '',
      branchName: b?.name ?? '',
    );

EventModel _event(
  String id, {
  List<PortalBranchOption> branches = const [_smouha, _mini, _gleem],
  List<AllocatedPrize> prizes = const [],
  List<PromotionalRuleItem> rules = const [],
  String chain = 'fathalla',
  bool? everywhere,
}) =>
    EventModel(
      id: id,
      eventName: 'حملة $id',
      welcomeTitle: '',
      welcomeMessage: '',
      targetCompany: 'شركة',
      companySlug: 'co',
      minimumSpend: 0,
      gameType: 'wheel',
      retailChainId: chain,
      branchIds: [for (final b in branches) b.id],
      branchNames: [for (final b in branches) b.name],
      isAllBranches: everywhere ?? branches.isEmpty,
      allocatedPrizes: prizes,
      promotionalRules: rules,
      startDate: DateTime(2026, 12, 1),
      endDate: DateTime(2027, 12, 1),
      createdAt: DateTime(2026, 12, id == 'a' ? 10 : 1),
    );

BranchModel _doc(PortalBranchOption b) =>
    BranchModel(id: b.id, retailChainId: 'fathalla', retailChainName: 'فتح الله', branchName: b.name);

class _Chains extends Fake implements RetailChainsService {
  _Chains(this.answer);
  Future<List<BranchModel>> Function() answer;

  @override
  Future<List<BranchModel>> getCampaignBranches({
    List<String> branchIds = const [],
    String retailChainId = '',
  }) async {
    final all = await answer();
    return branchIds.isEmpty ? all : [for (final b in all) if (branchIds.contains(b.id)) b];
  }
}

void _ignore(Object? _) {}
void _nothing() {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;
  final ar = AppStrings.fromLocale('ar');
  final store = RepBranchStore();
  setUp(() {
    CampaignBranchCache.clear();
    SharedPreferences.setMockInitialValues({});
  });

  Future<Map<String, Object?>> prefs() async {
    final p = await SharedPreferences.getInstance();
    return {for (final k in p.getKeys()) k: p.get(k)};
  }

  Future<PortalBranchOption?> load(EventModel e) => store.load(RepBranchStore.indexFor([e]), [e]);

  group('the saved branch', () {
    test('comes back with its id, and as the last choice in another campaign', () async {
      final a = _event('a'), b = _event('b');
      await store.save(_mini, RepBranchStore.indexFor([a]), [a]);
      expect(await load(a), _mini);
      expect(await load(b), _mini);
    });

    test('the last choice wins; a campaign without it keeps its own', () async {
      final a = _event('a'), other = _event('b', branches: const [_gleem]);
      await store.save(_smouha, RepBranchStore.indexFor([a]), [a]);
      await store.save(_gleem, RepBranchStore.indexFor([other]), [other]);
      expect(await load(a), _gleem);
      final noGleem = _event('a', branches: const [_smouha, _mini]);
      expect(await load(noGleem), _smouha);
    });

    test('an old name-only pin is read by its full name', () async {
      SharedPreferences.setMockInitialValues({
        'pinned_branch_event_a': 'فرع سموحة ميني',
        'pinned_branch_global': 'فرع سموحة ميني',
      });
      expect(await load(_event('a')), _mini);
      await store.save(_smouha, RepBranchStore.indexFor([_event('a')]), [_event('a')]);
      expect((await prefs()).keys.where((k) => k.startsWith('pinned_')), isEmpty);
    });

    test('«سموحة ميني» never becomes «سموحة», and two equal names are not guessed', () async {
      SharedPreferences.setMockInitialValues({'pinned_branch_global': 'فرع سموحة ميني'});
      expect(await load(_event('a', branches: const [_smouha, _gleem])), isNull);
      SharedPreferences.setMockInitialValues({'pinned_branch_global': 'فرع سموحة'});
      const twin = PortalBranchOption(id: 'other_5', name: 'فرع سموحة');
      expect(await load(_event('a', branches: const [_smouha, twin])), isNull);
    });

    test('a branch that left the campaign is dropped there only', () async {
      final a = _event('a');
      await store.save(_mini, RepBranchStore.indexFor([a]), [a]);
      expect(await load(_event('a', branches: const [_smouha])), isNull);
      final left = await prefs();
      expect(left.keys, isNot(contains('rep_branch_v1:event:a')));
      expect(left.keys, contains('rep_branch_v1:last'));
      expect(await load(_event('b')), _mini);
    });

    test('a branch list that did not load drops nothing', () async {
      final a = _event('a');
      await store.save(_mini, RepBranchStore.indexFor([a]), [a]);
      final before = await prefs();
      expect(await load(_event('a', branches: const [])), _mini);
      expect(await prefs(), before);
    });

    test('TAG-338: an everywhere campaign that names a few branches needs its chain', () async {
      final e = _event('a', branches: const [_smouha, _mini], everywhere: true);
      expect(RepBranchStore.needsBranchList(e), isTrue);
      expect(RepBranchStore.needsBranchList(_event('a')), isFalse);
      await store.save(_gleem, RepBranchStore.indexFor([_event('a')]), [_event('a')]);
      final before = await prefs();

      final index = RepBranchStore.indexFor([e], loaded: {
        'a': [_doc(_smouha), _doc(_mini), _doc(_gleem)],
      });
      expect(index.hasOpenEvents, isFalse);
      expect(index.branches, hasLength(3));
      expect(await store.load(index, [e]), _gleem);
      expect(await prefs(), before);

      // Not loaded, or an empty answer: nothing says the branch is not in it.
      for (final loaded in <Map<String, List<BranchModel>>>[const {}, const {'a': []}]) {
        final open = RepBranchStore.indexFor([e], loaded: loaded);
        expect(open.hasOpenEvents, isTrue);
        expect(await store.load(open, [e]), _gleem);
        expect(await prefs(), before);
      }
    });

    test('TAG-338: what is read for the rep\'s branch, and never under the scan\'s key', () {
      CampaignBranchScope scan(EventModel e) => CampaignBranchScope.fromEvents([e], primary: e);
      final both = _event('a', branches: const [_smouha, _mini], everywhere: true);
      expect(CampaignBranchScope.allOf(both).branchIds, isEmpty);
      expect(CampaignBranchScope.allOf(both).chainIdsJoined, 'fathalla');
      expect(CampaignBranchScope.allOf(both).cacheKey, isNot(scan(both).cacheKey));
      expect(scan(both).branchIds, ['fathalla_211', 'fathalla_212']);

      const noIds = [PortalBranchOption(name: 'فرع سموحة')];
      expect(CampaignBranchScope.allOf(_event('a', branches: noIds, everywhere: true)).chainIdsJoined, 'fathalla');

      // No chain to read: the named branches stay the known ones, as before.
      final noChain = _event('a', branches: const [_smouha, _mini], everywhere: true, chain: '');
      expect(RepBranchStore.needsBranchList(noChain), isFalse);
      expect(CampaignBranchScope.allOf(noChain).cacheKey, scan(noChain).cacheKey);

      for (final same in [_event('a'), _event('a', branches: const []), _event('a', branches: const [], chain: '')]) {
        expect(CampaignBranchScope.allOf(same).cacheKey, scan(same).cacheKey);
      }
    });

    test('clearing it forgets the last choice too', () async {
      final a = _event('a');
      await store.save(_mini, RepBranchStore.indexFor([a]), [a]);
      await store.clear(_mini, [a]);
      expect(await prefs(), isEmpty);
    });
  });

  group('the receipt against the rep\'s branch', () {
    ReceiptBranchResolution read(EventModel e, String name, [String number = '']) =>
        ReceiptBranchResolver.resolve(e, name, receiptNumber: number);

    test('only a certain, different branch counts', () {
      final e = _event('a');
      expect(receiptBranchesOtherThan(_smouha, [read(e, 'فرع جليم')]), [_gleem]);
      expect(receiptBranchesOtherThan(_smouha, [read(e, '', '78/5/300/241226')]), [_gleem]);
      expect(receiptBranchesOtherThan(_gleem, [read(e, 'فرع جليم')]), isEmpty);
      expect(receiptBranchesOtherThan(_smouha, [read(e, 'المعادي')]), isEmpty);
      expect(receiptBranchesOtherThan(null, [read(e, 'فرع جليم')]), isEmpty);
    });

    test('several campaigns: each branch once', () {
      final a = _event('a'), b = _event('b');
      expect(receiptBranchesOtherThan(_smouha, [read(a, 'فرع جليم'), read(b, 'فرع جليم')]), [_gleem]);
      expect(receiptBranchesOtherThan(_smouha, [read(a, 'فرع جليم'), read(b, 'فرع سموحة ميني')]), [_gleem, _mini]);
    });

    test('a stock row without an id is compared by name', () {
      const r = ReceiptBranchResolution('فرع سموحة', 'فرع سموحة', certain: true);
      expect(receiptBranchesOtherThan(_smouha, [r]), isEmpty);
    });
  });

  test('gifts left: own rows, none, shared, not tracked', () {
    expect(repBranchUnits(_event('a', prizes: [_row(12, _smouha), _row(3, _mini)]), _smouha), 12);
    expect(repBranchUnits(_event('a', prizes: [_row(12, _smouha)]), _gleem), 0);
    expect(repBranchUnits(_event('a', prizes: [_row(40)]), _gleem), 40);
    expect(repBranchUnits(_event('a'), _gleem), isNull);
    final byName = AllocatedPrize(
        giftId: 'g', name: 'كوب', allocatedQuantity: 9, remainingQuantity: 7, branchName: _smouha.name);
    expect(repBranchUnits(_event('a', prizes: [byName]), _smouha), 7);
  });

  test('the notice runs after the save and before every game', () {
    final src = File('lib/features/client_portal/presentation/client_receipt_upload_screen.dart').readAsStringSync();
    final multi = src.indexOf('await _noticeOtherBranch([\n            for');
    final single = src.indexOf('await _noticeOtherBranch([branchResolution]);');
    expect(multi, greaterThan(0));
    expect(src.indexOf('builder: (context) => UnifiedMultiCampaignClaimScreen('), greaterThan(multi));
    expect(single, greaterThan(src.indexOf("run.step = ReceiptSaveStep.save")));
    for (final game in ['DirectGiftClaimScreen(', 'ChooseGiftScreen(', 'ScratchCardScreen(', 'SpinTheWheelScreen(']) {
      expect(RegExp(RegExp.escape(game)).allMatches(src).first.start, greaterThan(single), reason: game);
    }
    // The choice never reaches what decides the receipt or its stock.
    final start = src.indexOf('Future<void> _submitAndValidateReceiptImpl(');
    expect(src.substring(start, src.indexOf('Widget build(BuildContext context)', start)), isNot(contains('_repBranch')));
  });

  group('on the page', () {
    late FakeFirebaseFirestore db;
    late _Chains chains;
    setUp(() {
      db = FakeFirebaseFirestore();
      chains = _Chains(() async => [_doc(_smouha), _doc(_mini), _doc(_gleem)]);
    });

    Widget app(Widget home, {String lang = 'ar'}) => ProviderScope(
          key: UniqueKey(),
          overrides: [
            localeProvider.overrideWith((ref) => Locale(lang)),
            firestoreProvider.overrideWithValue(db),
            firebaseAuthProvider.overrideWithValue(
              MockFirebaseAuth(signedIn: true, mockUser: MockUser(uid: 'rep', isAnonymous: true)),
            ),
            retailChainsServiceProvider.overrideWithValue(chains),
          ],
          child: MaterialApp(
            locale: Locale(lang),
            supportedLocales: const [Locale('ar'), Locale('en'), Locale('hi')],
            localizationsDelegates: const [
              WesternDigitsMaterialLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            home: home,
          ),
        );

    Future<void> open(WidgetTester tester, Widget page, {String lang = 'ar', double width = 360}) async {
      tester.view.physicalSize = Size(width, 780);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(app(page, lang: lang));
      await tester.pumpAndSettle();
    }

    final line = find.byKey(const ValueKey(E2eIds.promoterBranch));
    Finder inLine(String text) => find.descendant(of: line, matching: find.text(text));

    Future<void> pick(WidgetTester tester, String name) async {
      await tester.tap(line);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(kit.RadioListTile<PortalBranchOption>, name));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('rep_branch_save')));
      await tester.pumpAndSettle();
    }

    testWidgets('optional, picked from a searchable sheet, remembered, cleared', (tester) async {
      final e = _event('a', prizes: [_row(12, _smouha)]);
      await open(tester, ClientReceiptUploadScreen(event: e));
      expect(inLine('حدد فرعك (اختياري)'), findsOneWidget);
      expect(tester.getSize(line).height, greaterThanOrEqualTo(48));

      await tester.tap(line);
      await tester.pumpAndSettle();
      expect(find.text('فرعك فين؟'), findsOneWidget);
      expect(find.text(ar.portalBranchAll), findsNothing);
      await tester.enterText(find.byKey(const ValueKey('rep_branch_search')), 'سموحه');
      await tester.pumpAndSettle();
      expect(find.text('فرع سموحة ميني'), findsWidgets);
      expect(find.text('فرع جليم'), findsNothing);
      await tester.tap(find.text('فرع سموحة'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('إلغاء'));
      await tester.pumpAndSettle();
      expect(inLine('حدد فرعك (اختياري)'), findsOneWidget);
      expect(await prefs(), isEmpty);

      await pick(tester, 'فرع سموحة');
      expect(inLine('فرع سموحة'), findsOneWidget);
      expect(inLine('متبقي 12 هدية'), findsOneWidget);

      await open(tester, ClientReceiptUploadScreen(event: e));
      expect(inLine('فرع سموحة'), findsOneWidget);
      await pick(tester, 'فرع جليم');
      expect(inLine('مفيش رصيد هدايا'), findsOneWidget);

      await tester.tap(line);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('rep_branch_clear')));
      await tester.pumpAndSettle();
      expect(inLine('حدد فرعك (اختياري)'), findsOneWidget);
      expect(await prefs(), isEmpty);
      expect(tester.takeException(), isNull);
    });

    testWidgets('the number says what it covers', (tester) async {
      await store.save(_smouha, RepBranchStore.indexFor([_event('a')]), [_event('a')]);
      await open(tester, ClientReceiptUploadScreen(event: _event('a', prizes: [_row(40)])));
      expect(inLine('رصيد مشترك: 40 هدية'), findsOneWidget);

      PromotionalRuleItem rule(String id, String gift) => PromotionalRuleItem(
            id: id,
            ruleTitle: id,
            triggerProduct: '',
            rewardValue: gift,
            linkedGifts: [LinkedGiftAllocation(giftId: 'g1', giftName: gift, quantity: 1)],
          );
      await open(
        tester,
        ClientReceiptUploadScreen(
          event: _event('a', prizes: [_row(5, _smouha)], rules: [rule('r1', 'كوب'), rule('r2', 'كوب')]),
        ),
      );
      expect(inLine('متبقي 5 هدايا لكل العروض'), findsOneWidget);

      await open(tester, ClientReceiptUploadScreen(event: _event('a')));
      expect(inLine('فرع سموحة'), findsOneWidget);
      expect(find.descendant(of: line, matching: find.textContaining('متبقي')), findsNothing);
    });

    testWidgets('an everywhere campaign lists its chain; no list, no line', (tester) async {
      final everywhere = _event('a', branches: const [], prizes: [_row(40)]);
      await open(tester, ClientReceiptUploadScreen(event: everywhere));
      await pick(tester, 'فرع جليم');
      expect(inLine('فرع جليم'), findsOneWidget);

      final saved = await prefs();
      CampaignBranchCache.clear();
      chains.answer = () async => throw Exception('offline');
      await open(tester, ClientReceiptUploadScreen(event: everywhere));
      expect(line, findsNothing);
      expect(await prefs(), saved);
    });

    testWidgets('TAG-338: a branch of the chain the campaign does not name is still shown', (tester) async {
      const appBar = RepAppHost(onLoadState: _ignore, onChangeCompany: _nothing);
      final e = _event('a', branches: const [_smouha, _mini], everywhere: true, prizes: [_row(40)]);
      await store.remember(_gleem);
      final saved = await prefs();
      await open(tester, ClientReceiptUploadScreen(event: e));
      expect(inLine('فرع جليم'), findsOneWidget);
      expect(await prefs(), saved);

      await open(tester, RepAppScope(child: ClientReceiptUploadScreen(event: e, appHost: appBar)));
      expect(find.text('فرع جليم'), findsWidgets);

      // No list: the app keeps the name it signed in with.
      CampaignBranchCache.clear();
      chains.answer = () async => throw Exception('offline');
      await open(tester, RepAppScope(child: ClientReceiptUploadScreen(event: e, appHost: appBar)));
      expect(find.text('فرع جليم'), findsWidgets);
      expect(await prefs(), saved);
    });

    testWidgets('TAG-338: all offers, one names a few branches and one names none', (tester) async {
      for (final e in [
        _event('a', branches: const [_smouha], everywhere: true, prizes: [_row(12)]),
        _event('b', branches: const [], prizes: [_row(3)]),
      ]) {
        await db.collection('events').doc(e.id).set(e.toFirestore());
      }
      await store.remember(_gleem);
      await open(tester, const ClientReceiptUploadScreen(companySlug: 'co'));
      expect(inLine('فرع جليم'), findsOneWidget);
    });

    testWidgets('all offers: branches of every campaign, no number', (tester) async {
      for (final e in [
        _event('a', branches: const [_smouha], prizes: [_row(12, _smouha)]),
        _event('b', branches: const [_gleem], prizes: [_row(3, _gleem)]),
      ]) {
        await db.collection('events').doc(e.id).set(e.toFirestore());
      }
      await open(tester, const ClientReceiptUploadScreen(companySlug: 'co'));
      await pick(tester, 'فرع سموحة');
      expect(inLine('فرع سموحة'), findsOneWidget);
      expect(find.descendant(of: line, matching: find.textContaining('متبقي')), findsNothing);
      await tester.tap(line);
      await tester.pumpAndSettle();
      expect(find.text('فرع جليم'), findsOneWidget);
    });

    testWidgets('the portal preview has no line and leaves the saved branch alone', (tester) async {
      const pins = {'pinned_branch_global': 'فرع سموحة', 'pinned_branch_event_a': 'محذوف'};
      SharedPreferences.setMockInitialValues(pins);
      await open(tester, ClientReceiptUploadScreen(event: _event('a'), isPortalPreview: true));
      expect(line, findsNothing);
      expect(await prefs(), pins);
    });

    testWidgets('long names fit a 360dp phone in every language', (tester) async {
      const long = PortalBranchOption(id: 'x_1', name: 'فرع كفر الدوار (2) شارع المحكمة بجوار الموقف');
      final e = _event('a', branches: const [long, _gleem], prizes: [_row(1234, long)]);
      await store.save(long, RepBranchStore.indexFor([e]), [e]);
      for (final lang in ['ar', 'en', 'hi']) {
        await open(tester, ClientReceiptUploadScreen(event: e), lang: lang);
        expect(line, findsOneWidget);
        await tester.tap(line);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: lang);
      }
    });

    group('a receipt from another branch', () {
      Future<bool Function()> notice(WidgetTester tester, List<ReceiptBranchResolution> receipt) async {
        final e = _event('a');
        await store.save(_smouha, RepBranchStore.indexFor([e]), [e]);
        await open(tester, ClientReceiptUploadScreen(event: e));
        var done = false;
        final dynamic state = tester.state(find.byType(ClientReceiptUploadScreen));
        (state.debugNoticeOtherBranch(receipt) as Future<void>).then((_) => done = true);
        await tester.pumpAndSettle();
        return () => done;
      }

      const gleem = ReceiptBranchResolution('fathalla_300', 'فرع جليم', certain: true);
      const mini = ReceiptBranchResolution('fathalla_212', 'فرع سموحة ميني', certain: true);

      testWidgets('«كمّل» goes on and keeps the rep\'s branch', (tester) async {
        final done = await notice(tester, const [gleem]);
        expect(find.text('الفاتورة من فرع جليم'), findsOneWidget);
        expect(
          find.text('إنت محدد فرع سموحة. الهدية هتتخصم من رصيد فرع جليم، زي ما مكتوب في الفاتورة.'),
          findsOneWidget,
        );
        await tester.tapAt(const Offset(5, 5));
        await tester.pumpAndSettle();
        expect(done(), isFalse);
        await tester.tap(find.text('كمّل'));
        await tester.pumpAndSettle();
        expect(done(), isTrue);
        expect(inLine('فرع سموحة'), findsOneWidget);
      });

      testWidgets('«غيّر فرعي» saves the receipt\'s branch and goes on', (tester) async {
        final done = await notice(tester, const [gleem]);
        await tester.tap(find.text('غيّر فرعي'));
        await tester.pumpAndSettle();
        expect(done(), isTrue);
        expect(inLine('فرع جليم'), findsOneWidget);
        expect(await load(_event('a')), _gleem);
      });

      testWidgets('the phone\'s back button is «كمّل»', (tester) async {
        final done = await notice(tester, const [gleem]);
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(done(), isTrue);
        expect(await load(_event('a')), _smouha);
      });

      testWidgets('two campaigns, two branches: both named, no change button', (tester) async {
        await notice(tester, const [gleem, mini]);
        expect(find.text('الفاتورة من فرع جليم وفرع سموحة ميني'), findsOneWidget);
        expect(find.text('غيّر فرعي'), findsNothing);
      });

      testWidgets('nothing when the branch is the same or not certain', (tester) async {
        final done = await notice(tester, const [
          ReceiptBranchResolution('fathalla_211', 'سموحة', certain: true),
          ReceiptBranchResolution(null, 'فرع جليم'),
        ]);
        expect(done(), isTrue);
        expect(find.byType(kit.AlertDialog), findsNothing);
      });
    });

    group('the dialogs share it', () {
      final e = _event('a', prizes: [_row(12, _smouha), _row(3, _mini)]);

      testWidgets('«الرصيد» and «الفواتير» open on the page\'s branch', (tester) async {
        await db.collection('events').doc('a').set(e.toFirestore());
        await store.save(_mini, RepBranchStore.indexFor([e]), [e]);
        await open(tester, Scaffold(body: CampaignGiftBalanceDialog(event: e)));
        expect(find.byTooltip(ar.unpinBranchTooltip), findsOneWidget);
        expect(find.text('فرع سموحة ميني'), findsWidgets);
        await open(tester, Scaffold(body: PromoterInvoicesDialog(event: e)));
        expect(find.byTooltip(ar.unpinBranchTooltip), findsOneWidget);
        expect(find.text('فرع سموحة ميني'), findsWidgets);
      });

      testWidgets('unpinning in «الفواتير» clears the line on the page', (tester) async {
        await db.collection('events').doc('a').set(e.toFirestore());
        await store.save(_mini, RepBranchStore.indexFor([e]), [e]);
        // The test font is wider than Cairo.
        await open(tester, ClientReceiptUploadScreen(event: e), width: 560);
        expect(inLine('فرع سموحة ميني'), findsOneWidget);
        await tester.tap(find.byKey(const ValueKey(E2eIds.promoterInvoices)));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('branch_header_pin')));
        await tester.pumpAndSettle();
        expect(await prefs(), isEmpty);
        expect(find.text(ar.branchUnpinnedSuccess), findsOneWidget);
        Navigator.of(tester.element(find.byType(PromoterInvoicesDialog))).pop();
        await tester.pumpAndSettle();
        expect(inLine('حدد فرعك (اختياري)'), findsOneWidget);
      });

      testWidgets('opening «الفواتير» on another campaign keeps the last choice', (tester) async {
        await store.save(_mini, RepBranchStore.indexFor([e]), [e]);
        final before = await prefs();
        await open(tester, Scaffold(body: PromoterInvoicesDialog(event: _event('b', branches: const [_gleem]))));
        expect(await prefs(), before);
      });

      testWidgets('a branch without rows shows none, not every branch\'s total', (tester) async {
        await db.collection('events').doc('a').set(e.toFirestore());
        await store.save(_gleem, RepBranchStore.indexFor([e]), [e]);
        await open(tester, Scaffold(body: CampaignGiftBalanceDialog(event: e)));
        await tester.tap(find.text('رصيد ومخزون الهدايا'));
        await tester.pumpAndSettle();
        expect(find.text('15 / 100'), findsNothing);
        expect(find.text('0 / 0'), findsWidgets);
      });
    });
  });
}
