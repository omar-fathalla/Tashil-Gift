import 'package:flutter/material.dart' as flutter show Scaffold;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/m3_scope.dart';
import '../../../core/localization/app_strings.dart';
import '../../../core/services/e2e_semantics.dart';
import '../../../core/widgets/switch_point_branding.dart';
import '../../client_portal/presentation/widgets/rep_app_menu.dart';

/// TAG-368: the rep's own header and menu around the pages of any account.
class AccountFrame extends ConsumerWidget {
  const AccountFrame({
    super.key,
    required this.personName,
    required this.place,
    required this.onSignOut,
    required this.onDelete,
    required this.child,
    this.note,
    this.items = const [],
    this.onSwitch,
    this.switchLabel,
  });

  final String personName;

  /// Beside the person's name in the menu: what the account may do.
  final String? note;

  /// Under the app's name: the branch or the company on screen.
  final String place;

  /// Opens the choice of another place. Null: there is no other.
  final VoidCallback? onSwitch;

  /// Null: «تغيير الفرع».
  final String? switchLabel;

  /// The pages of the menu, above the settings.
  final List<RepMenuItem> items;
  final VoidCallback onSignOut;
  final VoidCallback onDelete;

  /// Under the header, down to the edge of the phone.
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppStrings.of(ref);
    final label = switchLabel ?? strings.repChangeCompany;
    // The header and the menu find each other through this Scaffold.
    return flutter.Scaffold(
      appBar: SwitchPointHeader(
        subtitle: place,
        onSubtitleTap: onSwitch,
        subtitleTapHint: label,
      ),
      // The edge of the screen is for the phone's own back gesture (TAG-296).
      drawerEnableOpenDragGesture: false,
      drawer: RepAppMenu(
        items: items,
        branchName: [
          [personName, ?note].join(' · '),
          place,
        ].join('\n'),
        onChangeBranch: onSwitch,
        changeLabel: label,
        onSignOut: onSignOut,
        lastItems: [
          RepMenuItem(
            identifier: E2eIds.accountDelete,
            icon: Icons.delete_outlined,
            label: strings.accountDelete,
            onTap: onDelete,
          ),
        ],
      ),
      body: M3Scope(
        child: Builder(
          builder: (context) => Material(
            color: Theme.of(context).colorScheme.surface,
            child: child,
          ),
        ),
      ),
    );
  }
}
