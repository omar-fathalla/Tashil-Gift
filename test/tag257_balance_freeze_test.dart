// TAG-257: «الرصيد» froze the page while it worked out every branch once per
// stock row. The rows still go to the same branches, and the page asks for
// today's log of the saved branch before the window opens.
import 'dart:async';

import 'package:al_mraay/core/design/app_localizations.dart';
import 'package:al_mraay/core/localization/app_strings.dart';
import 'package:al_mraay/core/localization/locale_provider.dart';
import 'package:al_mraay/core/services/campaign_branch_cache.dart';
import 'package:al_mraay/core/services/e2e_semantics.dart';
import 'package:al_mraay/core/services/firebase_service.dart';
import 'package:al_mraay/core/services/retail_chains_service.dart';
import 'package:al_mraay/features/admin/domain/event_model.dart';
import 'package:al_mraay/features/admin/domain/retail_chain_model.dart';
import 'package:al_mraay/features/client_portal/domain/branch_spend.dart';
import 'package:al_mraay/features/client_portal/domain/rep_branch_store.dart';
import 'package:al_mraay/features/client_portal/presentation/client_receipt_upload_screen.dart';
import 'package:al_mraay/features/client_portal/presentation/widgets/campaign_gift_balance_dialog.dart';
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
      allocatedPrizes: prizes,
      promotionalRules: rules,
      startDate: DateTime(2026, 12, 1),
      endDate: DateTime(2027, 12, 1),
      createdAt: DateTime(2026, 12, id == 'a' ? 10 : 1),
    );

BranchModel _doc(PortalBranchOption b) =>
    BranchModel(id: b.id, retailChainId: 'fathalla', retailChainName: 'فتح الله', branchName: b.name);

class _Counting extends EventModel {
  _Counting({required super.branchIds, required super.branchNames, required super.allocatedPrizes})
      : super(
          id: 'big',
          eventName: 'حملة',
          welcomeTitle: '',
          welcomeMessage: '',
          targetCompany: 'شركة',
          companySlug: 'co',
          minimumSpend: 0,
          gameType: 'wheel',
          startDate: DateTime(2026, 12, 1),
          endDate: DateTime(2027, 12, 1),
          createdAt: DateTime(2026, 12, 1),
        );

  int ids = 0;
  int aliases = 0;

  @override
  String branchIdOf(String branchQuery) {
    ids++;
    return super.branchIdOf(branchQuery);
  }

  @override
  Set<String> resolveBranchAliases(String branchQuery) {
    aliases++;
    return super.resolveBranchAliases(branchQuery);
  }
}

class _Chains extends Fake implements RetailChainsService {
  @override
  Future<List<BranchModel>> getCampaignBranches({
    List<String> branchIds = const [],
    String retailChainId = '',
  }) async =>
      [for (final b in [_smouha, _mini, _gleem]) if (branchIds.isEmpty || branchIds.contains(b.id)) _doc(b)];
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  group('rows by branch', () {
    /// What the window did before: every row against every branch by itself.
    Map<String, List<AllocatedPrize>> oneByOne(EventModel e) => {
          for (final b in e.branchNames)
            b: [
              for (final p in e.allocatedPrizes)
                if (!p.isGeneral && e.rowIsBranch(p, b)) p,
            ],
        };

    AllocatedPrize named(int left, String name, [String id = '']) => AllocatedPrize(
        giftId: 'g1', name: 'كوب', allocatedQuantity: 50, remainingQuantity: left, branchId: id, branchName: name);

    test('each row goes where it went before', () {
      final rows = [
        _row(1, _smouha),
        _row(2, _mini),
        named(3, 'سموحة'), // No id: by its full name.
        named(4, 'فرع سموحة ميني'),
        named(5, 'فرع جليم', 'fathalla_211'), // The id wins over the name.
        named(6, 'فرع اتشال', 'fathalla_999'), // Taken out of the campaign.
        named(7, 'فرع اتشال'),
        _row(8), // General.
      ];
      for (final e in [
        _event('a', prizes: rows),
        // A campaign saved without branch ids.
        EventModel.fromFirestoreMap('a', {..._event('a', prizes: rows).toFirestore(), 'branchIds': <String>[]}),
      ]) {
        final got = e.rowsByBranch(e.allocatedPrizes, e.branchNames);
        expect(got, oneByOne(e));
      }
      final left = _event('a', prizes: rows)
          .rowsByBranch(rows, [_smouha.name, _mini.name, _gleem.name])
          .map((b, r) => MapEntry(b, [for (final p in r) p.remainingQuantity]));
      expect(left, {
        _smouha.name: [1, 3, 5],
        _mini.name: [2, 4],
        _gleem.name: <int>[],
      });
    });

    test('a branch is worked out once, not once per row', () {
      final branches = [for (var i = 0; i < 37; i++) PortalBranchOption(id: 'fathalla_$i', name: 'فرع رقم $i')];
      final e = _Counting(
        branchIds: [for (final b in branches) b.id],
        branchNames: [for (final b in branches) b.name],
        allocatedPrizes: [
          for (var g = 0; g < 10; g++)
            for (final b in branches) _row(g, b),
        ],
      );
      final got = e.rowsByBranch(e.allocatedPrizes, e.branchNames);
      expect(got.values.map((r) => r.length), everyElement(10));
      expect(e.ids, 37);
      expect(e.aliases, 0);
    });
  });

  group('on the page', () {
    late FakeFirebaseFirestore db;
    late List<BranchSpendQuery> asked;
    late Completer<BranchSpend> answer;
    final store = RepBranchStore();
    const spend = BranchSpend(invoices: 3, gifts: []);

    setUp(() {
      SharedPreferences.setMockInitialValues({});
      CampaignBranchCache.clear();
      db = FakeFirebaseFirestore();
      asked = [];
    });

    Future<void> pin(EventModel e, [PortalBranchOption b = _smouha]) =>
        store.save(b, RepBranchStore.indexFor([e]), [e]);

    Future<void> open(WidgetTester tester, Widget page) async {
      answer = Completer(); // Made inside the test's own clock.
      tester.view.physicalSize = const Size(360, 1400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(ProviderScope(
        key: UniqueKey(),
        overrides: [
          localeProvider.overrideWith((ref) => const Locale('ar')),
          firestoreProvider.overrideWithValue(db),
          firebaseAuthProvider.overrideWithValue(
            MockFirebaseAuth(signedIn: true, mockUser: MockUser(uid: 'rep', isAnonymous: true)),
          ),
          retailChainsServiceProvider.overrideWithValue(_Chains()),
          branchSpendLoaderProvider.overrideWithValue((q) {
            asked.add(q);
            return answer.future;
          }),
        ],
        child: MaterialApp(
          locale: const Locale('ar'),
          supportedLocales: const [Locale('ar')],
          localizationsDelegates: const [
            WesternDigitsMaterialLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: page,
        ),
      ));
      await tester.pumpAndSettle();
    }

    /// The window has moving parts, so it never settles.
    Future<void> pumps(WidgetTester tester) async {
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    Future<void> openBalance(WidgetTester tester) async {
      final button = find.byKey(const ValueKey(E2eIds.promoterGiftBalance));
      await tester.ensureVisible(button);
      await tester.tap(button);
      await pumps(tester);
      expect(find.byType(CampaignGiftBalanceDialog), findsOneWidget);
    }

    testWidgets('asks once when the page opens, and the window joins that call', (tester) async {
      final e = _event('a', prizes: [_row(12, _smouha)]);
      await db.collection('events').doc('a').set(e.toFirestore());
      await pin(e);
      await open(tester, ClientReceiptUploadScreen(event: e));
      final now = DateTime.now();
      final today = BranchSpendQuery(
        campaignId: 'a',
        branchName: _smouha.name,
        day: DateTime(now.year, now.month, now.day),
      );
      expect(asked, [today]);

      await openBalance(tester);
      expect(asked, [today]);
      answer.complete(spend);
      await pumps(tester);
      expect(asked, [today]);
      expect(find.text(AppStrings.fromLocale('ar').repBalanceInvoices(3)), findsOneWidget);

      // Closing the window reads the saved branch again, and asks nothing.
      Navigator.of(tester.element(find.byType(CampaignGiftBalanceDialog))).pop();
      await pumps(tester);
      expect(find.byType(CampaignGiftBalanceDialog), findsNothing);
      expect(asked, [today]);
      expect(tester.takeException(), isNull);
    });

    testWidgets('an answer that came before the tap shows at once, and one call updates it', (tester) async {
      final e = _event('a', prizes: [_row(12, _smouha)]);
      await db.collection('events').doc('a').set(e.toFirestore());
      await pin(e);
      await open(tester, ClientReceiptUploadScreen(event: e));
      answer.complete(spend);
      await tester.pumpAndSettle();
      expect(asked, hasLength(1));

      answer = Completer(); // The update is still on its way.
      final ar = AppStrings.fromLocale('ar');
      await openBalance(tester);
      expect(find.text(ar.repBalanceInvoices(3)), findsOneWidget);
      expect(find.text(ar.repBalanceLogFailed), findsNothing);
      expect(asked, hasLength(2));
      expect(asked.toSet(), hasLength(1));

      answer.complete(const BranchSpend(invoices: 4, gifts: []));
      await pumps(tester);
      expect(find.text(ar.repBalanceInvoices(4)), findsOneWidget);
      expect(asked, hasLength(2));
      expect(tester.takeException(), isNull);
    });

    testWidgets('a failure is silent and not repeated; the window asks for itself', (tester) async {
      final e = _event('a', prizes: [_row(12, _smouha)]);
      await db.collection('events').doc('a').set(e.toFirestore());
      await pin(e);
      await open(tester, ClientReceiptUploadScreen(event: e));
      answer.completeError(Exception('resource-exhausted'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byType(SnackBar), findsNothing);
      expect(find.byType(kit.AlertDialog), findsNothing);
      expect(asked, hasLength(1));

      answer = Completer()..complete(spend);
      await openBalance(tester);
      expect(asked, hasLength(2));
      expect(asked.toSet(), hasLength(1));
      expect(find.text(AppStrings.fromLocale('ar').repBalanceInvoices(3)), findsOneWidget);
    });

    testWidgets('nothing without a saved branch', (tester) async {
      await open(tester, ClientReceiptUploadScreen(event: _event('a')));
      expect(asked, isEmpty);
    });

    testWidgets('nothing in the portal preview', (tester) async {
      await pin(_event('a'));
      await open(tester, ClientReceiptUploadScreen(event: _event('a'), isPortalPreview: true));
      expect(asked, isEmpty);
    });

    testWidgets('nothing for all offers', (tester) async {
      final events = [_event('a'), _event('b')];
      for (final e in events) {
        await db.collection('events').doc(e.id).set(e.toFirestore());
      }
      await store.save(_smouha, RepBranchStore.indexFor(events), events);
      await open(tester, const ClientReceiptUploadScreen(companySlug: 'co'));
      expect(
        find.descendant(of: find.byKey(const ValueKey(E2eIds.promoterBranch)), matching: find.text(_smouha.name)),
        findsOneWidget,
      );
      expect(asked, isEmpty);
    });
  });
}
