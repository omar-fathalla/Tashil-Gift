import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/foundation.dart';
import 'ai_receipt_service.dart';
import 'emulator_callable.dart';
import 'firebase_emulator_config.dart';
import 'firebase_scope.dart';

/// What the rep page needs to go on with a saved receipt.
typedef ReceiptResume = ({
  String receiptId,
  int chances,
  String? branchId,
  String? branchName,
  List<String> giftsWon,
  String? phoneTail,
});

/// Result of checking a receipt for duplication in Firestore.
class ReceiptDuplicateCheckResult {
  final bool isDuplicate;
  final String receiptNumber;
  final String? existingCampaignId;
  final String? existingCampaignName;
  final String? existingPrizeWon;
  final String? existingClaimedAt;
  final String? existingStoreChain;
  final String? existingBranch;
  final String? existingReceiptDate;
  final String? existingUploadedAt;
  final String? existingStatus;
  final String rejectionMessage;
  final Map<String, dynamic>? existingData;
  /// 2.0.149: the duplicate is the same-campaign doc at the deterministic id,
  /// so a re-upload can go through replaceReceipt instead of being blocked.
  final bool exactDocExists;
  /// 2.0.152: the existing receipt is approved and the caller is not an
  /// admin, so it can't be re-uploaded or replaced (server-decided).
  final bool locked;
  final String? existingApprovedAt;
  final num? existingTotal;

  /// TAG-226: what the campaign counted, and the gifts earned and given.
  /// Null when the server is not sure (or is older): nothing is shown.
  final num? existingCountedTotal;
  final int? existingGiftsEarned;
  final int? existingGiftsGiven;

  /// TAG-226: another device uploaded it and can still go on: true = one
  /// gift is out and one is left, false = the customer never played.
  final bool? startedOnOtherDevice;

  /// TAG-163: the existing receipt is this rep's own, accepted, never
  /// played (the save reached the server but its reply was lost). The rep
  /// can go on to the game instead of being blocked. Server-decided.
  final bool resumable;

  /// Document id of the receipt to resume ([resumable] only).
  final String? resumeReceiptId;

  /// Chances saved on the receipt ([resumable] only).
  final int resumeChances;

  /// Branch saved on the receipt ([resumable] only).
  final String? resumeBranchId;
  final String? resumeBranchName;

  /// TAG-211: gifts this receipt already gave, in the order they were won.
  /// Not empty = it was played in part, and [resumeChances] is what is left.
  final List<String> resumeGiftsWon;

  /// Last digits of the phone saved on that receipt, so the rep can tell it
  /// is the same customer.
  final String? resumePhoneTail;

  /// TAG-234: the document this receipt must be saved on, when the server found
  /// that another paper of the day already holds its number. Null = the usual one.
  final String? receiptDocId;

  const ReceiptDuplicateCheckResult({
    required this.isDuplicate,
    required this.receiptNumber,
    this.existingCampaignId,
    this.existingCampaignName,
    this.existingPrizeWon,
    this.existingClaimedAt,
    this.existingStoreChain,
    this.existingBranch,
    this.existingReceiptDate,
    this.existingUploadedAt,
    this.existingStatus,
    this.rejectionMessage = '',
    this.existingData,
    this.exactDocExists = false,
    this.locked = false,
    this.existingApprovedAt,
    this.existingTotal,
    this.existingCountedTotal,
    this.existingGiftsEarned,
    this.existingGiftsGiven,
    this.startedOnOtherDevice,
    this.resumable = false,
    this.resumeReceiptId,
    this.resumeChances = 0,
    this.resumeBranchId,
    this.resumeBranchName,
    this.resumeGiftsWon = const [],
    this.resumePhoneTail,
    this.recountFrom = 0,
    this.receiptDocId,
  });

  /// TAG-227: chances saved on this device's own receipt that the server may
  /// count again (its first photo may have been misread). 0 = it may not.
  final int recountFrom;

  /// This duplicate after the server opened more chances on it (TAG-227).
  ReceiptDuplicateCheckResult resumedBy(ReceiptResume resume) =>
      ReceiptDuplicateCheckResult(
        isDuplicate: isDuplicate,
        receiptNumber: receiptNumber,
        exactDocExists: exactDocExists,
        locked: locked,
        resumable: true,
        resumeReceiptId: resume.receiptId,
        resumeChances: resume.chances,
        resumeBranchId: resume.branchId,
        resumeBranchName: resume.branchName,
        resumeGiftsWon: resume.giftsWon,
        resumePhoneTail: resume.phoneTail,
        receiptDocId: receiptDocId,
      );

  static const ReceiptDuplicateCheckResult notDuplicate = ReceiptDuplicateCheckResult(
    isDuplicate: false,
    receiptNumber: '',
  );
}

/// Authoritative helper for receipt deduplication, deterministic document ID generation,
/// and pre-write uniqueness enforcement across single-scan and multi-campaign scan modes.
class ReceiptDeduplicationHelper {
  /// TAG-398: the word printed before the number ("Trans:203", "Trans No. 203").
  /// Read with it, one paper had a second number that no check linked to 203.
  /// Same pattern as `NUMBER_LABEL` in functions/receipt_duplicate_check.js
  /// (test/fixtures/receipt_number_labels.json).
  static final RegExp _label = RegExp(
    r'(^|\+)(\s*)trans(?:action)?\s*(?:no|num|number|id)?[\s.:#-]*(?=[\d\u0660-\u0669\u06F0-\u06F9])',
    caseSensitive: false,
  );

  static String withoutLabel(String raw) =>
      raw.replaceAllMapped(_label, (m) => '${m[1]}${m[2]}');

  /// Cleans and normalizes a receipt number for consistent queries and comparisons.
  static String normalizeReceiptNumber(String? raw) {
    if (raw == null) return '';
    return withoutLabel(raw).trim().replaceAll(RegExp(r'\s+'), '');
  }

  /// Firestore field holding every physical receipt number in an upload.
  static const String componentsField = 'component_receipt_numbers';

  /// Physical receipt numbers inside one upload. A combined upload stores
  /// them joined with ' + '; a single receipt yields one entry.
  static List<String> componentReceiptNumbers(String? raw) {
    final out = <String>[];
    for (final part in normalizeReceiptNumber(raw).split('+')) {
      if (part.isNotEmpty && !out.contains(part)) out.add(part);
    }
    return out;
  }

  /// Components of a stored receipt. Records saved before the array field
  /// existed fall back to splitting their joined receipt_number.
  static List<String> storedComponents(Map<String, dynamic> data) {
    final raw = data[componentsField];
    if (raw is List && raw.isNotEmpty) {
      final out = <String>[];
      for (final v in raw) {
        final n = normalizeReceiptNumber(v?.toString());
        if (n.isNotEmpty && !out.contains(n)) out.add(n);
      }
      if (out.isNotEmpty) return out;
    }
    return componentReceiptNumbers(data['receipt_number']?.toString());
  }

  /// First physical receipt number shared by an upload and a stored record.
  static String? sharedComponent(String? receiptNumber, Map<String, dynamic> stored) {
    final existing = storedComponents(stored);
    for (final c in componentReceiptNumbers(receiptNumber)) {
      if (existing.contains(c)) return c;
    }
    return null;
  }

  /// Fields to write with a receipt so later uploads can match each component.
  static Map<String, dynamic> componentFields(String? receiptNumber) {
    final components = componentReceiptNumbers(receiptNumber);
    return components.isEmpty ? const {} : {componentsField: components};
  }

  /// TAG-165: what the server needs to tell that 18 and 18/13/250/211226 are
  /// one paper: the certain branch, the printed date, and the company total
  /// and lines (so another till's receipt with the same trans still passes).
  /// [companyTotal] is the total that will be saved as target_company_total
  /// when it is not the scanned one (consuming campaigns).
  static Map<String, Object?> paperHints(
    AiReceiptAnalysisResult result, {
    String? branchId,
    double? companyTotal,
  }) => {
    if ((branchId ?? '').trim().isNotEmpty) 'branchId': branchId!.trim(),
    if (result.receiptDate.trim().isNotEmpty)
      'receiptDate': result.receiptDate.trim(),
    // TAG-234: a number can be printed twice in one day.
    if (result.receiptTime.isNotEmpty) 'receiptTime': result.receiptTime,
    'companyTotal': companyTotal ?? result.targetCompanyTotal,
    'lines': [
      for (final p in result.extractedProducts.take(80))
        {'barcode': p.barcode, 'price': p.price, 'quantity': p.quantity},
    ],
  };

  /// Sanitizes receipt number for use inside Firestore document keys (removes /, \, etc.)
  static String sanitizeForDocId(String receiptNumber) {
    final clean = normalizeReceiptNumber(receiptNumber);
    if (clean.isEmpty) return 'UNKNOWN';
    return clean.replaceAll(RegExp(r'[/\\?%*:|"<>\s]'), '_');
  }

  /// Generates a deterministic Firestore document ID for a campaign receipt transaction.
  /// Format: rcpt_{campaignId}_{sanitizedReceiptNumber}
  /// This physically guarantees that a receipt cannot produce duplicate Firestore documents
  /// for the same campaign, even under race conditions or rapid double submissions.
  static String getDeterministicDocId({
    required String campaignId,
    required String receiptNumber,
  }) {
    final clean = sanitizeForDocId(receiptNumber);
    final cleanCampaignId = campaignId.trim().replaceAll(RegExp(r'[/\\?%*:|"<>\s]'), '_');
    return 'rcpt_${cleanCampaignId}_$clean';
  }

  /// Checks if an existing transaction document indicates that the receipt was already claimed/drawn.
  static bool isTransactionClaimed(Map<String, dynamic> data) {
    final status = data['status'];
    final isExplicitlyRejected = status == 'rejected' || data['is_valid'] == false;
    if (isExplicitlyRejected) {
      return false;
    }

    final gamePlayed = data['game_played'] == true;
    final claimStatus = data['claim_status']?.toString().toLowerCase();
    final isHandedOver = claimStatus == 'handed_over';
    final prizeWon = data['prize_won']?.toString().trim();
    final hasPrizeWon = prizeWon != null && prizeWon.isNotEmpty && prizeWon != 'null';

    final claimedGifts = data['claimed_gifts'];
    final hasClaimedGifts = claimedGifts is List && claimedGifts.isNotEmpty;

    final linkedGifts = data['linked_gifts'];
    final hasLinkedGifts = linkedGifts is List && linkedGifts.isNotEmpty && isHandedOver;

    return gamePlayed || isHandedOver || hasPrizeWon || hasClaimedGifts || hasLinkedGifts;
  }

  /// Performs a pre-write duplicate check against Firestore.
  /// 
  /// In [isMultiScan] mode:
  /// Verifies if the receipt has ALREADY been claimed in ANY campaign of [companySlug]
  /// or in a previous multi-campaign bundle. If so, rejects re-disbursal.
  /// 
  /// In single campaign mode ([campaignId] provided):
  /// Verifies if the receipt has ALREADY been claimed in that specific [campaignId]
  /// or as part of an already claimed multi-campaign bundle.
  static Future<ReceiptDuplicateCheckResult> checkReceiptDuplicate({
    required FirebaseFirestore firestore,
    required String receiptNumber,
    required String companySlug,
    String? campaignId,
    bool isMultiScan = false,
    bool exactDocId = false,
    // TAG-163: the save-confirm path needs "unknown" to stay an error.
    bool rethrowErrors = false,
    // TAG-165: lets the server find the same paper under its other number.
    Map<String, Object?> paperHints = const {},
  }) async {
    final cleanNumber = normalizeReceiptNumber(receiptNumber);
    if (cleanNumber.isEmpty) {
      return ReceiptDuplicateCheckResult.notDuplicate;
    }

    // Anonymous reps cannot read other users' receipts under firestore.rules,
    // so the cross-user lookup runs server-side (checkReceiptDuplicate, Admin SDK).
    // [firestore] is kept for API compatibility. On any server failure the result
    // is "unknown" (not duplicate): the deterministic-ID create is still blocked
    // by the rules if the receipt already exists for the campaign.
    try {
      final payload = <String, Object?>{
        'receiptNumber': cleanNumber,
        'companySlug': companySlug,
        'campaignId': (campaignId != null && campaignId.isNotEmpty) ? campaignId : null,
        'isMultiScan': isMultiScan,
        if (exactDocId) 'exactDocId': true,
        ...paperHints,
      };
      // TAG-90: emulator builds have no App Check, so they call the functions
      // emulator directly (loopback, local App Check header). Without this the
      // duplicate check always failed there and e2e runs never saw it.
      final data = kFirebaseEmulator
          ? await callEmulatorCallable('checkReceiptDuplicate', payload)
          : (await scopedFunctions()
                  .httpsCallable(
                    'checkReceiptDuplicate',
                    options: HttpsCallableOptions(timeout: const Duration(seconds: 20)),
                  )
                  .call<dynamic>(payload))
              .data;
      return parseAnswer(data, receiptNumber: cleanNumber, campaignId: campaignId, isMultiScan: isMultiScan);
    } catch (e) {
      if (rethrowErrors) rethrow;
      debugPrint('Receipt duplicate check unavailable (treated as unknown): $e');
      return ReceiptDuplicateCheckResult.notDuplicate;
    }
  }

  /// The server's answer to [checkReceiptDuplicate].
  @visibleForTesting
  static ReceiptDuplicateCheckResult parseAnswer(
    Object? data, {
    required String receiptNumber,
    String? campaignId,
    bool isMultiScan = false,
  }) {
    if (data is! Map) return ReceiptDuplicateCheckResult.notDuplicate;
    final docId = data['receiptDocId']?.toString().trim() ?? '';
    final receiptDocId = docId.isEmpty || docId.contains('/') ? null : docId;
    if (data['duplicate'] != true) {
      return receiptDocId == null
          ? ReceiptDuplicateCheckResult.notDuplicate
          : ReceiptDuplicateCheckResult(
              isDuplicate: false,
              receiptNumber: receiptNumber,
              receiptDocId: receiptDocId,
            );
    }
    final summary = (data['summary'] is Map) ? Map<String, dynamic>.from(data['summary'] as Map) : const <String, dynamic>{};
    String? pick(String k) {
      final v = summary[k]?.toString().trim();
      return (v == null || v.isEmpty || v == 'null') ? null : v;
    }
    num? number(String k) => summary[k] is num ? summary[k] as num : null;
    final other = data['otherDevice'];
    final resume = parseResume(data);
    return ReceiptDuplicateCheckResult(
      isDuplicate: true,
      receiptNumber: receiptNumber,
      existingCampaignId: campaignId,
      existingCampaignName: pick('campaignName'),
      existingPrizeWon: pick('giftValue'),
      existingClaimedAt: pick('redeemedAt'),
      existingBranch: pick('branch'),
      existingReceiptDate: pick('receiptDate'),
      existingUploadedAt: pick('uploadedAt'),
      existingStatus: pick('status') ?? data['existingStatus']?.toString(),
      rejectionMessage: data['locked'] == true
          ? lockedMessage(receiptNumber)
          : duplicateMessage(receiptNumber, isMultiScan: isMultiScan),
      exactDocExists: data['exactDocExists'] == true,
      locked: data['locked'] == true,
      existingApprovedAt: pick('approvedAt'),
      existingTotal: summary['total'] is num ? summary['total'] as num : null,
      existingCountedTotal: number('countedTotal'),
      existingGiftsEarned: number('giftsEarned')?.toInt(),
      existingGiftsGiven: number('giftsGiven')?.toInt(),
      startedOnOtherDevice: other is Map && other['started'] is bool ? other['started'] as bool : null,
      resumable: resume != null,
      resumeReceiptId: resume?.receiptId,
      resumeChances: resume?.chances ?? 0,
      resumeBranchId: resume?.branchId,
      resumeBranchName: resume?.branchName,
      resumeGiftsWon: resume?.giftsWon ?? const [],
      resumePhoneTail: resume?.phoneTail,
      recountFrom: parseRecount(data),
      receiptDocId: receiptDocId,
    );
  }

  /// TAG-227: asks the server to count this device's own accepted receipt
  /// again from the new reading. Null when the server keeps it as it is.
  /// Throws when there was no answer, so the rep can try again.
  static Future<ReceiptResume?> recountReceipt({
    required String campaignId,
    required String receiptNumber,
    required AiReceiptAnalysisResult result,
    required int chances,
    required List<String> photoPaths,
    Map<String, Object?> paperHints = const {},
  }) async {
    final payload = <String, Object?>{
      ...paperHints,
      'campaignId': campaignId,
      'receiptNumber': normalizeReceiptNumber(receiptNumber),
      'chances': chances,
      'photoPaths': photoPaths,
      'lines': [for (final p in result.extractedProducts.take(80)) p.toJson()],
    };
    final data = kFirebaseEmulator
        ? await callEmulatorCallable('recountReceipt', payload)
        : (await scopedFunctions()
                .httpsCallable(
                  'recountReceipt',
                  options: HttpsCallableOptions(
                    timeout: const Duration(seconds: 25),
                  ),
                )
                .call<dynamic>(payload))
            .data;
    return data is Map && data['raised'] == true ? parseResume(data) : null;
  }

  /// TAG-227: the chances the server offers to count again, or 0.
  @visibleForTesting
  static int parseRecount(Object? data) {
    final r = data is Map ? data['recount'] : null;
    final c = r is Map ? r['chancesEarned'] : null;
    return c is num && c > 0 ? c.floor() : 0;
  }

  /// TAG-163: the server's resume block, or null when not resumable.
  /// TAG-211: or its partialResume block (played in part): then the chances
  /// are what is left, and the gifts already won come with it.
  @visibleForTesting
  static ReceiptResume? parseResume(Object? data) {
    if (data is! Map) return null;
    final partial = data['partialResume'];
    if (data['resumable'] != true && partial is! Map) return null;
    final id = data['receiptId']?.toString().trim() ?? '';
    final r = partial is Map ? partial : data['resume'];
    if (id.isEmpty || r is! Map) return null;
    final won = [
      if (partial is Map && partial['giftsWon'] is List)
        for (final g in partial['giftsWon'] as List) '$g'.trim(),
    ];
    // Without the won list the wheel would replay the first gift.
    if (partial is Map && (won.isEmpty || won.contains(''))) return null;
    final c = r[partial is Map ? 'chancesLeft' : 'chancesEarned'];
    final chances = c is num ? c.floor() : int.tryParse('$c') ?? 0;
    if (chances <= 0) return null;
    String? t(Object? v) {
      final x = v?.toString().trim();
      return (x == null || x.isEmpty || x == 'null') ? null : x;
    }
    return (
      receiptId: id,
      chances: chances,
      branchId: t(r['branchId']),
      branchName: t(r['branchName']),
      giftsWon: won,
      phoneTail: t(r['phoneTail']),
    );
  }

  /// 2.0.149: re-upload an existing same-campaign receipt server-side.
  /// Returns 'reupload' (was rejected: continue to the normal claim),
  /// 'replace' (was approved: scan replaced, claim kept, stop here),
  /// 'create' (no doc: create normally) or null on failure.
  static Future<String?> replaceReceipt({
    required String campaignId,
    required String receiptNumber,
    required Map<String, dynamic> receipt,
  }) async {
    final payload = Map<String, dynamic>.from(receipt)
      ..removeWhere((k, v) => v is FieldValue);
    try {
      final res = await scopedFunctions()
          .httpsCallable('replaceReceipt',
              options: HttpsCallableOptions(timeout: const Duration(seconds: 30)))
          .call<dynamic>({
        'campaignId': campaignId,
        'receiptNumber': normalizeReceiptNumber(receiptNumber),
        'receipt': payload,
      });
      final data = res.data;
      final mode = data is Map ? data['mode']?.toString() : null;
      return (mode == 'reupload' || mode == 'replace' || mode == 'create') ? mode : null;
    } on FirebaseFunctionsException catch (e) {
      // 2.0.152: approved receipt is locked for non-admins.
      if (isLockedError(e.code, e.details)) return 'locked';
      debugPrint('replaceReceipt failed: ${e.code}');
      return null;
    } catch (e) {
      debugPrint('replaceReceipt failed: $e');
      return null;
    }
  }

  /// 2.0.152: true for the server's "approved receipt is locked" error.
  static bool isLockedError(String code, Object? details) =>
      code == 'failed-precondition' && details is Map && details['locked'] == true;

  /// 2.0.152: shown when a non-admin re-uploads an approved receipt.
  static String lockedMessage(String receiptNumber) =>
      'الفاتورة دي اتعمدت قبل كده (رقم ${normalizeReceiptNumber(receiptNumber)}). لا يمكن رفعها أو استبدالها مرة أخرى.';

  /// Friendly message for an already-used receipt (no other users' data shown).
  static String duplicateMessage(String receiptNumber, {bool isMultiScan = false}) {
    final n = normalizeReceiptNumber(receiptNumber);
    return isMultiScan
        ? 'الفاتورة رقم ($n) مسجلة بالنظام ومصروفة مسبقاً في عروض الشركة. لا يمكن إعادة صرف الفاتورة في وضع الفحص المتوازي.'
        : 'الفاتورة رقم ($n) مسجلة بالنظام ومستخدمة مسبقاً في هذا العرض. لا يمكن استخدام نفس الفاتورة للمطالبة بهدايا مرة أخرى.';
  }

  /// True when a Firestore write failed because the deterministic receipt doc
  /// already exists (rules allow create only, so re-creating is denied).
  /// TAG-163: a save error after which the write may still have reached
  /// the server (the reply was lost on a slow network).
  static bool isSaveAckLost(Object e) {
    if (e is TimeoutException) return true;
    final s = e.toString().toLowerCase();
    return s.contains('deadline-exceeded') || s.contains('deadline_exceeded') ||
        s.contains('[cloud_firestore/unavailable]') || s.contains('unavailable');
  }

  static bool isDuplicateWriteDenied(Object e) {
    final s = e.toString().toLowerCase();
    return s.contains('permission-denied') || s.contains('permission_denied') ||
        s.contains('missing or insufficient permissions');
  }
}

/// Human label for a receipt status from the server ("accepted", "claimed", ...).
String receiptStatusLabel(String status, {bool isAr = true}) {
  switch (status.trim().toLowerCase()) {
    case 'claimed':
      return isAr ? 'تم صرف الهدية' : 'Gift handed over';
    case 'accepted':
      return isAr ? 'مقبولة' : 'Accepted';
    case 'rejected':
      return isAr ? 'مرفوضة' : 'Rejected';
    case 'pending':
      return isAr ? 'قيد المراجعة' : 'Pending';
    default:
      return status;
  }
}
