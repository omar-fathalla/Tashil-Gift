import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/tokens.dart';
import '../../../core/localization/app_strings.dart';
import '../../../core/services/e2e_semantics.dart';
import '../domain/account_controller.dart';
import '../domain/account_models.dart';

String accountChoiceName(AppStrings strings, AccountChoice choice) =>
    switch (choice) {
      AccountChoice.rep => strings.accountRep,
      AccountChoice.product => strings.accountProduct,
      AccountChoice.agency => strings.accountAgency,
      AccountChoice.marketing => strings.accountMarketing,
    };

/// TAG-324: who is signing in, two by two (four do not fit in one row on a
/// 320 wide phone).
class AccountChoices extends ConsumerWidget {
  const AccountChoices({super.key, required this.account, this.enabled = true});

  final AccountController account;
  final bool enabled;

  static const _rows = [
    [AccountChoice.rep, AccountChoice.product],
    [AccountChoice.agency, AccountChoice.marketing],
  ];

  /// TAG-370: the rep takes the whole first row.
  static const _rowsNoAgency = [
    [AccountChoice.rep],
    [AccountChoice.product, AccountChoice.marketing],
  ];

  static IconData _icon(AccountChoice choice) => switch (choice) {
    AccountChoice.rep => Icons.person_outlined,
    AccountChoice.product => Icons.apartment_outlined,
    AccountChoice.agency => Icons.edit_outlined,
    AccountChoice.marketing => Icons.campaign_outlined,
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppStrings.of(ref);
    return Column(
      children: [
        for (final row in account.agencyEnabled ? _rows : _rowsNoAgency)
          Padding(
            padding: const EdgeInsets.only(bottom: TashilSpacing.sm),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: TashilSpacing.sm,
                children: [
                  for (final choice in row)
                    Expanded(child: _button(strings, choice)),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _button(AppStrings strings, AccountChoice choice) {
    final selected = account.choice == choice;
    final id = E2eIds.accountChoice(choice.name);
    final style = FilledButton.styleFrom(
      minimumSize: const Size.fromHeight(TashilSizes.posButtonHeight),
      padding: const EdgeInsets.symmetric(
        horizontal: TashilSpacing.sm,
        vertical: TashilSpacing.xs,
      ),
      shape: selected
          ? const StadiumBorder()
          : RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(TashilRadius.large),
            ),
    );
    final icon = Icon(selected ? Icons.check : _icon(choice));
    final label = Text(
      accountChoiceName(strings, choice),
      textAlign: TextAlign.center,
    );
    final onPressed = enabled ? () => account.choose(choice) : null;
    return MergeSemantics(
      child: Semantics(
        identifier: id,
        selected: selected,
        inMutuallyExclusiveGroup: true,
        child: selected
            ? FilledButton.icon(
                key: ValueKey(id),
                style: style,
                onPressed: onPressed,
                icon: icon,
                label: label,
              )
            : FilledButton.tonalIcon(
                key: ValueKey(id),
                style: style,
                onPressed: onPressed,
                icon: icon,
                label: label,
              ),
      ),
    );
  }
}
