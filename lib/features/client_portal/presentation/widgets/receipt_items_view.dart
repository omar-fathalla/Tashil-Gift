import 'package:material_ui/material_ui.dart';

import '../../../../core/design/bidi.dart';
import '../../../../core/design/tokens.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../core/localization/rep_label.dart';
import '../../domain/receipt_items.dart';

/// TAG-382: the opened part of a receipt card in the rep app: the campaign's
/// items, small enough to see the next receipt under it.
class ReceiptItemsView extends StatelessWidget {
  const ReceiptItemsView({
    super.key,
    required this.source,
    required this.strings,
    required this.onCopyNumber,
    this.onPhoto,
  });

  /// Up to this many are all shown; a longer list starts with one less.
  static const int shortList = 6;

  final ReceiptItems source;
  final AppStrings strings;
  final VoidCallback onCopyNumber;

  /// Null when this phone has no photo of the receipt.
  final VoidCallback? onPhoto;

  static String _money(num v) => v.toStringAsFixed(v == v.roundToDouble() ? 0 : 2);

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: source,
        builder: (context, _) {
          final items = source.items;
          final shown = items == null || source.status != ReceiptItemsStatus.ready
              ? const <ReceiptItem>[]
              : source.showsAll || items.length <= shortList
                  ? items
                  : items.sublist(0, shortList - 1);
          final hidden = shown.isEmpty ? 0 : items!.length - shown.length;
          return Padding(
            padding: const EdgeInsets.fromLTRB(TashilSpacing.lg, TashilSpacing.md, TashilSpacing.lg, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Divider(height: 1),
                const SizedBox(height: TashilSpacing.sm),
                switch (source.status) {
                  ReceiptItemsStatus.loading => const Padding(
                      padding: EdgeInsets.symmetric(vertical: TashilSpacing.sm),
                      child: Center(child: SizedBox.square(dimension: 24, child: CircularProgressIndicator())),
                    ),
                  ReceiptItemsStatus.failed => Row(
                      children: [
                        Expanded(child: _note(context, strings.repItemsFailed)),
                        TextButton(
                          onPressed: source.retry,
                          child: Text(RepLabel.retry.or(context, strings.repItemsRetry)),
                        ),
                      ],
                    ),
                  ReceiptItemsStatus.ready when items == null => _note(context, strings.repItemsNotSaved),
                  ReceiptItemsStatus.ready when items!.isEmpty => _note(context, strings.repItemsNone),
                  ReceiptItemsStatus.ready => _heading(context, items!.length),
                },
                for (final item in shown) _line(context, item),
                // Wraps on a narrow phone or with large text.
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  children: [
                    if (hidden > 0)
                      TextButton.icon(
                        onPressed: source.showAll,
                        icon: const Icon(Icons.expand_more_rounded),
                        label: Text(strings.repItemsRest(hidden)),
                      ),
                    if (onPhoto != null)
                      TextButton.icon(
                        onPressed: onPhoto,
                        icon: const Icon(Icons.zoom_in_rounded),
                        label: Text(RepLabel.photo.or(context, strings.receiptZoomImage)),
                      ),
                    TextButton.icon(
                      onPressed: onCopyNumber,
                      icon: const Icon(Icons.copy_rounded),
                      label: Text(strings.repLogCopyNumber),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      );

  Widget _note(BuildContext context, String text) => Padding(
        padding: const EdgeInsets.symmetric(vertical: TashilSpacing.sm),
        child: Text(
          text,
          style: Theme.of(context)
              .textTheme
              .bodyMedium
              ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
        ),
      );

  Widget _heading(BuildContext context, int count) {
    final theme = Theme.of(context);
    final style = theme.textTheme.labelMedium?.copyWith(color: theme.colorScheme.primary);
    return Row(
      children: [
        Expanded(child: Text(strings.repItemsCount(count), style: style)),
        Text(strings.repItemsTotal, style: style),
      ],
    );
  }

  Widget _line(BuildContext context, ReceiptItem item) {
    final theme = Theme.of(context);
    final small = theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    final price = item.price, total = item.total;
    final priced = price != null && total != null;
    final quantity = _money(item.quantity);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: TashilSpacing.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.name.isEmpty ? strings.repLogProduct : Bidi.auto(item.name),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium,
                ),
                Text(item.barcode.isEmpty ? strings.repItemsNoBarcode : Bidi.ltr(item.barcode), style: small),
              ],
            ),
          ),
          const SizedBox(width: TashilSpacing.md),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                priced ? _money(total) : strings.repItemsNoPrice,
                style: priced ? theme.textTheme.titleSmall : small,
              ),
              Text(
                priced ? Bidi.ltr('$quantity × ${_money(price)}') : strings.repItemsQuantity(quantity),
                style: small,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
