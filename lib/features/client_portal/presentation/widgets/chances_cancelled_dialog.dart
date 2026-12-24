import 'package:material_ui/material_ui.dart';

import '../../../../core/design/m3_scope.dart';
import '../../../../core/design/widgets/dialogs.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../core/services/branch_stock_gate.dart';

/// TAG-186: tells the rep that some chances were cancelled because the branch
/// has fewer gifts left: before the game opens, and on the wheel when the
/// server closes chances after a spin. It used to be a [SnackBar] that stayed
/// over the game's spin button for 8 seconds.
///
/// The receipt is already saved here, so the caller opens the game however
/// this closes (the button or the system back button).
Future<void> showChancesCancelledDialog(
  BuildContext context, {
  required AppStrings strings,
  required ChanceCap cap,
}) {
  return showTashilDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (dialogCtx) => M3Scope(
      child: AlertDialog(
        icon: const Icon(Icons.inventory_2_rounded),
        title: Text(strings.repChancesCancelledTitle(cap.cancelled)),
        scrollable: true,
        content: Text(
          strings.repChancesCancelledBody(
            earned: cap.granted + cap.cancelled,
            granted: cap.granted,
          ),
        ),
        actions: [
          TextButton(
            key: const ValueKey('chances_cancelled_ok'),
            onPressed: () => Navigator.pop(dialogCtx),
            child: Text(strings.repChancesCancelledOk),
          ),
        ],
      ),
    ),
  );
}
