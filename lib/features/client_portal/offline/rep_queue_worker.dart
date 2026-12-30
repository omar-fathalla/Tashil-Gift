/// TAG-271: Android WorkManager sends the queue when the network is back and
/// the app is closed. The task carries no data: what to send is in the store.
library;

import 'dart:async';
import 'dart:io';
import 'dart:ui' show DartPluginRegistrant;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:rep_queue_native/rep_queue_native.dart';
import 'package:workmanager_android/workmanager_android.dart';
import 'package:workmanager_platform_interface/workmanager_platform_interface.dart';

import '../../../core/services/firebase_scope.dart';
import '../../../core/services/rep_firebase_start.dart';
import 'rep_queue_firebase.dart';
import 'rep_queue_lock.dart';
import 'rep_queue_sender.dart';
import 'rep_queue_store.dart';

const String kRepQueueTask = 'rep_queue_send';

Future<RepQueueStore> openRepQueueStore() async {
  final dir = Directory(
    p.join((await getApplicationSupportDirectory()).path, 'rep_queue'),
  );
  if (defaultTargetPlatform == TargetPlatform.iOS) {
    // TAG-350: the key is not in a backup, so the receipts have no use there.
    await dir.create(recursive: true);
    await const RepQueueNative().keepOutOfBackup(dir.path);
  }
  return RepQueueStore(dir, const NativeRepQueueCipher());
}

FirebaseRepQueueServer repQueueServer() => FirebaseRepQueueServer(
  auth: scopedAuth(),
  firestore: scopedFirestore(),
  storage: scopedStorage(),
);

/// Asks Android to send as soon as there is a network. [fresh] drops the
/// waiting time an earlier try has built up. The iPhone gives no such promise,
/// so there the queue is sent while the app is open only.
Future<void> scheduleRepQueue({bool fresh = false}) async {
  if (defaultTargetPlatform != TargetPlatform.android) return;
  final work = WorkmanagerAndroid();
  await work.initialize(repQueueDispatcher);
  await work.registerOneOffTask(
    kRepQueueTask,
    kRepQueueTask,
    constraints: Constraints(networkType: NetworkType.connected),
    existingWorkPolicy: fresh ? ExistingWorkPolicy.replace : ExistingWorkPolicy.keep,
    backoffPolicy: BackoffPolicy.exponential,
    backoffPolicyDelay: const Duration(seconds: 30),
  );
}

@pragma('vm:entry-point')
void repQueueDispatcher() {
  WidgetsFlutterBinding.ensureInitialized();
  DartPluginRegistrant.ensureInitialized();
  WorkmanagerFlutterApi.setUp(_RepQueueTask());
  unawaited(
    WorkmanagerHostApi().notifyBackgroundChannelInitialized().catchError((Object e) {
      debugPrint('[RepQueue] task start not confirmed: ${e.runtimeType}');
    }),
  );
}

/// The work of one background run; false asks Android to try again later.
/// The parameters are for tests.
Future<bool> runRepQueueTask({
  required RepQueueLock lock,
  required bool Function() stopped,
  Future<RepQueueStore> Function() openStore = openRepQueueStore,
  Future<void> Function() start = startRepFirebase,
  Future<String?> Function() deviceToken = _deviceToken,
  RepQueueServer Function() openServer = repQueueServer,
}) async {
  // The app is open and sending.
  if (!await lock.take()) return false;
  try {
    final store = await openStore();
    if (!(await store.load()).any((i) => i.status.notSent)) return true;
    await repQueueStep('start', start);
    final server = openServer();
    // TAG-344: both need the network and neither needs the other, so they run
    // together. Without the device check the server may refuse, and without
    // the sign-in it will; Android asks again.
    final (token, signedIn) = await (
      repQueueStep('device check', deviceToken),
      repQueueStep('sign-in', server.signIn),
    ).wait;
    if (token == null || !signedIn) return false;
    return await RepQueueSender(
      store: store,
      server: server,
    ).run(force: true, stopped: () => stopped() || lock.stopAsked);
  } catch (e) {
    debugPrint('[RepQueue] task failed: ${e.runtimeType}');
    return false;
  } finally {
    lock.release();
  }
}

Future<String?> _deviceToken() => scopedAppCheck().getToken().timeout(const Duration(seconds: 20));

class _RepQueueTask implements WorkmanagerFlutterApi {
  final RepQueueLock _lock = RepQueueLock();
  bool _stopped = false;

  /// False asks Android to try again later.
  @override
  Future<bool> executeTask(String taskName, Map<String?, Object?>? inputData) async {
    if (taskName != kRepQueueTask) return true;
    return runRepQueueTask(lock: _lock, stopped: () => _stopped);
  }

  @override
  Future<void> onTaskStopped(String taskName, int stopReason) async => _stopped = true;

  @override
  Future<void> backgroundChannelInitialized() async {}

  @override
  Future<void> onProgressUpdate(String uniqueName, Map<String?, Object?>? progress) async {}
}
