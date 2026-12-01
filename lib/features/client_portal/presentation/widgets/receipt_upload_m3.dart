// TAG-105: the delegate (مندوب) upload page, rebuilt from the M3 kit
// (lib/core/design, TAG-104). Only the look lives here; every value and
// callback comes from ClientReceiptUploadScreen, which keeps all the logic
// (analysis, save, errors).
//
// The kit is built on `package:material_ui`, whose Theme, TextField, Tooltip
// and MaterialLocalizations are their own classes, separate from the app's
// `package:flutter/material.dart`. So this file imports only material_ui + the
// kit, and [ReceiptKitScope] gives the kit widgets their theme and a Material
// to draw on. Catalog ids (docs/m3-catalog.md) are named next to each part.
import 'dart:async';

import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart' show ImageSource;
import 'package:material_ui/material_ui.dart';

import '../../../../core/design/app_localizations.dart';
import '../../../../core/design/app_theme.dart';
import '../../../../core/design/bidi.dart';
import '../../../../core/design/layout.dart';
import '../../../../core/design/money.dart';
import '../../../../core/design/tokens.dart';
import '../../../../core/design/widgets/loading_indicator.dart';
import '../../../../core/design/widgets/pos_widgets.dart';
import '../../../../core/design/widgets/sheets.dart';
import '../../../../core/design/widgets/summary_card.dart';
import '../../../../core/design/widgets/text_fields.dart';
import '../../../../core/services/e2e_semantics.dart';

/// Keys the widget tests and the Patrol journey find the fields and the
/// scan button by (with [E2eIds] for Maestro).
abstract final class ReceiptUploadKeys {
  static const customerName = ValueKey<String>(E2eIds.promoterCustomerName);
  static const customerPhone = ValueKey<String>(E2eIds.promoterCustomerPhone);
  static const auditReceipt = ValueKey<String>(E2eIds.promoterAuditReceipt);
  static const campaignSelect = ValueKey<String>('promoter-campaign-select');
}

/// Gives kit widgets the kit theme (F-01/F-05, light or dark like the app),
/// a material_ui [Material] (ink, text style) and the bundled Cairo font.
class ReceiptKitScope extends StatefulWidget {
  const ReceiptKitScope({
    super.key,
    required this.brightness,
    required this.child,
    this.innerKey,
  });

  /// The app's brightness (flutter/material `Theme.of(context).brightness`).
  final Brightness brightness;
  final Widget child;

  /// Put on the widget right under the kit theme. Its `currentContext` is
  /// the context to open kit sheets from (the sheet captures the theme).
  final GlobalKey? innerKey;

  static final ThemeData _light = TashilTheme.light();
  static final ThemeData _dark = TashilTheme.dark();

  static ThemeData themeFor(Brightness b) =>
      b == Brightness.dark ? _dark : _light;

  /// The page background (`surface` of the kit scheme).
  static Color surfaceFor(Brightness b) => themeFor(b).colorScheme.surface;

  static Future<void>? _cairo;

  /// Cairo ships in the bundle (assets/fonts/cairo, TAG-104) but only the
  /// playground registers it; register it once here so the kit type scale
  /// draws in Cairo, offline included. A failure keeps the fallback font.
  static Future<void> ensureCairo() => _cairo ??= () async {
    try {
      await (FontLoader(TashilTheme.fontFamily)
            ..addFont(rootBundle.load('assets/fonts/cairo/Cairo-Variable.ttf')))
          .load();
    } catch (_) {}
  }();

  @override
  State<ReceiptKitScope> createState() => _ReceiptKitScopeState();
}

class _ReceiptKitScopeState extends State<ReceiptKitScope> {
  @override
  void initState() {
    super.initState();
    unawaited(ReceiptKitScope.ensureCairo());
  }

  @override
  Widget build(BuildContext context) {
    Widget scoped = Theme(
      data: ReceiptKitScope.themeFor(widget.brightness),
      child: Material(
        key: widget.innerKey,
        type: MaterialType.transparency,
        child: widget.child,
      ),
    );
    // main.dart registers the kit's (material_ui) localizations for the
    // whole app, routes and sheets included. A host without them (a test,
    // another entry point) still gets them for this subtree.
    final hasKitL10n =
        Localizations.of<MaterialLocalizations>(
          context,
          MaterialLocalizations,
        ) !=
        null;
    if (!hasKitL10n) {
      scoped = Localizations.override(
        context: context,
        delegates: TashilLocale.delegates,
        child: scoped,
      );
    }
    return scoped;
  }
}

/// C-31 loading indicator while the campaign loads.
class ReceiptUploadLoadingView extends StatelessWidget {
  const ReceiptUploadLoadingView({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ColoredBox(
      color: theme.colorScheme.surface,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: TashilSpacing.lg,
          children: [
            const DelayedLoadingIndicator(),
            Text(
              message,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// C-02 tonal icon button for the header actions (brief, gift balance,
/// invoices log): a 48dp target (F-19) and a plain tooltip. The E2E id stays
/// on the same Semantics node as before.
class PromoterHeaderAction extends StatelessWidget {
  const PromoterHeaderAction({
    super.key,
    required this.brightness,
    required this.semanticsId,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final Brightness brightness;
  final String semanticsId;
  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => ReceiptKitScope(
    brightness: brightness,
    child: Semantics(
      identifier: semanticsId,
      container: true,
      child: IconButton.filledTonal(
        // Patrol finds the action by this key (flutter_test's byTooltip only
        // sees flutter/material tooltips, not the kit's).
        key: ValueKey<String>(semanticsId),
        tooltip: tooltip,
        icon: Icon(icon),
        onPressed: onPressed,
      ),
    ),
  );
}

/// One campaign in the C-10 select menu.
class ReceiptCampaignOption {
  const ReceiptCampaignOption({
    required this.id,
    required this.label,
    required this.icon,
    this.highlighted = false,
  });

  final String id;
  final String label;
  final IconData icon;

  /// The "check all offers" entry, drawn in `primary`.
  final bool highlighted;
}

/// The banner's minimum spend, with Western digits and two decimals in every
/// language (F-20): `150.00 ج.م`. [gate] is the value the screen already
/// gets from `campaignMinSpendGate`; nothing is recomputed here.
String receiptMinSpendText(double gate, String currency) =>
    '${Bidi.ltr(Money.amount((gate * 100).round()))} $currency';

/// Everything the page shows, as plain values and callbacks from the screen.
class ReceiptUploadFormData {
  const ReceiptUploadFormData({
    required this.isArabic,
    required this.title,
    required this.message,
    required this.logoUrl,
    required this.minSpendLabel,
    required this.minSpendValue,
    required this.campaignSelectLabel,
    required this.campaignCountLabel,
    required this.campaignOptions,
    required this.selectedCampaignId,
    required this.onCampaignSelected,
    required this.nameController,
    required this.phoneController,
    required this.phoneFormatters,
    required this.nameLabel,
    required this.phoneLabel,
    required this.phoneHelper,
    required this.clearNameTooltip,
    required this.clearPhoneTooltip,
    required this.onFieldChanged,
    required this.uploadTitle,
    required this.cameraLabel,
    required this.galleryLabel,
    required this.longReceiptTip,
    required this.onCamera,
    required this.onGallery,
    required this.onSyntheticReceipt,
    required this.partsCount,
    required this.selectedPart,
    required this.partLabel,
    required this.partOfLabel,
    required this.imageBuilder,
    required this.deletePartTooltip,
    required this.onDeletePart,
    required this.retakeLabel,
    required this.onRetake,
    required this.onSelectPart,
    required this.maxParts,
    required this.addPartLabel,
    required this.onAddPart,
    required this.clearAllLabel,
    required this.onClearAll,
    required this.scanner,
    required this.auditLabel,
    required this.isAuditing,
    required this.onAudit,
    required this.termsTitle,
    required this.terms,
  });

  final bool isArabic;

  // P-07 campaign summary.
  final String title;
  final String message;
  final String logoUrl;
  final String minSpendLabel;

  /// Null when the campaign has no minimum.
  final String? minSpendValue;

  // C-10 campaign select (shown with two or more options).
  final String campaignSelectLabel;
  final String campaignCountLabel;
  final List<ReceiptCampaignOption> campaignOptions;
  final String? selectedCampaignId;
  final ValueChanged<String?> onCampaignSelected;

  // C-08 customer fields: name first, phone second.
  final TextEditingController nameController;
  final TextEditingController phoneController;
  final List<TextInputFormatter> phoneFormatters;
  final String nameLabel;
  final String phoneLabel;
  final String phoneHelper;
  final String clearNameTooltip;
  final String clearPhoneTooltip;
  final VoidCallback onFieldChanged;

  // P-06 empty upload.
  final String uploadTitle;
  final String cameraLabel;
  final String galleryLabel;
  final String longReceiptTip;
  final VoidCallback onCamera;
  final VoidCallback onGallery;

  /// Emulator builds only (SyntheticReceiptFixture): the synthetic receipt
  /// button. Null hides it.
  final VoidCallback? onSyntheticReceipt;

  // Preview and parts.
  final int partsCount;
  final int selectedPart;
  final String Function(int part) partLabel;
  final String partOfLabel;
  final Widget Function(int index, {required bool compact}) imageBuilder;
  final String deletePartTooltip;
  final VoidCallback onDeletePart;
  final String retakeLabel;
  final VoidCallback onRetake;
  final ValueChanged<int> onSelectPart;
  final int maxParts;
  final String addPartLabel;
  final VoidCallback onAddPart;
  final String clearAllLabel;
  final VoidCallback onClearAll;

  // Scan.
  final Widget? scanner;
  final String auditLabel;
  final bool isAuditing;
  final VoidCallback onAudit;

  // C-22 terms.
  final String termsTitle;
  final String terms;
}

/// The page body: C-22 card at F-14 reading width with F-11 spacing.
class ReceiptUploadForm extends StatelessWidget {
  const ReceiptUploadForm({super.key, required this.data});

  final ReceiptUploadFormData data;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final breakpoint = TashilBreakpoint.fromWidth(width);
    final compact = breakpoint == TashilBreakpoint.compact;
    final margin = breakpoint.margin;
    final maxWidth = ReadingWidth.maxWidthFor(context);
    final d = data;

    return SingleChildScrollView(
      padding: EdgeInsetsDirectional.fromSTEB(
        margin,
        compact ? TashilSpacing.lg : TashilSpacing.xl,
        margin,
        TashilSpacing.xxl,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: EdgeInsets.all(
                compact ? TashilSpacing.lg : TashilSpacing.xl,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: TashilSpacing.lg,
                children: [
                  _CampaignSummary(data: d),
                  if (d.campaignOptions.length > 1) _CampaignSelect(data: d),
                  _CustomerFields(data: d),
                  if (d.partsCount == 0)
                    _EmptyUpload(data: d)
                  else ...[
                    _Preview(data: d),
                    if (d.partsCount > 1) _PartThumbnails(data: d),
                    _PartActions(data: d),
                    ?d.scanner,
                    _AuditButton(data: d),
                  ],
                  if (d.terms.isNotEmpty) _Terms(data: d),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// P-07 summary card: logo (or icon), title, message, and the minimum
/// spend as the prominent value.
class _CampaignSummary extends StatelessWidget {
  const _CampaignSummary({required this.data});

  final ReceiptUploadFormData data;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final logo = data.logoUrl.isEmpty
        ? null
        : CircleAvatar(
            radius: TashilSpacing.xl,
            backgroundColor: cs.surfaceContainerLowest,
            child: ClipOval(
              child: Image.network(
                data.logoUrl,
                fit: BoxFit.contain,
                width: TashilSpacing.xl * 2,
                height: TashilSpacing.xl * 2,
                errorBuilder: (_, _, _) =>
                    Icon(Icons.business_rounded, color: cs.primary),
              ),
            ),
          );
    return SummaryCard(
      key: const ValueKey('promoter-campaign-summary'),
      margin: EdgeInsets.zero,
      icon: Icons.local_offer_rounded,
      leading: logo,
      title: data.title,
      subtitle: data.message,
      trailingValue: data.minSpendValue,
      trailingCaption: data.minSpendValue == null ? null : data.minSpendLabel,
    );
  }
}

/// C-10 select menu (`DropdownMenu`), when the company runs several
/// campaigns. Its text field is read-only and the customer fields are found
/// by key, so the extra field does not move any selector.
class _CampaignSelect extends StatelessWidget {
  const _CampaignSelect({required this.data});

  final ReceiptUploadFormData data;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return DropdownMenu<String>(
      // Rebuilt when the screen changes the selection.
      key: ValueKey(
        '${ReceiptUploadKeys.campaignSelect.value}-'
        '${data.selectedCampaignId}',
      ),
      initialSelection: data.selectedCampaignId,
      expandedInsets: EdgeInsets.zero,
      requestFocusOnTap: false,
      label: Text(data.campaignSelectLabel),
      helperText: data.campaignCountLabel,
      leadingIcon: const Icon(Icons.layers_rounded),
      onSelected: data.onCampaignSelected,
      dropdownMenuEntries: [
        for (final o in data.campaignOptions)
          DropdownMenuEntry<String>(
            value: o.id,
            label: o.label,
            leadingIcon: Icon(o.icon, color: o.highlighted ? cs.primary : null),
            style: o.highlighted
                ? MenuItemButton.styleFrom(foregroundColor: cs.primary)
                : null,
          ),
      ],
    );
  }
}

/// C-08 text fields in a FormColumn: name, then phone. Same anatomy as
/// `TashilTextField` (label, leading icon, supporting text, clear button only
/// while there is text) on the official outlined TextField; built here
/// because the kit field has no `inputFormatters` / `textInputAction` yet,
/// and the phone must keep its digits-only formatter.
class _CustomerFields extends StatelessWidget {
  const _CustomerFields({required this.data});

  final ReceiptUploadFormData data;

  Widget? _clear(TextEditingController c, String tooltip) => c.text.isEmpty
      ? null
      : IconButton(
          tooltip: tooltip,
          icon: const Icon(Icons.clear_rounded),
          onPressed: () {
            c.clear();
            data.onFieldChanged();
          },
        );

  @override
  Widget build(BuildContext context) {
    final d = data;
    return FormColumn(
      maxWidth: double.infinity,
      children: [
        Semantics(
          identifier: E2eIds.promoterCustomerName,
          child: TextField(
            key: ReceiptUploadKeys.customerName,
            controller: d.nameController,
            textInputAction: TextInputAction.next,
            onChanged: (_) => d.onFieldChanged(),
            decoration: InputDecoration(
              labelText: d.nameLabel,
              prefixIcon: const Icon(Icons.person_outline_rounded),
              suffixIcon: _clear(d.nameController, d.clearNameTooltip),
            ),
          ),
        ),
        Semantics(
          identifier: E2eIds.promoterCustomerPhone,
          child: TextField(
            key: ReceiptUploadKeys.customerPhone,
            controller: d.phoneController,
            keyboardType: TextInputType.phone,
            textInputAction: TextInputAction.done,
            inputFormatters: d.phoneFormatters,
            onChanged: (_) => d.onFieldChanged(),
            decoration: InputDecoration(
              labelText: d.phoneLabel,
              helperText: d.phoneHelper,
              helperMaxLines: 2,
              prefixIcon: const Icon(Icons.phone_outlined),
              suffixIcon: _clear(d.phoneController, d.clearPhoneTooltip),
            ),
          ),
        ),
      ],
    );
  }
}

/// P-06 empty state with C-01 buttons: filled for the camera, tonal for the
/// gallery; the long receipt tip is supporting text.
class _EmptyUpload extends StatelessWidget {
  const _EmptyUpload({required this.data});

  final ReceiptUploadFormData data;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final d = data;
    return Card.outlined(
      margin: EdgeInsets.zero,
      child: EmptyState(
        icon: Icons.receipt_long_rounded,
        title: d.uploadTitle,
        action: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: TashilSpacing.md,
          children: [
            FilledButton.icon(
              onPressed: d.onCamera,
              icon: const Icon(Icons.camera_alt_rounded),
              label: Text(d.cameraLabel, textAlign: TextAlign.center),
            ),
            FilledButton.tonalIcon(
              onPressed: d.onGallery,
              icon: const Icon(Icons.photo_library_rounded),
              label: Text(d.galleryLabel, textAlign: TextAlign.center),
            ),
            if (d.onSyntheticReceipt != null)
              Semantics(
                identifier: E2eIds.useSyntheticReceipt,
                child: OutlinedButton.icon(
                  onPressed: d.onSyntheticReceipt,
                  icon: const Icon(Icons.science_rounded),
                  label: const Text('فاتورة تجريبية (emulator)'),
                ),
              ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: TashilSpacing.sm,
              children: [
                Icon(
                  Icons.lightbulb_outline_rounded,
                  size: 18,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                Expanded(
                  child: Text(
                    d.longReceiptTip,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// The selected part: C-25 badge for "part n of m", C-02 delete, C-01 tonal
/// retake.
class _Preview extends StatelessWidget {
  const _Preview({required this.data});

  final ReceiptUploadFormData data;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final compact = TashilBreakpoint.of(context) == TashilBreakpoint.compact;
    final d = data;
    return Card.outlined(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: SizedBox(
        height: compact ? 300 : 360,
        child: Stack(
          children: [
            Positioned.fill(
              child: d.imageBuilder(d.selectedPart, compact: false),
            ),
            PositionedDirectional(
              top: TashilSpacing.sm,
              start: TashilSpacing.sm,
              end: TashilSpacing.sm,
              child: Row(
                children: [
                  Badge(
                    backgroundColor: cs.tertiary,
                    textColor: cs.onTertiary,
                    padding: const EdgeInsets.symmetric(
                      horizontal: TashilSpacing.sm,
                    ),
                    largeSize: TashilSpacing.xl,
                    label: Text(d.partOfLabel),
                  ),
                  const Spacer(),
                  IconButton.filled(
                    tooltip: d.deletePartTooltip,
                    style: IconButton.styleFrom(
                      backgroundColor: cs.error,
                      foregroundColor: cs.onError,
                    ),
                    icon: const Icon(Icons.close_rounded),
                    onPressed: d.onDeletePart,
                  ),
                ],
              ),
            ),
            PositionedDirectional(
              bottom: TashilSpacing.sm,
              start: TashilSpacing.sm,
              end: TashilSpacing.sm,
              child: Center(
                child: FilledButton.tonalIcon(
                  onPressed: d.onRetake,
                  icon: const Icon(Icons.cached_rounded),
                  label: Text(d.retakeLabel),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Part thumbnails as selectable cards with the same tokens as C-11 filter
/// chips: `secondaryContainer` + a `primary` outline when selected, a
/// badge with the part name, and a 48dp+ target.
class _PartThumbnails extends StatelessWidget {
  const _PartThumbnails({required this.data});

  final ReceiptUploadFormData data;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final d = data;
    return SizedBox(
      height: 80,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: d.partsCount,
        separatorBuilder: (_, _) => const SizedBox(width: TashilSpacing.sm),
        itemBuilder: (context, i) {
          final selected = i == d.selectedPart;
          return Semantics(
            key: ValueKey<String>('receipt-part-$i'),
            selected: selected,
            button: true,
            label: d.partLabel(i + 1),
            child: Card.outlined(
              margin: EdgeInsets.zero,
              clipBehavior: Clip.antiAlias,
              color: selected ? cs.secondaryContainer : null,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(TashilRadius.small),
                side: BorderSide(
                  color: selected ? cs.primary : cs.outlineVariant,
                  width: selected ? 2 : 1,
                ),
              ),
              child: InkWell(
                onTap: () => d.onSelectPart(i),
                child: SizedBox(
                  width: 64,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      d.imageBuilder(i, compact: true),
                      PositionedDirectional(
                        bottom: TashilSpacing.xs,
                        start: TashilSpacing.xs,
                        child: Badge(
                          backgroundColor: selected
                              ? cs.primary
                              : cs.secondaryContainer,
                          textColor: selected
                              ? cs.onPrimary
                              : cs.onSecondaryContainer,
                          label: Text(d.partLabel(i + 1)),
                        ),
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
}

/// C-01: tonal "add part", text "clear all" (error colour, destructive).
class _PartActions extends StatelessWidget {
  const _PartActions({required this.data});

  final ReceiptUploadFormData data;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final d = data;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: TashilSpacing.xs,
      children: [
        if (d.partsCount < d.maxParts)
          FilledButton.tonalIcon(
            onPressed: d.onAddPart,
            icon: const Icon(Icons.add_a_photo_rounded),
            label: Text(
              d.addPartLabel,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        Center(
          child: TextButton.icon(
            onPressed: d.onClearAll,
            style: TextButton.styleFrom(foregroundColor: cs.error),
            icon: const Icon(Icons.delete_sweep_rounded),
            label: Text(d.clearAllLabel),
          ),
        ),
      ],
    );
  }
}

/// C-01 filled button at the POS height (F-19, 56dp). While the scan runs
/// it is disabled and shows a small C-32 circular indicator.
class _AuditButton extends StatelessWidget {
  const _AuditButton({required this.data});

  final ReceiptUploadFormData data;

  @override
  Widget build(BuildContext context) {
    final d = data;
    return Semantics(
      identifier: E2eIds.promoterAuditReceipt,
      container: true,
      child: SizedBox(
        height: TashilSizes.posButtonHeight,
        child: FilledButton.icon(
          key: ReceiptUploadKeys.auditReceipt,
          onPressed: d.isAuditing ? null : d.onAudit,
          icon: d.isAuditing
              ? const SizedBox.square(
                  dimension: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.auto_awesome_rounded),
          label: Text(d.auditLabel, maxLines: 2, textAlign: TextAlign.center),
        ),
      ),
    );
  }
}

/// C-22 outlined card with the participation terms.
class _Terms extends StatelessWidget {
  const _Terms({required this.data});

  final ReceiptUploadFormData data;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card.outlined(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(TashilSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: TashilSpacing.sm,
          children: [
            Row(
              spacing: TashilSpacing.sm,
              children: [
                Icon(Icons.gavel_rounded, color: theme.colorScheme.primary),
                Expanded(
                  child: Text(
                    '${data.termsTitle}:',
                    style: theme.textTheme.titleSmall,
                  ),
                ),
              ],
            ),
            Text(
              data.terms,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// C-28 modal bottom sheet (`showActionSheet`): camera or gallery. Returns
/// the chosen source, or null when dismissed. Open it from a context under
/// [ReceiptKitScope] so the sheet gets the kit theme.
Future<ImageSource?> showReceiptSourceSheet({
  required BuildContext context,
  required String title,
  required String cameraLabel,
  required String galleryLabel,
}) => showActionSheet<ImageSource>(
  context: context,
  title: title,
  groups: [
    [
      SheetAction(
        label: cameraLabel,
        value: ImageSource.camera,
        icon: Icons.camera_alt_rounded,
      ),
      SheetAction(
        label: galleryLabel,
        value: ImageSource.gallery,
        icon: Icons.photo_library_rounded,
      ),
    ],
  ],
);
