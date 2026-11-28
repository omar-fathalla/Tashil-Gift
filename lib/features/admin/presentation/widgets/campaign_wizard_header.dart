import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../domain/campaign_wizard.dart';

/// TAG-36: step bar of the campaign page. Any step can be opened directly.
class CampaignWizardHeader extends StatelessWidget {
  final int step;
  final ValueChanged<int> onStep;

  const CampaignWizardHeader({super.key, required this.step, required this.onStep});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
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
                onSelected: (_) => onStep(i),
                avatar: CircleAvatar(
                  radius: 11,
                  backgroundColor: i == step ? colorScheme.primary : colorScheme.surfaceContainerHighest,
                  child: Text(
                    '${i + 1}',
                    style: GoogleFonts.cairo(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: i == step ? colorScheme.onPrimary : colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                label: Text(CampaignWizard.steps[i].title, style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
              ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          'خطوة ${step + 1} من ${CampaignWizard.steps.length}: ${current.subtitle}',
          style: GoogleFonts.cairo(fontSize: 13, color: colorScheme.onSurfaceVariant),
        ),
      ],
    );
  }
}
