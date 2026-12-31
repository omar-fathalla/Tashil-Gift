// TAG-383: the rep app's «سجل الفواتير» opens on the last list of the branch,
// says when it is from, and updates it behind. The list is kept sealed on the
// phone and goes away with the sign-in. The web link keeps nothing.
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:al_mraay/core/localization/locale_provider.dart';
import 'package:al_mraay/core/services/firebase_service.dart';
import 'package:al_mraay/features/admin/domain/event_model.dart';
import 'package:al_mraay/features/client_portal/domain/branch_history.dart';
import 'package:al_mraay/features/client_portal/domain/branch_logs.dart';
import 'package:al_mraay/features/client_portal/domain/rep_branch_store.dart';
import 'package:al_mraay/features/client_portal/offline/branch_log_files.dart';
import 'package:al_mraay/features/client_portal/offline/rep_queue_store.dart';
import 'package:al_mraay/features/client_portal/presentation/widgets/promoter_invoices_dialog.dart';
import 'package:al_mraay/features/company_portal/domain/portal_branch_filter.dart';
import 'package:al_mraay/main_rep.dart';
import 'package:cloud_firestore/cloud_firestore.dart' show Timestamp;
import 'package:cloud_functions/cloud_functions.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show OffsetLayer;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/admin_look.dart' show loadCairo;

const _key = (uid: 'rep', companySlug: 'acme', campaignId: 'ev', branchName: 'سموحة');

class _Cipher implements RepQueueCipher {
  bool lost = false;
  Uint8List _flip(Uint8List b) => Uint8List.fromList([for (final x in b) x ^ 0x5a]);
  @override
  Future<Uint8List> seal(Uint8List plain) async => _flip(plain);
  @override
  Future<Uint8List> open(Uint8List sealed) async => lost ? throw const RepQueueUnreadable() : _flip(sealed);
}

/// The phone's files, without the disk (which a widget test cannot wait for).
class _Files implements BranchLogFiles {
  final kept = <BranchLogKey, String>{};
  Completer<void>? hold;
  @override
  Future<SavedBranchLog?> read(BranchLogKey key) async {
    await hold?.future;
    final text = kept[key];
    return text == null ? null : SavedBranchLog.fromJson(jsonDecode(text) as Map<String, dynamic>);
  }

  @override
  Future<void> write(BranchLogKey key, SavedBranchLog log) async => kept[key] = jsonEncode(log.toJson());
  @override
  Future<void> remove(BranchLogKey key) async => kept.remove(key);
  @override
  Future<void> clear() async => kept.clear();
}

/// Answers like functions/list_branch_receipts.js.
class _Server {
  _Server(this.times);

  final Map<String, DateTime> times;
  final refused = <String>{};
  final calls = <Map<String, Object?>>[];
  Object? error;
  Completer<void>? hold;

  Future<Object?> call(Map<String, Object?> payload) async {
    calls.add(payload);
    await hold?.future;
    if (error case final e?) throw e;
    DateTime? at(String k) => payload[k] == null ? null : DateTime.parse(payload[k]! as String);
    final since = at('since'), before = at('before');
    final all = times.entries
        .where((e) => since == null || !e.value.isBefore(since))
        .where((e) => before == null || !e.value.isAfter(before))
        .toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final limit = payload['limit']! as int;
    return {
      'receipts': [
        for (final e in all.take(limit))
          {
            'id': 'id_${e.key}',
            'campaignId': 'ev',
            'companySlug': 'acme',
            'receipt_number': e.key,
            'timestamp': e.value.toUtc().toIso8601String(),
            'branch_detected': 'سموحة',
            'branch_id': 'b1',
            'status': refused.contains(e.key) ? 'rejected' : 'accepted',
            'is_valid': !refused.contains(e.key),
            'target_company_total': 100,
            'same_session': false,
          },
      ],
      'hasMore': all.length > limit,
    };
  }
}

Map<String, DateTime> _every(Duration step, int n, DateTime newest) =>
    {for (var i = 0; i < n; i++) 'R-$i': newest.subtract(step * i)};
List<Object?> _numbers(BranchHistory h) => [for (final r in h.rows) r['receipt_number']];
Future<void> _settled() => Future<void>.delayed(Duration.zero);

final _event = EventModel(
  id: 'ev',
  eventName: 'مهرجان',
  targetCompany: 'شركة',
  companySlug: 'acme',
  minimumSpend: 100,
  branchIds: const ['b1', 'b2'],
  branchNames: const ['سموحة', 'ميامي'],
);

/// Opens the page as the app does, on [logs] (null: the web link).
Future<void> _open(WidgetTester t, _Server server, BranchLogs? logs, {bool run = true, FakeFirebaseFirestore? db}) async {
  SharedPreferences.setMockInitialValues({});
  t.view.physicalSize = const Size(390, 1400);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await RepBranchStore()
      .save(const PortalBranchOption(id: 'b1', name: 'سموحة'), RepBranchStore.indexFor([_event]), [_event]);
  final log = PromoterInvoicesDialog(event: _event);
  await t.pumpWidget(ProviderScope(
    key: UniqueKey(),
    overrides: [
      firestoreProvider.overrideWithValue(db ?? FakeFirebaseFirestore()),
      firebaseAuthProvider
          .overrideWithValue(MockFirebaseAuth(signedIn: true, mockUser: MockUser(uid: 'rep', isAnonymous: true))),
      isAdminProvider.overrideWithValue(false),
      localeProvider.overrideWith((ref) => const Locale('ar')),
      branchReceiptsCallProvider.overrideWithValue(server.call),
      branchLogsProvider.overrideWithValue(logs),
    ],
    child: logs != null
        ? RepApp(home: log)
        : MaterialApp(home: Directionality(textDirection: TextDirection.rtl, child: Scaffold(body: log))),
  ));
  if (run) await _run(t);
}

Future<void> _run(WidgetTester t) async {
  for (var i = 0; i < 8; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

String _plain(String s) => s.replaceAll(RegExp('[\u2066-\u2069]'), '');
String _age(WidgetTester t) => [
      for (final w in t.widgetList<Text>(
          find.descendant(of: find.byKey(const Key('promoter_invoices_age')), matching: find.byType(Text))))
        _plain(w.data ?? w.textSpan?.toPlainText() ?? ''),
    ].join(' ');

/// «0 فاتورة», «0 ج.م», «المقبولة 0», «المرفوضة 0».
final _zeros = find.byWidgetPredicate((w) => w is Text && RegExp(r'^0 |^المقبولة 0|^المرفوضة 0').hasMatch(_plain(w.data ?? '')));
Finder _shows(String text) => find.byWidgetPredicate((w) => w is Text && _plain(w.data ?? '') == text);

void main() {
  setUpAll(loadCairo);
  final noon = DateTime(2026, 12, 27, 12);
  const minute = Duration(minutes: 1);

  group('the lists', () {
    late DateTime now;
    late _Files files;
    BranchLogs logs() => BranchLogs(files: files, now: () => now);
    setUp(() {
      now = noon;
      files = _Files();
    });

    test('opened again: the same list, and only the new receipts are asked for', () async {
      final s = _Server(_every(minute, 40, noon));
      final l = logs();
      final h = l.open(_key, s.call);
      await h.refresh();
      now = noon.add(minute);
      s.times['new'] = now;
      expect(l.open(_key, s.call), same(h));
      expect(h.isLoaded, isTrue);
      await h.refresh();
      expect(s.calls.last['since'], isNotNull);
      expect(_numbers(h).first, 'new');
      expect(h.isCurrent, isTrue);
    });

    test('opened after 5 minutes: read whole, so a deleted and a refused receipt are corrected', () async {
      final s = _Server(_every(const Duration(hours: 1), 10, noon));
      final l = logs();
      final h = l.open(_key, s.call);
      await h.refresh();
      now = noon.add(BranchHistory.wholeAgainAfter);
      s.times.remove('R-8');
      s.refused.add('R-9');
      l.open(_key, s.call);
      expect(h.isCurrent, isFalse);
      expect(_numbers(h), hasLength(10), reason: 'the old list stays until the answer');
      await h.refresh();
      expect(s.calls.last['since'], isNull);
      expect(_numbers(h), isNot(contains('R-8')));
      expect(h.rows.last['status'], 'rejected');
      expect(h.isCurrent, isTrue);
    });

    test('after the app was closed: the saved list, then the server replaces it', () async {
      final s = _Server(_every(minute, 150, noon));
      final first = logs().open(_key, s.call);
      await first.refresh();
      await first.loadOlder();
      expect(first.rows, hasLength(150));

      now = noon.add(const Duration(hours: 1));
      s.times.remove('R-3');
      final l = logs();
      final h = l.open(_key, s.call);
      await l.restore(h);
      expect(_numbers(h), _numbers(first));
      expect(h.rows.first['timestamp'], noon);
      expect(h.checkedAt, noon);
      expect([h.isUnconfirmed, h.isCurrent], [true, false]);
      await h.refresh();
      expect(s.calls.last['limit'], BranchHistory.olderPage, reason: 'a busy day in one page');
      expect(_numbers(h), hasLength(149));
      expect(h.isCurrent, isTrue);
    });

    test('a failed refresh keeps the saved list and never calls it current', () async {
      final s = _Server(_every(minute, 5, noon));
      await logs().open(_key, s.call).refresh();
      s.error = StateError('no network');
      final l = logs();
      final h = l.open(_key, s.call);
      await l.restore(h);
      await expectLater(h.refresh(), throwsStateError);
      expect(h.rows, hasLength(5));
      expect(h.isCurrent, isFalse);
    });

    test('a copy older than a day, from the future, or not readable is not shown', () async {
      final s = _Server(_every(minute, 5, noon));
      await logs().open(_key, s.call).refresh();
      for (final at in [noon.add(const Duration(hours: 25)), noon.subtract(minute)]) {
        now = at;
        final l = logs();
        final h = l.open(_key, s.call);
        await l.restore(h);
        expect(h.isLoaded, isFalse, reason: '$at');
      }
      now = noon;
      files.kept[_key] = '{"rows":1}';
      final l = logs();
      final h = l.open(_key, s.call);
      await l.restore(h);
      expect(h.isLoaded, isFalse);
    });

    test('another branch, campaign, company or session has its own list', () async {
      final s = _Server(_every(minute, 5, noon));
      await logs().open(_key, s.call).refresh();
      for (final other in [
        (uid: 'rep', companySlug: 'acme', campaignId: 'ev', branchName: 'ميامي'),
        (uid: 'rep', companySlug: 'acme', campaignId: 'ev2', branchName: 'سموحة'),
        (uid: 'rep', companySlug: 'other', campaignId: 'ev', branchName: 'سموحة'),
        (uid: 'rep2', companySlug: 'acme', campaignId: 'ev', branchName: 'سموحة'),
      ]) {
        final l = logs();
        final h = l.open(other, s.call);
        await l.restore(h);
        expect(h.isLoaded, isFalse, reason: '$other');
      }
    });

    test('at most 400 receipts are kept, and the rest stays one press away', () async {
      final s = _Server(_every(minute, 600, noon));
      final h = logs().open(_key, s.call);
      await h.refresh();
      while (h.hasMore) {
        await h.loadOlder();
      }
      final saved = (await files.read(_key))!;
      expect(saved.rows, hasLength(BranchLogs.keptRows));
      expect(saved.hasMore, isTrue);
    });

    test('signed out while the answer is on its way: nothing is written after', () async {
      final s = _Server(_every(minute, 5, noon));
      final l = logs();
      final h = l.open(_key, s.call);
      await h.refresh();
      s.hold = Completer<void>();
      final late = h.refresh();
      await l.clear();
      expect(files.kept, isEmpty);
      s.hold!.complete();
      await late;
      await _settled();
      expect(files.kept, isEmpty);
      expect(l.open(_key, s.call), isNot(same(h)));
    });

    test('signed out while the copy is being read: it is not shown', () async {
      final s = _Server(_every(minute, 5, noon));
      await logs().open(_key, s.call).refresh();
      files.hold = Completer<void>();
      final l = logs();
      final h = l.open(_key, s.call);
      final reading = l.restore(h);
      await _settled();
      l.clear().ignore();
      files.kept[_key] = jsonEncode(SavedBranchLog(rows: const [], hasMore: false, checkedAt: noon).toJson());
      files.hold!.complete();
      await reading;
      expect(h.isLoaded, isFalse);
    });

    test('the web link asks as before: 100, then only what is new', () async {
      final s = _Server(_every(minute, 300, noon));
      final h = BranchHistory(campaignId: 'ev', branchName: 'سموحة', call: s.call, now: () => now);
      await h.refresh();
      now = noon.add(const Duration(hours: 2));
      await h.refresh();
      expect([for (final c in s.calls) c['limit']], [100, 100]);
      expect(s.calls.last['since'], isNotNull);
    });
  });

  group('the files', () {
    late Directory dir;
    late _Cipher cipher;
    var created = 0;
    SealedBranchLogFiles store() =>
        SealedBranchLogFiles(folder: () async => dir, cipher: cipher, onCreated: (_) async => created++);
    final log = SavedBranchLog(
      rows: [
        {'id': 'a', 'receipt_number': '212/2/90', 'timestamp': noon, 'gifts': [{'name': 'هدية'}]},
        {'id': 'b', 'timestamp': null},
      ],
      hasMore: true,
      checkedAt: noon,
    );
    setUp(() {
      final root = Directory.systemTemp.createTempSync('tag383');
      addTearDown(() => root.deleteSync(recursive: true));
      dir = Directory('${root.path}/rep_log');
      cipher = _Cipher();
      created = 0;
    });

    test('sealed on the phone, under a name that says nothing, and read back the same', () async {
      await store().write(_key, log);
      final file = dir.listSync().single as File;
      expect(file.path, isNot(anyOf(contains('acme'), contains('ev.'), contains('سموحة'))));
      expect(utf8.decode(file.readAsBytesSync(), allowMalformed: true), isNot(contains('212/2/90')));
      expect((await store().read(_key))!.toJson(), log.toJson());
      expect(await store().read((uid: 'x', companySlug: 'acme', campaignId: 'ev', branchName: 'سموحة')), isNull);
    });

    test('a lost key or a broken file: removed, no error', () async {
      await store().write(_key, log);
      cipher.lost = true;
      expect(await store().read(_key), isNull);
      expect(dir.listSync(), isEmpty);
      cipher.lost = false;
      await store().write(_key, log);
      (dir.listSync().single as File).writeAsBytesSync([1, 2, 3]);
      expect(await store().read(_key), isNull);
      expect(dir.listSync(), isEmpty);
    });

    test('cleared after what is still being written, and out of the backup again when made anew', () async {
      final s = store();
      final writing = s.write(_key, log);
      await s.clear();
      await writing;
      expect(dir.existsSync(), isFalse);
      await s.clear();
      await s.write(_key, log);
      await s.write(_key, log);
      expect(created, 2);
    });

    test('a list not opened for a day is deleted with the next save', () async {
      final s = store();
      const other = (uid: 'rep', companySlug: 'acme', campaignId: 'old', branchName: 'سموحة');
      await s.write(other, log);
      (dir.listSync().single as File).setLastModifiedSync(DateTime.now().subtract(const Duration(hours: 25)));
      await s.write(_key, log);
      expect(dir.listSync(), hasLength(1));
      expect(await s.read(other), isNull);
    });
  });

  group('the page', () {
    late _Files files;
    setUp(() => files = _Files());
    DateTime ago(Duration d) => DateTime.now().subtract(d);

    /// What the phone kept [age] ago, with receipts uploaded just before it.
    Future<void> keep(_Server s, Duration age) async {
      await BranchLogs(files: files, now: () => ago(age)).open(_key, s.call).refresh();
      s.calls.clear();
    }

    testWidgets('after the app was closed the list is there before the server answers', (t) async {
      final s = _Server({'A': ago(const Duration(seconds: 3)), 'B': ago(const Duration(seconds: 4))});
      await keep(s, const Duration(seconds: 2));
      s.hold = Completer<void>();
      s.times
        ..remove('B')
        ..['C'] = DateTime.now();
      await _open(t, s, BranchLogs(files: files));
      expect(_shows('A'), findsOneWidget);
      expect(_shows('B'), findsOneWidget);
      expect(_age(t), contains('بنحدّثها'));
      final top = t.getTopLeft(_shows('A')).dy;

      s.hold!.complete();
      await _run(t);
      expect(_shows('B'), findsNothing);
      expect(_shows('C'), findsOneWidget);
      expect(_age(t), contains('آخر تحديث'));
      expect(t.getTopLeft(_shows('C')).dy, top, reason: 'the list does not jump');
    });

    testWidgets('no network: the saved list says so, and the button updates it', (t) async {
      final s = _Server({'A': ago(const Duration(seconds: 3))});
      await keep(s, const Duration(seconds: 2));
      s.error = StateError('no network');
      await _open(t, s, BranchLogs(files: files));
      expect(_shows('A'), findsOneWidget);
      expect(_age(t), contains('ما اتحدّثتش من'));
      s.error = null;
      await t.tap(find.descendant(
          of: find.byKey(const Key('promoter_invoices_age')), matching: find.text('حاول تاني')));
      await _run(t);
      expect(_age(t), contains('آخر تحديث'));
    });

    testWidgets('a new day with a saved list of yesterday: «…» and loading, not zero', (t) async {
      final s = _Server({'Y': ago(const Duration(hours: 24, minutes: 1))});
      await keep(s, const Duration(hours: 23));
      s.hold = Completer<void>();
      await _open(t, s, BranchLogs(files: files));
      expect(_shows('Y'), findsNothing);
      expect(find.textContaining('…'), findsWidgets);
      expect(_zeros, findsNothing);
      s.hold!.complete();
      await _run(t);
      expect(_zeros, findsNWidgets(4));
    });

    testWidgets('the very first open never says «no receipts» before the server answers', (t) async {
      final s = _Server({'A': ago(const Duration(seconds: 3))})..hold = Completer<void>();
      final logs = BranchLogs(files: files);
      Future<void> frames() async {
        for (var i = 0; i < 12; i++) {
          await t.pump(const Duration(milliseconds: 16));
          expect(find.text('مفيش فواتير في اليوم ده'), findsNothing, reason: 'frame $i');
          expect(_shows('0 فاتورة'), findsNothing, reason: 'frame $i');
        }
      }

      await _open(t, s, logs, run: false);
      expect(find.text('مفيش فواتير في اليوم ده'), findsNothing);
      expect(_zeros, findsNothing);
      await frames();
      s.hold!.complete();
      await frames();
      expect(_shows('A'), findsOneWidget);
    });

    testWidgets('«المرفوضة» with only this phone’s accepted receipt: loading, not «no receipts»', (t) async {
      final s = _Server({})..hold = Completer<void>();
      final db = FakeFirebaseFirestore();
      await db.collection('receipts_transactions').doc('own').set({
        'campaignId': 'ev', 'companySlug': 'acme', 'submittedByUid': 'rep', 'receipt_number': 'OWN', //
        'timestamp': Timestamp.now(), 'branch_detected': 'سموحة', 'branch_id': 'b1',
        'status': 'accepted', 'is_valid': true, 'target_company_total': 100,
      });
      await _open(t, s, BranchLogs(files: files), db: db);
      expect(_shows('OWN'), findsOneWidget);
      await t.tap(find.textContaining('المرفوضة'));
      await _run(t);
      expect(find.textContaining('مفيش فواتير'), findsNothing);
      s.hold!.complete();
      await _run(t);
      expect(find.textContaining('مفيش فواتير'), findsOneWidget);
    });

    testWidgets('«المرفوضة» on a saved list without any: loading, then the word of the server', (t) async {
      final s = _Server({'A': ago(const Duration(seconds: 3))});
      await keep(s, const Duration(seconds: 2));
      s
        ..hold = Completer<void>()
        ..refused.add('A');
      await _open(t, s, BranchLogs(files: files));
      await t.tap(find.textContaining('المرفوضة'));
      await _run(t);
      expect(find.textContaining('مفيش فواتير'), findsNothing);
      s.hold!.complete();
      await _run(t);
      expect(_shows('A'), findsOneWidget);
    });

    testWidgets('nothing saved and no network: it says so with a button, not zero', (t) async {
      final s = _Server({})..error = StateError('no network');
      await _open(t, s, BranchLogs(files: files));
      expect(_zeros, findsNothing);
      expect(find.text('لا يوجد اتصال'), findsOneWidget);
      expect(find.text('حاول تاني'), findsOneWidget);
    });

    testWidgets('nothing saved and the server fails: the load error', (t) async {
      final s = _Server({})..error = StateError('broken');
      await _open(t, s, BranchLogs(files: files));
      expect(find.text('حدث خطأ أثناء تحميل الفواتير'), findsOneWidget);
      expect(find.text('حاول تاني'), findsOneWidget);
    });

    // TAG-400: closed and opened again without internet, on a day (or a branch)
    // that has no receipts in the saved list.
    for (final (name, times, age) in [
      ('a branch without receipts', <String, DateTime>{}, const Duration(minutes: 1)),
      ('receipts of an earlier day only', {'Y': ago(const Duration(hours: 24, minutes: 1))}, const Duration(minutes: 1)),
    ]) {
      testWidgets('TAG-400: no network, $name: the saved list and its age, not an error', (t) async {
        final s = _Server(times);
        await keep(s, age);
        s.error = StateError('no network');
        await _open(t, s, BranchLogs(files: files));
        expect(find.text('حدث خطأ أثناء تحميل الفواتير'), findsNothing);
        expect(find.text('لا يوجد اتصال'), findsNothing);
        expect(find.text('القايمة المحفوظة مفيهاش فواتير في اليوم ده'), findsOneWidget);
        expect(_age(t), contains('ما اتحدّثتش من'));
        expect(_zeros, findsNothing, reason: 'the server did not say zero');
        expect(find.text('حاول تاني'), findsOneWidget);

        s
          ..error = null
          ..times['N'] = DateTime.now();
        await t.tap(find.text('حاول تاني'));
        await _run(t);
        expect(_shows('N'), findsOneWidget);
        expect(_age(t), contains('آخر تحديث'));
      });
    }

    testWidgets('the server refuses the branch: the saved list goes from the page and the phone', (t) async {
      final s = _Server({'A': ago(const Duration(seconds: 3))});
      await keep(s, const Duration(seconds: 2));
      s.error = FirebaseFunctionsException(message: '', code: 'permission-denied');
      await _open(t, s, BranchLogs(files: files));
      expect(_shows('A'), findsNothing);
      expect(files.kept, isEmpty);
    });

    testWidgets('the phone is opened again after a while: updated at once', (t) async {
      final s = _Server({'A': ago(const Duration(seconds: 3))});
      await _open(t, s, BranchLogs(files: files));
      final before = s.calls.length;
      for (final state in [
        AppLifecycleState.inactive, AppLifecycleState.hidden, AppLifecycleState.paused, //
        AppLifecycleState.hidden, AppLifecycleState.inactive, AppLifecycleState.resumed,
      ]) {
        t.binding.handleAppLifecycleStateChanged(state);
      }
      await _run(t);
      expect(s.calls.length, before + 1);
      expect(_shows('A'), findsOneWidget);
    });

    // SHOTS=<folder> flutter test ... writes what the rep sees, to look at.
    final shots = Platform.environment['SHOTS'];
    testWidgets('pictures', skip: shots == null, (t) async {
      final s = _Server(_every(const Duration(seconds: 1), 5, ago(const Duration(seconds: 3))));
      await keep(s, const Duration(seconds: 2));
      s.hold = Completer<void>();
      Future<void> shot(String name) async {
        final layer = t.binding.renderViews.first.debugLayer! as OffsetLayer;
        await t.runAsync(() async {
          final image = await layer.toImage(const Rect.fromLTWH(0, 0, 390, 844), pixelRatio: 2);
          final png = await image.toByteData(format: ui.ImageByteFormat.png);
          File('$shots/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
        });
      }

      await _open(t, s, BranchLogs(files: files));
      await shot('1-updating');
      s.hold!.complete();
      await _run(t);
      await shot('2-updated');
      s.error = StateError('no network');
      await _open(t, s, BranchLogs(files: files));
      await shot('3-failed');
      files.kept.clear();
      await _open(t, s, BranchLogs(files: files));
      await shot('4-nothing-saved');
      s.error = null;
      s.times.clear();
      await keep(s, const Duration(minutes: 1));
      s.error = StateError('no network');
      await _open(t, s, BranchLogs(files: files));
      await shot('5-saved-without');
    });

    testWidgets('the web link has no line and keeps nothing', (t) async {
      final s = _Server({'A': ago(const Duration(seconds: 3))});
      await _open(t, s, null);
      expect(_shows('A'), findsOneWidget);
      expect(find.byKey(const Key('promoter_invoices_age')), findsNothing);
    });
  });
}
