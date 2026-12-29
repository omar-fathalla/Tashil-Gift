/// TAG-271: Android WorkManager sends the queue when the network is back and
/// the app is closed. The task carries no data: what to send is in the store.
library;

import 'dart:async';
import 'dart:io';
import 'dart:ui' show DartPluginRegistrant;

import 'package:flutter/widgets.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:workmanager_android/workmanager_android.dart';
import 'package:workmanager_platform_interface/workmanager_platform_interface.dart';

import '../../../core/services/firebase_scope.dart';
import '../../../core/services/rep_firebase_start.dart';
import 'rep_queue_firebase.dart';
import 'rep_queue_lock.dart';
import 'rep_queue_sender.dart';
import 'rep_queue_store.dart';

const String kRepQueueTask = 'rep_queue_send';

Future<RepQueueStore> openRepQueueStore() async => RepQueueStore(
  Directory(p.join((await getApplicationSupportDirectory()).path, 'rep_queue')),
  const NativeRepQueueCipher(),
);

FirebaseRepQueueServer repQueueServer() => FirebaseRepQueueServer(
  auth: scopedAuth(),
  firestore: scopedFirestore(),
  storage: scopedStorage(),
);

/// Asks Android to send as soon as there is a network. [fresh] drops the
/// waiting time an earlier try has built up.
Future<void> scheduleRepQueue({bool fresh = false}) async {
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

class _RepQueueTask implements WorkmanagerFlutterApi {
  final RepQueueLock _lock = RepQueueLock();
  bool _stopped = false;

  /// False asks Android to try again later.
  @override
  Future<bool> executeTask(String taskName, Map<String?, Object?>? inputData) async {
    if (taskName != kRepQueueTask) return true;
    // The app is open and sending.
    if (!await _lock.take()) return false;
    try {
      final store = await openRepQueueStore();
      if (!(await store.load()).any((i) => i.status.notSent)) return true;
      await startRepFirebase();
      // Without the device check the server may refuse; Android asks again.
      final token = await scopedAppCheck().getToken().timeout(const Duration(seconds: 20));
      if (token == null) return false;
      return await RepQueueSender(
        store: store,
        server: repQueueServer(),
      ).run(force: true, stopped: () => _stopped || _lock.stopAsked);
    } catch (e) {
      debugPrint('[RepQueue] task failed: ${e.runtimeType}');
      return false;
    } finally {
      _lock.release();
    }
  }

  @override
  Future<void> onTaskStopped(String taskName, int stopReason) async => _stopped = true;

  @override
  Future<void> backgroundChannelInitialized() async {}

  @override
  Future<void> onProgressUpdate(String uniqueName, Map<String?, Object?>? progress) async {}
}
