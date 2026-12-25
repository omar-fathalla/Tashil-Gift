import 'package:flutter/material.dart';

/// One line above the KPI cards that says what the numbers cover (TAG-192),
/// with an optional action that widens the scope again.
class ReportScopeLine extends StatelessWidget {
  const ReportScopeLine({
    super.key,
    required this.text,
    this.actionLabel,
    this.onAction,
    this.highlighted = false,
  });

  final String text;
  final String? actionLabel;
  final VoidCallback? onAction;

  /// True when the numbers cover only a part of the campaign.
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final color = highlighted ? cs.primary : cs.onSurfaceVariant;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Row(
        children: [
          Icon(
            highlighted ? Icons.today_rounded : Icons.analytics_outlined,
            size: 20,
            color: color,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: Theme.of(context)
                  .textTheme
                  .titleSmall
                  ?.copyWith(color: color, fontWeight: FontWeight.bold),
            ),
          ),
          if (actionLabel != null && onAction != null)
            TextButton(onPressed: onAction, child: Text(actionLabel!)),
        ],
      ),
    );
  }
}
