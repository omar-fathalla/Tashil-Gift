import 'package:material_ui/material_ui.dart';

import '../../../../core/design/tokens.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../core/utils/branch_search.dart';

/// TAG-372: the branch field of the app's sign-in pages. A tap opens a sheet
/// with every branch. The keyboard opens only from the sheet's search, and the
/// list takes the room above it; as a menu under the field, the keyboard
/// covered it.
class RepBranchField extends StatefulWidget {
  const RepBranchField({
    super.key,
    required this.id,
    required this.strings,
    required this.selected,
    required this.options,
    required this.onSelected,
    this.enabled = true,
    this.errorText,
  });

  final String id;
  final AppStrings strings;
  final String? selected;

  /// (value, name).
  final List<(String, String)> options;
  final ValueChanged<String> onSelected;
  final bool enabled;
  final String? errorText;

  /// The search field of the sheet that [id]'s field opens.
  static String searchId(String id) => '$id-search';

  @override
  State<RepBranchField> createState() => _RepBranchFieldState();
}

class _RepBranchFieldState extends State<RepBranchField> {
  late final _text = TextEditingController(text: _name);

  String get _name =>
      widget.options.where((o) => o.$1 == widget.selected).firstOrNull?.$2 ??
      '';

  @override
  void didUpdateWidget(RepBranchField old) {
    super.didUpdateWidget(old);
    if (_text.text != _name) _text.text = _name;
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _open() async {
    // Or the keyboard of another field comes back when the sheet closes.
    FocusManager.instance.primaryFocus?.unfocus();
    final picked = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SizedBox(
          height: MediaQuery.sizeOf(context).height * 0.7,
          child: _BranchSheet(
            searchId: RepBranchField.searchId(widget.id),
            strings: widget.strings,
            selected: widget.selected,
            options: widget.options,
          ),
        ),
      ),
    );
    if (picked != null && mounted) widget.onSelected(picked);
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.enabled && widget.options.isNotEmpty;
    final error = widget.errorText;
    return Semantics(
      identifier: widget.id,
      child: TextField(
        controller: _text,
        enabled: enabled,
        readOnly: true,
        canRequestFocus: false,
        enableInteractiveSelection: false,
        onTap: _open,
        decoration: InputDecoration(
          labelText: widget.strings.repSignInBranch,
          prefixIcon: const Icon(Icons.location_on_outlined),
          suffixIcon: const Icon(Icons.arrow_drop_down),
          errorText: error,
        ),
      ),
    );
  }
}

class _BranchSheet extends StatefulWidget {
  const _BranchSheet({
    required this.searchId,
    required this.strings,
    required this.selected,
    required this.options,
  });

  final String searchId;
  final AppStrings strings;
  final String? selected;
  final List<(String, String)> options;

  @override
  State<_BranchSheet> createState() => _BranchSheetState();
}

class _BranchSheetState extends State<_BranchSheet> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final strings = widget.strings;
    final colors = Theme.of(context).colorScheme;
    final shown = [
      for (final o in widget.options)
        if (branchMatchesQuery(id: o.$1, name: o.$2, query: _query)) o,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: TashilSpacing.xl),
          child: Semantics(
            identifier: widget.searchId,
            child: TextField(
              key: ValueKey(widget.searchId),
              onChanged: (v) => setState(() => _query = v),
              decoration: InputDecoration(
                hintText: strings.portalBranchSearch,
                prefixIcon: const Icon(Icons.search_rounded),
              ),
            ),
          ),
        ),
        const SizedBox(height: TashilSpacing.sm),
        Expanded(
          child: shown.isEmpty
              ? Padding(
                  padding: const EdgeInsets.all(TashilSpacing.xl),
                  child: Text(
                    strings.portalBranchNoResults,
                    textAlign: TextAlign.center,
                  ),
                )
              : ListView.builder(
                  itemCount: shown.length,
                  itemBuilder: (context, i) {
                    final (value, name) = shown[i];
                    final selected = value == widget.selected;
                    return ListTile(
                      key: ValueKey(value),
                      title: Text(name),
                      selected: selected,
                      selectedTileColor: colors.secondaryContainer,
                      selectedColor: colors.onSecondaryContainer,
                      trailing: selected ? const Icon(Icons.check) : null,
                      onTap: () => Navigator.pop(context, value),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
