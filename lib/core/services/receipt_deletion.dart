import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../utils/receipt_image_storage.dart';
import '../utils/receipt_photo_upload.dart';
import 'emulator_callable.dart';
import 'firebase_emulator_config.dart';
import 'firebase_scope.dart';

/// Calls the `deleteReceipt` callable with this data.
typedef ReceiptDeleteCaller =
    Future<Object?> Function(Map<String, Object?> data);

/// The server kept the receipt: its branch has no stock row for these gifts
/// any more, so there is nowhere to return them.
class ReceiptStockRowMissing implements Exception {
  const ReceiptStockRowMissing(this.gifts);
  final List<String> gifts;

  static ReceiptStockRowMissing? of(FirebaseFunctionsException e) {
    final details = e.details;
    if (details is! Map || details['reason'] != 'stock_row_missing')
      return null;
    final gifts = details['gifts'];
    return ReceiptStockRowMissing([
      if (gifts is List)
        for (final g in gifts) '$g',
    ]);
  }

  @override
  String toString() => 'ReceiptStockRowMissing($gifts)';
}

/// TAG-233: the server deletes the receipt and returns its gifts to the branch
/// stock in one transaction. The page only cleans up after it.
class ReceiptDeletion {
  ReceiptDeletion(this._call);

  final ReceiptDeleteCaller _call;

  /// Throws, with nothing deleted here, when the server did not delete the
  /// receipt. [withoutReturn]: the admin agreed to delete it although a gift
  /// has no stock row ([ReceiptStockRowMissing]).
  Future<void> run({
    required FirebaseFirestore firestore,
    required Future<void> Function(String path) deleteFile,
    required String docId,
    String? storagePath,
    String imageUrl = '',
    bool withoutReturn = false,
    VoidCallback? onDeleted,
  }) async {
    // The files are listed on the receipt, so read them before it goes.
    var imagePaths = <String>{};
    try {
      final data =
          (await firestore.collection('receipts_transactions').doc(docId).get())
              .data();
      if (data != null) imagePaths = ReceiptImageStorage.pathsOf(data);
    } catch (e) {
      debugPrint('Notice: image paths of the receipt not read: $e');
    }

    try {
      await _call({
        'receiptId': docId,
        if (withoutReturn) 'withoutReturn': true,
      });
    } on FirebaseFunctionsException catch (e) {
      throw ReceiptStockRowMissing.of(e) ?? e;
    }
    onDeleted?.call();

    try {
      await PendingReceiptPhotos.deleteAll(firestore, docId);
    } catch (e) {
      debugPrint('Notice: pending photos not deleted: $e');
    }

    // TAG-207: refused attempts hidden behind this record show again.
    try {
      final hidden = await firestore
          .collection('receipts_transactions')
          .where('superseded_by', isEqualTo: docId)
          .get();
      for (final d in hidden.docs) {
        await d.reference.update({
          'superseded_by': FieldValue.delete(),
          'superseded_at': FieldValue.delete(),
        });
      }
    } catch (e) {
      debugPrint('Notice: hidden refused attempts not restored: $e');
    }

    // Its image files, but only those no other receipt uses.
    if (imagePaths.isEmpty) {
      imagePaths = ReceiptImageStorage.pathsOf({
        'storage_path': storagePath,
        'image_url': imageUrl,
      });
    }
    final unused = await ReceiptImageStorage.unusedPaths(
      firestore,
      imagePaths,
      deletedDocId: docId,
    );
    for (final path in unused) {
      try {
        await deleteFile(path);
      } catch (e) {
        debugPrint(
          'Notice: Storage image deletion ignored or already removed: $e',
        );
      }
    }
  }
}

final receiptDeletionProvider = Provider<ReceiptDeletion>(
  (ref) => ReceiptDeletion((data) async {
    if (kFirebaseEmulator) return callEmulatorCallable('deleteReceipt', data);
    return (await scopedFunctions()
            .httpsCallable('deleteReceipt')
            .call<Object?>(data))
        .data;
  }),
);
