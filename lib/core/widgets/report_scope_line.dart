import 'package:flutter/material.dart';

/// One line above a report's numbers saying what they cover, with an optional
/// action (TAG-193: the picked branch; TAG-192: the period).
class ReportScopeLine extends StatelessWidget {
  const ReportScopeLine({
    super.key,
    required this.text,
    this.icon = Icons.storefront_rounded,
    this.actionLabel,
    this.onAction,
  });

  final String text;
  final IconData icon;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Material(
      color: scheme.secondaryContainer,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsetsDirectional.only(start: 16, end: 8, top: 4, bottom: 4),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 40),
          child: Row(
            children: [
              Icon(icon, size: 20, color: scheme.onSecondaryContainer),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  text,
                  style: textTheme.labelLarge?.copyWith(color: scheme.onSecondaryContainer),
                ),
              ),
              if (actionLabel != null && onAction != null)
                TextButton(
                  onPressed: onAction,
                  style: TextButton.styleFrom(foregroundColor: scheme.onSecondaryContainer),
                  child: Text(actionLabel!),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
