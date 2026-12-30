import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/design/bidi.dart';
import '../../../../core/design/m3_scope.dart';
import '../../../../core/localization/app_strings.dart';
import '../../domain/privacy_policy.dart';

/// TAG-365: the line that opens the privacy policy in the browser, in the
/// settings and under the offer terms. When the page does not open the line
/// shows its address.
class PrivacyPolicyTile extends ConsumerStatefulWidget {
  const PrivacyPolicyTile({
    super.key,
    required this.identifier,
    this.contentPadding,
  });

  final String identifier;
  final EdgeInsetsGeometry? contentPadding;

  @override
  ConsumerState<PrivacyPolicyTile> createState() => _PrivacyPolicyTileState();
}

class _PrivacyPolicyTileState extends ConsumerState<PrivacyPolicyTile> {
  bool _failed = false;

  Future<void> _open() async {
    final opened = await openPrivacyPolicy();
    if (mounted) setState(() => _failed = !opened);
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(ref);
    // The menu is not a kit page, so the kit tile brings its own Material.
    return M3Scope(
      child: Material(
        type: MaterialType.transparency,
        child: Semantics(
          identifier: widget.identifier,
          child: ListTile(
            key: ValueKey(widget.identifier),
            contentPadding: widget.contentPadding,
            title: Text(strings.privacyPolicy),
            subtitle: _failed
                ? Text(strings.privacyPolicyFailed(Bidi.ltr(kPrivacyPolicyUrl)))
                : null,
            trailing: const Icon(Icons.open_in_new_rounded),
            onTap: _open,
          ),
        ),
      ),
    );
  }
}
