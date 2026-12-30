import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/design/bidi.dart';
import '../../../../core/design/m3_scope.dart';
import '../../../../core/design/tokens.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../core/utils/receipt_date_window.dart';
import '../../../admin/domain/event_model.dart';
import '../../domain/rep_consent.dart';
import '../../domain/rep_gift_pick.dart';
import 'campaign_brief_dialog.dart' show ruleConditionText;

/// How the gifts of [event] are given, by the games its receipts can open.
Set<RepGiftPick> repGiftPicks(EventModel event) {
  RepGiftPick pick(String? type) => switch (type) {
    'directGift' => RepGiftPick.direct,
    'chooseGift' => RepGiftPick.choose,
    'scratch' => RepGiftPick.scratch,
    _ => RepGiftPick.wheel,
  };
  if (event.spendLadderMode == 'consuming') return {RepGiftPick.choose};
  if (event.promotionalRules.isEmpty) return {pick(event.gameType)};
  return {
    for (final rule in event.promotionalRules)
      pick((rule.gameType ?? '').isEmpty ? event.gameType : rule.gameType),
  };
}

/// TAG-272, the rep app: the terms of the running offers and what happens to
/// the customer's data. A temporary text until a lawyer has approved it.
class RepTermsPage extends ConsumerWidget {
  const RepTermsPage({super.key, required this.events, required this.currency});

  final List<EventModel> events;
  final String currency;

  static Future<void> open(BuildContext context, List<EventModel> events, String currency) =>
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => RepTermsPage(events: events, currency: currency),
        ),
      );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppStrings.of(ref);
    return M3Scope(
      child: Builder(
        builder: (context) {
          final cs = Theme.of(context).colorScheme;
          final tt = Theme.of(context).textTheme;
          return Scaffold(
            appBar: AppBar(title: Text(strings.repTermsTitle)),
            body: SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 640),
                  child: ListView(
                    padding: const EdgeInsets.all(TashilSpacing.page),
                    children: [
                      Card.filled(
                        margin: EdgeInsets.zero,
                        color: cs.tertiaryContainer,
                        child: ListTile(
                          textColor: cs.onTertiaryContainer,
                          iconColor: cs.onTertiaryContainer,
                          leading: const Icon(Icons.info_outline_rounded),
                          title: Text(strings.repTermsDraft),
                        ),
                      ),
                      for (final event in events) ..._offer(context, strings, event),
                      const SizedBox(height: TashilSpacing.md),
                      _part(
                        context,
                        strings.repTermsEveryOffer,
                        strings.repTermsGeneral(
                          {for (final e in events) e.targetCompany}.map(Bidi.auto).join(' • '),
                        ),
                      ),
                      const SizedBox(height: TashilSpacing.lg),
                      Text(
                        strings.repTermsVersion(Bidi.ltr(kRepTermsVersion)),
                        textAlign: TextAlign.center,
                        style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  List<Widget> _offer(BuildContext context, AppStrings strings, EventModel event) {
    final day = campaignFirstDay(event.startDate);
    final last = campaignLastDayLabel(event.endDate);
    final first = day == null ? '' : '${day.day}/${day.month}/${day.year}';
    final gifts = {
      for (final p in event.allocatedPrizes)
        if (p.name.trim().isNotEmpty) p.name.trim(),
    };
    final amount = event.minimumSpend == event.minimumSpend.roundToDouble()
        ? event.minimumSpend.toInt().toString()
        : event.minimumSpend.toStringAsFixed(2);
    final own = event.termsAndConditions.trim();
    return [
      const SizedBox(height: TashilSpacing.md),
      _part(context, Bidi.auto(event.eventName), [
        strings.repTermsOrganiser(Bidi.auto(event.targetCompany)),
        if (first.isNotEmpty || last.isNotEmpty)
          strings.repTermsPeriod(Bidi.ltr(first), Bidi.ltr(last), hasFirst: first.isNotEmpty, hasLast: last.isNotEmpty),
        event.isAllBranches || event.branchNames.isEmpty
            ? strings.repTermsAllBranches
            : strings.repTermsBranches(event.branchNames.map(Bidi.auto).join(' • ')),
        if (event.promotionalRules.isEmpty && event.minimumSpend > 0)
          strings.repTermsMinimum(Bidi.ltr(amount), currency),
        for (final rule in event.promotionalRules)
          ruleConditionText(strings, rule, currency, app: true),
        for (final pick in repGiftPicks(event)) strings.repTermsPick(pick),
        if (gifts.isNotEmpty) strings.repTermsGifts(gifts.map(Bidi.auto).join(' • ')),
      ]),
      if (own.isNotEmpty) ...[
        const SizedBox(height: TashilSpacing.md),
        _part(context, strings.participationTermsTitle, [own]),
      ],
    ];
  }

  Widget _part(BuildContext context, String title, List<String> lines) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Card.filled(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(TashilSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: TashilSpacing.sm,
          children: [
            Text(title, style: tt.titleMedium?.copyWith(color: cs.primary)),
            for (final line in lines) Text(line, style: tt.bodyMedium?.copyWith(color: cs.onSurface)),
          ],
        ),
      ),
    );
  }
}
