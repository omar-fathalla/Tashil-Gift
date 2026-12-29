// TAG-219: the rep's «الفواتير» in a branch with many receipts: the newest are
// always listed, older ones come on request or for an older day, and the
// refresh reads only what is new.
import 'package:al_mraay/core/design/app_localizations.dart' show WesternDigitsMaterialLocalizations;
import 'package:al_mraay/core/localization/locale_provider.dart';
import 'package:al_mraay/core/services/firebase_service.dart';
import 'package:al_mraay/features/admin/domain/event_model.dart';
import 'package:al_mraay/features/client_portal/domain/branch_history.dart';
import 'package:al_mraay/features/client_portal/presentation/widgets/promoter_invoices_dialog.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/material.dart' as legacy;
import 'package:flutter_localizations/flutter_localizations.dart' as fl;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _branch = 'فرع سموحة';

/// Answers like functions/list_branch_receipts.js.
class _Server {
  _Server(this.times);

  /// Receipt number → upload time.
  final Map<String, DateTime> times;
  final calls = <Map<String, Object?>>[];
  bool down = false;
  bool old = false;

  Future<Object?> call(Map<String, Object?> payload) async {
    calls.add(payload);
    if (down) throw StateError('no network');
    DateTime? at(String k) => payload[k] == null ? null : DateTime.parse(payload[k]! as String);
    final since = at('since'), before = at('before');
    final all = times.entries
        .where((e) => old || since == null || !e.value.isBefore(since))
        .where((e) => old || before == null || !e.value.isAfter(before))
        .toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final limit = old ? 300 : payload['limit']! as int;
    return {
      'receipts': [
        for (final e in all.take(limit))
          {
            'id': 'id_${e.key}',
            'campaignId': 'ev219',
            'companySlug': 'mars',
            'receipt_number': e.key,
            'timestamp': e.value.toUtc().toIso8601String(),
            'branch_detected': _branch,
            'branch_id': 'b1',
            'status': 'accepted',
            'is_valid': true,
            'target_company_total': 100,
            'same_session': false,
          },
      ],
      if (!old) 'hasMore': all.length > limit,
    };
  }
}

Map<String, DateTime> _every(Duration step, int n, DateTime newest, {String prefix = 'R'}) =>
    {for (var i = 0; i < n; i++) '$prefix-$i': newest.subtract(step * i)};

BranchHistory _history(_Server s) => BranchHistory(campaignId: 'ev219', branchName: _branch, call: s.call);
List<String> _numbers(BranchHistory h) => [for (final r in h.rows) r['receipt_number'] as String];

Future<void> _open(WidgetTester tester, _Server server) async {
  // The test font is much wider than Cairo.
  tester.view.physicalSize = const Size(590, 3000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(ProviderScope(
    overrides: [
      firestoreProvider.overrideWithValue(FakeFirebaseFirestore()),
      firebaseAuthProvider
          .overrideWithValue(MockFirebaseAuth(signedIn: true, mockUser: MockUser(uid: 'rep', isAnonymous: true))),
      isAdminProvider.overrideWithValue(false),
      localeProvider.overrideWith((ref) => const Locale('ar')),
      branchReceiptsCallProvider.overrideWithValue(server.call),
    ],
    child: legacy.MaterialApp(
      localizationsDelegates: const [
        WesternDigitsMaterialLocalizations.delegate,
        fl.GlobalMaterialLocalizations.delegate,
        fl.GlobalWidgetsLocalizations.delegate,
        fl.GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [Locale('ar'), Locale('en')],
      locale: const Locale('ar'),
      home: legacy.Scaffold(
        body: PromoterInvoicesDialog(
          event: EventModel(
            id: 'ev219',
            eventName: 'مهرجان',
            targetCompany: 'مارس',
            companySlug: 'mars',
            minimumSpend: 100,
            branchIds: const ['b1'],
            branchNames: const [_branch],
          ),
        ),
      ),
    ),
  ));
  await tester.pumpAndSettle();
}

Future<void> _tapVisible(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f);
  await tester.pumpAndSettle();
  await tester.tap(f);
  await tester.pumpAndSettle();
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  final noon = DateTime(2026, 12, 27, 12);
  const minute = Duration(minutes: 1);
  final older = find.byKey(const Key('promoter_invoices_older'));

  group('BranchHistory', () {
    test('600 receipts: the newest page, then every older one, each once', () async {
      final s = _Server(_every(minute, 600, noon));
      final h = _history(s);
      await h.refresh();
      expect(_numbers(h), [for (var i = 0; i < 100; i++) 'R-$i']);
      expect(h.hasMore, isTrue);
      while (h.hasMore) {
        await h.loadOlder();
      }
      expect(_numbers(h), [for (var i = 0; i < 600; i++) 'R-$i']);
      expect(s.calls.length, lessThanOrEqualTo(4));
    });

    test('a refresh asks only for the last minutes, adds the new and keeps the older', () async {
      final s = _Server(_every(minute, 600, noon));
      final h = _history(s);
      await h.refresh();
      await h.loadOlder();
      final before = h.rows.length;
      s.times['NEW'] = noon.add(minute);
      s.times.remove('R-3'); // deleted by an admin
      await h.refresh();
      expect(s.calls.last['since'], noon.subtract(BranchHistory.overlap).toUtc().toIso8601String());
      expect(_numbers(h).first, 'NEW');
      expect(_numbers(h), isNot(contains('R-3')));
      expect(h.rows.length, before);
      expect(h.hasMore, isTrue);
    });

    test('a server older than TAG-219: its whole list, no older button', () async {
      final s = _Server(_every(minute, 400, noon))..old = true;
      final h = _history(s);
      await h.refresh();
      await h.refresh();
      expect(h.rows, hasLength(300));
      expect(h.hasMore, isFalse);
    });

    test('a failed read keeps the list and can be tried again', () async {
      final s = _Server(_every(minute, 200, noon));
      final h = _history(s);
      await h.refresh();
      s.down = true;
      await expectLater(h.loadOlder(), throwsStateError);
      expect(h.rows, hasLength(100));
      expect(h.isLoading, isFalse);
      s.down = false;
      await h.loadOlder();
      expect(h.rows, hasLength(200));
    });
  });

  testWidgets('today: all of today is read, even past the first page', (tester) async {
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day);
    // 150 receipts since midnight, and 300 yesterday.
    final step = now.difference(start) ~/ 151;
    final s = _Server({
      ..._every(step, 150, now),
      ..._every(minute, 300, start.subtract(minute), prefix: 'Y'),
    });
    await _open(tester, s);
    expect(find.text('150 فاتورة'), findsOneWidget);
    expect(find.text('R-0'), findsOneWidget);
    expect(s.calls, hasLength(2));
    expect(older, findsNothing, reason: 'the day is complete');
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('«الكل»: older receipts come from the button; a failure says so', (tester) async {
    final s = _Server(_every(minute, 150, DateTime.now()));
    await _open(tester, s);
    await _tapVisible(tester, find.text('الكل').first);
    final loaded = s.calls.length;
    // Only in the first 100 minutes of a day: the first page then covers today,
    // so opening the window did not read older receipts by itself.
    if (loaded == 1) {
      // Since TAG-236 the rep's count is what is listed, without a "+".
      expect(find.text('100 فاتورة'), findsOneWidget);
      // The button is under the 100 rows, so it is built only once scrolled to.
      final list = find.byType(Scrollable).first;
      s.down = true;
      await tester.scrollUntilVisible(older, 2000, scrollable: list, maxScrolls: 200);
      await _tapVisible(tester, older);
      expect(find.textContaining('ما اتحمّلتش'), findsOneWidget);
      s.down = false;
      await _tapVisible(tester, older);
      await tester.scrollUntilVisible(find.text('150 فاتورة'), -3000, scrollable: list, maxScrolls: 200);
    }
    expect(find.text('150 فاتورة'), findsOneWidget);
    expect(older, findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('a refresh every minute shows the new receipt', (tester) async {
    final s = _Server(_every(minute, 3, DateTime.now()));
    await _open(tester, s);
    s.times['NEW'] = DateTime.now();
    await tester.pump(const Duration(seconds: 61));
    await tester.pumpAndSettle();
    expect(find.text('NEW'), findsOneWidget);
    expect(s.calls.last, contains('since'));
    await tester.pumpWidget(const SizedBox());
  });
}
