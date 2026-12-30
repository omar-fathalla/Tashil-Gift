import 'package:flutter/material.dart';

import '../../domain/campaign_wizard.dart';
import '../../../../core/theme/admin_look.dart';

/// TAG-36: step bar of the campaign page. Any step can be opened directly.
class CampaignWizardHeader extends StatelessWidget {
  final int step;
  final ValueChanged<int> onStep;

  const CampaignWizardHeader({super.key, required this.step, required this.onStep});

  @override
  Widget build(BuildContext context) {
    final colorScheme = adminColors(context);
    final current = CampaignWizard.steps[CampaignWizard.clamp(step)];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (var i = 0; i < CampaignWizard.steps.length; i++)
              ChoiceChip(
                key: ValueKey('campaign-step-$i'),
                selected: i == step,
                showCheckmark: false,
                onSelected: (_) => onStep(i),
                avatar: CircleAvatar(
                  radius: 11,
                  backgroundColor: i == step ? colorScheme.primary : colorScheme.surfaceContainerHighest,
                  child: Text(
                    '${i + 1}',
                    style: adminText(
                      context,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: i == step ? colorScheme.onPrimary : colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                label: Text(CampaignWizard.steps[i].title, style: adminText(context, fontWeight: FontWeight.bold)),
              ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          'خطوة ${step + 1} من ${CampaignWizard.steps.length}: ${current.subtitle}',
          style: adminText(context, fontSize: 13, color: colorScheme.onSurfaceVariant),
        ),
      ],
    );
  }
}
