import 'dart:async';

import 'package:al_mraay/core/services/firebase_service.dart';
import 'package:al_mraay/core/services/live_data_freshness.dart';
import 'package:al_mraay/core/services/newest_first_source.dart';
import 'package:al_mraay/core/widgets/portal_data_error_view.dart';
import 'package:al_mraay/features/admin/presentation/campaign_reports_screen.dart';
import 'package:al_mraay/features/company_portal/domain/portal_scope.dart';
import 'package:al_mraay/features/company_portal/presentation/company_manager_portal_screen.dart';
import 'package:al_mraay/features/validation/presentation/invoices_log_screen.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// TAG-260: Firestore shares one download between queries that are identical,
/// filter order included. fake_cloud_firestore cannot compare queries, so this
/// one also writes down its filters in the order they were added.
// ignore_for_file: subtype_of_sealed_class
class _Query extends Fake implements CollectionReference<Map<String, dynamic>> {
  _Query(this.inner, this.text, this.gate);
  final Query<Map<String, dynamic>> inner;
  final String text;
  final Future<void> gate;

  @override
  Query<Map<String, dynamic>> where(
    Object field, {
    Object? isEqualTo,
    Object? isNotEqualTo,
    Object? isLessThan,
    Object? isLessThanOrEqualTo,
    Object? isGreaterThan,
    Object? isGreaterThanOrEqualTo,
    Object? arrayContains,
    Iterable<Object?>? arrayContainsAny,
    Iterable<Object?>? whereIn,
    Iterable<Object?>? whereNotIn,
    bool? isNull,
  }) =>
      _Query(
        inner.where(field,
            isEqualTo: isEqualTo,
            isLessThanOrEqualTo: isLessThanOrEqualTo,
            isGreaterThanOrEqualTo: isGreaterThanOrEqualTo),
        '$text|$field=$isEqualTo'
        '${isGreaterThanOrEqualTo == null ? '' : '>='}${isLessThanOrEqualTo == null ? '' : '<='}',
        gate,
      );

  @override
  Query<Map<String, dynamic>> orderBy(Object field, {bool descending = false}) => this;

  @override
  Query<Map<String, dynamic>> limit(int limit) => this;

  @override
  Future<QuerySnapshot<Map<String, dynamic>>> get([GetOptions? options]) => inner.get(options);

  @override
  Stream<QuerySnapshot<Map<String, dynamic>>> snapshots({
    bool includeMetadataChanges = false,
    ListenSource source = ListenSource.defaultSource,
  }) async* {
    await gate;
    yield* inner.snapshots();
  }
}

class _Db extends FakeFirebaseFirestore {
  /// The answer to the `events` queries waits for this.
  final campaigns = Completer<void>();

  @override
  CollectionReference<Map<String, dynamic>> collection(String path) => switch (path) {
        'events' => _Query(super.collection(path), path, campaigns.future),
        'receipts_transactions' => _Query(super.collection(path), path, Future.value()),
        _ => super.collection(path),
      };

  Future<void> addCampaign(String id, String slug, {bool active = true, int day = 1}) =>
      super.collection('events').doc(id).set({
        'eventName': id,
        'companySlug': slug,
        'targetCompany': slug,
        'branchNames': ['سموحة'],
        'isActive': active,
        'isManagerActive': true,
        'isAgencyActive': true,
        'createdAt': Timestamp.fromDate(DateTime(2026, 12, day)),
      });
}

/// Every receipts query that was opened, in order.
class _Source extends LiveQuerySource {
  final List<String> receipts = [];

  @override
  Stream<QuerySnapshot> watch(Query query) {
    if (query is _Query && query.text.startsWith('receipts')) receipts.add(query.text);
    return super.watch(query);
  }

  /// TAG-264: the few newest receipts are a small query of their own.
  @override
  Stream<QuerySnapshot> watchNewest(Query query) => super.watch(query);
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    WholeListSizes.clear();
  });

  late _Db db;
  late _Source source;

  // Not setUp: a Completer made outside the test's fake clock never answers
  // inside it.
  void start() {
    db = _Db();
    source = _Source();
  }

  Widget app(Widget home) => ProviderScope(
        overrides: [
          firestoreProvider.overrideWithValue(db),
          liveQuerySourceProvider.overrideWithValue(source),
        ],
        child: MaterialApp(home: Scaffold(body: home)),
      );

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  Future<void> open(WidgetTester tester, Widget home) async {
    tester.view.physicalSize = const Size(1400, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final old = FlutterError.onError;
    FlutterError.onError = (d) {
      if (!d.exceptionAsString().contains('overflowed')) old?.call(d);
    };
    addTearDown(() => FlutterError.onError = old);
    await tester.pumpWidget(app(home));
    await settle(tester);
  }

  String receiptsOf(String slug, [String? campaign]) =>
      'receipts_transactions|companySlug=$slug${campaign == null ? '' : '|campaignId=$campaign'}';

  group('opening the portal', () {
    for (final ops in [false, true]) {
      testWidgets('no receipts query before the campaigns arrive, then one (${ops ? 'ops' : 'brand'})',
          (tester) async {
        start();
        await db.addCampaign('c1', 'one');
        await open(tester, CompanyManagerPortalScreen(companySlug: 'one', isAgencyOpsMode: ops));
        expect(source.receipts, isEmpty);
        expect(find.byType(ops ? InvoicesLogScreen : CampaignReportsScreen), findsNothing);
        expect(find.byType(CircularProgressIndicator), findsOneWidget);

        db.campaigns.complete();
        await settle(tester);
        expect(source.receipts, [receiptsOf('one', 'c1')]);
        await tester.pump(const Duration(seconds: 11));
        expect(source.receipts, hasLength(1));
        await tester.pumpWidget(const SizedBox());
      });
    }

    testWidgets('several campaigns: the running one, then the newest', (tester) async {
      start();
      await db.addCampaign('old', 'many', day: 1);
      await db.addCampaign('new', 'many', day: 9);
      await db.addCampaign('stopped', 'many', active: false, day: 20);
      db.campaigns.complete();
      await open(tester, const CompanyManagerPortalScreen(companySlug: 'many'));
      expect(source.receipts, [receiptsOf('many', 'new')]);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('a company with no campaigns still opens its sections', (tester) async {
      start();
      db.campaigns.complete();
      await open(tester, const CompanyManagerPortalScreen(companySlug: 'none'));
      expect(find.byType(CampaignReportsScreen), findsOneWidget);
      expect(source.receipts, [receiptsOf('none')]);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('no answer about the campaigns opens the sections after 10 seconds', (tester) async {
      start();
      await open(tester, const CompanyManagerPortalScreen(companySlug: 'silent'));
      await tester.pump(const Duration(seconds: 9));
      expect(source.receipts, isEmpty);
      await tester.pump(const Duration(seconds: 1));
      await settle(tester);
      expect(find.byType(CampaignReportsScreen), findsOneWidget);
      expect(source.receipts, [receiptsOf('silent')]);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('refused campaigns show the error view, no receipts query', (tester) async {
      start();
      db.campaigns.future.ignore();
      await open(tester, const CompanyManagerPortalScreen(companySlug: 'refused'));
      db.campaigns.completeError(FirebaseException(plugin: 'cloud_firestore', code: 'permission-denied'));
      await settle(tester);
      expect(find.byType(PortalDataErrorView), findsOneWidget);
      expect(source.receipts, isEmpty);
      await tester.pumpWidget(const SizedBox());
    });
  });

  testWidgets('analytics and receipts screens open the identical query', (tester) async {
    start();
    await db.addCampaign('c1', 'same');
    db.campaigns.complete();
    await open(
      tester,
      const CampaignReportsScreen(
          lockedCompanySlug: 'same', lockedCompanyName: 'same', initialEventId: 'c1', isEmbedded: true),
    );
    await open(
      tester,
      const InvoicesLogScreen(
          lockedCompanySlug: 'same', lockedCompanyName: 'same', initialEventId: 'c1', isEmbedded: true),
    );
    expect(source.receipts, [receiptsOf('same', 'c1'), receiptsOf('same', 'c1')]);
    await tester.pumpWidget(const SizedBox());
  });

  Future<void> pickDays(WidgetTester tester, String days) async {
    tester
        .widget<SegmentedButton<String>>(find.byKey(const ValueKey('invoices_quick_date_toggle')))
        .onSelectionChanged!({days});
    await settle(tester);
  }

  testWidgets('today and all days share the query in the portal, campaign user too', (tester) async {
    start();
    await db.addCampaign('c1', 'days');
    db.campaigns.complete();
    for (final locked in [null, 'c1']) {
      source.receipts.clear();
      await open(
        tester,
        InvoicesLogScreen(
            key: ValueKey(locked),
            lockedCompanySlug: 'days',
            lockedCompanyName: 'days',
            initialEventId: 'c1',
            lockedEventId: locked,
            isEmbedded: true),
      );
      await pickDays(tester, 'all');
      await pickDays(tester, 'today');
      expect(source.receipts, [receiptsOf('days', 'c1')]);
    }
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('the admin screen still loads the picked days only', (tester) async {
    start();
    await db.addCampaign('c1', 'admin');
    db.campaigns.complete();
    await open(tester, const InvoicesLogScreen());
    expect(source.receipts, isNotEmpty);
    expect(source.receipts, everyElement(allOf(contains('timestamp'), contains('>='), contains('<='))));
    source.receipts.clear();
    await pickDays(tester, 'all');
    expect(source.receipts, isNotEmpty);
    expect(source.receipts, everyElement(isNot(contains('timestamp'))));
    await tester.pumpWidget(const SizedBox());
  });

  test('PortalScope.receipts: company first, then campaign, one spelling of the slug', () {
    start();
    String text(Query q) => (q as _Query).text;
    expect(text(PortalScope.receipts(db, ' Acme ')), receiptsOf('acme'));
    expect(text(PortalScope.receipts(db, 'acme', campaignId: 'c1')), receiptsOf('acme', 'c1'));
    expect(text(PortalScope.receipts(db, 'acme', campaignId: ' ')), receiptsOf('acme'));
  });
}
