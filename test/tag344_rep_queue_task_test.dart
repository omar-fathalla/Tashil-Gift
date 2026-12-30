import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:al_mraay/features/client_portal/offline/rep_queue_firebase.dart';
import 'package:al_mraay/features/client_portal/offline/rep_queue_item.dart';
import 'package:al_mraay/features/client_portal/offline/rep_queue_lock.dart';
import 'package:al_mraay/features/client_portal/offline/rep_queue_store.dart';
import 'package:al_mraay/features/client_portal/offline/rep_queue_worker.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

import 'tag271_rep_queue_test.dart' show FakeCipher, FakeServer;

class _Server extends FakeServer {
  Future<bool> Function()? onSignIn;
  @override
  Future<bool> signIn() => onSignIn?.call() ?? super.signIn();
}

class _User extends Fake implements User {
  _User({this.failure});
  final Object? failure;
  final List<bool> refreshes = [];
  @override
  String get uid => 'rep-1';
  @override
  Future<String?> getIdToken([bool forceRefresh = false]) async {
    refreshes.add(forceRefresh);
    if (failure != null) throw failure!;
    return 'id-token-secret';
  }
}

/// The saved session comes back only after [later].
class _Auth extends Fake implements FirebaseAuth {
  _Auth(this.later);
  final Future<User?> later;
  User? _user;
  @override
  User? get currentUser => _user;
  @override
  Stream<User?> authStateChanges() => Stream.fromFuture(later.then((u) => _user = u));
}

class _Firestore extends Fake implements FirebaseFirestore {}

class _Storage extends Fake implements FirebaseStorage {}

void main() {
  late Directory dir;
  late RepQueueStore store;
  late _Server server;
  late int starts;
  late int locks = 0;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('rep_queue_task');
    store = RepQueueStore(dir, FakeCipher());
    server = _Server();
    starts = 0;
  });
  tearDown(() => dir.deleteSync(recursive: true));

  Future<void> add() => store.add(
    RepQueueItem(
      id: 'a',
      uid: 'rep-1',
      slug: 'choco',
      campaignId: 'c1',
      campaignName: 'العرض',
      auto: false,
      cutoffMs: DateTime.utc(2027, 1, 9).millisecondsSinceEpoch,
      capturedAtMs: DateTime.utc(2026, 12, 29).millisecondsSinceEpoch,
      sha256: ['h0'],
      name: 'أحمد',
      phone: '01000000482',
    ),
    [utf8.encode('photo')],
  );

  Future<bool> run({Future<String?> Function()? deviceToken}) => runRepQueueTask(
    lock: RepQueueLock(name: 'tag344_${locks++}'),
    stopped: () => false,
    openStore: () async => store,
    start: () async => starts++,
    deviceToken: deviceToken ?? () async => 'device-token-secret',
    openServer: () => server,
  );

  test(
    'the device check and the sign-in start together, and nothing is sent before both',
    () async {
      await add();
      final device = Completer<String?>();
      final signIn = Completer<bool>();
      final asked = <String>[];
      server.onSignIn = () {
        asked.add('sign-in');
        return signIn.future;
      };
      final done = run(
        deviceToken: () {
          asked.add('device');
          return device.future;
        },
      );
      while (asked.length < 2) {
        await Future<void>.delayed(const Duration(milliseconds: 1));
      }
      signIn.complete(true);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(server.calls, isEmpty);
      device.complete('t');
      expect(await done, isTrue);
      expect(server.calls, ['photo a 0 photo', 'record a 01000000482']);
    },
  );

  test('no device token, no session, or a failed step: nothing is sent, try again', () async {
    await add();
    expect(await run(deviceToken: () async => null), isFalse);
    expect(await run(deviceToken: () async => throw TimeoutException('x')), isFalse);
    server.onSignIn = () async => false;
    expect(await run(), isFalse);
    server.onSignIn = () async => throw FirebaseAuthException(code: 'network-request-failed');
    expect(await run(), isFalse);
    expect(server.calls, isEmpty);
    // The lock was let go each time and the receipt still waits.
    server.onSignIn = null;
    expect(await run(), isTrue);
    expect(server.calls, hasLength(2));
  });

  test('nothing waits: Firebase is not started', () async {
    expect(await run(), isTrue);
    expect(starts, 0);
  });

  test('the log has step names and times only', () async {
    await add();
    final lines = <String>[];
    final print = debugPrint;
    debugPrint = (m, {wrapWidth}) => lines.add(m ?? '');
    try {
      await run();
      await add();
      server.fail = (_) => FirebaseAuthException(code: 'x', message: 'id-token-secret');
      await run();
    } finally {
      debugPrint = print;
    }
    for (final step in ['start', 'device check', 'sign-in', 'photo', 'record']) {
      expect(
        lines.where((l) => RegExp('^\\[RepQueue\\] $step: \\d+ ms\$').hasMatch(l)),
        isNotEmpty,
      );
    }
    expect(lines.join('\n'), isNot(matches(RegExp('secret|01000000482|أحمد'))));
  });

  group('the sign-in', () {
    FirebaseRepQueueServer on(Future<User?> user) =>
        FirebaseRepQueueServer(auth: _Auth(user), firestore: _Firestore(), storage: _Storage());

    test('waits for the saved session, and does not force a new token', () async {
      final user = _User();
      expect(
        await on(Future.delayed(const Duration(milliseconds: 5), () => user)).signIn(),
        isTrue,
      );
      expect(user.refreshes, [false]);
    });

    test('no session is false, a failed token is an error', () async {
      expect(await on(Future.value()).signIn(), isFalse);
      final failing = _User(failure: FirebaseAuthException(code: 'network-request-failed'));
      await expectLater(on(Future.value(failing)).signIn(), throwsA(isA<FirebaseAuthException>()));
    });
  });
}
