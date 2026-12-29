import 'package:flutter/material.dart';

import '../../../../core/utils/receipt_print_time.dart';

/// TAG-234: tells the admin that this receipt shares its number with another
/// paper of the same day and was accepted as a second one. Empty otherwise.
class RepeatedNumberBadge extends StatelessWidget {
  const RepeatedNumberBadge({super.key, required this.docId, required this.isAr});

  final String docId;
  final bool isAr;

  @override
  Widget build(BuildContext context) {
    if (!isRepeatedNumberDocId(docId)) return const SizedBox.shrink();
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsetsDirectional.only(start: 8),
      child: Tooltip(
        message: isAr
            ? 'الرقم ده مطبوع على فاتورتين مختلفتين في نفس اليوم. دي التانية، والفرق في وقت الطباعة والأصناف.'
            : 'Two different receipts of this day carry this number. This is the second one: its printed time and items differ.',
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: scheme.tertiaryContainer,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Text(
              isAr ? 'رقم متكرر' : 'Repeated number',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(color: scheme.onTertiaryContainer),
            ),
          ),
        ),
      ),
    );
  }
}
