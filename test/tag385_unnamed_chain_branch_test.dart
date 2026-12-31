// TAG-385: a campaign of a whole chain that names a few branches only. The
// rep app's «الرصيد» and «سجل الفواتير» know a branch of that chain which the
// campaign does not name, and never one of another chain.
import 'package:al_mraay/core/localization/app_strings.dart';
import 'package:al_mraay/core/localization/locale_provider.dart';
import 'package:al_mraay/core/localization/rep_label.dart';
import 'package:al_mraay/core/services/campaign_branch_cache.dart';
import 'package:al_mraay/core/services/e2e_semantics.dart';
import 'package:al_mraay/core/services/firebase_service.dart';
import 'package:al_mraay/core/services/retail_chains_service.dart';
import 'package:al_mraay/features/admin/domain/event_model.dart';
import 'package:al_mraay/features/admin/domain/retail_chain_model.dart';
import 'package:al_mraay/features/client_portal/domain/branch_history.dart';
import 'package:al_mraay/features/client_portal/domain/branch_logs.dart';
import 'package:al_mraay/features/client_portal/domain/branch_spend.dart';
import 'package:al_mraay/features/client_portal/domain/rep_app_host.dart';
import 'package:al_mraay/features/client_portal/domain/rep_branch_store.dart';
import 'package:al_mraay/features/client_portal/presentation/client_receipt_upload_screen.dart';
import 'package:al_mraay/features/client_portal/presentation/widgets/branch_first.dart';
import 'package:al_mraay/features/client_portal/presentation/widgets/promoter_invoices_dialog.dart';
import 'package:al_mraay/features/client_portal/presentation/widgets/rep_stock_page.dart';
import 'package:al_mraay/features/company_portal/domain/portal_branch_filter.dart';
import 'package:al_mraay/features/company_portal/domain/receipt_gift.dart';
import 'package:al_mraay/main_rep.dart';
import 'package:cloud_firestore/cloud_firestore.dart' show Source;
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _smouha = PortalBranchOption(id: 'fathalla_211', name: 'سموحة');
const _mini = PortalBranchOption(id: 'fathalla_212', name: 'سموحة ميني');
const _gleem = PortalBranchOption(id: 'fathalla_300', name: 'جليم');
const _other = PortalBranchOption(id: 'kheir_300', name: 'المعادي');

Map<String, dynamic> _row(PortalBranchOption b, int left, [String? name]) => {
      'giftId': 'mug',
      'name': 'مج',
      'allocatedQuantity': 100,
      'remainingQuantity': left,
      'branchName': name ?? b.name,
      'branchId': b.id,
      'giftType': 'product',
    };

Map<String, dynamic> _campaign({List<Map<String, dynamic>>? rows, bool everywhere = true}) => {
      'eventName': 'مهرجان تجريبي',
      'targetCompany': 'acme',
      'companySlug': 'acme',
      'isActive': true,
      'isPromoterActive': true,
      'gameType': 'wheel',
      'retailChainId': 'fathalla',
      'isAllBranches': everywhere,
      'branchIds': [_smouha.id, _mini.id],
      'branchNames': [_smouha.name, _mini.name],
      'allocatedPrizes': rows ?? [_row(_smouha, 7), _row(_mini, 20), _row(_gleem, 13)],
    };

EventModel _event(Map<String, dynamic> m) => EventModel.fromFirestoreMap('Ev1', m);

BranchModel _doc(PortalBranchOption b) =>
    BranchModel(id: b.id, retailChainId: 'fathalla', retailChainName: 'فتح الله', branchName: b.name);

PortalBranchIndex _index(EventModel e) => RepBranchStore.indexFor([e], loaded: {
      e.id: [_doc(_smouha), _doc(_mini), _doc(_gleem)],
    });

class _Chains extends Fake implements RetailChainsService {
  bool fails = false;

  @override
  Future<List<BranchModel>> campaignBranchesFrom(
    Source source, {
    List<String> branchIds = const [],
    String retailChainId = '',
    void Function()? onPhoneCopy,
  }) async {
    if (fails) throw Exception('offline');
    return [
      for (final b in [_smouha, _mini, _gleem])
        if (branchIds.isEmpty || branchIds.contains(b.id)) _doc(b),
    ];
  }
}

late _Chains _chains;
late List<Map<String, Object?>> _listed;
late List<BranchSpendQuery> _asked;

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 12; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

/// The rep page as the app opens it, signed in on [branch], then [page].
Future<void> _open(
  WidgetTester t,
  String page, {
  required PortalBranchOption branch,
  Map<String, dynamic>? campaign,
}) async {
  t.view.physicalSize = const Size(412, 900);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final db = FakeFirebaseFirestore();
  await db.collection('events').doc('Ev1').set(campaign ?? _campaign());
  await RepBranchStore().remember(branch);
  final container = ProviderContainer(overrides: [
    firestoreProvider.overrideWithValue(db),
    retailChainsServiceProvider.overrideWithValue(_chains),
    branchLogsProvider.overrideWithValue(BranchLogs()),
    firebaseAuthProvider.overrideWithValue(
      MockFirebaseAuth(signedIn: true, mockUser: MockUser(isAnonymous: true, uid: 'rep')),
    ),
    branchSpendLoaderProvider.overrideWithValue((q) async {
      _asked.add(q);
      return BranchSpend(invoices: 1, gifts: [ReceiptGift(id: 'mug', name: 'مج', quantity: 4)]);
    }),
    branchReceiptsCallProvider.overrideWithValue((payload) async {
      _listed.add(payload);
      return {
        'receipts': [
          {
            'id': 'r1',
            'campaignId': 'Ev1',
            'companySlug': 'acme',
            'receipt_number': '78/5/300/311226',
            'timestamp': DateTime.now().toUtc().toIso8601String(),
            'branch_detected': payload['branchName'],
            'branch_id': '',
            'status': 'accepted',
            'is_valid': true,
            'target_company_total': 100,
            'same_session': false,
          },
        ],
        'hasMore': false,
      };
    }),
  ]);
  addTearDown(container.dispose);
  container.read(localeProvider.notifier).state = const Locale('ar');
  await t.pumpWidget(UncontrolledProviderScope(
    container: container,
    child: RepApp(
      home: ClientReceiptUploadScreen(
        companySlug: 'acme',
        appHost: RepAppHost(onLoadState: (_) {}, onChangeCompany: () {}),
      ),
    ),
  ));
  await _settle(t);
  await t.tap(find.byKey(const ValueKey(E2eIds.repMenu)));
  await _settle(t);
  await t.tap(find.byKey(ValueKey(page)));
  await _settle(t);
}

void main() {
  final ar = AppStrings.fromLocale('ar');
  setUp(() {
    CampaignBranchCache.clear();
    SharedPreferences.setMockInitialValues({});
    _chains = _Chains();
    _listed = [];
    _asked = [];
  });

  group('the branch in the campaign', () {
    test('a named one, an unnamed one of the chain, never one of another chain', () {
      final e = _event(_campaign());
      expect(repBranchName(_index(e), _smouha, e), 'سموحة');
      expect(repBranchName(_index(e), _gleem, e), 'جليم');
      expect(repBranchName(_index(e), _other, e), isNull);
    });

    test('the name on the receipts is the stock row\'s', () {
      final e = _event(_campaign(rows: [_row(_gleem, 1, 'جليم (الإسكندرية)')]));
      expect(repBranchName(_index(e), _gleem, e), 'جليم (الإسكندرية)');
    });

    test('nothing is said before the list is read, nor of a campaign of named branches', () {
      final e = _event(_campaign());
      expect(repBranchName(RepBranchStore.indexFor([e]), _gleem, e), isNull);
      expect(repBranchName(RepBranchStore.indexFor([e]), _smouha, e), 'سموحة');
      final named = _event(_campaign(everywhere: false, rows: const []));
      expect(repBranchName(_index(named), _gleem, named), isNull);
    });

    test('a receipt is of it by id, then store code, then the full name', () {
      final e = _event(_campaign());
      bool mine(String id, String name, String number, [PortalBranchOption own = _gleem]) =>
          isReceiptOfUnnamedBranch(own, e, branchId: id, branchName: name, receiptNumber: number);
      expect(mine('fathalla_300', 'x', ''), isTrue);
      expect(mine('fathalla_211', 'جليم', '78/5/300/311226'), isFalse);
      expect(mine('', 'فتح الله', '78/5/300/311226'), isTrue);
      expect(mine('', 'جليم', '78/5/211/311226'), isFalse);
      expect(mine('', 'جليم', '78'), isTrue);
      expect(mine('', 'جليم ميني', '78'), isFalse);
    });
  });

  group('«الرصيد»', () {
    testWidgets('shows an unnamed branch\'s own numbers and what it gave', (t) async {
      await _open(t, E2eIds.promoterGiftBalance, branch: _gleem);
      expect(find.byType(RepStockPage), findsOneWidget);
      expect(find.text(ar.repBranchInNoCampaign), findsNothing);
      expect(find.text(ar.repStockGifts(13)), findsOneWidget);
      await t.tap(find.text(RepLabel.given.ar).last);
      await _settle(t);
      expect(find.text(ar.repStockGifts(4)), findsOneWidget);
      // Never the whole campaign's gifts.
      expect({for (final q in _asked) q.branchName}, {'جليم'});
    });

    testWidgets('a branch with no stock row has 0, not another branch\'s gifts', (t) async {
      await _open(t, E2eIds.promoterGiftBalance,
          branch: _gleem, campaign: _campaign(rows: [_row(_smouha, 7)]));
      expect(find.text(ar.repStockGifts(0)), findsOneWidget);
      expect(find.text(ar.repStockEmpty), findsOneWidget);
      expect(find.text(ar.repBranchInNoCampaign), findsNothing);
    });

    testWidgets('a named branch is as before', (t) async {
      await _open(t, E2eIds.promoterGiftBalance, branch: _mini);
      expect(find.text(ar.repStockGifts(20)), findsOneWidget);
    });
  });

  group('«سجل الفواتير»', () {
    Finder log(Finder f) => find.descendant(of: find.byType(PromoterInvoicesDialog), matching: f);

    testWidgets('opens on an unnamed branch and lists its receipts', (t) async {
      await _open(t, E2eIds.promoterInvoices, branch: _gleem);
      expect(log(find.byType(BranchPickView)), findsNothing);
      expect({for (final c in _listed) c['branchName']}, {'جليم'});
      expect(log(find.textContaining('78/5/300/311226')), findsWidgets);
      await t.pumpWidget(const SizedBox());
    });

    testWidgets('a named branch is as before', (t) async {
      await _open(t, E2eIds.promoterInvoices, branch: _mini);
      expect({for (final c in _listed) c['branchName']}, {'سموحة ميني'});
      await t.pumpWidget(const SizedBox());
    });

    testWidgets('a branch of another chain is not in it', (t) async {
      await _open(t, E2eIds.promoterInvoices, branch: _other);
      expect(log(find.byType(BranchPickView)), findsOneWidget);
      expect(log(find.text(_other.name)), findsNothing);
      expect(_listed, isEmpty);
      await t.pumpWidget(const SizedBox());
    });

    testWidgets('no list, no guess: the rep picks', (t) async {
      _chains.fails = true;
      await _open(t, E2eIds.promoterInvoices, branch: _gleem);
      expect(log(find.byType(BranchPickView)), findsOneWidget);
      expect(_listed, isEmpty);
      await t.pumpWidget(const SizedBox());
    });
  });
}
