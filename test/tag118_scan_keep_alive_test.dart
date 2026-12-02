import 'dart:async';

import 'package:al_mraay/core/services/ai_receipt_service.dart';
import 'package:al_mraay/core/services/gemini_cloud_model.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:al_mraay/core/services/receipt_scan_scope.dart';
import 'package:al_mraay/core/utils/screen_wake_lock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_generative_ai/google_generative_ai.dart';

class _FakeBackend implements WakeLockBackend {
  _FakeBackend({this.supported = true, this.requestImpl});

  @override
  final bool supported;
  bool visible = true;
  final visibility = StreamController<bool>.broadcast();
  Future<Object?> Function()? requestImpl;
  final List<Object> requested = [];
  final List<Object> released = [];

  @override
  bool isVisible() => visible;
  @override
  Stream<bool> visibilityChanges() => visibility.stream;
  @override
  Future<Object?> request() async {
    if (requestImpl != null) return requestImpl!();
    final s = Object();
    requested.add(s);
    return s;
  }

  @override
  Future<void> release(Object handle) async => released.add(handle);

  void setVisible(bool v) {
    visible = v;
    visibility.add(v);
  }
}

class _FakeResult extends Fake implements HttpsCallableResult<dynamic> {
  _FakeResult(this.data);
  @override
  final dynamic data;
}

class _FakeCallable extends Fake implements HttpsCallable {
  _FakeCallable(this.onCall);
  final Future<dynamic> Function(int attempt, dynamic payload) onCall;
  final List<dynamic> payloads = [];
  @override
  Future<HttpsCallableResult<T>> call<T>([dynamic parameters]) async {
    payloads.add(parameters);
    final out = await onCall(payloads.length, parameters);
    return _FakeResult(out) as HttpsCallableResult<T>;
  }
}

class _FakeFunctions extends Fake implements FirebaseFunctions {
  _FakeFunctions(this.callable);
  final _FakeCallable callable;
  @override
  HttpsCallable httpsCallable(String name, {HttpsCallableOptions? options}) => callable;
}

const _answer = {
  'response': {
    'candidates': [
      {
        'content': {
          'parts': [
            {'text': '{"ok":1}'},
          ],
        },
      },
    ],
  },
};

Future<void> _settle() async {
  for (var i = 0; i < 10; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

final _uuid = RegExp(r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$');

void main() {
  group('TAG-118 ReceiptScanScope', () {
    test('each run gets a new uuid v4 scanId; none outside a run', () async {
      expect(ReceiptScanScope.current, isNull);
      final ids = <String>[];
      for (var i = 0; i < 3; i++) {
        await ReceiptScanScope.run(() async => ids.add(ReceiptScanScope.current!.scanId));
      }
      expect(ids.toSet().length, 3);
      for (final id in ids) {
        expect(_uuid.hasMatch(id), isTrue, reason: id);
      }
      expect(ReceiptScanScope.current, isNull);
    });

    test('scanId is sent only for receipt_fast / receipt_deep', () async {
      await ReceiptScanScope.run(() async {
        final id = ReceiptScanScope.current!.scanId;
        expect(CloudGenerativeModel.scanIdForTier(CloudGenerativeModel.receiptFastTier), id);
        expect(CloudGenerativeModel.scanIdForTier(CloudGenerativeModel.receiptDeepTier), id);
        expect(CloudGenerativeModel.scanIdForTier(null), isNull);
        expect(CloudGenerativeModel.scanIdForTier('catalog'), isNull);

        final fast = CloudGenerativeModel(model: 'm', requestTier: CloudGenerativeModel.receiptFastTier);
        final payload = fast.buildRequestPayload(
          contentsJson: [Content.text('x').toJson()],
          configJson: null,
          effectiveSafety: const [],
          scanId: CloudGenerativeModel.scanIdForTier(fast.requestTier),
        );
        expect(payload['scanId'], id);
        expect(payload['tier'], CloudGenerativeModel.receiptFastTier);

        final helper = CloudGenerativeModel(model: 'm');
        final p2 = helper.buildRequestPayload(
          contentsJson: const [],
          configJson: null,
          effectiveSafety: const [],
          scanId: CloudGenerativeModel.scanIdForTier(helper.requestTier),
        );
        expect(p2.containsKey('scanId'), isFalse);
      });
      // Outside a scan: never a scanId, even for receipt tiers.
      expect(CloudGenerativeModel.scanIdForTier(CloudGenerativeModel.receiptFastTier), isNull);
    });
  });

  group('TAG-118 shouldResumeScan', () {
    const id = '3f2a9c1e-7b4d-4e8a-9f10-2c3d4e5f6a7b';
    test('hidden + connection error -> resume once with the same scanId', () {
      for (final code in ['unavailable', 'deadline-exceeded', 'internal', 'cancelled']) {
        expect(shouldResumeScan(scanId: id, errorCode: code, pageWasHidden: true, alreadyResumed: false), isTrue, reason: code);
      }
      expect(shouldResumeScan(scanId: id, errorCode: 'unavailable', pageWasHidden: true, alreadyResumed: true), isFalse);
    });
    test('not hidden, no scanId or a real refusal -> no resume (behaviour unchanged)', () {
      expect(shouldResumeScan(scanId: id, errorCode: 'unavailable', pageWasHidden: false, alreadyResumed: false), isFalse);
      expect(shouldResumeScan(scanId: null, errorCode: 'unavailable', pageWasHidden: true, alreadyResumed: false), isFalse);
      for (final code in ['resource-exhausted', 'invalid-argument', 'permission-denied', 'unauthenticated', 'failed-precondition']) {
        expect(shouldResumeScan(scanId: id, errorCode: code, pageWasHidden: true, alreadyResumed: false), isFalse, reason: code);
      }
    });
  });

  group('TAG-118 ScreenWakeLock.hold', () {
    test('takes the lock during the scan and releases it after', () async {
      final b = _FakeBackend();
      final gate = Completer<void>();
      final run = ScreenWakeLock.hold(() => gate.future.then((_) => 'ok'), backend: b);
      await _settle();
      expect(b.requested.length, 1);
      expect(b.released, isEmpty);
      gate.complete();
      expect(await run, 'ok');
      await _settle();
      expect(b.released, b.requested);
    });

    test('releases on failure too, and the error passes through', () async {
      final b = _FakeBackend();
      await expectLater(
        ScreenWakeLock.hold<void>(() async {
          await _settle();
          throw StateError('scan failed');
        }, backend: b),
        throwsStateError,
      );
      await _settle();
      expect(b.released, b.requested);
      expect(b.requested.length, 1);
    });

    test('unsupported browser: body runs, no request, no exception', () async {
      final b = _FakeBackend(supported: false);
      expect(await ScreenWakeLock.hold(() async => 7, backend: b), 7);
      expect(b.requested, isEmpty);
    });

    test('refused or throwing request: body still runs, no exception', () async {
      final refused = _FakeBackend(requestImpl: () async => null);
      expect(await ScreenWakeLock.hold(() async => 1, backend: refused), 1);
      final throwing = _FakeBackend(requestImpl: () async => throw Exception('NotAllowedError'));
      expect(await ScreenWakeLock.hold(() async => 2, backend: throwing), 2);
    });

    test('a lock that arrives after the scan ended is released at once', () async {
      final pending = Completer<Object?>();
      final b = _FakeBackend(requestImpl: () => pending.future);
      await ScreenWakeLock.hold(() async => null, backend: b);
      final late = Object();
      pending.complete(late);
      await _settle();
      expect(b.released, [late]);
    });

    test('taken again when the page becomes visible; listener removed after', () async {
      final b = _FakeBackend();
      final gate = Completer<void>();
      final run = ScreenWakeLock.hold(() => gate.future, backend: b);
      await _settle();
      b.setVisible(false);
      b.setVisible(true);
      await _settle();
      expect(b.requested.length, 2);
      gate.complete();
      await run;
      await _settle();
      expect(b.visibility.hasListener, isFalse);
      b.setVisible(true);
      await _settle();
      expect(b.requested.length, 2);
      expect(b.released.toSet(), b.requested.toSet());
    });
  });

  group('TAG-118 PageVisibility', () {
    test('counts hidden transitions and waits until visible', () async {
      final b = _FakeBackend();
      PageVisibility.useBackendForTest(b);
      PageVisibility.ensureListening();
      final before = PageVisibility.hiddenCount;
      b.setVisible(false);
      await _settle();
      expect(PageVisibility.hiddenCount, before + 1);
      expect(PageVisibility.isVisible, isFalse);
      var done = false;
      final waiting = PageVisibility.untilVisible().then((_) => done = true);
      await _settle();
      expect(done, isFalse);
      b.setVisible(true);
      await waiting;
      expect(done, isTrue);
      PageVisibility.useBackendForTest(ScreenWakeLock.platformBackend);
    });
  });

  group('TAG-118 CloudGenerativeModel resume', () {
    late _FakeBackend page;
    setUp(() {
      page = _FakeBackend();
      PageVisibility.useBackendForTest(page);
    });
    tearDown(() => PageVisibility.useBackendForTest(ScreenWakeLock.platformBackend));

    CloudGenerativeModel model(_FakeCallable c, String? tier) => CloudGenerativeModel(
          model: 'gemini-x-flash',
          requestTier: tier,
          functions: _FakeFunctions(c),
        );

    test('screen locked mid-scan -> same request re-sent once with the same scanId', () async {
      final c = _FakeCallable((attempt, _) async {
        if (attempt == 1) {
          page.setVisible(false); // screen locks while the call runs
          await _settle();
          page.setVisible(true); // rep unlocks
          throw FirebaseFunctionsException(code: 'unavailable', message: 'network');
        }
        return _answer;
      });
      final out = await ReceiptScanScope.run(
        () => model(c, CloudGenerativeModel.receiptFastTier).generateContent([Content.text('x')]),
      );
      expect(out.text, '{"ok":1}');
      expect(c.payloads.length, 2);
      final a = c.payloads[0] as Map;
      final b = c.payloads[1] as Map;
      expect(a['scanId'], isNotNull);
      expect(b['scanId'], a['scanId']);
      expect(b.toString(), a.toString());
    });

    test('page stayed visible -> error as before, no second call', () async {
      final c = _FakeCallable((attempt, _) async =>
          throw FirebaseFunctionsException(code: 'unavailable', message: 'network'));
      await expectLater(
        ReceiptScanScope.run(
          () => model(c, CloudGenerativeModel.receiptFastTier).generateContent([Content.text('x')]),
        ),
        throwsA(isA<FirebaseFunctionsException>()),
      );
      expect(c.payloads.length, 1);
    });

    test('resume happens at most once', () async {
      final c = _FakeCallable((attempt, _) async {
        page.setVisible(false);
        await _settle();
        page.setVisible(true);
        throw FirebaseFunctionsException(code: 'unavailable', message: 'network');
      });
      await expectLater(
        ReceiptScanScope.run(
          () => model(c, CloudGenerativeModel.receiptDeepTier).generateContent([Content.text('x')]),
        ),
        throwsA(isA<FirebaseFunctionsException>()),
      );
      expect(c.payloads.length, 2);
    });

    test('helper calls (no receipt tier) never send a scanId or resume', () async {
      final c = _FakeCallable((attempt, _) async {
        page.setVisible(false);
        await _settle();
        page.setVisible(true);
        throw FirebaseFunctionsException(code: 'unavailable', message: 'network');
      });
      await expectLater(
        ReceiptScanScope.run(() => model(c, null).generateContent([Content.text('x')])),
        throwsA(isA<FirebaseFunctionsException>()),
      );
      expect(c.payloads.length, 1);
      expect((c.payloads.single as Map).containsKey('scanId'), isFalse);
    });
  });

  group('TAG-118 AiReceiptService first check (visible-time budgets)', () {
    late _FakeBackend page;
    setUp(() {
      page = _FakeBackend();
      PageVisibility.useBackendForTest(page);
    });
    tearDown(() => PageVisibility.useBackendForTest(ScreenWakeLock.platformBackend));

    // Scaled down (attemptTimeout keeps a 3s floor): per-call 4s (app: 40s),
    // budget 5s (app: 60s).
    const perCall = Duration(seconds: 4);
    const budget = Duration(seconds: 5);

    CloudGenerativeModel m(String name, _FakeCallable c) => CloudGenerativeModel(
          model: name,
          requestTier: CloudGenerativeModel.receiptFastTier,
          functions: _FakeFunctions(c),
        );

    test('screen locked longer than every budget -> resumed answer, one model, no timeout, no fallback', () async {
      final primary = _FakeCallable((attempt, _) async {
        if (attempt == 1) {
          page.setVisible(false); // screen locks right after the call goes out
          // Hidden longer than the whole first-check budget (app: ~70s of 60s).
          await Future<void>.delayed(const Duration(seconds: 6));
          page.setVisible(true);
          throw FirebaseFunctionsException(code: 'deadline-exceeded', message: 'timeout');
        }
        return _answer; // server hands back the finished answer
      });
      final fb1 = _FakeCallable((_, _) async => _answer);
      final fb2 = _FakeCallable((_, _) async => _answer);
      final out = await ReceiptScanScope.run(
        () => AiReceiptService.firstCheckForTest(
          m('primary', primary),
          m('fb1', fb1),
          m('fb2', fb2),
          [Content.text('x')],
          budget: budget,
          perCall: perCall,
        ),
      );
      expect(out.text, '{"ok":1}');
      expect(primary.payloads.length, 2);
      expect((primary.payloads[1] as Map)['scanId'], (primary.payloads[0] as Map)['scanId']);
      expect(fb1.payloads, isEmpty);
      expect(fb2.payloads, isEmpty);
    });

    test('page stays visible -> the same per-call timeout as before', () async {
      final slow = _FakeCallable((_, _) async {
        await Future<void>.delayed(const Duration(seconds: 6));
        return _answer;
      });
      final fb = _FakeCallable((_, _) async => _answer);
      final sw = Stopwatch()..start();
      await expectLater(
        ReceiptScanScope.run(
          () => AiReceiptService.firstCheckForTest(
            m('primary', slow),
            m('fb1', fb),
            m('fb2', fb),
            [Content.text('x')],
            budget: budget,
            perCall: perCall,
          ),
        ),
        throwsA(isA<TimeoutException>()),
      );
      expect(sw.elapsed, lessThan(const Duration(milliseconds: 4800)));
      expect(fb.payloads, isEmpty);
    });
  });

  group('TAG-118 PageVisibility.visibleTimeout', () {
    late _FakeBackend page;
    setUp(() {
      page = _FakeBackend();
      PageVisibility.useBackendForTest(page);
    });
    tearDown(() => PageVisibility.useBackendForTest(ScreenWakeLock.platformBackend));

    test('visible the whole time: times out like Future.timeout', () async {
      final sw = Stopwatch()..start();
      await expectLater(
        PageVisibility.visibleTimeout(Completer<int>().future, const Duration(milliseconds: 100)),
        throwsA(isA<TimeoutException>()),
      );
      expect(sw.elapsed, lessThan(const Duration(milliseconds: 400)));
    });

    test('hidden time does not count; result arriving after unlock wins', () async {
      final c = Completer<int>();
      final f = PageVisibility.visibleTimeout(c.future, const Duration(milliseconds: 200));
      await Future<void>.delayed(const Duration(milliseconds: 20));
      page.setVisible(false);
      await Future<void>.delayed(const Duration(milliseconds: 500));
      page.setVisible(true);
      await Future<void>.delayed(const Duration(milliseconds: 50));
      c.complete(7);
      expect(await f, 7);
    });

    test('after unlock the remaining visible time still runs out', () async {
      final f = PageVisibility.visibleTimeout(Completer<int>().future, const Duration(milliseconds: 200),
          onTimeout: () => -1);
      page.setVisible(false);
      await Future<void>.delayed(const Duration(milliseconds: 400));
      page.setVisible(true);
      final sw = Stopwatch()..start();
      expect(await f, -1);
      expect(sw.elapsed, greaterThan(const Duration(milliseconds: 100)));
    });
  });
}
