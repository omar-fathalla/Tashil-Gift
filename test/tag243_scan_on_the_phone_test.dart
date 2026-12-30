// TAG-243: the phone app keeps the screen on during a scan, knows when it was
// hidden, and asks before the back button drops a receipt.
import 'dart:async';

import 'package:al_mraay/core/localization/app_strings.dart';
import 'package:al_mraay/core/utils/screen_wake_lock.dart';
import 'package:al_mraay/core/utils/screen_wake_lock_stub.dart';
import 'package:al_mraay/features/client_portal/presentation/widgets/leave_scan_question.dart';
import 'package:al_mraay/features/client_portal/presentation/widgets/receipt_issue_dialog.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const _states = AppLifecycleState.values;

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  late List<String> calls;
  const backend = ScreenWakeLock.platformBackend;

  Future<void> go(List<AppLifecycleState> states) async {
    for (final s in states) {
      binding.handleAppLifecycleStateChanged(s);
      await pumpEventQueue();
    }
  }

  Future<void> away() => go([
    AppLifecycleState.inactive,
    AppLifecycleState.hidden,
    AppLifecycleState.paused,
  ]);
  Future<void> back() => go([
    AppLifecycleState.hidden,
    AppLifecycleState.inactive,
    AppLifecycleState.resumed,
  ]);

  setUp(() async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    await go([AppLifecycleState.resumed]);
    calls = [];
    binding.defaultBinaryMessenger.setMockMethodCallHandler(
      screenAwakeChannel,
      (call) async {
        calls.add(call.method);
        return null;
      },
    );
  });
  tearDown(() => debugDefaultTargetPlatformOverride = null);

  test('hidden and back are one change each; inactive is none', () async {
    final a = <bool>[], b = <bool>[];
    final subs = [
      backend.visibilityChanges().listen(a.add),
      backend.visibilityChanges().listen(b.add),
    ];
    await go([AppLifecycleState.inactive, AppLifecycleState.resumed]);
    expect(a, isEmpty);
    await away();
    expect(a, [false]);
    expect(backend.isVisible(), isFalse);
    await go([AppLifecycleState.hidden, AppLifecycleState.inactive]);
    expect(a, [false], reason: 'not back yet');
    await go([AppLifecycleState.resumed]);
    expect(a, [false, true]);
    expect(b, a);
    expect(_states, hasLength(5), reason: 'a new state needs a decision');
    for (final s in subs) {
      await s.cancel();
    }
  });

  test('three trips away: the flag stays, then goes off once', () async {
    final body = Completer<void>();
    final scan = ScreenWakeLock.hold(() => body.future);
    await pumpEventQueue();
    for (var i = 0; i < 3; i++) {
      await away();
      await back();
    }
    expect(calls, ['acquire']);
    body.complete();
    await scan;
    await pumpEventQueue();
    expect(calls, ['acquire', 'release']);
  });

  test('two scans at once: off after the last one', () async {
    final one = Completer<void>(), two = Completer<void>();
    final first = ScreenWakeLock.hold(() => one.future);
    final second = ScreenWakeLock.hold(() => two.future);
    await pumpEventQueue();
    await away();
    await back();
    one.complete();
    await first;
    await pumpEventQueue();
    expect(calls, ['acquire']);
    two.complete();
    await second;
    await pumpEventQueue();
    expect(calls, ['acquire', 'release']);
  });

  test('a scan that fails while hidden still lets go', () async {
    final body = Completer<void>();
    final scan = ScreenWakeLock.hold(() => body.future);
    await pumpEventQueue();
    await away();
    body.completeError(StateError('x'));
    await expectLater(scan, throwsStateError);
    await pumpEventQueue();
    await back();
    expect(calls, ['acquire', 'release']);
  });

  test('releasing one handle twice does not count twice', () async {
    final a = (await backend.request())!;
    final b = (await backend.request())!;
    await backend.release(a);
    await backend.release(a);
    expect(calls, ['acquire']);
    await backend.release(b);
    expect(calls, ['acquire', 'release']);
  });

  test('a refused request leaves nothing held', () async {
    binding.defaultBinaryMessenger.setMockMethodCallHandler(
      screenAwakeChannel,
      (call) async => throw PlatformException(code: 'no'),
    );
    expect(await backend.request(), isNull);
    calls = [];
    binding.defaultBinaryMessenger.setMockMethodCallHandler(
      screenAwakeChannel,
      (call) async {
        calls.add(call.method);
        return null;
      },
    );
    await backend.release((await backend.request())!);
    expect(calls, ['acquire', 'release']);
  });

  test('on both phones, not on a computer', () {
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    for (final (platform, supported) in [
      (TargetPlatform.iOS, true),
      (TargetPlatform.android, true),
      (TargetPlatform.macOS, false),
    ]) {
      debugDefaultTargetPlatformOverride = platform;
      expect(backend.supported, supported, reason: platform.name);
    }
  });

  test('no connection is not "service unavailable"', () {
    ReceiptIssueKind of(String message) => classifyReceiptException(
      FirebaseFunctionsException(code: 'unavailable', message: message),
    );
    expect(of('UNAVAILABLE'), ReceiptIssueKind.network);
    expect(of('The service is unavailable now.'), ReceiptIssueKind.aiUnavailable);
    expect(
      of('The scan did not finish; please try again.'),
      ReceiptIssueKind.aiUnavailable,
    );
  });

  group('TAG-293: the stack trace does not pick the message', () {
    final stack = StackTrace.fromString(
      '#0      StandardMethodCodec.decodeEnvelope (package:flutter/message_codecs.dart:503)\n'
      '#1      HttpsCallable.call (package:cloud_functions/https_callable.dart:51)\n'
      '#2      Future.timeout (dart:async/future_impl.dart:1034)\n'
      '#3      internal connection network',
    );
    FirebaseFunctionsException error(String code, String message) =>
        FirebaseFunctionsException(
          code: code,
          message: message,
          stackTrace: stack,
        );

    test('each error keeps the kind of its own message', () {
      final offline = error('unavailable', 'UNAVAILABLE');
      expect('$offline', contains('timeout'));
      for (final (e, kind) in <(Object, ReceiptIssueKind)>[
        (offline, ReceiptIssueKind.network),
        (Exception('$offline'), ReceiptIssueKind.network),
        (
          error('unavailable', 'The service is unavailable now.'),
          ReceiptIssueKind.aiUnavailable,
        ),
        (
          error('deadline-exceeded', 'DEADLINE_EXCEEDED'),
          ReceiptIssueKind.timeout,
        ),
        (TimeoutException('scan'), ReceiptIssueKind.timeout),
        // Only the stack names a service: nothing is known about this error.
        (StateError('no element\n$stack'), ReceiptIssueKind.generic),
      ]) {
        expect(classifyReceiptException(e), kind, reason: '$e');
      }
    });

    test('the error the M31 logged in airplane mode', () {
      // The word «timeout» is in a function name of ours.
      const text =
          '[firebase_functions/unavailable] UNAVAILABLE\n\n'
          '#0      _extractReplyValueOrThrow (package:cloud_functions_platform_interface/messages.pigeon.dart)\n'
          '#3      HttpsCallable.call (package:cloud_functions/https_callable.dart)\n'
          '#4      CloudGenerativeModel._callResumable (package:al_mraay/core/services/gemini_cloud_model.dart:155)\n'
          '#7      PageVisibility.visibleTimeout (package:al_mraay/core/utils/screen_wake_lock.dart:199)';
      final e = FirebaseFunctionsException(
        code: 'unavailable',
        message: 'UNAVAILABLE',
        stackTrace: StackTrace.fromString(text.split('\n\n').last),
      );
      expect('$e'.trim(), text);
      expect(classifyReceiptException(e), ReceiptIssueKind.network);
      expect(classifyReceiptException(text), ReceiptIssueKind.network);
    });

    test('the web text is unchanged', () {
      final e = error('unavailable', 'UNAVAILABLE');
      expect(receiptErrorText(e, web: true), '$e');
      expect(
        receiptErrorText(e, web: false),
        '[firebase_functions/unavailable] UNAVAILABLE',
      );
    });
  });

  testWidgets('the question on a 360dp phone', (t) async {
    debugDefaultTargetPlatformOverride = null;
    t.view.physicalSize = const Size(360, 640);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    for (final lang in ['ar', 'en', 'hi']) {
      var stayed = 0, left = 0;
      final s = AppStrings(lang);
      await t.pumpWidget(
        MaterialApp(
          home: LeaveScanQuestion(
            strings: s,
            onStay: () => stayed++,
            onLeave: () => left++,
          ),
        ),
      );
      await t.tap(find.text(s.repLeaveScanStay));
      await t.tapAt(const Offset(5, 5));
      expect((stayed, left), (2, 0));
      await t.tap(find.text(s.repLeaveScanLeave));
      expect(left, 1);
      expect(t.takeException(), isNull);
    }
  });
}
