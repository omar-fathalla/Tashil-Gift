// TAG-236: «الفواتير» and «الرصيد» ask for the branch before they read
// anything, then offer to pin it. Staff read the picked branch and period only.
import 'dart:async';

import 'package:al_mraay/core/localization/app_strings.dart';
import 'package:al_mraay/core/services/firebase_service.dart';
import 'package:al_mraay/core/services/live_data_freshness.dart';
import 'package:al_mraay/features/admin/domain/event_model.dart';
import 'package:al_mraay/features/client_portal/domain/branch_history.dart';
import 'package:al_mraay/features/client_portal/domain/branch_spend.dart';
import 'package:al_mraay/features/client_portal/domain/staff_receipts.dart';
import 'package:al_mraay/features/client_portal/presentation/widgets/campaign_gift_balance_dialog.dart';
import 'package:al_mraay/features/client_portal/presentation/widgets/promoter_invoices_dialog.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' as kit;
import 'package:shared_preferences/shared_preferences.dart';

const _smouha = 'فرع سموحة';
const _mini = 'فرع سموحة ميني';
const _gleem = 'فرع جليم';

/// Records every read. [hold] keeps the live queries unanswered.
class _Line extends LiveQuerySource {
  final List<Query> watched = [];
  int serverReads = 0;
  int reconnects = 0;
  bool hold = false;
  Object? error;

  @override
  Stream<QuerySnapshot> watch(Query query) {
    watched.add(query);
    if (error case final e?) return Stream.error(e);
    if (hold) return StreamController<QuerySnapshot>().stream;
    return query.snapshots();
  }

  @override
  Future<QuerySnapshot> fetchFromServer(Query query) {
    serverReads++;
    if (error case final e?) return Future.error(e);
    return query.get();
  }

  @override
  Future<QuerySnapshot> fetchFromCache(Query query) => FakeFirebaseFirestore().collection('none').get();

  @override
  Future<void> reconnect(FirebaseFirestore firestore) async => reconnects++;
}

EventModel _event({List<String> names = const [_smouha, _mini, _gleem], bool ids = true}) => EventModel(
      id: 'e1',
      eventName: 'حملة',
      targetCompany: 'شركة',
      companySlug: 'co',
      minimumSpend: 100,
      branchNames: names,
      branchIds: ids ? [for (final (i, _) in names.indexed) 'b${i + 1}'] : const [],
      allocatedPrizes: [
        for (final (i, n) in names.indexed)
          AllocatedPrize(
            giftId: 'cup',
            name: 'كوب',
            allocatedQuantity: 9,
            remainingQuantity: 3 + i,
            branchId: 'b${i + 1}',
            branchName: n,
          ),
      ],
    );

final _dayStart = DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day);

void main() {
  final ar = AppStrings.fromLocale('ar');
  late FakeFirebaseFirestore db;
  late _Line line;
  late List<BranchSpendQuery> spendAsked;
  late List<Map<String, Object?>> historyAsked;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    db = FakeFirebaseFirestore();
    line = _Line();
    spendAsked = [];
    historyAsked = [];
  });

  Future<void> add(
    String number, {
    String? branchId = 'b1',
    String? name = _smouha,
    String? status = 'accepted',
    bool? isValid,
    DateTime? at,
    Map<String, dynamic> more = const {},
  }) =>
      db.collection('receipts_transactions').doc(number).set({
        'campaignId': 'e1',
        'companySlug': 'co',
        'receipt_number': number,
        'branch_id': ?branchId,
        'branch_detected': ?name,
        'status': ?status,
        'is_valid': ?isValid,
        'target_company_total': 100,
        'timestamp': Timestamp.fromDate(at ?? _dayStart.add(const Duration(minutes: 1))),
        ...more,
      });

  Future<void> open(
    WidgetTester tester,
    Widget dialog, {
    bool admin = true,
    MockFirebaseAuth? auth,
    double height = 3000,
    double width = 500,
  }) async {
    tester.view.physicalSize = Size(width, height);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ProviderScope(
      key: UniqueKey(),
      overrides: [
        firestoreProvider.overrideWithValue(db),
        firebaseAuthProvider.overrideWithValue(auth ?? MockFirebaseAuth()),
        if (auth == null) isAdminProvider.overrideWithValue(admin),
        liveQuerySourceProvider.overrideWithValue(line),
        branchReceiptsCallProvider.overrideWithValue((payload) async {
          historyAsked.add(payload);
          return {'receipts': <Object?>[], 'hasMore': false};
        }),
        branchSpendLoaderProvider.overrideWithValue((q) async {
          spendAsked.add(q);
          return const BranchSpend(invoices: 0, gifts: []);
        }),
      ],
      child: MaterialApp(home: Scaffold(body: dialog)),
    ));
    await tester.pumpAndSettle();
  }

  /// Unmounting stops the timers.
  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 30));
  }

  Finder row(String name) => find.byKey(ValueKey('branch_first_$name'));
  Future<void> tap(WidgetTester tester, Finder f) async {
    await tester.ensureVisible(f);
    await tester.pumpAndSettle();
    await tester.tap(f);
    await tester.pumpAndSettle();
  }

  Future<void> pickAll(WidgetTester tester) => tap(tester, find.byKey(const ValueKey('branch_first_all')));
  Future<Object?> pinned() async => (await SharedPreferences.getInstance()).getString('rep_branch_v1:last');

  group('«الفواتير»', () {
    Widget dialog([EventModel? e]) => PromoterInvoicesDialog(event: e ?? _event());

    testWidgets('reads nothing before a branch is picked, then that branch only', (tester) async {
      await add('R1');
      await add('R2', branchId: 'b2', name: _mini);
      await open(tester, dialog());
      expect(find.text(ar.branchFirstTitle), findsOneWidget);
      expect(line.watched, isEmpty);
      expect(line.serverReads, 0);

      await tap(tester, row(_mini));
      expect(find.text('R2'), findsOneWidget);
      expect(find.text('R1'), findsNothing);
      expect(line.watched, hasLength(1));
      expect((await line.watched.single.get()).docs.map((d) => d.id), ['R2']);
      await close(tester);
    });

    testWidgets('every step is drawn in the app\'s colours', (tester) async {
      await add('R1');
      void themed(Finder inside) {
        final context = tester.element(inside);
        final scheme = kit.Theme.of(context).colorScheme;
        final frame = find.ancestor(of: inside, matching: find.byType(kit.Scaffold));
        expect(tester.widget<kit.Scaffold>(frame.first).backgroundColor, scheme.surfaceContainerHigh);
      }

      await open(tester, dialog(), width: 1000);
      themed(row(_smouha));
      await tap(tester, row(_smouha));
      themed(find.text('R1'));
      await close(tester);
    });

    testWidgets('offers to pin; a pinned branch opens at once without asking', (tester) async {
      await add('R1');
      await open(tester, dialog());
      await tap(tester, row(_smouha));
      expect(find.text('تثبّت فرع سموحة؟'), findsOneWidget);
      await tap(tester, find.byKey(const ValueKey('branch_pin_offer_yes')));
      expect(find.byKey(const ValueKey('branch_pin_offer')), findsNothing);
      expect(await pinned(), contains('b1'));

      await open(tester, dialog());
      expect(find.text(ar.branchFirstTitle), findsNothing);
      expect(find.text('R1'), findsOneWidget);
      expect(find.byKey(const ValueKey('branch_pin_offer')), findsNothing);

      // Looking at another branch changes neither the pin nor asks for it.
      await tap(tester, find.byKey(const ValueKey('branch_header_change')));
      await tap(tester, row(_gleem));
      expect(find.byKey(const ValueKey('branch_pin_offer')), findsNothing);
      expect(await pinned(), contains('b1'));
      await close(tester);
    });

    testWidgets('«مش دلوقتي» pins nothing', (tester) async {
      await open(tester, dialog());
      await tap(tester, row(_smouha));
      await tap(tester, find.byKey(const ValueKey('branch_pin_offer_no')));
      expect(find.byKey(const ValueKey('branch_pin_offer')), findsNothing);
      expect(await pinned(), isNull);
      await close(tester);
    });

    testWidgets('one branch is picked by itself; no branches opens on all', (tester) async {
      await add('R1');
      await add('ELSEWHERE', branchId: 'b9', name: _gleem);
      await open(tester, dialog(_event(names: const [_smouha])));
      expect(find.text('R1'), findsOneWidget);
      expect(find.byKey(const ValueKey('branch_header_change')), findsNothing);
      expect(find.text('ELSEWHERE'), findsNothing);

      await open(tester, dialog(_event(names: const [])));
      expect(find.text('R1'), findsOneWidget);
      await close(tester);
    });

    testWidgets('all branches: a receipt without a branch is marked, and is in no branch', (tester) async {
      await add('R1');
      await add('LOST', branchId: '', name: 'سموحه', status: 'rejected');
      await open(tester, dialog());
      await pickAll(tester);
      expect(find.text('LOST'), findsOneWidget);
      expect(find.text(ar.receiptWithoutBranch), findsOneWidget);
      expect(find.textContaining('2 فاتورة'), findsOneWidget);

      await tap(tester, find.byKey(const ValueKey('branch_header_change')));
      await tap(tester, row(_smouha));
      expect(find.text('LOST'), findsNothing);
      expect(find.textContaining('1 فاتورة'), findsOneWidget);
      await close(tester);
    });

    testWidgets('a branch lists a receipt that has is_valid and no status', (tester) async {
      await add('OLD', status: null, isValid: true);
      await open(tester, dialog());
      await tap(tester, row(_smouha));
      expect(find.text('OLD'), findsOneWidget);
      expect(find.text('المعتمدة (1)'), findsOneWidget);
      await close(tester);
    });

    testWidgets('the counts are the listed receipts; under review is not accepted', (tester) async {
      await add('OK');
      await add('NO', status: 'rejected');
      await add('WAIT', status: 'pending_review', isValid: true);
      await add('OLDER', at: _dayStart.subtract(const Duration(hours: 5)));
      await open(tester, dialog());
      await tap(tester, row(_smouha));
      expect(find.text('المعتمدة (1)'), findsOneWidget);
      expect(find.text('المرفوضة (1)'), findsOneWidget);
      expect(find.textContaining('3 فاتورة'), findsOneWidget);
      expect(find.text(ar.receiptUnderReview), findsOneWidget);

      await tap(tester, find.text('المعتمدة (1)'));
      expect(find.text('WAIT'), findsNothing);
      expect(find.text('OK'), findsOneWidget);
      await tap(tester, find.text('المرفوضة (1)'));
      expect(find.text('WAIT'), findsNothing);
      expect(find.text('NO'), findsOneWidget);
      await close(tester);
    });

    testWidgets('search works on the loaded branch without reading again', (tester) async {
      await add('R1');
      await add('R2');
      await open(tester, dialog());
      await tap(tester, row(_smouha));
      final reads = line.serverReads;
      await tester.enterText(find.byType(EditableText), 'r2');
      await tester.pumpAndSettle();
      expect(find.text('R1'), findsNothing);
      expect(find.text('R2'), findsOneWidget);
      expect(line.watched, hasLength(1));
      expect(line.serverReads, reads);
      await close(tester);
    });

    testWidgets('a receipt changed by a recheck shows by itself', (tester) async {
      await add('R1', status: 'rejected');
      await open(tester, dialog());
      await tap(tester, row(_smouha));
      expect(find.text('المرفوضة (1)'), findsOneWidget);
      await add('R1');
      await tester.pumpAndSettle();
      expect(find.text('المعتمدة (1)'), findsOneWidget);
      expect(find.text('المرفوضة (0)'), findsOneWidget);
      await close(tester);
    });

    testWidgets('while the branch loads the newest show, and no number', (tester) async {
      for (var i = 0; i < 30; i++) {
        await add('N${100 + i}', at: _dayStart.add(Duration(seconds: i)));
      }
      line.hold = true;
      await open(tester, dialog());
      await tester.tap(row(_smouha));
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(find.text('N129'), findsOneWidget);
      expect(find.textContaining('… فاتورة'), findsOneWidget);
      expect(find.textContaining('25 فاتورة'), findsNothing);
      await close(tester);
      expect(line.reconnects, 0); // one branch is small
    });

    testWidgets('all branches and all days load by pages', (tester) async {
      for (var i = 0; i < 130; i++) {
        await add('P${1000 + i}', branchId: 'b${i % 3 + 1}', at: _dayStart.subtract(Duration(minutes: i)));
      }
      await open(tester, dialog());
      await pickAll(tester);
      await tap(tester, find.text('الكل').first);
      expect((await line.watched.last.get()).docs, hasLength(100));
      expect(find.textContaining('100+ فاتورة'), findsOneWidget);
      expect(find.text('المعتمدة (100+)'), findsOneWidget);

      final older = find.byKey(const Key('promoter_invoices_older'));
      await tester.scrollUntilVisible(older, 2000, scrollable: find.byType(Scrollable).first, maxScrolls: 200);
      await tap(tester, older);
      expect(older, findsNothing);
      await tester.scrollUntilVisible(find.textContaining('130 فاتورة'), -3000,
          scrollable: find.byType(Scrollable).first, maxScrolls: 200);
      await close(tester);
    });

    testWidgets('a campaign saved without branch ids still shows the branch', (tester) async {
      await add('R1', branchId: null);
      await add('R2', branchId: null, name: _gleem);
      await open(tester, dialog(_event(ids: false)));
      await tap(tester, row(_gleem));
      expect(find.text('R2'), findsOneWidget);
      expect(find.text('R1'), findsNothing);
      expect(find.text(ar.receiptWithoutBranch), findsNothing);
      await close(tester);
    });

    testWidgets('a failure says so and can be tried again', (tester) async {
      await add('R1');
      line.error = FirebaseException(plugin: 'cloud_firestore', code: 'unavailable');
      await open(tester, dialog());
      await tap(tester, row(_smouha));
      expect(find.text('R1'), findsNothing);
      expect(find.textContaining('0 فاتورة'), findsNothing);
      line.error = null;
      await tap(tester, find.text(ar.wheelTryAgain));
      expect(find.text('R1'), findsOneWidget);
      await close(tester);
    });

    testWidgets('a rep still reads this phone\'s receipts and the branch history', (tester) async {
      final auth = MockFirebaseAuth(signedIn: true, mockUser: MockUser(uid: 'rep', isAnonymous: true));
      await add('MINE', more: {'submittedByUid': 'rep'});
      await add('OTHER', more: {'submittedByUid': 'someone'});
      await open(tester, dialog(), auth: auth);
      expect(historyAsked, isEmpty);
      expect(find.text(ar.branchFirstAll), findsOneWidget); // not «أبطأ»
      await tap(tester, row(_smouha));
      expect(find.text('MINE'), findsOneWidget);
      expect(find.text('OTHER'), findsNothing);
      expect(historyAsked.single['branchName'], _smouha);
      expect(line.watched, isEmpty);
      await close(tester);
    });

    testWidgets('a company user who is not staff keeps the old reading', (tester) async {
      final auth = MockFirebaseAuth(
        signedIn: true,
        mockUser: MockUser(uid: 'p', customClaim: {'role': 'partner', 'companySlug': 'co'}),
      );
      await add('R1');
      await open(tester, dialog(), auth: auth);
      await tap(tester, row(_smouha));
      expect(find.text('R1'), findsOneWidget);
      expect(line.watched, isEmpty);
      await close(tester);
    });

    testWidgets('the portal preview is not asked and has no pin', (tester) async {
      await add('R1');
      await open(tester, PromoterInvoicesDialog(event: _event(), isPortalPreview: true));
      expect(find.text(ar.branchFirstTitle), findsNothing);
      expect(find.text('$_smouha (1)'), findsOneWidget);
      expect(find.byKey(const ValueKey('branch_header_pin')), findsNothing);
      expect(line.watched, isEmpty);
      await close(tester);
    });
  });

  group('«الرصيد»', () {
    Future<void> openBalance(WidgetTester tester, EventModel e, {bool preview = false}) async {
      await db.collection('events').doc('e1').set(e.toFirestore());
      await open(tester, CampaignGiftBalanceDialog(event: e, isPortalPreview: preview), height: 1600);
    }

    testWidgets('asks the server only after a branch is picked, then offers the pin', (tester) async {
      await openBalance(tester, _event());
      expect(find.text(ar.branchFirstTitle), findsOneWidget);
      expect(spendAsked, isEmpty);
      expect(find.text(ar.repBranchLeft(4)), findsOneWidget); // known from the campaign

      await tap(tester, row(_mini));
      expect(spendAsked.map((q) => q.branchName), [_mini]);
      await tap(tester, find.byKey(const ValueKey('branch_pin_offer_yes')));
      expect(await pinned(), contains('b2'));

      await openBalance(tester, _event());
      expect(find.text(ar.branchFirstTitle), findsNothing);
      expect(spendAsked.last.branchName, _mini);
      await tap(tester, find.byKey(const ValueKey('branch_header_change')));
      expect(find.text(ar.branchFirstTitle), findsOneWidget);
      await close(tester);
    });

    testWidgets('all branches is asked for only when chosen', (tester) async {
      await openBalance(tester, _event());
      await pickAll(tester);
      expect(spendAsked.map((q) => q.branchName), [null]);
      expect(find.byKey(const ValueKey('branch_header_pin')), findsNothing);
      await close(tester);
    });

    testWidgets('one branch opens at once; the portal preview keeps its menu', (tester) async {
      await openBalance(tester, _event(names: const [_smouha]));
      expect(spendAsked.map((q) => q.branchName), [_smouha]);
      expect(find.byKey(const ValueKey('branch_header_change')), findsNothing);

      spendAsked.clear();
      await openBalance(tester, _event(), preview: true);
      expect(spendAsked.map((q) => q.branchName), [_smouha]);
      expect(find.text(ar.branchFirstTitle), findsNothing);
      await close(tester);
    });
  });

  group('StaffReceipts', () {
    test('all branches over a range load by pages; one day and one branch do not', () {
      final from = DateTime(2026, 12, 27);
      StaffReceiptsView view({List<String> ids = const [], int days = 1, bool all = false}) => StaffReceiptsView(
            campaignId: 'e1',
            branchIds: ids,
            from: all ? null : from,
            until: all ? null : DateTime(2026, 12, 27 + days),
          );
      expect(view().isPaged, isFalse);
      expect(view(days: 2).isPaged, isTrue);
      expect(view(all: true).isPaged, isTrue);
      expect(view(ids: ['b1'], all: true).isPaged, isFalse);
      expect(view(), view());
      expect(view(), isNot(view(days: 2)));
    });

    test('new receipts keep the ones they push out; a deleted one goes', () async {
      final start = DateTime(2026, 12, 1);
      for (var i = 0; i < 100; i++) {
        await add('L$i', at: start.add(Duration(minutes: i)));
      }
      final receipts = StaffReceipts(
        firestore: db,
        source: line,
        view: const StaffReceiptsView(campaignId: 'e1'),
        onChanged: () {},
      );
      Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 20));
      await settle();
      expect(receipts.docs, hasLength(100));
      await add('NEW', at: start.add(const Duration(days: 1)));
      await settle();
      expect(receipts.docs.map((d) => d.id), containsAll(['NEW', 'L0']));
      expect(receipts.docs, hasLength(101));
      await db.collection('receipts_transactions').doc('L50').delete();
      await settle();
      expect(receipts.docs.map((d) => d.id), isNot(contains('L50')));
      expect(receipts.docs, hasLength(100));
      receipts.close();
    });

    test('closing an unfinished load of all branches drops the connection', () async {
      line.hold = true;
      StaffReceipts(
        firestore: db,
        source: line,
        view: const StaffReceiptsView(campaignId: 'e1'),
        onChanged: () {},
      ).close();
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(line.reconnects, 1);
    });
  });
}
