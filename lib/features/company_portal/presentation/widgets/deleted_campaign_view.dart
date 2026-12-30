import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/app_strings.dart';

/// The campaign on the screen was deleted (TAG-303, TAG-310): say so, and let
/// the user choose, instead of moving to another campaign.
class DeletedCampaignView extends ConsumerWidget {
  const DeletedCampaignView({super.key, required this.onShowOthers, this.hint});

  /// Null when the session is locked to that campaign.
  final VoidCallback? onShowOthers;
  final String? hint;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppStrings.of(ref);
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      backgroundColor: scheme.surface,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Card.outlined(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    Icon(Icons.campaign_outlined, size: 40, color: scheme.onSurfaceVariant),
                    const SizedBox(height: 16),
                    Text(strings.balancesCampaignDeleted, textAlign: TextAlign.center, style: textTheme.titleMedium),
                    if (hint != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        hint!,
                        textAlign: TextAlign.center,
                        style: textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
                      ),
                    ],
                    if (onShowOthers != null) ...[
                      const SizedBox(height: 16),
                      FilledButton(onPressed: onShowOthers, child: Text(strings.balancesShowOtherCampaigns)),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
