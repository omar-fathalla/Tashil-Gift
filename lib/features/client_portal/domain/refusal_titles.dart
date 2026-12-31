import '../../../core/localization/app_strings.dart';
import '../../../core/scan/condition_kind.dart';

export '../../../core/scan/condition_kind.dart';

/// TAG-289: saved refusal reasons as translated titles, each once. A reason
/// whose kind is a guess (products, spend, anything unknown) gets the general
/// text, so «استوفت الحد الأدنى» never reads as «below the minimum».
List<String> refusalTitles(AppStrings strings, List<String> reasons) => {
      for (final reason in reasons)
        switch (classifyConditionText(reason)) {
          ReceiptIssueKind.handwritten => strings.repLogHandwritten,
          ReceiptIssueKind.tampered => strings.repLogTampered,
          ReceiptIssueKind.screenCapture => strings.repLogScreenPhoto,
          ReceiptIssueKind.notReceipt => strings.repLogNotReceipt,
          ReceiptIssueKind.unreadable => strings.repLogUnreadable,
          ReceiptIssueKind.incomplete => strings.repLogIncomplete,
          ReceiptIssueKind.outOfDate => strings.repLogOutOfDate,
          ReceiptIssueKind.wrongBranch => strings.repLogWrongBranch,
          ReceiptIssueKind.wrongChain => strings.repLogWrongChain,
          _ => strings.repLogNoReason,
        },
    }.toList();
