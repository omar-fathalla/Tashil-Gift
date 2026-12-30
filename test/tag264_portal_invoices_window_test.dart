import 'dart:async';

import 'package:al_mraay/core/services/firebase_service.dart';
import 'package:al_mraay/core/services/live_data_freshness.dart';
import 'package:al_mraay/core/services/newest_first_source.dart';
import 'package:al_mraay/core/utils/browser_online.dart';
import 'package:al_mraay/features/validation/presentation/invoices_log_screen.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _newestOnlyText = 'دي أحدث الفواتير بس. الباقي لسه بيتحمّل، والإجماليات هتظهر لما يكمل.';
const _older = 'فواتير أقدم';

class _Metadata implements SnapshotMetadata {
  _Metadata(this.isFromCache);
  @override
  final bool isFromCache;
  @override
  bool get hasPendingWrites => false;
}

class _Saved implements QuerySnapshot<Object?> {
  _Saved(this.docs);
  @override
  final List<QueryDocumentSnapshot<Object?>> docs;
  @override
  SnapshotMetadata get metadata => _Metadata(true);
  @override
  int get size => docs.length;
  @override
  List<DocumentChange<Object?>> get docChanges => const [];
}

/// The newest receipts are live; the whole list answers on [release].
class _Line extends LiveQuerySource {
  final List<String> calls = [];
  final List<Query> whole = [];
  final List<Query> newest = [];
  bool newestFails = false;
  bool newestSilent = false;
  StreamController<QuerySnapshot>? _live;

  @override
  Stream<QuerySnapshot> watchNewest(Query query) {
    calls.add('newest');
    newest.add(query);
    if (newestFails) {
      return Stream.error(FirebaseException(plugin: 'firestore', code: 'failed-precondition'));
    }
    return newestSilent ? StreamController<QuerySnapshot>().stream : query.snapshots();
  }

  @override
  Stream<QuerySnapshot> watch(Query query) {
    calls.add('whole');
    whole.add(query);
    _live = StreamController<QuerySnapshot>(onCancel: () => calls.add('closed'));
    return _live!.stream;
  }

  @override
  Future<void> reconnect(FirebaseFirestore firestore) async => calls.add('reconnect');

  Future<void> release() async => _live!.add(await whole.last.get());

  void saved(List<QueryDocumentSnapshot> docs) => _live!.add(_Saved(docs));
}

var _worlds = 0;

class _World {
  final firestore = FakeFirebaseFirestore();
  final line = _Line();
  final String slug = 'window${++_worlds}';
  final now = DateTime.now();

  CollectionReference<Map<String, dynamic>> get receipts => firestore.collection('receipts_transactions');

  Future<void> add(String number, DateTime at, {String status = 'accepted', String? company}) =>
      receipts.doc(number).set({
        'campaignId': '$slug-a',
        'companySlug': company ?? slug,
        'targetCompany': slug,
        'status': status,
        'is_valid': status == 'accepted',
        'receipt_number': number,
        'receipt_date': '2026-12-27',
        'timestamp': Timestamp.fromDate(at),
        'target_company_total': 100.0,
        'branch_detected': 'سموحة',
        'extracted_products': const [],
      });

  /// n1 is the newest.
  Future<void> addMany(int count, {DateTime? from}) async {
    final start = from ?? now;
    for (var i = 1; i <= count; i++) {
      await add('n$i', start.subtract(Duration(milliseconds: i)));
    }
  }

  Future<void> open(WidgetTester tester, {Size size = const Size(1400, 6000), String? lockedEvent}) async {
    final original = FlutterError.onError;
    FlutterError.onError = (details) {
      if (!details.toString().contains('A RenderFlex overflowed by')) original?.call(details);
    };
    addTearDown(() => FlutterError.onError = original);
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await firestore.collection('events').doc('$slug-a').set({
      'eventName': slug,
      'companySlug': slug,
      'targetCompany': slug,
      'branchNames': ['سموحة'],
      'isActive': true,
    });
    await tester.pumpWidget(ProviderScope(
      key: UniqueKey(),
      overrides: [
        firestoreProvider.overrideWithValue(firestore),
        liveQuerySourceProvider.overrideWithValue(line),
      ],
      child: MaterialApp(
        home: InvoicesLogScreen(
          lockedCompanySlug: slug,
          lockedCompanyName: slug,
          initialEventId: '$slug-a',
          lockedEventId: lockedEvent,
          isEmbedded: true,
        ),
      ),
    ));
    await settle(tester);
  }

  /// The server confirmed a whole list of [size] on this device before.
  void savedBefore(int size) =>
      SharedPreferences.setMockInitialValues({'portal_whole_list_${slug}_$slug-a_any': size});

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 40));
  }
}

Future<void> _older50(WidgetTester tester, _World w) async {
  await tester.ensureVisible(find.text(_older));
  await tester.tap(find.text(_older));
  await w.settle(tester);
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    WholeListSizes.clear();
  });

  group('NewestWindow', () {
    late _World w;
    late List<String> listed;
    late NewestWindow window;

    Future<void> tick() => Future<void>.delayed(const Duration(milliseconds: 20));

    Future<void> start() async {
      listed = [];
      window = NewestWindow(
        w.line,
        w.receipts.where('companySlug', isEqualTo: w.slug).orderBy('timestamp', descending: true),
        onDocs: (docs) => listed = [for (final d in docs) d.id],
      )..open();
      await window.started;
      await tick();
    }

    setUp(() => w = _World());
    tearDown(() => window.close());

    test('120 receipts come as 50, 100 and 120, each once', () async {
      await w.addMany(120);
      await start();
      for (final count in [50, 100, 120]) {
        expect(listed, [for (var i = 1; i <= count; i++) 'n$i']);
        expect(window.isFull, count < 120);
        if (window.isFull) await window.grow();
      }
    });

    test('a new receipt after the second step hides nothing between the steps', () async {
      await w.addMany(120);
      await start();
      await window.grow();
      await w.add('new', w.now.add(const Duration(minutes: 1)));
      await tick();
      expect(listed, ['new', for (var i = 1; i <= 99; i++) 'n$i']);
      await window.grow();
      expect(listed, ['new', for (var i = 1; i <= 120; i++) 'n$i']);
    });

    test('receipts of the same moment on the edge of a step are all listed', () async {
      for (var i = 0; i < 60; i++) {
        await w.add('s$i', w.now);
      }
      await start();
      await window.grow();
      expect(listed.toSet(), {for (var i = 0; i < 60; i++) 's$i'});
      expect(listed, hasLength(60));
    });

    test('a change and a delete in an older step arrive', () async {
      await w.addMany(90);
      await start();
      await window.grow();
      await w.receipts.doc('n80').delete();
      await tick();
      expect(listed, hasLength(89));
      expect(listed, isNot(contains('n80')));
    });

    test('a failed step keeps the list', () async {
      await w.addMany(90);
      await start();
      w.line.newestFails = true;
      await expectLater(window.grow(), throwsA(isA<FirebaseException>()));
      expect(listed, hasLength(50));
      await w.add('new', w.now.add(const Duration(minutes: 1)));
      await tick();
      expect(listed.first, 'new');
      expect(window.isFull, isTrue);
    });
  });

  testWidgets('50 receipts show before the whole list, without totals', (tester) async {
    final w = _World();
    await w.addMany(120);
    await w.add('other', w.now, company: 'someone-else');
    await w.open(tester);

    expect(w.line.calls, ['newest', 'whole']);
    expect(find.text(_newestOnlyText), findsOneWidget);
    expect(find.text('…'), findsAtLeastNWidgets(4));
    expect(find.text('50'), findsNothing);
    expect(find.textContaining('n1'), findsWidgets);
    expect(find.textContaining('other'), findsNothing);

    await w.line.release();
    await w.settle(tester);
    expect(find.text(_newestOnlyText), findsNothing);
    expect(find.text('…'), findsNothing);
    expect(find.text('120'), findsWidgets);
    expect(find.text(_older), findsNothing);
    await w.close(tester);
  });

  testWidgets('«older» answers while the whole list is loading', (tester) async {
    final w = _World();
    await w.addMany(120);
    await w.open(tester, size: const Size(700, 60000));
    expect(find.text(_older), findsNothing, reason: '25 of the 50 are not shown yet');
    await tester.tap(find.text('عرض 25 فاتورة إضافية'));
    await w.settle(tester);
    w.line.calls.clear();

    await _older50(tester, w);
    // The large download stops first, and starts again after the answer.
    expect(w.line.calls, ['closed', 'reconnect', 'newest', 'whole']);
    expect(find.textContaining('n75'), findsWidgets);
    expect(find.text('…'), findsAtLeastNWidgets(4));

    await w.line.release();
    await w.settle(tester);
    expect(find.text('120'), findsWidgets);
    await w.close(tester);
  });

  testWidgets('a missing index falls back to the whole list at once', (tester) async {
    final w = _World()..line.newestFails = true;
    await w.addMany(3);
    await w.open(tester);
    expect(w.line.calls, ['newest', 'whole']);
    await w.line.release();
    await w.settle(tester);
    expect(find.text('3'), findsWidgets);
    expect(tester.takeException(), isNull);
    await w.close(tester);
  });

  testWidgets('no answer for the newest does not hold the whole list back', (tester) async {
    final w = _World()..line.newestSilent = true;
    await w.addMany(3);
    await w.open(tester);
    expect(w.line.calls, ['newest']);
    await tester.pump(NewestWindow.headStart);
    await w.settle(tester);
    expect(w.line.calls, ['newest', 'whole']);
    await w.close(tester);
  });

  testWidgets('offline: the whole saved list opens at once with its totals', (tester) async {
    browserOnline.value = false;
    addTearDown(() => browserOnline.value = true);
    final w = _World()..line.newestSilent = true;
    await w.addMany(60);
    w.savedBefore(60);
    await w.open(tester);
    expect(w.line.calls, ['whole']);
    w.line.saved((await w.receipts.get()).docs);
    await w.settle(tester);
    expect(find.text('60'), findsWidgets);
    expect(find.text('…'), findsNothing);
    await w.close(tester);
  });

  testWidgets('receipts other queries left on the device never make a total', (tester) async {
    final w = _World();
    await w.addMany(120);
    await w.open(tester);
    // More than the newest 50, but not the whole list: the server never
    // confirmed one on this device.
    final left = await w.receipts.orderBy('timestamp', descending: true).limit(70).get();
    w.line.saved(left.docs);
    await w.settle(tester);
    expect(find.text('70'), findsNothing);
    expect(find.text('…'), findsAtLeastNWidgets(4));
    expect(find.text(_newestOnlyText), findsOneWidget);
    // Still not after the "slow" notice.
    await tester.pump(LiveDataFreshness.slowAfter);
    expect(find.text('…'), findsAtLeastNWidgets(4));

    await w.line.release();
    await w.settle(tester);
    expect(find.text('120'), findsWidgets);
    expect((await SharedPreferences.getInstance()).getInt('portal_whole_list_${w.slug}_${w.slug}-a_any'), 120);
    await w.close(tester);
  });

  testWidgets('a whole list saved before shows its totals as saved', (tester) async {
    final w = _World()..savedBefore(120);
    await w.addMany(120);
    await w.open(tester);
    expect(w.line.calls, ['whole'], reason: 'only the changes are downloaded');
    w.line.saved((await w.receipts.limit(119).get()).docs);
    await w.settle(tester);
    expect(find.text('…'), findsAtLeastNWidgets(4), reason: 'smaller than the list saved before');
    w.line.saved((await w.receipts.get()).docs);
    await w.settle(tester);
    expect(find.text('120'), findsWidgets);
    expect(find.text('أرقام محفوظة على الجهاز، بنحدّثها…'), findsOneWidget);
    await w.close(tester);
  });

  testWidgets('leftovers without the newest are listed without totals', (tester) async {
    final w = _World()..line.newestFails = true;
    await w.addMany(9);
    await w.open(tester);
    w.line.saved((await w.receipts.limit(4).get()).docs);
    await w.settle(tester);
    expect(find.text('…'), findsAtLeastNWidgets(4));
    expect(find.textContaining('n1'), findsWidgets);
    await w.close(tester);
  });

  testWidgets('a screen opened again does not take the newest for the whole list', (tester) async {
    final w = _World();
    await w.addMany(120);
    await w.open(tester);
    await w.close(tester);
    await w.open(tester);
    expect(find.text('50'), findsNothing);
    expect(find.text('…'), findsAtLeastNWidgets(4));
    await w.close(tester);
  });

  testWidgets('no match in the newest says the rest is loading, not that there is none', (tester) async {
    final w = _World();
    for (var i = 0; i < 60; i++) {
      await w.add('r$i', w.now.subtract(Duration(milliseconds: i)), status: 'rejected');
    }
    await w.open(tester);
    expect(find.textContaining('في أحدث 50 فاتورة'), findsOneWidget);
    expect(find.text(_older), findsOneWidget);
    await w.close(tester);
  });

  testWidgets('the number search shows an older receipt when the rest arrives', (tester) async {
    final w = _World();
    await w.addMany(60);
    await w.receipts.doc('n60').update({'receipt_number': '777/5/242/291226'});
    await w.open(tester);
    tester.widget<InkWell>(find.ancestor(of: find.text('بحث مفصل بالفاتورة'), matching: find.byType(InkWell)).first).onTap!();
    await w.settle(tester);

    final dialog = find.byType(Dialog);
    final number = find.descendant(of: dialog, matching: find.byType(TextField)).first;
    final result = find.descendant(of: dialog, matching: find.textContaining('777/5/242/291226'));
    await tester.enterText(number, '777');
    await w.settle(tester);
    expect(find.textContaining('والنتيجة هتظهر لوحدها'), findsOneWidget);
    expect(result, findsNothing);

    await w.line.release();
    await w.settle(tester);
    expect(find.textContaining('والنتيجة هتظهر لوحدها'), findsNothing);
    expect(result, findsOneWidget);
    expect(tester.widget<TextField>(number).controller!.text, '777');

    await tester.enterText(number, '888');
    await w.settle(tester);
    expect(find.textContaining('لم يتم العثور على فاتورة'), findsOneWidget);
    await w.close(tester);
  });

  testWidgets('the number search says not found by itself when the rest arrives', (tester) async {
    final w = _World();
    await w.addMany(60);
    await w.open(tester);
    tester.widget<InkWell>(find.ancestor(of: find.text('بحث مفصل بالفاتورة'), matching: find.byType(InkWell)).first).onTap!();
    await w.settle(tester);
    await tester.enterText(find.descendant(of: find.byType(Dialog), matching: find.byType(TextField)).first, '888');
    await w.settle(tester);
    expect(find.textContaining('والنتيجة هتظهر لوحدها'), findsOneWidget);
    await w.line.release();
    await w.settle(tester);
    expect(find.textContaining('لم يتم العثور على فاتورة'), findsOneWidget);
    await w.close(tester);
  });

  testWidgets('a campaign login asks for its own campaign only', (tester) async {
    final w = _World();
    await w.addMany(2);
    await w.receipts.doc('n2').update({'campaignId': 'another'});
    await w.open(tester, lockedEvent: '${w.slug}-a');
    expect(find.textContaining('n1'), findsWidgets);
    expect(find.textContaining('n2'), findsNothing);
    // The rules refuse a list that is not limited to the campaign.
    expect((await w.line.newest.single.get()).docs.map((d) => d.id), ['n1']);
    await w.close(tester);
  });

  testWidgets('older days picked while the list is loading start from those days', (tester) async {
    final w = _World();
    await w.addMany(60);
    final first = DateTime(w.now.year, w.now.month - 1, 1, 12);
    await w.add('last-month', first);
    await w.open(tester, size: const Size(1400, 1200));
    w.line.calls.clear();

    // The wide test font pushes this button off the toolbar.
    final days = find.ancestor(of: find.text('اليوم').last, matching: find.byType(InkWell));
    tester.widget<InkWell>(days.first).onTap!();
    await w.settle(tester);
    await tester.tap(find.text('مخصص...').last);
    await w.settle(tester);
    await tester.tap(find.byTooltip('Previous month'));
    await w.settle(tester);
    for (var i = 0; i < 2; i++) {
      await tester.tap(find.descendant(of: find.byType(Dialog), matching: find.text('1')).first);
      await w.settle(tester);
    }
    await tester.tap(find.text('Save Range'));
    await w.settle(tester);

    expect(w.line.calls, ['closed', 'reconnect', 'newest', 'whole']);
    expect((await w.line.newest.last.get()).docs.map((d) => d.id), ['last-month']);
    expect(find.textContaining('last-month'), findsWidgets);
    expect(find.text(_newestOnlyText), findsOneWidget);
    await w.close(tester);
  });
}
