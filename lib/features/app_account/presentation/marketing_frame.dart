import 'package:flutter/material.dart' as flutter show showModalBottomSheet;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/m3_scope.dart';
import '../../../core/design/tokens.dart';
import '../../../core/localization/app_strings.dart';
import '../../../core/services/e2e_semantics.dart';
import '../../../core/utils/branch_search.dart';
import '../../../core/utils/store_code_branch_resolver.dart';
import '../../client_portal/presentation/widgets/rep_app_menu.dart'
    show RepMenuItem;
import '../domain/marketing_models.dart';
import '../domain/marketing_store.dart';
import 'account_frame.dart';
import 'marketing_account_page.dart';

/// TAG-368: the header and the menu of branch marketing. The staff see the
/// name of their branch; who has more than one can go to another. The server
/// gives the branches of the account and no others.
class MarketingFrame extends ConsumerWidget {
  const MarketingFrame({
    super.key,
    required this.personName,
    required this.onSignOut,
    required this.onDelete,
    required this.child,
  });

  final String personName;
  final VoidCallback onSignOut;
  final VoidCallback onDelete;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppStrings.of(ref);
    final store = ref.watch(marketingStoreProvider);
    final branch = store.branch;
    return AccountFrame(
      personName: personName,
      place: branch?.name ?? strings.accountMarketing,
      items: [
        RepMenuItem(
          identifier: E2eIds.accountMine,
          icon: Icons.person_outlined,
          label: strings.accountMine,
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => const MarketingAccountPage(),
            ),
          ),
        ),
      ],
      onSwitch: branch == null || store.branches.length < 2
          ? null
          : () => _pick(context, strings, store),
      onSignOut: onSignOut,
      onDelete: onDelete,
      child: child,
    );
  }

  Future<void> _pick(
    BuildContext context,
    AppStrings strings,
    MarketingStore store,
  ) async {
    final id = await flutter.showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (context) => M3Scope(
        child: Material(
          type: MaterialType.transparency,
          child: Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.viewInsetsOf(context).bottom,
            ),
            child: SizedBox(
              height: MediaQuery.sizeOf(context).height * 0.8,
              child: _BranchList(
                strings: strings,
                branches: store.branches,
                selected: store.branch?.id,
              ),
            ),
          ),
        ),
      ),
    );
    if (id != null) store.pickBranch(id);
  }
}

/// Every branch of the account, with a search. A tap opens the branch.
class _BranchList extends StatefulWidget {
  const _BranchList({
    required this.strings,
    required this.branches,
    required this.selected,
  });

  final AppStrings strings;
  final List<MarketingBranch> branches;
  final String? selected;

  @override
  State<_BranchList> createState() => _BranchListState();
}

class _BranchListState extends State<_BranchList> {
  String _query = '';

  /// Two branches can share a name; the store code tells them apart.
  String? _code(MarketingBranch b) {
    if (widget.branches.where((o) => o.name == b.name).length < 2) return null;
    final code = StoreCodeBranchResolver.trailingDigits(b.id);
    return code.isEmpty ? null : widget.strings.portalBranchCode(code);
  }

  @override
  Widget build(BuildContext context) {
    final strings = widget.strings;
    final theme = Theme.of(context);
    final shown = [
      for (final b in widget.branches)
        if (branchMatchesQuery(id: b.id, name: b.name, query: _query)) b,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: TashilSpacing.xl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: TashilSpacing.lg,
            children: [
              Semantics(
                header: true,
                child: Text(
                  strings.marketingPickBranch,
                  style: theme.textTheme.titleLarge,
                ),
              ),
              Semantics(
                identifier: E2eIds.marketingBranchSearch,
                child: TextField(
                  key: const ValueKey(E2eIds.marketingBranchSearch),
                  onChanged: (v) => setState(() => _query = v),
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    hintText: strings.portalBranchSearch,
                    prefixIcon: const Icon(Icons.search_rounded),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: TashilSpacing.lg),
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
                    final b = shown[i];
                    final selected = b.id == widget.selected;
                    final code = _code(b);
                    return ListTile(
                      key: ValueKey('marketing-branch-${b.id}'),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: TashilSpacing.xl,
                      ),
                      leading: const Icon(Icons.storefront_outlined),
                      title: Text(b.name),
                      subtitle: code == null ? null : Text(code),
                      selected: selected,
                      selectedTileColor: theme.colorScheme.secondaryContainer,
                      trailing: selected ? const Icon(Icons.check) : null,
                      onTap: () => Navigator.pop(context, b.id),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
