import 'package:material_ui/material_ui.dart';

import '../../../../core/design/tokens.dart';
import 'back_closes_menu.dart';
import 'rep_branch_field.dart';

/// The chain list of the app's sign-in pages (TAG-270, TAG-325). The branch
/// list is searched, so it is a sheet: [RepBranchField] (TAG-372).
class RepPickMenu extends StatelessWidget {
  const RepPickMenu({
    super.key,
    required this.id,
    required this.label,
    required this.icon,
    required this.selected,
    required this.options,
    required this.onSelected,
    this.enabled = true,
  });

  final String id;
  final String label;
  final IconData icon;

  /// Counts only when the menu is created.
  final String? selected;

  /// (value, name).
  final List<(String, String)> options;
  final ValueChanged<String?> onSelected;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      identifier: id,
      child: DropdownMenu<String>(
        expandedInsets: EdgeInsets.zero,
        enabled: enabled && options.isNotEmpty,
        requestFocusOnTap: false,
        menuHeight: TashilSizes.posButtonHeight * 6,
        leadingIcon: BackClosesMenu(child: Icon(icon)),
        label: Text(label),
        initialSelection: selected,
        onSelected: onSelected,
        dropdownMenuEntries: [
          for (final (value, name) in options)
            DropdownMenuEntry(value: value, label: name),
        ],
      ),
    );
  }
}
