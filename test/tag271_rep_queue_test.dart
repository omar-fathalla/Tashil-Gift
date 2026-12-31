import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:ui' show IsolateNameServer;

import 'package:al_mraay/features/client_portal/offline/rep_queue_item.dart';
import 'package:al_mraay/features/client_portal/offline/rep_queue_lock.dart';
import 'package:al_mraay/features/client_portal/offline/rep_queue_sender.dart';
import 'package:al_mraay/features/client_portal/offline/rep_queue_store.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Reversible, and the plain text is not in the file. [lost]: a new key.
class FakeCipher implements RepQueueCipher {
  bool lost = false;

  /// The next seal waits for this, or fails with it.
  Completer<void>? hold;
  void failNext() => hold = Completer<void>()
    ..future.ignore()
    ..completeError(StateError('disk'));
  @override
  Future<Uint8List> seal(Uint8List plain) async {
    final wait = hold;
    hold = null;
    await wait?.future;
    return _flip(plain);
  }

  Uint8List _flip(Uint8List bytes) => Uint8List.fromList([for (final b in bytes) b ^ 0x5a]);
  @override
  Future<Uint8List> open(Uint8List sealed) async {
    if (lost) throw const RepQueueUnreadable();
    return _flip(sealed);
  }
}

class FakeServer implements RepQueueServer {
  String? session = 'rep-1';
  DateTime? clock = DateTime.utc(2026, 12, 30);
  final List<String> calls = [];
  Object? Function(String call)? fail;

  Future<void> _call(String c) async {
    calls.add(c);
    final e = fail?.call(c);
    if (e != null) throw e;
  }

  @override
  Future<String?> uid() async => session;
  @override
  Future<bool> signIn() async => session != null;
  @override
  Future<void> uploadPhoto(RepQueueItem item, int part, Uint8List bytes) =>
      _call('photo ${item.id} $part ${utf8.decode(bytes)}');
  @override
  Future<void> createRecord(RepQueueItem item) => _call('record ${item.id} ${item.phone}');
  @override
  Future<DateTime?> now() async {
    calls.add('now');
    return clock;
  }
}

FirebaseException denied() => FirebaseException(plugin: 'firestore', code: 'permission-denied');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory dir;
  late FakeCipher cipher;
  late FakeServer server;
  late RepQueueStore store;
  var now = DateTime.utc(2026, 12, 29, 12);

  setUp(() {
    dir = Directory.systemTemp.createTempSync('rep_queue');
    cipher = FakeCipher();
    server = FakeServer();
    store = RepQueueStore(dir, cipher);
    now = DateTime.utc(2026, 12, 29, 12);
  });
  tearDown(() => dir.deleteSync(recursive: true));

  RepQueueSender sender() => RepQueueSender(store: store, server: server, clock: () => now);

  Future<RepQueueItem> add(
    String id, {
    int minute = 0,
    int parts = 1,
    String uid = 'rep-1',
    DateTime? cutoff,
  }) async {
    final item = RepQueueItem(
      id: id,
      uid: uid,
      slug: 'choco',
      campaignId: 'c1',
      campaignName: 'العرض',
      auto: false,
      cutoffMs: (cutoff ?? DateTime.utc(2027, 1, 9, 22)).millisecondsSinceEpoch,
      capturedAtMs: DateTime.utc(2026, 12, 29, 10, minute).millisecondsSinceEpoch,
      sha256: [for (var i = 0; i < parts; i++) 'h$i'],
      name: 'أحمد',
      phone: '01000000482',
    );
    await store.add(item, [for (var i = 0; i < parts; i++) utf8.encode('$id-photo$i')]);
    return item;
  }

  Future<RepQueueItem> read(String id) async => (await store.load()).singleWhere((i) => i.id == id);
  List<String> files() => [for (final f in dir.listSync()) f.path.split('/').last]..sort();

  group('store', () {
    test('keeps every field, and no plain customer data on the disk', () async {
      final item = await add('a-1', parts: 2);
      expect((await read('a-1')).toJson(), item.toJson());
      expect(files(), ['a-1.item', 'a-1_0.photo', 'a-1_1.photo']);
      for (final f in dir.listSync().cast<File>()) {
        final text = latin1.decode(f.readAsBytesSync());
        expect(text, isNot(contains('01000000482')));
        expect(text, isNot(contains('photo')));
      }
      expect('$item', isNot(contains('01000000482')));
      expect('$item', isNot(contains('أحمد')));
    });

    test('a removed receipt is never written back', () async {
      await add('a-1');
      await store.remove('a-1');
      expect(await store.update('a-1', (i) => i.status = RepQueueStatus.arrived), isNull);
      expect(files(), isEmpty);
    });

    test('a lost key is counted, not hidden', () async {
      await add('a-1');
      cipher.lost = true;
      expect(await store.load(), isEmpty);
      expect(store.unreadable, 1);
      await store.removeUnreadable();
      expect(files(), isEmpty);
    });

    test('TAG-294: a receipt removed during a change stays removed', () async {
      await add('a-1');
      final hold = cipher.hold = Completer<void>();
      final updated = store.update('a-1', (i) => i.seenAtMs = 1);
      while (cipher.hold != null) {
        await Future<void>.delayed(Duration.zero);
      }
      // Another store of the same folder waits too.
      final removed = RepQueueStore(dir, cipher).remove('a-1');
      final late = store.update('a-1', (i) => i.seenAtMs = 2);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      hold.complete();
      expect((await updated)!.seenAtMs, 1);
      await removed;
      expect(await late, isNull);
      expect(files(), isEmpty);
    });

    test('TAG-294: a failed change does not stop the next ones', () async {
      await add('a-1');
      cipher.failNext();
      final failed = expectLater(store.update('a-1', (i) => i.seenAtMs = 1), throwsStateError);
      expect((await store.update('a-1', (i) => i.seenAtMs = 2))!.seenAtMs, 2);
      await failed;

      // add cleans up after itself while it holds the turn.
      cipher.failNext();
      await expectLater(add('b-2', parts: 2), throwsStateError);
      expect(files(), ['a-1.item', 'a-1_0.photo']);
      await add('c-3', minute: 1);
      expect((await store.load()).map((i) => i.id), ['a-1', 'c-3']);
    }, timeout: const Timeout(Duration(seconds: 10)));

    test('sweep takes orphans and half files, only when old', () async {
      await add('a-1');
      File('${dir.path}/b-2_0.photo').writeAsStringSync('x');
      File('${dir.path}/a-1.item.tmp').writeAsStringSync('x');
      await store.sweep();
      expect(files(), hasLength(4));
      await store.sweep(age: Duration.zero - const Duration(seconds: 5));
      expect(files(), ['a-1.item', 'a-1_0.photo']);
    });
  });

  group('sender', () {
    test('sends the oldest first and keeps no photo after arrival', () async {
      await add('b-2', minute: 5);
      await add('a-1', parts: 2);
      expect(await sender().run(), isTrue);
      expect(server.calls, [
        'photo a-1 0 a-1-photo0',
        'photo a-1 1 a-1-photo1',
        'record a-1 01000000482',
        'photo b-2 0 b-2-photo0',
        'record b-2 01000000482',
      ]);
      final a = await read('a-1');
      expect(a.status, RepQueueStatus.arrived);
      expect(a.phone, '01000000482', reason: 'TAG-314: until the receipt is closed');
      expect(a.phoneTail, '482');
      expect(files(), ['a-1.item', 'b-2.item']);
      server.calls.clear();
      expect(await sender().run(force: true), isTrue);
      expect(server.calls, isEmpty);
    });

    test('no session: nothing is sent and it stays', () async {
      await add('a-1');
      server.session = null;
      expect(await sender().run(), isFalse);
      expect(server.calls, isEmpty);
      expect((await read('a-1')).status, RepQueueStatus.waiting);
    });

    test('another session never sends it', () async {
      await add('a-1', uid: 'rep-0');
      await add('b-2', minute: 1);
      expect(await sender().run(), isTrue);
      expect(server.calls.where((c) => c.contains('a-1')), isEmpty);
      final a = await read('a-1');
      expect(a.status, RepQueueStatus.wrongRep);
      expect(a.phone, '01000000482');
      expect((await read('b-2')).status, RepQueueStatus.arrived);
    });

    test('TAG-374: its photo stays until the rep closes it', () async {
      await add('a-1', uid: 'rep-0');
      await sender().run();
      expect(files(), ['a-1.item', 'a-1_0.photo']);
      await store.update('a-1', (i) => i.seenAtMs = now.millisecondsSinceEpoch);
      now = now.add(const Duration(hours: 25));
      await sender().purge();
      expect(files(), ['a-1.item', 'a-1_0.photo'], reason: 'seen a day ago');
    });

    test('TAG-374: a photo file that is gone does not wait for ever', () async {
      await add('a-1', parts: 2);
      await add('b-2', minute: 1);
      File('${dir.path}/a-1_1.photo').deleteSync();
      expect(await sender().run(), isTrue);
      expect((await read('a-1')).status, RepQueueStatus.photoLost);
      expect(server.calls.where((c) => c.startsWith('record a-1')), isEmpty);
      expect((await read('b-2')).status, RepQueueStatus.arrived);
    });

    test('a network error stops the round and waits longer each time', () async {
      await add('a-1', parts: 2);
      await add('b-2', minute: 1);
      server.fail = (c) => c.startsWith('photo a-1 1') ? TimeoutException('') : null;
      expect(await sender().run(), isFalse);
      expect(server.calls.where((c) => c.contains('b-2')), isEmpty);
      var a = await read('a-1');
      expect(a.status, RepQueueStatus.waiting);
      expect(a.nextTryMs, now.add(const Duration(seconds: 30)).millisecondsSinceEpoch);
      server.calls.clear();
      await sender().run(force: true);
      expect(server.calls, ['photo a-1 1 a-1-photo1'], reason: 'part 0 is not sent twice');
      a = await read('a-1');
      expect(a.nextTryMs, now.add(const Duration(seconds: 60)).millisecondsSinceEpoch);
      server
        ..fail = null
        ..calls.clear();
      expect(await sender().run(), isFalse, reason: 'not its time yet');
      expect(server.calls.where((c) => c.contains('a-1')), isEmpty);
      now = now.add(const Duration(minutes: 2));
      expect(await sender().run(), isTrue);
    });

    test('refused by the rules before the end: paused, tried again', () async {
      await add('a-1');
      server.fail = (c) => c.startsWith('record') ? denied() : null;
      expect(await sender().run(), isFalse);
      final a = await read('a-1');
      expect(a.status, RepQueueStatus.campaignPaused);
      expect(a.nextTryMs, now.add(const Duration(hours: 6)).millisecondsSinceEpoch);
      expect(files(), contains('a-1_0.photo'));
      server.fail = null;
      expect(await sender().run(force: true), isTrue);
      expect((await read('a-1')).status, RepQueueStatus.arrived);
    });

    test('refused after the end by the server clock: final, the phone clock is not asked', () async {
      await add('a-1', cutoff: DateTime.utc(2026, 12, 29, 22));
      server
        ..fail = ((c) => c.startsWith('record') ? denied() : null)
        ..clock = null;
      now = DateTime.utc(2027, 3);
      expect(await sender().run(), isFalse);
      expect((await read('a-1')).status, RepQueueStatus.waiting);
      server.clock = DateTime.utc(2026, 12, 29, 22);
      expect(await sender().run(force: true), isTrue);
      final a = await read('a-1');
      expect(a.status, RepQueueStatus.campaignEnded);
      expect(a.arrivedAtMs, server.clock!.millisecondsSinceEpoch);
      expect(a.phone, '01000000482', reason: 'the rep still has to call');
      expect(files(), ['a-1.item']);
    });

    test('stops between two steps when the scan needs the network', () async {
      await add('a-1', parts: 2);
      var steps = 0;
      expect(await sender().run(stopped: () => steps++ > 1), isFalse);
      expect(server.calls, ['photo a-1 0 a-1-photo0']);
      expect((await read('a-1')).status, RepQueueStatus.waiting);
    });
  });

  group('purge', () {
    test('a seen final result goes after 24 hours, an unseen one stays', () async {
      await add('a-1');
      await add('b-2');
      await store.update('a-1', (i) {
        i
          ..status = RepQueueStatus.refused
          ..seenAtMs = now.millisecondsSinceEpoch;
      });
      await store.update('b-2', (i) => i.status = RepQueueStatus.refused);
      now = now.add(const Duration(hours: 23));
      await sender().purge();
      expect(await store.load(), hasLength(2));
      now = now.add(const Duration(hours: 1));
      await sender().purge();
      expect((await store.load()).single.id, 'b-2');
    });

    test('7 days after the end, by the server clock only', () async {
      await add('a-1', cutoff: DateTime.utc(2026, 12, 29, 22));
      now = DateTime.utc(2027, 6);
      server.clock = DateTime.utc(2027, 1, 5, 21);
      expect(await sender().purge(), 0);
      server.clock = null;
      expect(await sender().purge(), 0);
      expect(await store.load(), hasLength(1));
      server.clock = DateTime.utc(2027, 1, 5, 23);
      expect(await sender().purge(), 1);
      expect(files(), isEmpty);
    });
  });

  group('lock', () {
    test('one holder, free again after release', () async {
      final a = RepQueueLock(name: 't1'), b = RepQueueLock(name: 't1');
      expect(await a.take(), isTrue);
      expect(await b.take(), isFalse);
      b.askStop();
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(a.stopAsked, isTrue);
      a.release();
      expect(await b.take(), isTrue);
      expect(b.stopAsked, isFalse);
      b.release();
    });

    test('a holder that is gone does not block for ever', () async {
      final dead = ReceivePort();
      IsolateNameServer.registerPortWithName(dead.sendPort, 't2');
      dead.close();
      final a = RepQueueLock(name: 't2', answerLimit: const Duration(milliseconds: 50));
      expect(await a.take(), isTrue);
      a.release();
    });
  });

  test('only a lost key makes a receipt unreadable', () async {
    const channel = MethodChannel('tashil/rep_queue');
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    for (final (code, matcher) in [
      ('key_lost', isA<RepQueueUnreadable>()),
      ('failed', isA<PlatformException>()),
    ]) {
      messenger.setMockMethodCallHandler(channel, (_) async => throw PlatformException(code: code));
      await expectLater(
        const NativeRepQueueCipher().open(Uint8List(20)),
        throwsA(matcher),
      );
    }
  });

  test('nothing about the customer is logged', () async {
    final lines = <String?>[];
    final old = debugPrint;
    debugPrint = (m, {wrapWidth}) => lines.add(m);
    addTearDown(() => debugPrint = old);
    await add('a-1');
    server.fail = (_) => TimeoutException('');
    await sender().run();
    debugPrint = old;
    expect(lines, isNotEmpty);
    expect(lines.join(), isNot(contains('0100')));
    expect(lines.join(), isNot(contains('أحمد')));
  });
}
