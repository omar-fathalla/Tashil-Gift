import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'ai_receipt_service.dart';
import 'emulator_callable.dart';
import 'firebase_emulator_config.dart';
import 'firebase_scope.dart';

/// Claim state of one stored receipt (functions/receipt_accepted_copy.js).
class ReceiptClaimState {
  const ReceiptClaimState({
    this.receiptId = '',
    this.receiptNumber = '',
    this.claimed = false,
    this.chancesLeft = 0,
    this.gift = '',
  });

  factory ReceiptClaimState.fromMap(Map<Object?, Object?> m) => ReceiptClaimState(
        receiptId: (m['receiptId'] ?? '').toString(),
        receiptNumber: (m['receiptNumber'] ?? '').toString(),
        claimed: m['claimed'] == true,
        chancesLeft: (m['chancesLeft'] as num?)?.toInt() ?? 0,
        gift: (m['gift'] ?? '').toString(),
      );

  final String receiptId;
  final String receiptNumber;

  /// A game was played or a gift was given on it.
  final bool claimed;
  final int chancesLeft;
  final String gift;
}

/// The receipt itself and the accepted record of the same paper, if any.
typedef AcceptedCopyResult = ({ReceiptClaimState own, ReceiptClaimState? copy});

/// Why a recheck stops before it reads or accepts anything (TAG-207).
class RecheckStop {
  const RecheckStop._(this.receipt, {required this.onCopy, required this.hidesAttempt});

  /// The record that holds the gift: the accepted copy, or the receipt itself.
  final ReceiptClaimState receipt;

  /// True when [receipt] is another record of the same paper.
  final bool onCopy;

  /// True when the rechecked receipt is a refused attempt that now hides.
  final bool hidesAttempt;

  /// Accepted and never played: the game opens on that record. A receipt with
  /// only some of its chances used is not offered here (TAG-211).
  bool get canPlay => onCopy && !receipt.claimed && receipt.chancesLeft > 0;

  /// Null when the recheck goes on as usual. [refused] is the status of the
  /// receipt being rechecked.
  static RecheckStop? of(AcceptedCopyResult r, {required bool refused}) {
    if (r.own.claimed) return RecheckStop._(r.own, onCopy: false, hidesAttempt: false);
    final copy = r.copy;
    return copy == null ? null : RecheckStop._(copy, onCopy: true, hidesAttempt: refused);
  }

  String title(bool isAr) => isAr ? 'الفاتورة دي مقبولة قبل كده' : 'This receipt is already accepted';

  /// The accepted record can be played, but its lines meet no current offer.
  String gameUnavailableMessage(bool isAr) => isAr
      ? 'فيه نسخة مقبولة من نفس الفاتورة (${receipt.receiptNumber}) والعميل لسه ما لعبش، بس أصنافها مش محققة شروط العرض الحالية فاللعبة ما اتفتحتش. راجعها من الفواتير المقبولة.'
      : 'The same receipt was accepted (${receipt.receiptNumber}) and not played, but its items meet no current offer, so the game was not opened. Check it in the accepted receipts.';

  String message(bool isAr) {
    final number = onCopy && receipt.receiptNumber.isNotEmpty ? ' (${receipt.receiptNumber})' : '';
    final gift = receipt.gift.isNotEmpty ? ' (${receipt.gift})' : '';
    final hidden = hidesAttempt
        ? (isAr ? ' والنسخة المرفوضة هتختفي من القايمة.' : ' The refused copy leaves the list.')
        : '';
    if (canPlay) {
      return isAr
          ? 'فيه نسخة مقبولة من نفس الفاتورة$number والعميل لسه ما لعبش. اللعب هيتم عليها هي.$hidden'
          : 'The same receipt was accepted$number and not played yet. The game opens on that record.$hidden';
    }
    if (receipt.claimed && receipt.chancesLeft > 0) {
      return isAr
          ? 'العميل أخد هدية$gift على الفاتورة دي$number ولسه ليه ${receipt.chancesLeft} فرصة على السجل المقبول. إعادة الفحص مش هتصرف هدية تانية.$hidden'
          : 'A gift$gift was given on this receipt$number and ${receipt.chancesLeft} is left on the accepted record. A recheck gives no other gift.$hidden';
    }
    return isAr
        ? 'العميل أخد هديته$gift على الفاتورة دي$number، ومفيش هدية تانية عليها.$hidden'
        : 'The gift$gift for this receipt$number was already given. There is no second one.$hidden';
  }
}

/// Calls the callable with [data] and returns its result.
typedef AcceptedCopyCaller = Future<Object?> Function(Map<String, Object?> data);

/// TAG-207: asks the server for the accepted record of the same paper before a
/// recheck accepts it again. It throws when the server does not answer: the
/// recheck then stops instead of accepting blindly.
class AcceptedCopyLookup {
  AcceptedCopyLookup(this._call);

  final AcceptedCopyCaller _call;

  /// [read] is what a new read of the photo found: its number, date or branch
  /// may differ from the stored ones. [campaignId] when the receipt is about
  /// to be accepted in another campaign.
  Future<AcceptedCopyResult> find(
    String receiptId, {
    String campaignId = '',
    AiReceiptAnalysisResult? read,
    String? branchId,
  }) async {
    final res = await _call({
      'receiptId': receiptId,
      if (campaignId.isNotEmpty) 'campaignId': campaignId,
      if (read != null)
        'read': {
          'receiptNumber': read.receiptNumber,
          'receiptDate': read.receiptDate,
          'receiptTime': read.receiptTime,
          'branchId': branchId ?? '',
          'companyTotal': read.targetCompanyTotal,
          'lines': [
            for (final p in read.extractedProducts.take(80))
              {'barcode': p.barcode, 'price': p.price, 'quantity': p.quantity},
          ],
        },
    });
    final map = res as Map<Object?, Object?>;
    final copy = map['copy'];
    return (
      own: ReceiptClaimState.fromMap(map['own'] as Map<Object?, Object?>),
      copy: copy is Map<Object?, Object?> ? ReceiptClaimState.fromMap(copy) : null,
    );
  }

  /// Hides the refused attempt behind the accepted record; nothing is deleted.
  static Future<void> markSuperseded(FirebaseFirestore db, String refusedId, String acceptedId) =>
      db.collection('receipts_transactions').doc(refusedId).update({
        'superseded_by': acceptedId,
        'superseded_at': FieldValue.serverTimestamp(),
      });

  /// A played receipt that an earlier recheck turned into a refused one: its
  /// gift was given, so it shows as accepted again. No claim field is touched.
  static Future<void> restorePlayed(FirebaseFirestore db, String receiptId) =>
      db.collection('receipts_transactions').doc(receiptId).update({
        'is_valid': true,
        'status': 'accepted',
        'unfulfilled_conditions': <String>[],
        'rejection_reason': FieldValue.delete(),
      });

  /// Writes an accepted recheck unless the receipt was played meanwhile (a rep
  /// may be on its game). Gifts are written by the server when they are given,
  /// so a gift list with no claim behind it is removed. Returns false when
  /// nothing was written.
  static Future<bool> acceptUnlessPlayed(
    FirebaseFirestore db,
    String receiptId,
    Map<String, dynamic> patch,
  ) =>
      db.runTransaction((tx) async {
        final ref = db.collection('receipts_transactions').doc(receiptId);
        final now = (await tx.get(ref)).data();
        if (now == null || now['game_played'] == true || now['claimedAt'] != null) return false;
        tx.update(ref, {
          ...patch,
          'game_played': false,
          if (now.containsKey('claimed_gifts')) 'claimed_gifts': FieldValue.delete(),
        });
        return true;
      });
}

final acceptedCopyLookupProvider = Provider<AcceptedCopyLookup>(
  (ref) => AcceptedCopyLookup((data) async {
    if (kFirebaseEmulator) return callEmulatorCallable('findAcceptedCopy', data);
    return (await scopedFunctions().httpsCallable('findAcceptedCopy').call<Object?>(data)).data;
  }),
);
