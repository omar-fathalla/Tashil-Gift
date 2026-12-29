import 'package:flutter/material.dart';

import '../../../../core/services/ai_receipt_service.dart';
import '../../../../core/services/rep_session_guard.dart';
import '../../../../core/utils/receipt_branch_resolver.dart';
import '../../../admin/domain/event_model.dart';
import 'receipt_issue_dialog.dart';

/// The branch fields saved on a refused receipt. The refusal message shows the
/// same value, so both must come from here.
Map<String, String> scannedBranchFields(
  AiReceiptAnalysisResult scan,
  EventModel? event,
) => ReceiptBranchResolver.firestoreFields(
  event,
  detectedName: scan.branchDetected,
  receiptNumber: scan.receiptNumber,
);

/// TAG-255: the number and branch of a refused receipt, so the supervisor can
/// look it up from a photo of the message. The values are the ones saved on
/// the refused receipt, so a search by them finds it. No receipt is saved
/// when the branch has no gift stock or the number could not be read: there the
/// rows are for information only. Empty when neither value was read.
List<ReceiptIssueDetail> scannedReceiptDetails(
  AiReceiptAnalysisResult scan, {
  required EventModel? event,
  required bool isAr,
}) {
  final number = isUnusableReceiptNumber(scan.receiptNumber)
      ? ''
      : scan.receiptNumber.trim();
  final saved = scannedBranchFields(scan, event)['branch_detected']!;
  // The reading can write «UNKNOWN» for a branch it did not find.
  final branch =
      const {'UNKNOWN', 'N/A', 'NULL', 'NONE'}.contains(saved.toUpperCase())
      ? ''
      : saved;
  if (number.isEmpty && branch.isEmpty) return const [];
  final unclear = isAr ? 'مش واضح في الصورة' : 'Not clear in the photo';
  return [
    ReceiptIssueDetail(
      Icons.tag_rounded,
      'رقم الفاتورة',
      'Receipt no.',
      number.isEmpty ? unclear : number,
      valueLtr: number.isNotEmpty,
    ),
    ReceiptIssueDetail(
      Icons.storefront_rounded,
      'الفرع',
      'Branch',
      branch.isEmpty ? unclear : branch,
    ),
  ];
}
