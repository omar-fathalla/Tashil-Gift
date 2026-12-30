import 'package:material_ui/material_ui.dart';

import '../../../../core/design/tokens.dart';
import '../../../../core/utils/branch_search.dart';
import 'back_closes_menu.dart';

/// The chain and branch lists of the app's sign-in pages (TAG-270, TAG-325).
/// With a [controller] it is also a search field.
class RepPickMenu extends StatelessWidget {
  const RepPickMenu({
    super.key,
    required this.id,
    required this.label,
    required this.icon,
    required this.selected,
    required this.options,
    required this.onSelected,
    this.controller,
    this.enabled = true,
    this.errorText,
  });

  final String id;
  final String label;
  final IconData icon;

  /// Counts only when the menu is created.
  final String? selected;

  /// (value, name).
  final List<(String, String)> options;
  final ValueChanged<String?> onSelected;
  final TextEditingController? controller;
  final bool enabled;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    final search = controller != null;
    return Semantics(
      identifier: id,
      child: DropdownMenu<String>(
        controller: controller,
        expandedInsets: EdgeInsets.zero,
        enabled: enabled && options.isNotEmpty,
        enableFilter: search,
        requestFocusOnTap: search,
        menuHeight: TashilSizes.posButtonHeight * 6,
        leadingIcon: BackClosesMenu(child: Icon(icon)),
        label: Text(label),
        errorText: errorText,
        initialSelection: selected,
        filterCallback: search
            ? (entries, query) => [
                for (final e in entries)
                  if (branchMatchesQuery(
                    id: e.value,
                    name: e.label,
                    query: query,
                  ))
                    e,
              ]
            : null,
        onSelected: onSelected,
        dropdownMenuEntries: [
          for (final (value, name) in options)
            DropdownMenuEntry(value: value, label: name),
        ],
      ),
    );
  }
}
