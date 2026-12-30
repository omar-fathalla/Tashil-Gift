import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data' show BytesBuilder;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';

import '../update/app_update_checker.dart' show UpdatePromptGuard;

/// A photo part Storage did not take.
class FailedReceiptPhoto {
  const FailedReceiptPhoto({
    required this.part,
    required this.bytes,
    required this.stage,
    required this.code,
    required this.elapsed,
  });

  /// 1-based.
  final int part;
  final Uint8List bytes;

  /// `put` (sending the file) or `url` (asking for its link).
  final String stage;
  final String code;
  final Duration elapsed;
}

/// The photo parts of one receipt after their upload attempt.
///
/// TAG-221: a part that failed used to be written into the receipt itself as
/// base64, so every screen that lists receipts downloaded it. It now goes to
/// `receipts_transactions/{id}/pending_photos`, next to the receipt, and the server moves it to Storage (functions/receipt_photo_store.js).
class ReceiptPhotoUpload {
  ReceiptPhotoUpload({
    required this.uploadId,
    required this.urls,
    required this.paths,
    this.failed = const [],
  });

  /// Nothing to upload (a resumed receipt already has its photo).
  ReceiptPhotoUpload.none() : this(uploadId: '', urls: const [], paths: const []);

  static const String collection = 'pending_photos';

  /// A Firestore document holds at most 1 MiB.
  static const int chunkBytes = 900 * 1000;

  /// A Firestore write holds at most 10 MiB, and the bytes travel as base64.
  static const int maxPendingBytes = 6 * 1000 * 1000;

  /// See [saveReceipt].
  static const int togetherBytes = 400 * 1024;

  final String uploadId;

  /// One per part, in the order of the photos; empty for a failed part.
  final List<String> urls;
  final List<String> paths;
  final List<FailedReceiptPhoto> failed;

  /// The failed parts that fit in the receipt's write.
  late final List<FailedReceiptPhoto> pending = () {
    var room = maxPendingBytes;
    final out = <FailedReceiptPhoto>[];
    for (final photo in failed) {
      if (photo.bytes.isEmpty || photo.bytes.length > room) continue;
      room -= photo.bytes.length;
      out.add(photo);
    }
    return out;
  }();

  /// Uploads every part. Never throws: a part that fails is in [failed].
  static Future<ReceiptPhotoUpload> run({
    required FirebaseStorage storage,
    required String uploadId,
    required List<Uint8List> photos,
    required String Function(int part) pathOf,
    required SettableMetadata Function(int part) metadataOf,
    UploadTask Function(Reference file, int part, SettableMetadata metadata)? put,
    Duration putTimeout = const Duration(seconds: 15),
    Duration urlTimeout = const Duration(seconds: 10),
  }) async {
    final urls = List<String>.filled(photos.length, '');
    final paths = [for (var i = 0; i < photos.length; i++) pathOf(i + 1)];
    final failed = <FailedReceiptPhoto>[];
    await Future.wait([
      for (var i = 0; i < photos.length; i++)
        () async {
          final watch = Stopwatch()..start();
          var stage = 'put';
          UploadTask? task;
          try {
            final file = storage.ref().child(paths[i]);
            final metadata = metadataOf(i + 1);
            task = put != null
                ? put(file, i + 1, metadata)
                : file.putData(photos[i], metadata);
            await task.timeout(putTimeout);
            stage = 'url';
            urls[i] = await file.getDownloadURL().timeout(urlTimeout);
          } catch (e) {
            debugPrint('Receipt photo part ${i + 1} not uploaded ($stage): $e');
            // The bytes go with the receipt now; a stuck upload would only
            // compete with that save on a weak connection.
            if (stage == 'put' && e is TimeoutException) _cancel(task);
            failed.add(
              FailedReceiptPhoto(
                part: i + 1,
                bytes: photos[i],
                stage: stage,
                code: errorCode(e),
                elapsed: watch.elapsed,
              ),
            );
          }
        }(),
    ]);
    failed.sort((a, b) => a.part.compareTo(b.part));
    return ReceiptPhotoUpload(
      uploadId: uploadId,
      urls: urls,
      paths: paths,
      failed: failed,
    );
  }

  static void _cancel(UploadTask? task) {
    if (task == null) return;
    try {
      unawaited(task.cancel().then<void>((_) {}, onError: (_) {}));
    } catch (_) {}
  }

  static String errorCode(Object error) => switch (error) {
    TimeoutException() => 'timeout',
    FirebaseException(:final code) => code,
    _ => error.runtimeType.toString(),
  };

  /// The photo fields of the receipt document. Never holds a photo.
  Map<String, dynamic> get receiptFields {
    if (paths.isEmpty) return const {};
    final firstUrl = urls.firstWhere((u) => u.isNotEmpty, orElse: () => '');
    return {
      if (firstUrl.isNotEmpty) 'image_url': firstUrl,
      'storage_path': paths.first,
      if (paths.length > 1) 'image_urls': urls,
      if (paths.length > 1) 'storage_paths': paths,
      if (failed.isNotEmpty)
        'photo_upload': {
          'id': uploadId,
          'pending': pending.isNotEmpty,
          'parts': [for (final p in pending) p.part],
          'total': paths.length,
          'failures': [
            for (final p in failed)
              {
                'part': p.part,
                'stage': p.stage,
                'code': p.code,
                'ms': p.elapsed.inMilliseconds,
                'bytes': p.bytes.length,
              },
          ],
        },
    };
  }

  /// The documents that carry the pending bytes, by document id.
  Map<String, Map<String, dynamic>> get pendingDocs => {
    for (final photo in pending)
      for (
        var chunk = 0, chunks = (photo.bytes.length / chunkBytes).ceil();
        chunk < chunks;
        chunk++
      )
        '${uploadId}_p${photo.part}_$chunk': {
          'uploadId': uploadId,
          'part': photo.part,
          'chunk': chunk,
          'chunks': chunks,
          'size': photo.bytes.length,
          'bytes': Blob(
            Uint8List.sublistView(
              photo.bytes,
              chunk * chunkBytes,
              math.min((chunk + 1) * chunkBytes, photo.bytes.length),
            ),
          ),
        },
  };

  /// Saves the receipt with its pending photos. Up to [togetherBytes] of them
  /// go in one write with it. Larger ones follow in the background: on a slow
  /// connection they would hold the receipt, and the customer, past the save's
  /// time limit.
  Future<void> saveReceipt(
    DocumentReference<Map<String, dynamic>> receipt,
    Map<String, dynamic> data,
  ) async {
    final size = pending.fold(0, (sum, photo) => sum + photo.bytes.length);
    if (size == 0 || size > togetherBytes) {
      await receipt.set(data);
      if (size > 0) unawaited(_saveInBackground(receipt));
      return;
    }
    final batch = receipt.firestore.batch()..set(receipt, data);
    _addPending(batch, receipt);
    await batch.commit();
  }

  /// The page must not update itself while these are on their way (TAG-300).
  /// The limit is there because a write without a network never ends.
  Future<void> _saveInBackground(
    DocumentReference<Map<String, dynamic>> receipt,
  ) async {
    UpdatePromptGuard.begin();
    try {
      await savePending(receipt).timeout(const Duration(minutes: 3));
    } catch (e) {
      debugPrint('Pending receipt photos not saved: $e');
    } finally {
      UpdatePromptGuard.end();
    }
  }

  /// Saves only the pending photos, for a receipt the server just wrote.
  Future<void> savePending(DocumentReference<Map<String, dynamic>> receipt) {
    if (pending.isEmpty) return Future.value();
    final batch = receipt.firestore.batch();
    _addPending(batch, receipt);
    return batch.commit();
  }

  void _addPending(
    WriteBatch batch,
    DocumentReference<Map<String, dynamic>> receipt,
  ) {
    final photos = receipt.collection(collection);
    pendingDocs.forEach((id, data) => batch.set(photos.doc(id), data));
  }
}

/// Reads photos that are still on their way to Storage (TAG-221).
class PendingReceiptPhotos {
  PendingReceiptPhotos._();

  /// Whether a part of [receipt]'s photo is not in Storage yet.
  static bool isPending(Map<String, dynamic> receipt) {
    final upload = receipt['photo_upload'];
    return upload is Map && upload['pending'] == true;
  }

  /// The photo links of [receipt], first part first, without empty ones.
  static List<String> urlsOf(Map<String, dynamic> receipt) {
    final list = receipt['image_urls'];
    final urls = [
      if (list is List)
        for (final u in list)
          if ((u ?? '').toString().isNotEmpty) u.toString(),
    ];
    final single = (receipt['image_url'] ?? '').toString();
    return urls.isEmpty && single.isNotEmpty ? [single] : urls;
  }

  /// [receipt] with every photo part readable: the parts that wait for the
  /// server come from their own documents as `data:` images. Reads nothing
  /// when no part is pending.
  static Future<Map<String, dynamic>> resolve(
    FirebaseFirestore firestore,
    String receiptId,
    Map<String, dynamic> receipt,
  ) async {
    if (!isPending(receipt) || receiptId.isEmpty) return receipt;
    final ref = firestore.collection('receipts_transactions').doc(receiptId);
    try {
      final photos = await ref.collection(ReceiptPhotoUpload.collection).get();
      // The photos are deleted only after the receipt has their links, so a
      // receipt read after them is never missing a part.
      final fresh = (await ref.get()).data();
      final current = {...receipt, ...?fresh};
      if (!isPending(current)) return current;
      final upload = current['photo_upload'] as Map;
      final parts = joinParts([
        for (final d in photos.docs)
          if (d.data()['uploadId'] == upload['id']) d.data(),
      ]);
      if (parts.isEmpty) return current;
      final stored = current['image_urls'];
      final urls = [
        if (stored is List && stored.isNotEmpty)
          for (final u in stored) (u ?? '').toString()
        else
          (current['image_url'] ?? '').toString(),
      ];
      parts.forEach((part, bytes) {
        while (urls.length < part) {
          urls.add('');
        }
        if (urls[part - 1].isEmpty) {
          urls[part - 1] = 'data:image/jpeg;base64,${base64Encode(bytes)}';
        }
      });
      return {
        ...current,
        'image_url': urls.firstWhere((u) => u.isNotEmpty, orElse: () => ''),
        if (urls.length > 1) 'image_urls': urls,
      };
    } catch (e) {
      debugPrint('Pending receipt photos not read: $e');
      return receipt;
    }
  }

  /// The whole parts among [chunks], by part number.
  @visibleForTesting
  static Map<int, Uint8List> joinParts(List<Map<String, dynamic>> chunks) {
    final byPart = <int, List<Map<String, dynamic>>>{};
    for (final c in chunks) {
      byPart.putIfAbsent((c['part'] as num).toInt(), () => []).add(c);
    }
    final out = <int, Uint8List>{};
    for (final MapEntry(key: part, value: list) in byPart.entries) {
      list.sort((a, b) => (a['chunk'] as num).compareTo(b['chunk'] as num));
      final builder = BytesBuilder(copy: false);
      for (final c in list) {
        builder.add((c['bytes'] as Blob).bytes);
      }
      final bytes = builder.takeBytes();
      if (list.length == list.first['chunks'] && bytes.length == list.first['size']) {
        out[part] = bytes;
      }
    }
    return out;
  }

  /// Deletes the pending photos of a receipt that is being deleted.
  static Future<void> deleteAll(FirebaseFirestore firestore, String receiptId) async {
    final photos = await firestore
        .collection('receipts_transactions')
        .doc(receiptId)
        .collection(ReceiptPhotoUpload.collection)
        .get();
    for (final d in photos.docs) {
      await d.reference.delete();
    }
  }
}
