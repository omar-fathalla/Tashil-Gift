import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;

/// Storage names of receipt images, and which of them a deleted receipt may
/// take with it (TAG-206).
///
/// Every upload attempt gets a file of its own. Attempts of one paper used to
/// share `{receiptNumber}.jpg`, so deleting a refused attempt also deleted the
/// picture of the accepted receipt.
class ReceiptImageStorage {
  ReceiptImageStorage._();

  static final Random _random = Random();

  /// One id per upload attempt; all parts of the attempt share it.
  static String newUploadId([DateTime? now]) {
    final ms = (now ?? DateTime.now()).millisecondsSinceEpoch;
    final salt = _random.nextInt(1000000000).toRadixString(36);
    return '${ms}_$salt';
  }

  /// `receipts/{slug}/{folder}/{receipt}_u{uploadId}[_partN].jpg`. [folder] is
  /// the campaign id, or `multi_bundles` for a receipt of several campaigns.
  static String path({
    required String companySlug,
    required String folder,
    required String cleanReceiptNumber,
    required String uploadId,
    required int part,
    required int totalParts,
  }) {
    final suffix = totalParts > 1 ? '_part$part' : '';
    return 'receipts/$companySlug/$folder/'
        '${cleanReceiptNumber}_u$uploadId$suffix.jpg';
  }

  /// All image files of a receipt document: every part, and for old documents
  /// without a stored path the file its download links point to.
  static Set<String> pathsOf(Map<String, dynamic> receipt) {
    final paths = <String>{};
    void add(Object? value) {
      final path = (value ?? '').toString().trim();
      if (path.isNotEmpty) paths.add(path);
    }

    add(receipt['storage_path']);
    final list = receipt['storage_paths'];
    if (list is List) list.forEach(add);
    if (paths.isEmpty) {
      add(pathFromDownloadUrl((receipt['image_url'] ?? '').toString()));
      final urls = receipt['image_urls'];
      if (urls is List) {
        for (final url in urls) {
          add(pathFromDownloadUrl((url ?? '').toString()));
        }
      }
    }
    return paths;
  }

  /// The object path inside a Firebase Storage download link, or null.
  static String? pathFromDownloadUrl(String url) {
    final uri = Uri.tryParse(url);
    if (uri == null || uri.host != 'firebasestorage.googleapis.com') return null;
    final segments = uri.pathSegments;
    final marker = segments.indexOf('o');
    if (marker < 0 || marker + 1 >= segments.length) return null;
    return segments.sublist(marker + 1).join('/');
  }

  /// The [paths] no remaining receipt points to. Call it after the receipt's
  /// document is gone.
  static Future<List<String>> unusedPaths(
    FirebaseFirestore firestore,
    Iterable<String> paths, {
    required String deletedDocId,
  }) {
    final receipts = firestore.collection('receipts_transactions');
    // The server only: a cached answer can miss another receipt.
    const server = GetOptions(source: Source.server);
    return keepUnused(paths, (path) async {
      final found = await Future.wait([
        receipts.where('storage_path', isEqualTo: path).limit(2).get(server),
        receipts
            .where('storage_paths', arrayContains: path)
            .limit(2)
            .get(server),
      ]);
      return found.any((snap) => snap.docs.any((doc) => doc.id != deletedDocId));
    });
  }

  /// The [paths] [isUsed] says no to. When the check fails nobody knows who
  /// else uses the file, so it stays.
  @visibleForTesting
  static Future<List<String>> keepUnused(
    Iterable<String> paths,
    Future<bool> Function(String path) isUsed,
  ) async {
    final unused = <String>[];
    for (final path in paths) {
      try {
        if (!await isUsed(path)) unused.add(path);
      } catch (_) {
        continue;
      }
    }
    return unused;
  }
}
