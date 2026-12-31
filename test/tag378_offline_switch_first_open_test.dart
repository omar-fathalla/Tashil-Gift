// TAG-378: on the first open after the install the offline switch was read
// before the anonymous sign-in was done. The rules refused it, and it was not
// read again until the app was started again.
import 'dart:async';
import 'dart:io';

import 'package:al_mraay/features/client_portal/domain/rep_app_update.dart' show repAppConfigPath;
import 'package:al_mraay/features/client_portal/offline/rep_queue_controller.dart';
import 'package:al_mraay/features/client_portal/offline/rep_queue_firebase.dart';
import 'package:al_mraay/features/client_portal/offline/rep_queue_lock.dart';
import 'package:al_mraay/features/client_portal/offline/rep_queue_store.dart';
import 'package:al_mraay/core/services/rep_session_guard.dart' show signInAnonymouslyOnce;
import 'package:cloud_firestore/cloud_firestore.dart' show FirebaseException;
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart' show MockFirebaseAuth;
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show AppLifecycleState;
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
  bool online = true;
  @override
  Future<bool> isOnline() async => online;
}

class _Back extends Fake implements RepQueueBack {
  int asked = 0;
  int refuse = 1;
  bool? answer = true;
  @override
  Future<bool?> enabled() async {
    if (asked++ < refuse) {
      throw FirebaseException(plugin: 'cloud_firestore', code: 'permission-denied');
    }
    return answer;
  }
}

class _NoStorage extends Fake implements FirebaseStorage {}

/// A sign-in that ends when the test says so.
class _SlowAuth extends MockFirebaseAuth {
  final gate = Completer<void>();
  int signIns = 0;
  @override
  Future<UserCredential> signInAnonymously() async {
    signIns++;
    await gate.future;
    return super.signInAnonymously();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory dir;
  late _Back back;
  late _Native native;
  var locks = 0;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    dir = Directory.systemTemp.createTempSync('tag378');
    back = _Back();
    native = _Native();
  });
  tearDown(() => dir.deleteSync(recursive: true));

  RepQueueController open({Duration every = const Duration(minutes: 5)}) {
    final queue = RepQueueController(
      store: RepQueueStore(dir, _Cipher()),
      server: back,
      native: native,
      schedule: ({bool fresh = false}) async {},
      lock: RepQueueLock(name: 'tag378_${locks++}'),
      sendEvery: every,
    );
    addTearDown(queue.dispose);
    return queue;
  }

  Future<void> settle([int ms = 20]) => Future<void>.delayed(Duration(milliseconds: ms));

  /// The rep's own question: does losing the network offer to keep a receipt?
  Future<bool> offersToKeep(RepQueueController queue) async {
    native.online = false;
    final offline = await queue.checkOffline();
    native.online = true;
    return offline;
  }

  test('a refused first read is repeated while the app stays open', () async {
    final queue = open(every: const Duration(milliseconds: 40));
    await queue.start();
    await settle(200);
    expect(back.asked, 2, reason: 'refused once, answered once, then not asked again');
    expect(await offersToKeep(queue), isTrue);
  });

  test('coming back to the app repeats a refused read', () async {
    final queue = open();
    await queue.start();
    await settle();
    expect(back.asked, 1);
    queue.didChangeAppLifecycleState(AppLifecycleState.resumed);
    await settle();
    expect(back.asked, 2);
    expect(await offersToKeep(queue), isTrue);
  });

  test('an answer is not asked for again, and no answer about it keeps it off', () async {
    back
      ..refuse = 0
      ..answer = null;
    final queue = open(every: const Duration(milliseconds: 40));
    await queue.start();
    await settle(200);
    queue.didChangeAppLifecycleState(AppLifecycleState.resumed);
    await settle();
    expect(back.asked, 1);
    expect(await offersToKeep(queue), isFalse);
  });

  test('the read waits for the sign-in that is running, and starts no second one', () async {
    final auth = _SlowAuth();
    final fs = FakeFirebaseFirestore();
    await fs.doc(repAppConfigPath).set({'offlineQueueEnabled': true});
    final server = FirebaseRepQueueServer(auth: auth, firestore: fs, storage: _NoStorage());
    unawaited(signInAnonymouslyOnce(auth));
    bool? value;
    final read = server.enabled().then((v) => value = v);
    await settle();
    expect(value, isNull);
    auth.gate.complete();
    await read;
    expect(value, isTrue);
    expect(auth.signIns, 1);
  });
}
