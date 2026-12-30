import 'package:intl/intl.dart' show NumberFormat;
import 'package:material_ui/material_ui.dart';

import '../../../../core/design/bidi.dart';
import '../../../../core/design/tokens.dart';
import '../../../../core/design/widgets/loading_indicator.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../client_portal/presentation/widgets/rep_message.dart';
import '../../domain/company_phone_data.dart';

String phoneNumber(num n) => Bidi.ltr(NumberFormat('#,##0.##', 'en').format(n));

/// One number of a page. [money] gets the currency.
typedef PhoneFigure = ({String label, num value, bool money});

/// What the pages need to write their texts.
class PhoneText {
  const PhoneText(this.strings, this.currency);

  final AppStrings strings;
  final String currency;

  String money(num n) => '${phoneNumber(n)} $currency';
  String figure(PhoneFigure f) => f.money ? money(f.value) : phoneNumber(f.value);
}

/// Whether two cards or buttons fit next to each other in [width].
bool phoneFitsTwo(BuildContext context, double width) => width / MediaQuery.textScalerOf(context).scale(1) >= 280;

/// Two cards in a row; one under the other when the text does not fit.
class PhoneFigureCards extends StatelessWidget {
  const PhoneFigureCards({super.key, required this.figures, required this.text});

  /// A null value shows «…»: it is not known yet.
  final List<({String label, String? value})> figures;
  final PhoneText text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return LayoutBuilder(
      builder: (context, box) {
        final inRow = phoneFitsTwo(context, box.maxWidth) ? 2 : 1;
        final width = (box.maxWidth - TashilSpacing.sm * (inRow - 1)) / inRow;
        return Wrap(
          spacing: TashilSpacing.sm,
          runSpacing: TashilSpacing.sm,
          children: [
            for (final (i, f) in figures.indexed)
              SizedBox(
                // The last one of an odd number fills its row.
                width: i == figures.length - 1 && i.isEven ? box.maxWidth : width,
                child: Card.filled(
                  margin: EdgeInsets.zero,
                  child: Padding(
                    padding: const EdgeInsets.all(TashilSpacing.lg),
                    child: MergeSemantics(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            f.label,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              f.value ?? '…',
                              style: theme.textTheme.headlineSmall?.copyWith(
                                color: theme.colorScheme.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// A titled card with rows.
class PhoneSection extends StatelessWidget {
  const PhoneSection({super.key, required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Card.filled(
        margin: const EdgeInsetsDirectional.only(top: TashilSpacing.md),
        child: Padding(
          padding: const EdgeInsets.all(TashilSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(title, style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: TashilSpacing.sm),
              ...children,
            ],
          ),
        ),
      );
}

/// A name with its numbers under it and one number at the end.
class PhoneRow extends StatelessWidget {
  const PhoneRow({super.key, required this.name, required this.value, this.under, this.share});

  final String name;
  final String value;
  final String? under;

  /// 0 to 1, drawn as a bar.
  final double? share;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: TashilSpacing.sm),
      child: MergeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: TashilSpacing.xs,
          children: [
            Row(
              spacing: TashilSpacing.md,
              children: [
                Expanded(child: Text(name, style: theme.textTheme.bodyLarge)),
                Text(
                  value,
                  style: theme.textTheme.titleMedium?.copyWith(color: theme.colorScheme.primary),
                ),
              ],
            ),
            if (under case final under?)
              Text(
                under,
                style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
            if (share case final share?) LinearProgressIndicator(value: share.clamp(0, 1).toDouble()),
          ],
        ),
      ),
    );
  }
}

/// Instead of the numbers of a campaign that cannot be shown.
class PhoneNumbersMissing extends StatelessWidget {
  const PhoneNumbersMissing({
    super.key,
    required this.state,
    required this.strings,
    required this.onLoad,
    required this.onRetry,
    this.loadKey,
  });

  final CampaignNumbers state;
  final AppStrings strings;
  final VoidCallback onLoad;
  final VoidCallback onRetry;
  final Key? loadKey;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: TashilSpacing.lg),
        child: switch (state) {
          CampaignNumbers.needsReceipts => Column(
              spacing: TashilSpacing.md,
              children: [
                RepMessage(strings.phoneNeedsReceipts, isError: false),
                FilledButton.tonal(key: loadKey, onPressed: onLoad, child: Text(strings.phoneLoad)),
              ],
            ),
          CampaignNumbers.failed => Column(
              spacing: TashilSpacing.md,
              children: [
                RepMessage(strings.phoneFailed),
                FilledButton.tonal(onPressed: onRetry, child: Text(strings.repSignInRetry)),
              ],
            ),
          _ => Center(child: LoadingIndicator(semanticsLabel: strings.loading)),
        },
      );
}

/// Picks one of [options] from a sheet; a long list can be searched. The
/// result is null when the sheet was closed.
Future<({T value})?> showPhonePicker<T>(
  BuildContext context, {
  required String title,
  required String searchHint,
  required String nothingFound,
  required T selected,
  required List<({T value, String name, String? under, bool Function(String query) matches})> options,
}) =>
    showModalBottomSheet<({T value})>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (_) => _PickerSheet<T>(
        title: title,
        searchHint: searchHint,
        nothingFound: nothingFound,
        selected: selected,
        options: options,
      ),
    );

class _PickerSheet<T> extends StatefulWidget {
  const _PickerSheet({
    required this.title,
    required this.searchHint,
    required this.nothingFound,
    required this.selected,
    required this.options,
  });

  final String title;
  final String searchHint;
  final String nothingFound;
  final T selected;
  final List<({T value, String name, String? under, bool Function(String query) matches})> options;

  @override
  State<_PickerSheet<T>> createState() => _PickerSheetState<T>();
}

class _PickerSheetState<T> extends State<_PickerSheet<T>> {
  static const _searchFrom = 9;
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final shown = [
      for (final o in widget.options)
        if (_query.trim().isEmpty || o.matches(_query)) o,
    ];
    final long = widget.options.length >= _searchFrom;
    const side = EdgeInsets.symmetric(horizontal: TashilSpacing.xl);
    final list = ListView.builder(
      shrinkWrap: !long,
      itemCount: shown.length,
      itemBuilder: (_, i) {
        final o = shown[i];
        final selected = o.value == widget.selected;
        return ListTile(
          contentPadding: side,
          title: Text(o.name),
          subtitle: o.under == null ? null : Text(o.under!),
          selected: selected,
          selectedTileColor: cs.secondaryContainer,
          trailing: selected ? const Icon(Icons.check_rounded) : null,
          onTap: () => Navigator.pop(context, (value: o.value)),
        );
      },
    );
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.7),
        child: Column(
          mainAxisSize: long ? MainAxisSize.max : MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(padding: side, child: Text(widget.title, style: Theme.of(context).textTheme.titleLarge)),
            const SizedBox(height: TashilSpacing.md),
            if (long) ...[
              Padding(
                padding: side,
                child: TextField(
                  key: const ValueKey('phone_picker_search'),
                  onChanged: (v) => setState(() => _query = v),
                  decoration: InputDecoration(
                    hintText: widget.searchHint,
                    prefixIcon: const Icon(Icons.search_rounded),
                  ),
                ),
              ),
              const SizedBox(height: TashilSpacing.sm),
            ],
            Flexible(
              fit: long ? FlexFit.tight : FlexFit.loose,
              child: shown.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.all(TashilSpacing.xl),
                      child: Text(widget.nothingFound, textAlign: TextAlign.center),
                    )
                  : list,
            ),
            const SizedBox(height: TashilSpacing.lg),
          ],
        ),
      ),
    );
  }
}
