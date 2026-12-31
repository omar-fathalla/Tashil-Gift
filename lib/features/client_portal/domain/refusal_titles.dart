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

final _arabic = RegExp(r'[\u0600-\u06FF]');
final _quotedName = RegExp('["«][^"»]*["»]');

/// TAG-392: the «Details» lines of a refusal for a rep who does not read
/// Arabic. A reason of a known kind is translated, any other Arabic reason is
/// left out, and an Arabic item name in quotes stays. The saved text is not
/// touched.
List<String> shownRefusalReasons(AppStrings strings, List<String> reasons) => {
      for (final reason in reasons)
        if (!_arabic.hasMatch(reason.replaceAll(_quotedName, '')))
          reason
        else
          ...refusalTitles(strings, [reason]).where((t) => t != strings.repLogNoReason),
    }.toList();
