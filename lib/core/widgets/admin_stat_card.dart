import 'package:flutter/material.dart';

/// One number of the admin side: icon and title, the number, a line under it.
///
/// Put it in a grid with [heightOf] as the row height. [compact] is the phone
/// layout: two cards a row, so the title and the line under may wrap.
class AdminStatCard extends StatelessWidget {
  const AdminStatCard({
    super.key,
    required this.icon,
    required this.title,
    required this.value,
    this.subtitle,
    this.badge,
    this.compact = false,
  });

  final IconData icon;
  final String title;
  final String value;
  final String? subtitle;

  /// A short note, such as the accepted share, in front of [subtitle].
  final String? badge;
  final bool compact;

  /// The height a grid of these cards needs, following the text size the
  /// person set on the device.
  static double heightOf(BuildContext context, {bool compact = false}) {
    final text = Theme.of(context).textTheme;
    final scaler = MediaQuery.textScalerOf(context);
    double line(TextStyle? style) =>
        scaler.scale(style!.fontSize!) * (style.height ?? 1.5);
    final lines = compact ? 2 : 1;
    return line(text.titleSmall) * lines +
        line(text.headlineMedium) +
        line(text.bodySmall) * lines +
        40;
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final under = [badge, subtitle].nonNulls.where((t) => t.isNotEmpty);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, size: 20, color: scheme.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    maxLines: compact ? 2 : 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.titleSmall,
                  ),
                ),
              ],
            ),
            const Spacer(),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: Text(value, maxLines: 1, style: text.headlineMedium),
            ),
            if (under.isNotEmpty)
              Text(
                under.join(' · '),
                maxLines: compact ? 2 : 1,
                overflow: TextOverflow.ellipsis,
                style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
              ),
          ],
        ),
      ),
    );
  }
}
