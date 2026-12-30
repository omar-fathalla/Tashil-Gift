import 'dart:async';
import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;
import 'dart:ui' show AppLifecycleState, IsolateNameServer;

import 'package:al_mraay/features/client_portal/offline/rep_queue_controller.dart';
import 'package:al_mraay/features/client_portal/offline/rep_queue_item.dart';
import 'package:al_mraay/features/client_portal/offline/rep_queue_lock.dart';
import 'package:al_mraay/features/client_portal/offline/rep_queue_store.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rep_queue_native/rep_queue_native.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Cipher implements RepQueueCipher {
  @override
  Future<Uint8List> seal(Uint8List plain) async => plain;
  @override
  Future<Uint8List> open(Uint8List sealed) async => sealed;
}

class _Native extends RepQueueNative {
  @override
  Future<bool> isOnline() async => true;
}

class _Back extends Fake implements RepQueueBack {
  final sent = <String>[];
  @override
  Future<String?> uid() async => 'rep-1';
  @override
  Future<bool?> enabled() async => true;
  @override
  Future<DateTime?> now() async => DateTime.now();
  @override
  Future<void> uploadPhoto(RepQueueItem item, int part, Uint8List bytes) async {}
  @override
  Future<void> createRecord(RepQueueItem item) async => sent.add(item.id);
}

/// Counts the tries, and how many ran at the same time.
class _Lock extends RepQueueLock {
  _Lock({required super.name, super.answerLimit});
  int tries = 0;
  int _now = 0;
  int most = 0;
  @override
  Future<bool> take() async {
    tries++;
    most = math.max(most, ++_now);
    try {
      return await super.take();
    } finally {
      _now--;
    }
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const wait = Duration(milliseconds: 60);
  late Directory dir;
  late RepQueueStore onDisk;
  late _Back back;
  late _Lock lock;
  late RepQueueLock task;
  late RepQueueController queue;
  var locks = 0;

  Future<void> until(bool Function() done) async {
    for (var i = 0; i < 400 && !done(); i++) {
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
    expect(done(), isTrue);
  }

  setUp(() async {
    SharedPreferences.setMockInitialValues({RepQueueController.enabledKey: true});
    dir = Directory.systemTemp.createTempSync('tag347');
    // Another store on the same folder, as the background task has.
    onDisk = RepQueueStore(dir, _Cipher());
    for (final id in ['a', 'b']) {
      await onDisk.add(
        RepQueueItem(
          id: id,
          uid: 'rep-1',
          slug: 'choco',
          campaignId: 'c1',
          campaignName: 'العرض',
          auto: false,
          cutoffMs: DateTime.utc(2099).millisecondsSinceEpoch,
          capturedAtMs: DateTime.utc(2026, 12, 29).millisecondsSinceEpoch,
          sha256: [id],
          name: 'أحمد',
          phone: '01000000482',
        ),
        [Uint8List(4)],
      );
    }
    final name = 'tag347_${locks++}';
    back = _Back();
    task = RepQueueLock(name: name);
    lock = _Lock(name: name, answerLimit: const Duration(milliseconds: 150));
    queue = RepQueueController(
      store: RepQueueStore(dir, _Cipher()),
      server: back,
      native: _Native(),
      schedule: ({bool fresh = false}) async {},
      lock: lock,
      lockedWait: wait,
    );
  });
  tearDown(() {
    task.release();
    dir.deleteSync(recursive: true);
  });

  RepQueueStatus of(String id) => queue.itemOf(id)!.status;

  test(
    'the list follows the task while it still sends, then the page sends the rest once',
    () async {
      expect(await task.take(), isTrue);
      await queue.start();
      await until(() => lock.tries > 0);
      expect(of('a'), RepQueueStatus.waiting);

      await onDisk.update('a', (i) => i.status = RepQueueStatus.arrived);
      await until(() => of('a') == RepQueueStatus.arrived);
      expect(back.sent, isEmpty);

      task.release();
      await until(() => of('b') == RepQueueStatus.arrived);
      expect(back.sent, ['b']);
      final tries = lock.tries;
      await Future<void>.delayed(wait * 5);
      expect(lock.tries, tries, reason: 'the lock was free: no more early tries');
      queue.dispose();
    },
  );

  test('many sends keep one timer', () async {
    await task.take();
    await queue.start();
    await until(() => lock.tries > 0);
    for (var i = 0; i < 10; i++) {
      await queue.send();
    }
    final tries = lock.tries;
    await Future<void>.delayed(wait * 5);
    expect(lock.tries - tries, inInclusiveRange(1, 6));
    queue.dispose();
  });

  test('no tries while paused, in the background, or closed', () async {
    await task.take();
    await queue.start();
    await until(() => lock.tries > 1);
    Future<void> quiet() async {
      await Future<void>.delayed(wait);
      final tries = lock.tries;
      await Future<void>.delayed(wait * 5);
      expect(lock.tries, tries);
    }

    queue.pause();
    await quiet();
    var before = lock.tries;
    queue.resume();
    await until(() => lock.tries > before + 1);

    queue.didChangeAppLifecycleState(AppLifecycleState.paused);
    await quiet();
    before = lock.tries;
    queue.didChangeAppLifecycleState(AppLifecycleState.resumed);
    await until(() => lock.tries > before + 1);

    queue.dispose();
    await quiet();
  });

  test('a holder that does not answer: tries never overlap, and the page takes over', () async {
    final gone = ReceivePort();
    addTearDown(gone.close);
    IsolateNameServer.registerPortWithName(gone.sendPort, lock.name);
    await queue.start();
    for (var i = 0; i < 5; i++) {
      unawaited(queue.send(force: true));
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }
    await until(() => back.sent.length == 2);
    expect(lock.most, 1);
    queue.dispose();
  });
}
