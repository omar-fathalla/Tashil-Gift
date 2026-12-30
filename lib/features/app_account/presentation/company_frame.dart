import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/localization/app_strings.dart';
import '../domain/account_models.dart';
import 'account_frame.dart';
import 'account_screens.dart';

/// TAG-369: the header and the menu of an open company, and the page that was
/// picked in the menu.
class CompanyFrame extends ConsumerStatefulWidget {
  const CompanyFrame({
    super.key,
    required this.open,
    required this.onSwitch,
    required this.onSignOut,
    required this.onDelete,
    required this.page,
  });

  final OpenAccount open;

  /// Null: the person has one company.
  final VoidCallback? onSwitch;
  final VoidCallback onSignOut;
  final VoidCallback onDelete;
  final Widget Function(AccountExtra extra) page;

  @override
  ConsumerState<CompanyFrame> createState() => _CompanyFrameState();
}

class _CompanyFrameState extends ConsumerState<CompanyFrame> {
  final AccountExtra _extra = AccountExtra(null);

  @override
  void dispose() {
    _extra.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(ref);
    final open = widget.open;
    final company = open.company!;
    return AccountFrame(
      personName: open.personName,
      note: company.canEdit ? null : strings.accountViewOnly,
      // A company whose numbers can be changed says so on every page.
      place: company.canEdit
          ? '${company.name} · ${strings.accountEdit}'
          : company.name,
      items: accountMenuItems(open, strings, _extra),
      onSwitch: widget.onSwitch,
      switchLabel: strings.accountSwitch,
      onSignOut: widget.onSignOut,
      onDelete: widget.onDelete,
      child: widget.page(_extra),
    );
  }
}
