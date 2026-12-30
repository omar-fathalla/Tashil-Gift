import 'package:material_ui/material_ui.dart';

import '../../../../core/design/tokens.dart';
import '../../../../core/localization/app_strings.dart';

/// TAG-272, the rep app: what is recorded and who reads it, then the
/// customer's yes. Nothing is ticked before the customer says so.
class RepConsentCard extends StatelessWidget {
  const RepConsentCard({
    super.key,
    required this.strings,
    required this.company,
    required this.agreed,
    required this.marketing,
    required this.onAgreed,
    required this.onMarketing,
    required this.onTerms,
  });

  static const agreeKey = ValueKey('rep-consent-agree');
  static const marketingKey = ValueKey('rep-consent-marketing');
  static const termsKey = ValueKey('rep-consent-terms');

  final AppStrings strings;
  final String company;
  final bool agreed;
  final bool marketing;
  final ValueChanged<bool> onAgreed;
  final ValueChanged<bool> onMarketing;
  final VoidCallback onTerms;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    Widget tick(Key key, String text, bool value, ValueChanged<bool> onChanged) => CheckboxListTile(
      key: key,
      value: value,
      onChanged: (v) => onChanged(v ?? false),
      controlAffinity: ListTileControlAffinity.leading,
      dense: true,
      visualDensity: VisualDensity.compact,
      contentPadding: const EdgeInsetsDirectional.only(
        start: TashilSpacing.xs,
        end: TashilSpacing.md,
      ),
      title: Text(text, style: tt.bodyMedium?.copyWith(color: cs.onSurface)),
    );
    return Card.outlined(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.only(
              start: TashilSpacing.lg,
              top: TashilSpacing.sm,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    strings.repConsentNotice(company),
                    style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                  ),
                ),
                TextButton(key: termsKey, onPressed: onTerms, child: Text(strings.repTermsButton)),
              ],
            ),
          ),
          tick(agreeKey, strings.repConsentAgree, agreed, onAgreed),
          tick(marketingKey, strings.repConsentMarketing(company), marketing, onMarketing),
        ],
      ),
    );
  }
}
