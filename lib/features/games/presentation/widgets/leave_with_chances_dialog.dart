import 'package:material_ui/material_ui.dart';

import '../../../../core/localization/rep_label.dart';
import '../../../../core/design/m3_scope.dart';
import '../../../../core/design/widgets/dialogs.dart';
import '../../../../core/localization/app_strings.dart';

/// TAG-211: asked before leaving a game that still has chances, because a tap
/// on the old «finish» button cost the customer their second gift. True when
/// the rep really wants to leave; any other way out keeps the game open.
Future<bool> confirmLeaveWithChances(
  BuildContext context, {
  required AppStrings strings,
  required int chances,
}) async {
  final leave = await showTashilDialog<bool>(
    context: context,
    builder: (dialogCtx) => M3Scope(
      child: AlertDialog(
        icon: const Icon(Icons.redeem_rounded),
        title: Text(strings.leaveChancesTitle(chances)),
        scrollable: true,
        content: Text(strings.leaveChancesBody),
        actions: [
          TextButton(
            key: const ValueKey('leave_chances_leave'),
            onPressed: () => Navigator.pop(dialogCtx, true),
            child: Text(strings.leaveChancesLeave),
          ),
          FilledButton(
            key: const ValueKey('leave_chances_stay'),
            onPressed: () => Navigator.pop(dialogCtx, false),
            child: Text(RepLabel.playOn.or(dialogCtx, strings.leaveChancesStay)),
          ),
        ],
      ),
    ),
  );
  return leave == true;
}
