import 'package:flutter/material.dart';

import '../../../../core/design/tokens.dart';
import '../../../../core/localization/app_strings.dart';

/// TAG-278, the rep app only: how many chances the customer has, and what each
/// one gave. It counts nothing itself: [won] and [left] come from the game, so
/// chances the server closed are already out of [left].
class ChancesCard extends StatelessWidget {
  const ChancesCard({
    super.key,
    required this.strings,
    required this.won,
    required this.left,
    this.boxed = true,
    this.compact = false,
  });

  final AppStrings strings;
  final List<String> won;
  final int left;

  /// False inside a card that already has its own container.
  final bool boxed;

  /// The title only (a phone held sideways).
  final bool compact;

  static const int maxTiles = 4;

  int get _total => won.length + left;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final title = strings.chancesTitle(won: won.length, left: left);
    final tiles = !compact && _total > 1 && _total <= maxTiles;
    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(maxWidth: 580),
      padding: boxed ? const EdgeInsets.all(TashilSpacing.md) : EdgeInsets.zero,
      decoration: boxed
          ? BoxDecoration(
              color: cs.primaryContainer,
              borderRadius: BorderRadius.circular(TashilRadius.large),
            )
          : null,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: TashilSpacing.sm,
        children: [
          Text(
            title,
            textAlign: TextAlign.center,
            style: (compact ? tt.titleMedium : tt.headlineSmall)?.copyWith(
              fontWeight: FontWeight.w700,
              color: cs.onPrimaryContainer,
            ),
          ),
          if (tiles)
            for (var row = 0; row < _total; row += 2)
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: TashilSpacing.sm,
                  children: [
                    Expanded(child: _tile(context, row)),
                    if (row + 1 < _total) Expanded(child: _tile(context, row + 1)),
                  ],
                ),
              )
          else if (!compact && _total > maxTiles && won.isNotEmpty)
            Text(
              strings.chancesWonSoFar(won.join(' + ')),
              textAlign: TextAlign.center,
              style: tt.bodyMedium?.copyWith(color: cs.onPrimaryContainer),
            ),
        ],
      ),
    );
  }

  Widget _tile(BuildContext context, int i) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final done = i < won.length;
    final now = i == won.length;
    final (bg, fg) = done
        ? (cs.tertiaryContainer, cs.onTertiaryContainer)
        : now
            ? (cs.primary, cs.onPrimary)
            : (cs.surface, cs.onSurfaceVariant);
    return Container(
      constraints: const BoxConstraints(minHeight: 64),
      padding: const EdgeInsets.symmetric(
        horizontal: TashilSpacing.md,
        vertical: TashilSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(TashilRadius.medium),
        border: Border.all(color: done || now ? bg : cs.outlineVariant),
      ),
      child: Row(
        spacing: TashilSpacing.sm,
        children: [
          Icon(
            done
                ? Icons.check_circle_rounded
                : now
                    ? Icons.redeem_rounded
                    : Icons.schedule_rounded,
            color: fg,
          ),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(strings.chanceNumber(i + 1), style: tt.labelMedium?.copyWith(color: fg)),
                Text(
                  done
                      ? won[i]
                      : now
                          ? strings.chancePlayNow
                          : strings.chanceLater,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: tt.titleSmall?.copyWith(color: fg, fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
