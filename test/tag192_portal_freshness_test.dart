import 'dart:async';

import 'package:al_mraay/core/widgets/portal_screen_header_card.dart';
import 'package:al_mraay/core/services/firebase_service.dart';
import 'package:al_mraay/core/services/live_data_freshness.dart';
import 'package:al_mraay/core/services/newest_first_source.dart';
import 'package:al_mraay/core/utils/browser_online.dart';
import 'package:al_mraay/features/admin/domain/event_model.dart';
import 'package:al_mraay/features/admin/presentation/campaign_reports_screen.dart';
import 'package:al_mraay/features/company_portal/domain/portal_branch_filter.dart';
import 'package:al_mraay/features/company_portal/presentation/widgets/portal_branch_scope.dart';
import 'package:al_mraay/features/validation/presentation/invoices_log_screen.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _savedText = 'أرقام محفوظة على الجهاز، بنحدّثها…';
const _slowText = 'الأرقام الجديدة لسه بتتحمّل من السيرفر…';
const _offlineText = 'الأرقام دي ممكن تكون قديمة، راجع النت.';

class _Metadata implements SnapshotMetadata {
  _Metadata(this.isFromCache);
  @override
  final bool isFromCache;
  @override
  bool get hasPendingWrites => false;
}

class _Snapshot implements QuerySnapshot<Object?> {
  _Snapshot(this.docs, {required bool fromCache}) : metadata = _Metadata(fromCache);
  @override
  final List<QueryDocumentSnapshot<Object?>> docs;
  @override
  final SnapshotMetadata metadata;
  @override
  int get size => docs.length;
  @override
  List<DocumentChange<Object?>> get docChanges => const [];
}

/// A live query under the control of the test: one stream per [watch].
class _FakeSource extends LiveQuerySource {
  final List<StreamController<QuerySnapshot>> streams = [];
  int serverCalls = 0;
  Future<QuerySnapshot> Function()? server;

  StreamController<QuerySnapshot> get last => streams.last;

  @override
  Stream<QuerySnapshot> watch(Query query) {
    streams.add(StreamController<QuerySnapshot>.broadcast());
    return streams.last.stream;
  }

  /// TAG-264: these tests are about the whole list, so it opens at once.
  @override
  Stream<QuerySnapshot> watchNewest(Query query) => Stream.error('not used here');

  @override
  Future<QuerySnapshot> fetchFromServer(Query query) {
    serverCalls++;
    return server!();
  }
}

var _campaigns = 0;

/// The screens keep receipts in static maps, so every test uses new ids.
class _World {
  final firestore = FakeFirebaseFirestore();
  final source = _FakeSource();
  final String slug = 'brand${++_campaigns}';
  late final String campaign = '$slug-a';
  late final String otherCampaign = '$slug-b';

  Future<void> init() async {
    for (final id in [campaign, otherCampaign]) {
      await firestore.collection('events').doc(id).set({
        'eventName': id,
        'companySlug': slug,
        'targetCompany': slug,
        'branchNames': ['سموحة'],
        'isActive': true,
      });
    }
  }

  /// [accepted] of [total] receipts, always with the same ids.
  Future<_Snapshot> receipts(int total, int accepted,
      {required bool fromCache, String? campaignId, DateTime? day, String? branchId}) async {
    final date = day ?? DateTime.now();
    final store = FakeFirebaseFirestore();
    for (var i = 0; i < total; i++) {
      final ok = i < accepted;
      await store.collection('r').doc('r${i.toString().padLeft(4, '0')}').set({
        'campaignId': campaignId ?? campaign,
        'companySlug': slug,
        'status': ok ? 'accepted' : 'rejected',
        'is_valid': ok,
        'receipt_number': '$i',
        'receipt_date': '${date.year}-${date.month}-${date.day}',
        'timestamp': Timestamp.fromDate(date),
        'target_company_total': 100.0,
        'branch_detected': 'سموحة',
        'branch_id': ?branchId,
        'extracted_products': const [],
      });
    }
    final docs = (await store.collection('r').get()).docs;
    return _Snapshot(docs, fromCache: fromCache);
  }

  /// False opens the real query source on the fake database.
  bool controlled = true;

  Widget _app(Widget home) => ProviderScope(
        overrides: [
          firestoreProvider.overrideWithValue(firestore),
          if (controlled) liveQuerySourceProvider.overrideWithValue(source),
        ],
        child: MaterialApp(home: Scaffold(body: home)),
      );

  Widget reports() => _app(CampaignReportsScreen(
        lockedCompanySlug: slug,
        lockedCompanyName: slug,
        initialEventId: campaign,
        isEmbedded: true,
      ));

  /// The screen inside the brand portal, with one branch picked (TAG-193).
  Widget inBranch(Widget Function() screen, {VoidCallback? onClear}) {
    const smouha = PortalBranchOption(id: 'b1', name: 'سموحة');
    final event = EventModel(
      id: campaign,
      eventName: campaign,
      targetCompany: slug,
      companySlug: slug,
      minimumSpend: 0,
      requiredProducts: const [],
      branchIds: const ['b1', 'b2'],
      branchNames: const ['سموحة', 'ميامي'],
    );
    return PortalBranchScope(
      index: PortalBranchIndex.build([event]),
      branch: smouha,
      onPick: () {},
      onClear: onClear ?? () {},
      child: screen(),
    );
  }

  /// A whole list was confirmed on this device before, so a copy shows (TAG-264).
  Widget invoices() {
    SharedPreferences.setMockInitialValues({'portal_whole_list_${slug}_${campaign}_any': 1});
    return _app(InvoicesLogScreen(
        lockedCompanySlug: slug,
        lockedCompanyName: slug,
        initialEventId: campaign,
        isEmbedded: true,
      ));
  }
}

/// Rows older than TAG-192 overflow with the wide test font. An overflow in the
/// two TAG-192 widgets still fails the test.
void _ignoreOldRowOverflows() {
  final original = FlutterError.onError;
  FlutterError.onError = (details) {
    final text = details.toString();
    if (text.contains('A RenderFlex overflowed by') &&
        !text.contains('report_scope_line.dart') &&
        !text.contains('saved_data_notice.dart')) {
      return;
    }
    original?.call(details);
  };
  addTearDown(() => FlutterError.onError = original);
}

Future<_World> _pump(
  WidgetTester tester,
  Widget Function(_World) screen, {
  Size size = const Size(1280, 1200),
}) async {
  _ignoreOldRowOverflows();
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final world = _World();
  await world.init();
  await tester.pumpWidget(screen(world));
  await _settle(tester);
  return world;
}

/// pumpAndSettle never ends here: the notice has a spinner.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

Future<void> _emit(WidgetTester tester, _World w, QuerySnapshot snapshot) async {
  w.source.last.add(snapshot);
  await _settle(tester);
}

Finder _scanned(int n) => find.text('من إجمالي $n فاتورة مفحوصة');

bool _exportEnabled(WidgetTester tester, IconData icon) {
  final button = find.ancestor(
      of: find.byIcon(icon), matching: find.byWidgetPredicate((w) => w is ButtonStyleButton));
  return tester.widget<ButtonStyleButton>(button.first).enabled;
}

void _expectExports(WidgetTester tester, {required bool open}) {
  expect(_exportEnabled(tester, Icons.table_chart_rounded), open, reason: 'Excel');
  expect(_exportEnabled(tester, Icons.description_rounded), open, reason: 'CSV');
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    WholeListSizes.clear();
  });

  group('CampaignReportsScreen', () {
    testWidgets('saved 18/0 is marked and not exportable until the server says 174/55', (tester) async {
      final w = await _pump(tester, (w) => w.reports());
      await _emit(tester, w, await w.receipts(18, 0, fromCache: true));

      expect(_scanned(18), findsOneWidget);
      expect(find.text(_savedText), findsOneWidget);
      _expectExports(tester, open: false);

      await tester.pump(LiveDataFreshness.slowAfter);
      expect(find.text(_slowText), findsOneWidget);
      expect(find.text('حدّث'), findsOneWidget);
      _expectExports(tester, open: false);

      // No tap: the new numbers replace the old ones by themselves.
      await _emit(tester, w, await w.receipts(174, 55, fromCache: false));
      expect(_scanned(174), findsOneWidget);
      expect(find.text('55'), findsOneWidget);
      expect(find.text(_savedText), findsNothing);
      expect(find.text(_slowText), findsNothing);
      _expectExports(tester, open: true);

      await tester.pump(LiveDataFreshness.slowAfter * 2);
      expect(find.text(_slowText), findsNothing);
    });

    testWidgets('reopened while the stream is still waiting counts as saved', (tester) async {
      final w = await _pump(tester, (w) => w.reports());
      await _emit(tester, w, await w.receipts(18, 0, fromCache: false));
      _expectExports(tester, open: true);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(w.reports());
      await _settle(tester);
      expect(_scanned(18), findsOneWidget);
      expect(find.text(_savedText), findsOneWidget);
      _expectExports(tester, open: false);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('an empty answer replaces saved receipts only when it is from the server', (tester) async {
      final w = await _pump(tester, (w) => w.reports());
      await _emit(tester, w, await w.receipts(18, 0, fromCache: true));
      await _emit(tester, w, _Snapshot(const [], fromCache: true));
      expect(_scanned(18), findsOneWidget);
      await _emit(tester, w, _Snapshot(const [], fromCache: false));
      expect(_scanned(0), findsOneWidget);
      expect(find.text(_savedText), findsNothing);
    });

    testWidgets('same ids and count with another status are counted again', (tester) async {
      final w = await _pump(tester, (w) => w.reports());
      await _emit(tester, w, await w.receipts(18, 0, fromCache: true));
      await _emit(tester, w, await w.receipts(18, 7, fromCache: false));
      expect(find.text('7'), findsOneWidget);
    });

    testWidgets('a failed update keeps the saved numbers and says so; refresh asks the server', (tester) async {
      final w = await _pump(tester, (w) => w.reports());
      await _emit(tester, w, await w.receipts(18, 0, fromCache: true));
      w.source.last.addError(FirebaseException(plugin: 'firestore', code: 'permission-denied'));
      await _settle(tester);
      expect(_scanned(18), findsOneWidget);
      expect(find.textContaining('مفيش صلاحية'), findsOneWidget);
      _expectExports(tester, open: false);

      // The server does not answer: the reason is shown, not hidden.
      w.source.server = () => Completer<QuerySnapshot>().future;
      await tester.tap(find.text('حدّث'));
      await tester.pump();
      expect(find.text(_savedText), findsOneWidget);
      await tester.pump(LiveDataFreshness.refreshTimeout);
      await _settle(tester);
      expect(find.textContaining('السيرفر اتأخر في الرد'), findsOneWidget);
      // Offline is a fact the user can act on.
      browserOnline.value = false;
      await _settle(tester);
      expect(find.textContaining('راجع النت'), findsOneWidget);
      browserOnline.value = true;
      expect(w.source.streams, hasLength(1));

      // It answers: new numbers, a new subscription and a new timer.
      final fresh = await w.receipts(174, 55, fromCache: false);
      w.source.server = () async => fresh;
      await tester.tap(find.text('حدّث'));
      await _settle(tester);
      expect(w.source.serverCalls, 2);
      expect(w.source.streams, hasLength(2));
      expect(_scanned(174), findsOneWidget);
      await tester.pump(LiveDataFreshness.slowAfter);
      expect(find.text(_slowText), findsOneWidget);
      await _emit(tester, w, fresh);
      _expectExports(tester, open: true);
    });

    testWidgets('a refresh that times out while the live query is loading is slow, not failed', (tester) async {
      addTearDown(() => browserOnline.value = true);
      final w = await _pump(tester, (w) => w.reports());
      await _emit(tester, w, await w.receipts(18, 0, fromCache: true));
      await tester.pump(LiveDataFreshness.slowAfter);
      w.source.server = () => Completer<QuerySnapshot>().future;
      await tester.tap(find.text('حدّث'));
      await tester.pump(LiveDataFreshness.refreshTimeout);
      await _settle(tester);
      expect(find.text(_slowText), findsOneWidget);
      expect(find.textContaining('راجع النت'), findsNothing);
      expect(find.byIcon(Icons.cloud_off_rounded), findsNothing);
      expect(find.text('حدّث'), findsOneWidget);
      _expectExports(tester, open: false);

      browserOnline.value = false;
      await _settle(tester);
      expect(find.text(_offlineText), findsOneWidget);
      _expectExports(tester, open: false);

      // The browser itself knows there is no server.
      w.source.server = () async => throw FirebaseException(plugin: 'firestore', code: 'unavailable');
      browserOnline.value = true;
      await _settle(tester);
      await tester.tap(find.text('حدّث'));
      await _settle(tester);
      expect(find.textContaining('السيرفر مش بيرد. راجع النت'), findsOneWidget);

      // The live query arrives by itself.
      await _emit(tester, w, await w.receipts(174, 55, fromCache: false));
      expect(find.textContaining('راجع النت'), findsNothing);
      _expectExports(tester, open: true);
    });

    testWidgets('changing the campaign drops the old timer, events and numbers', (tester) async {
      final w = await _pump(tester, (w) => w.reports());
      await _emit(tester, w, await w.receipts(18, 0, fromCache: true));
      await tester.pump(const Duration(seconds: 8));
      final old = w.source.last;

      // Only the user changes the campaign of an open tab (TAG-310).
      tester.widget<PortalScreenHeaderCard>(find.byType(PortalScreenHeaderCard)).onEventChanged(w.otherCampaign);
      await _settle(tester);
      // Nothing saved for this campaign: loading, not «0 of 0».
      expect(_scanned(0), findsNothing);
      expect(_scanned(18), findsNothing);

      await _emit(tester, w, await w.receipts(5, 1, fromCache: true, campaignId: w.otherCampaign));
      old.add(await w.receipts(174, 55, fromCache: false));
      await tester.pump(const Duration(seconds: 3));
      expect(_scanned(5), findsOneWidget);
      expect(find.text(_savedText), findsOneWidget);
      expect(find.text(_slowText), findsNothing);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('losing the connection after a confirmation marks the numbers again', (tester) async {
      final w = await _pump(tester, (w) => w.reports());
      await _emit(tester, w, await w.receipts(18, 3, fromCache: false));
      await _emit(tester, w, await w.receipts(18, 3, fromCache: true));
      expect(find.text(_savedText), findsOneWidget);
      _expectExports(tester, open: false);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('phone: one day shows its date above the cards and «اعرض الإجمالي» goes back', (tester) async {
      final w = await _pump(tester, (w) => w.reports(), size: const Size(360, 760));
      final all = [
        ...(await w.receipts(6, 4, fromCache: false, day: DateTime(2026, 1, 5))).docs,
        ...(await w.receipts(2, 2, fromCache: false)).docs,
      ];
      await _emit(tester, w, _Snapshot(all, fromCache: false));
      expect(find.text('إجمالي الحملة'), findsOneWidget);
      expect(find.text('اعرض الإجمالي'), findsNothing);
      expect(_scanned(8), findsOneWidget);

      final days = find.text('أيام');
      await tester.ensureVisible(days.first);
      await _settle(tester);
      await tester.tap(days.first);
      await _settle(tester);
      final now = DateTime.now();
      expect(find.textContaining('${now.year} بس', skipOffstage: false), findsOneWidget);
      expect(find.text('من 2 فاتورة في اليوم ده', skipOffstage: false), findsOneWidget);

      await tester.ensureVisible(find.text('اعرض الإجمالي', skipOffstage: false));
      await _settle(tester);
      await tester.tap(find.text('اعرض الإجمالي'));
      await _settle(tester);
      expect(find.text('إجمالي الحملة', skipOffstage: false), findsOneWidget);
      expect(find.text('من إجمالي 8 فاتورة مفحوصة', skipOffstage: false), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('with a branch picked in the portal', () {
    Future<_Snapshot> twoBranches(_World w, {required bool fromCache}) async => _Snapshot([
          ...(await w.receipts(6, 4, fromCache: fromCache, branchId: 'b1', day: DateTime(2026, 1, 5))).docs,
          ...(await w.receipts(2, 2, fromCache: fromCache, branchId: 'b1')).docs,
          ...(await w.receipts(7, 7, fromCache: fromCache, branchId: 'b2')).docs,
        ], fromCache: fromCache);

    testWidgets('phone: one line says branch and period; a picked day has its own line', (tester) async {
      final w = await _pump(tester, (w) => w.inBranch(w.reports), size: const Size(360, 760));
      await _emit(tester, w, await twoBranches(w, fromCache: true));
      expect(find.text('فرع سموحة بس • كل الأيام'), findsOneWidget);
      expect(find.text('إجمالي الحملة'), findsNothing);
      expect(find.text(_savedText), findsOneWidget);
      expect(_scanned(8), findsOneWidget);

      await _emit(tester, w, await twoBranches(w, fromCache: false));
      expect(find.text(_savedText), findsNothing);

      final days = find.text('أيام');
      await tester.ensureVisible(days.first);
      await _settle(tester);
      await tester.tap(days.first);
      await _settle(tester);
      expect(find.text('من 2 فاتورة في اليوم ده', skipOffstage: false), findsOneWidget);
      expect(find.text('فرع سموحة بس', skipOffstage: false), findsOneWidget);
      expect(find.textContaining('${DateTime.now().year} بس', skipOffstage: false), findsOneWidget);

      await tester.ensureVisible(find.text('اعرض الإجمالي', skipOffstage: false));
      await _settle(tester);
      await tester.tap(find.text('اعرض الإجمالي'));
      await _settle(tester);
      expect(find.text('فرع سموحة بس • كل الأيام', skipOffstage: false), findsOneWidget);
      expect(_scanned(8), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('exports stay locked on saved numbers', (tester) async {
      final w = await _pump(tester, (w) => w.inBranch(w.reports));
      await _emit(tester, w, await twoBranches(w, fromCache: true));
      _expectExports(tester, open: false);
      await _emit(tester, w, await twoBranches(w, fromCache: false));
      _expectExports(tester, open: true);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('the invoices screen shows the notice and the branch line together', (tester) async {
      final w = await _pump(tester, (w) => w.inBranch(w.invoices));
      await _emit(tester, w, await twoBranches(w, fromCache: true));
      expect(find.text(_savedText), findsOneWidget);
      expect(find.text('فرع سموحة بس'), findsOneWidget);
      await _emit(tester, w, await twoBranches(w, fromCache: false));
      expect(find.text(_savedText), findsNothing);
      expect(find.text('فرع سموحة بس'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });
  });

  testWidgets('the real query source opens both screens confirmed', (tester) async {
    for (final screen in <Widget Function(_World)>[(w) => w.reports(), (w) => w.invoices()]) {
      await _pump(tester, (w) {
        w.controlled = false;
        return screen(w);
      });
      expect(tester.takeException(), isNull);
      expect(find.text(_savedText), findsNothing);
      expect(find.byType(LinearProgressIndicator), findsNothing);
      await tester.pumpWidget(const SizedBox());
    }
  });

  group('InvoicesLogScreen', () {
    for (final size in const [Size(1280, 1200), Size(360, 760)]) {
      testWidgets('saved, slow, export blocked, then confirmed at ${size.width}', (tester) async {
        final w = await _pump(tester, (w) => w.invoices(), size: size);
        await _emit(tester, w, await w.receipts(3, 1, fromCache: true));
        expect(find.text(_savedText), findsOneWidget);
        await tester.pump(LiveDataFreshness.slowAfter);
        expect(find.text(_slowText), findsOneWidget);

        final csv = find.textContaining('CSV');
        await tester.ensureVisible(csv.first);
        await tester.tap(csv.first, warnIfMissed: false);
        await _settle(tester);
        final menuItem = find.textContaining('تصدير جدول الفواتير');
        if (menuItem.evaluate().isNotEmpty) {
          await tester.tap(menuItem.first);
          await _settle(tester);
        }
        expect(find.textContaining('التصدير هيفتح'), findsOneWidget);

        await _emit(tester, w, await w.receipts(9, 4, fromCache: false));
        expect(find.text(_slowText, skipOffstage: false), findsNothing);
        expect(find.text('4', skipOffstage: false), findsWidgets);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('an error with nothing saved offers a retry', (tester) async {
      final w = await _pump(tester, (w) => w.invoices());
      w.source.last.addError(FirebaseException(plugin: 'firestore', code: 'unavailable'));
      await _settle(tester);
      await tester.tap(find.text('إعادة المحاولة'));
      await _settle(tester);
      expect(w.source.streams, hasLength(2));
      await _emit(tester, w, await w.receipts(9, 4, fromCache: false));
      expect(find.text('إعادة المحاولة'), findsNothing);
      expect(find.text('4', skipOffstage: false), findsWidgets);
    });

    testWidgets('error with saved receipts warns; confirmed empty clears them', (tester) async {
      final w = await _pump(tester, (w) => w.invoices());
      await _emit(tester, w, await w.receipts(3, 3, fromCache: true));
      w.source.last.addError(FirebaseException(plugin: 'firestore', code: 'unavailable'));
      await _settle(tester);
      expect(find.textContaining('السيرفر مش بيرد'), findsOneWidget);

      final empty = _Snapshot(const [], fromCache: false);
      w.source.server = () async => empty;
      await tester.tap(find.text('حدّث'));
      await _settle(tester);
      await _emit(tester, w, empty);
      expect(find.textContaining('التحديث فشل'), findsNothing);
      expect(find.text('3'), findsNothing);
    });
  });
}
