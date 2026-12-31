import 'dart:async';
import 'dart:io' show HttpDate;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../../../core/config/app_env.dart';
import '../../../core/constants/app_version_config.dart';
import '../../../core/services/rep_session_guard.dart' show signInAnonymouslyOnce;
import '../domain/rep_app_update.dart' show repAppConfigPath;
import '../domain/rep_entry.dart' show kRepLinkHosts;
import 'rep_queue_item.dart';
import 'rep_queue_controller.dart' show RepQueueBack;
import 'rep_queue_sender.dart';

/// TAG-271: the queue's server side on Firebase. Also reads back what the
/// phone no longer keeps: the photos and the customer's phone number.
class FirebaseRepQueueServer implements RepQueueBack {
  FirebaseRepQueueServer({
    required this.auth,
    required this.firestore,
    required this.storage,
    http.Client Function()? client,
  }) : _client = client ?? http.Client.new;

  final FirebaseAuth auth;
  final FirebaseFirestore firestore;
  final FirebaseStorage storage;
  final http.Client Function() _client;

  static const Duration _putLimit = Duration(minutes: 2);
  static const Duration _limit = Duration(seconds: 30);

  /// Bigger than any photo the camera page makes.
  static const int _maxPhotoBytes = 10 * 1024 * 1024;

  @override
  Future<String?> uid() async {
    final known = auth.currentUser;
    if (known != null) return known.uid;
    try {
      final user = await auth.authStateChanges().first.timeout(const Duration(seconds: 10));
      return user?.uid;
    } on TimeoutException {
      return null;
    }
  }

  @override
  Future<bool> signIn() async {
    if (await uid() == null) return false;
    // Asks the server only when the saved token has run out.
    return await auth.currentUser?.getIdToken().timeout(const Duration(seconds: 20)) != null;
  }

  DocumentReference<Map<String, dynamic>> _record(String captureId) =>
      firestore.collection('receipt_inbox').doc(captureId);

  @override
  Future<void> uploadPhoto(RepQueueItem item, int part, Uint8List bytes) async {
    final file = storage.ref().child(repInboxPhotoPath(item.slug, item.id, part));
    final png = bytes.length > 4 && bytes[0] == 0x89 && bytes[1] == 0x50;
    final task = file.putData(
      bytes,
      SettableMetadata(
        contentType: png ? 'image/png' : 'image/jpeg',
        customMetadata: {'uploaderUid': item.uid, 'sha256': item.sha256[part]},
      ),
    );
    try {
      await task.timeout(_putLimit);
    } on TimeoutException {
      unawaited(task.cancel().then<void>((_) {}, onError: (_) {}));
      rethrow;
    } on FirebaseException catch (e) {
      // A photo that is there cannot be written again, and the reply of the
      // first time may have been lost.
      if (e.code != 'unauthorized') rethrow;
      final there = await file.getMetadata().timeout(_limit);
      if (there.customMetadata?['sha256'] != item.sha256[part]) rethrow;
    }
  }

  @override
  Future<void> createRecord(RepQueueItem item) {
    final ref = _record(item.id);
    // A transaction never waits in the phone's own write queue, so its end is
    // the server's answer.
    return firestore
        .runTransaction((tx) async {
          if ((await tx.get(ref)).exists) return;
          tx.set(ref, {
            'submittedByUid': item.uid,
            'companySlug': item.slug,
            'campaignId': item.campaignId,
            'timestamp': FieldValue.serverTimestamp(),
            'capturedAt': Timestamp.fromMillisecondsSinceEpoch(item.capturedAtMs),
            'parts': item.parts,
            'sha256': item.sha256,
            'customerName': _short(item.name, 160),
            'customerPhone': _short(item.phone ?? '', 32),
            'appVersion': _short(AppVersionConfig.appVersion, 32),
          });
        }, timeout: _limit)
        .timeout(_limit + const Duration(seconds: 5));
  }

  static String _short(String s, int max) => s.length <= max ? s : s.substring(0, max);

  @override
  Future<DateTime?> now() async {
    final client = _client();
    try {
      final host = kRepLinkHosts[AppEnv.current]!.first;
      final reply = await client
          .head(Uri.https(host, '/version.json', {'t': '${DateTime.now().millisecondsSinceEpoch}'}))
          .timeout(const Duration(seconds: 10));
      final date = reply.headers['date'];
      return date == null ? null : HttpDate.parse(date);
    } catch (e) {
      debugPrint('[RepQueue] no server time: ${e.runtimeType}');
      return null;
    } finally {
      client.close();
    }
  }

  /// From the phone's saved copy when there is no network.
  @override
  Future<String?> customerPhone(String captureId) async {
    final snap = await _record(captureId).get().timeout(const Duration(seconds: 10));
    return snap.data()?['customerPhone'] as String?;
  }

  @override
  Future<List<Uint8List>> photos(List<String> paths) async => [
    for (final path in paths)
      (await storage.ref().child(path).getData(_maxPhotoBytes).timeout(_putLimit))!,
  ];

  /// The admin's switch, or null when it says nothing.
  @override
  Future<bool?> enabled() async {
    // TAG-378: the first open reads this before its sign-in is done, and the
    // rules refuse it then.
    if (auth.currentUser == null) await signInAnonymouslyOnce(auth).timeout(_limit);
    final snap = await firestore
        .doc(repAppConfigPath)
        .get(const GetOptions(source: Source.server))
        .timeout(_limit);
    return snap.data()?['offlineQueueEnabled'] as bool?;
  }
}
