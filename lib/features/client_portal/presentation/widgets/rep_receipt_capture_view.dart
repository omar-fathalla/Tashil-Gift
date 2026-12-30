import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/localization/rep_label.dart';
import '../../../../core/design/m3_scope.dart';
import '../../../../core/design/tokens.dart';
import '../../../../core/design/widgets/loading_indicator.dart';
import '../../../../core/design/widgets/summary_card.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../core/services/e2e_semantics.dart';
import '../../../../core/widgets/enter_motion.dart';
import '../../../../core/widgets/rep_app_scope.dart';
import 'rep_scan_card.dart';

/// One campaign in the picker (C-10 select menu).
class RepCampaignOption {
  const RepCampaignOption({
    required this.id,
    required this.label,
    this.isWheel = false,
    this.isAuto = false,
  });

  final String id;
  final String label;
  final bool isWheel;

  /// The "check every offer of the company" entry.
  final bool isAuto;
}

/// The rep's own branch line (TAG-198). [name] null: nothing chosen yet.
class RepBranchLine {
  const RepBranchLine({required this.onTap, this.name, this.detail});

  final String? name;

  /// Gifts left in the branch, or null where there is no single number.
  final String? detail;

  /// Gets a context inside the kit scope, for the sheet.
  final ValueChanged<BuildContext> onTap;
}

/// The delegate's receipt page body, built only from the M3 kit (TAG-105).
///
/// The screen keeps all the logic (picking, AI scan, saving); this widget only
/// lays out what it is given. Order and catalog IDs, top to bottom:
///
/// 1. Campaign card: C-22 filled card in the P-07 summary layout (logo,
///    headline, message, minimum spend as a label-over-value fact), then the
///    rep's own branch (TAG-198): C-01 outlined until chosen, then filled.
/// 2. Campaign picker: C-10 select menu (`DropdownMenu`), only with 2+ offers.
/// 3. Customer name and phone: C-08 text fields.
/// 4. No photo yet: C-22 outlined card with C-01 buttons (filled camera,
///    tonal gallery) at the POS height (F-19) and the long-receipt tip.
/// 5. Photo preview: part label (P-02 status label), remove (C-02), retake
///    (C-01 tonal).
/// 6. Parts strip: selectable thumbnails with the kit radius and colour roles.
/// 7. Add next part (C-01 tonal) and clear all (C-01 text, error role).
/// 8. Scan progress card (the screen's own widget) and the main C-01 filled
///    "scan" button at 56dp.
/// 9. Terms: C-22 outlined card.
class RepReceiptCaptureView extends StatelessWidget {
  const RepReceiptCaptureView({
    super.key,
    required this.strings,
    required this.title,
    required this.campaignName,
    required this.message,
    required this.logoUrl,
    required this.minSpendText,
    required this.actions,
    required this.campaigns,
    required this.selectedCampaignId,
    required this.onCampaignSelected,
    required this.nameController,
    required this.phoneController,
    required this.showWhatsappHint,
    required this.phoneFormatters,
    required this.onFieldsChanged,
    required this.partCount,
    required this.selectedPart,
    required this.partImageBuilder,
    required this.onCamera,
    required this.onGallery,
    required this.onSyntheticReceipt,
    required this.onRemovePart,
    required this.onRetake,
    required this.onSelectPart,
    required this.onAddPart,
    required this.onClearAll,
    required this.isScanning,
    required this.scanProgress,
    required this.scanLabel,
    required this.onScan,
    required this.terms,
    this.footer,
    this.previewNotice,
    this.inAppBrowserNotice,
    this.branchLine,
    this.fillScreen = false,
    this.offlineBanner,
    this.queueCard,
    this.phoneHint,
    this.consent,
    this.canScan = true,
  });

  final AppStrings strings;

  /// TAG-272, the rep app: the customer's yes, above the scan button, which
  /// stays closed until [canScan].
  final Widget? consent;
  final bool canScan;
  final String title;

  /// The campaign's name, on a small line under [title].
  final String campaignName;
  final String message;
  final String logoUrl;

  /// "150 ج.م", or null when the campaign has no minimum.
  final String? minSpendText;

  /// Brief, gift balance and invoices log (C-06 standard button group).
  /// They used to be 30dp icons in the app bar; at 48dp the three no longer
  /// fit next to the brand on a 360dp phone, so they sit under the campaign.
  final List<RepPageAction> actions;

  final List<RepCampaignOption> campaigns;
  final String? selectedCampaignId;
  final ValueChanged<String> onCampaignSelected;

  final TextEditingController nameController;
  final TextEditingController phoneController;

  /// TAG-259: false when the campaign's WhatsApp message is switched off.
  final bool showWhatsappHint;
  final List<TextInputFormatter> phoneFormatters;
  final VoidCallback onFieldsChanged;

  final int partCount;
  final int selectedPart;
  final Widget Function(int index, {required bool thumbnail}) partImageBuilder;
  final VoidCallback onCamera;
  final VoidCallback onGallery;
  final VoidCallback? onSyntheticReceipt;
  final ValueChanged<int> onRemovePart;

  /// Gets a context inside the kit scope, for the source sheet.
  final ValueChanged<BuildContext> onRetake;
  final ValueChanged<int> onSelectPart;

  /// Null when the receipt already has the maximum number of parts.
  final ValueChanged<BuildContext>? onAddPart;
  final VoidCallback onClearAll;

  final bool isScanning;
  final Widget? scanProgress;
  final String scanLabel;
  final VoidCallback onScan;

  final String terms;
  final Widget? footer;

  /// TAG-92: brand portal preview. When set, this notice shows above the
  /// receipt area, picking a photo is disabled and there is no scan button:
  /// receipts are uploaded from the promoter link only.
  final RepPreviewNotice? previewNotice;

  /// TAG-119: the link is open inside an app's browser (Facebook,
  /// Instagram...). A hint above the campaign card; the page keeps working.
  /// Never shown in the brand portal preview.
  final RepInAppBrowserNotice? inAppBrowserNotice;

  /// TAG-198: null hides the line (portal preview, branch list not known).
  final RepBranchLine? branchLine;

  /// TAG-278: the rep app's layout: the camera, then the photo, take all the
  /// height the phone has left. The web keeps the plain list.
  final bool fillScreen;

  /// TAG-271, the rep app: no internet, the kept receipts, and why the phone
  /// number is asked for now.
  final Widget? offlineBanner;
  final Widget? queueCard;
  final String? phoneHint;

  bool get _isPreview => previewNotice != null;

  bool get _isAr => strings.isAr;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    if (fillScreen) return _appPage(context);
    return Material(
      color: cs.surface,
      child: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                TashilSpacing.page,
                TashilSpacing.lg,
                TashilSpacing.page,
                TashilSpacing.xxl,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 640),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (inAppBrowserNotice != null && !_isPreview) ...[
                        _InAppBrowserCard(notice: inAppBrowserNotice!),
                        const SizedBox(height: TashilSpacing.lg),
                      ],
                      _CampaignCard(
                        title: title,
                        campaignName: campaignName,
                        message: message,
                        logoUrl: logoUrl,
                        minSpendLabel: strings.minSpendPrefix,
                        minSpendText: minSpendText,
                      ),
                      if (branchLine != null && !_isPreview) ...[
                        const SizedBox(height: TashilSpacing.md),
                        _branchButton(context, branchLine!),
                      ],
                      if (actions.isNotEmpty) ...[
                        const SizedBox(height: TashilSpacing.md),
                        _actionsGroup(),
                      ],
                      if (campaigns.length > 1) ...[
                        const SizedBox(height: TashilSpacing.lg),
                        _campaignPicker(context),
                      ],
                      const SizedBox(height: TashilSpacing.xl),
                      _customerFields(context),
                      const SizedBox(height: TashilSpacing.xl),
                      if (previewNotice != null) ...[
                        _PreviewNoticeCard(notice: previewNotice!),
                        const SizedBox(height: TashilSpacing.lg),
                      ],
                      if (partCount == 0)
                        _emptyReceipt(context)
                      else ...[
                        _preview(context),
                        if (partCount > 1) ...[
                          const SizedBox(height: TashilSpacing.md),
                          _partsStrip(context),
                        ],
                        const SizedBox(height: TashilSpacing.md),
                        if (onAddPart != null)
                          FilledButton.tonalIcon(
                            onPressed: () => onAddPart!(context),
                            icon: const Icon(Icons.add_a_photo_rounded),
                            label: Text(strings.addNextReceiptPartBtn),
                          ),
                        const SizedBox(height: TashilSpacing.xs),
                        Center(
                          child: TextButton.icon(
                            onPressed: onClearAll,
                            style: TextButton.styleFrom(
                              foregroundColor: cs.error,
                            ),
                            icon: const Icon(Icons.delete_sweep_rounded),
                            label: Text(strings.clearAllPartsBtn),
                          ),
                        ),
                        const SizedBox(height: TashilSpacing.lg),
                        if (scanProgress != null) ...[
                          scanProgress!,
                          const SizedBox(height: TashilSpacing.lg),
                        ],
                        if (!_isPreview) _scanButton(context),
                      ],
                      if (terms.isNotEmpty) ...[
                        const SizedBox(height: TashilSpacing.xl),
                        _TermsCard(
                          title: strings.participationTermsTitle,
                          terms: terms,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
          ?footer,
        ],
      ),
    );
  }

  Widget _appPage(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    Widget page(Widget child, {double top = 0, double bottom = 0}) => Align(
      alignment: Alignment.topCenter,
      heightFactor: 1,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: Padding(
          padding: EdgeInsets.fromLTRB(TashilSpacing.page, top, TashilSpacing.page, bottom),
          child: child,
        ),
      ),
    );
    return Material(
      color: cs.surface,
      // Newer Android draws the app under its gesture bar.
      child: SafeArea(
        top: false,
        child: Column(
          children: [
            Expanded(
              child: CustomScrollView(
                slivers: [
                  if (offlineBanner != null) SliverToBoxAdapter(child: offlineBanner),
                  SliverToBoxAdapter(
                    child: page(
                      top: TashilSpacing.md,
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: TashilSpacing.lg,
                        children: [
                          // With a photo its place goes to the photo and its buttons.
                          if (partCount == 0)
                            EnterMotion(
                              child: _CampaignCard(
                                title: title,
                                campaignName: campaignName,
                                message: message,
                                logoUrl: logoUrl,
                                minSpendLabel: strings.minSpendPrefix,
                                minSpendText: minSpendText,
                              ),
                            ),
                          if (campaigns.length > 1 && !isScanning)
                            EnterMotion(key: const ValueKey('picker'), order: 1, child: _campaignPicker(context)),
                          if (!isScanning) ?queueCard,
                          EnterMotion(
                            key: const ValueKey('customer'),
                            order: 2,
                            child: RepCustomerSection(
                              strings: strings,
                              name: nameController.text,
                              phone: phoneController.text,
                              hasPhoto: partCount > 0,
                              isScanning: isScanning,
                              fields: _customerFields(context),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: page(
                      top: TashilSpacing.lg,
                      bottom: TashilSpacing.lg,
                      EnterMotion(
                        order: 3,
                        child: partCount == 0 ? _appCamera(context) : _appPhoto(context),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            // Always on screen, however short the phone or long the page.
            if (partCount > 0)
              page(
                top: TashilSpacing.sm,
                bottom: TashilSpacing.sm,
                Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: TashilSpacing.sm,
                  children: [
                    if (scanProgress == null) ?consent,
                    scanProgress ?? _scanButton(context),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// No photo yet: the camera is the page's one big button.
  Widget _appCamera(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    // A short phone puts the icon beside the text.
    final short = MediaQuery.sizeOf(context).height < 720;
    final icon = CircleAvatar(
      radius: short ? 32 : 48,
      backgroundColor: cs.primary,
      foregroundColor: cs.onPrimary,
      child: Icon(Icons.camera_alt_rounded, size: short ? 32 : 48),
    );
    final text = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: short ? CrossAxisAlignment.start : CrossAxisAlignment.center,
      spacing: TashilSpacing.xs,
      children: [
        Text(
          strings.repAppCapture,
          textAlign: short ? TextAlign.start : TextAlign.center,
          style: tt.headlineSmall?.copyWith(color: cs.onPrimaryContainer),
        ),
        Text(
          strings.repAppCaptureTip,
          textAlign: short ? TextAlign.start : TextAlign.center,
          style: tt.bodyMedium?.copyWith(color: cs.onPrimaryContainer),
        ),
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: TashilSpacing.md,
      children: [
        Expanded(
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 120),
            child: Semantics(
              identifier: E2eIds.repCamera,
              button: true,
              child: Card.filled(
                key: const ValueKey(E2eIds.repCamera),
                margin: EdgeInsets.zero,
                color: cs.primaryContainer,
                clipBehavior: Clip.antiAlias,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(TashilRadius.extraLarge),
                ),
                child: InkWell(
                  onTap: onCamera,
                  child: Padding(
                    padding: const EdgeInsets.all(TashilSpacing.lg),
                    child: short
                        ? Row(
                            spacing: TashilSpacing.lg,
                            children: [icon, Expanded(child: text)],
                          )
                        : Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            spacing: TashilSpacing.lg,
                            children: [icon, text],
                          ),
                  ),
                ),
              ),
            ),
          ),
        ),
        FilledButton.tonalIcon(
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(TashilSizes.posButtonHeight),
          ),
          onPressed: onGallery,
          icon: const Icon(Icons.photo_library_rounded),
          label: Text(strings.repAppGallery),
        ),
        if (onSyntheticReceipt != null)
          Semantics(
            identifier: E2eIds.useSyntheticReceipt,
            child: OutlinedButton.icon(
              onPressed: onSyntheticReceipt,
              icon: const Icon(Icons.science_rounded),
              label: const Text('فاتورة تجريبية (emulator)'),
            ),
          ),
      ],
    );
  }

  /// The photo takes the height left by the buttons under it.
  Widget _appPhoto(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: TashilSpacing.md,
      children: [
        Expanded(
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 240),
            child: _NoIntrinsicHeight(child: _preview(context, height: null)),
          ),
        ),
        // While it is read the photo has this height too.
        if (!isScanning) ...[
          if (partCount > 1) _partsStrip(context),
          _retakeButton(context),
          Row(
            spacing: TashilSpacing.sm,
            children: [
              if (onAddPart != null)
                Expanded(
                  child: FilledButton.tonalIcon(
                    onPressed: () => onAddPart!(context),
                    icon: const Icon(Icons.add_a_photo_rounded),
                    label: Text(strings.repAppNextPart),
                  ),
                ),
              Expanded(
                child: TextButton.icon(
                  onPressed: onClearAll,
                  style: TextButton.styleFrom(foregroundColor: cs.error),
                  icon: const Icon(Icons.delete_sweep_rounded),
                  label: Text(strings.repAppClear),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  // 1a. The rep's branch: optional, never a condition for the photo.
  Widget _branchButton(BuildContext context, RepBranchLine line) {
    final tt = Theme.of(context).textTheme;
    final style = ButtonStyle(
      minimumSize: const WidgetStatePropertyAll(Size.fromHeight(48)),
      padding: const WidgetStatePropertyAll(
        EdgeInsets.symmetric(horizontal: TashilSpacing.lg, vertical: TashilSpacing.sm),
      ),
      shape: WidgetStatePropertyAll(
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(TashilRadius.medium)),
      ),
    );
    final detail = line.detail;
    final child = Row(
      children: [
        const Icon(Icons.storefront_rounded),
        const SizedBox(width: TashilSpacing.md),
        Expanded(
          // A long branch name pushes the number to a second line.
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: TashilSpacing.sm,
            children: [
              Text(line.name == null ? strings.repBranchOptional : strings.repBranchName(line.name!)),
              // Colour from the button around it, not from the text theme.
              if (detail != null) Text(detail, style: TextStyle(fontSize: tt.bodySmall?.fontSize)),
            ],
          ),
        ),
        const SizedBox(width: TashilSpacing.sm),
        const Icon(Icons.arrow_drop_down_rounded),
      ],
    );
    return Semantics(
      identifier: E2eIds.promoterBranch,
      container: true,
      child: line.name == null
          ? OutlinedButton(
              key: const ValueKey(E2eIds.promoterBranch),
              style: style,
              onPressed: () => line.onTap(context),
              child: child,
            )
          : FilledButton(
              key: const ValueKey(E2eIds.promoterBranch),
              style: style,
              onPressed: () => line.onTap(context),
              child: child,
            ),
    );
  }

  // 1b. C-06 standard button group: equal widths, small gaps.
  Widget _actionsGroup() => Row(
    children: [
      for (final (i, a) in actions.indexed) ...[
        if (i > 0) const SizedBox(width: TashilSpacing.sm),
        Expanded(
          child: Semantics(
            identifier: a.identifier,
            container: true,
            child: Tooltip(
              message: a.tooltip,
              child: FilledButton.tonalIcon(
                key: ValueKey(a.identifier),
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: TashilSpacing.sm,
                  ),
                ),
                onPressed: a.onPressed,
                icon: Icon(a.icon),
                label: Text(
                  a.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ),
        ),
      ],
    ],
  );

  // 2. C-10 select menu.
  Widget _campaignPicker(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return DropdownMenu<String>(
      // TAG-134: DropdownMenu only rewrites its field text when
      // initialSelection changes, so a language switch needs a new key.
      key: ValueKey('rep-campaign-picker-${strings.languageCode}'),
      expandedInsets: EdgeInsets.zero,
      initialSelection: selectedCampaignId,
      label: Text(strings.repCampaignPickerLabel),
      leadingIcon: RepAppScope.of(context)
          ? const _BackClosesMenu(child: Icon(Icons.layers_rounded))
          : const Icon(Icons.layers_rounded),
      helperText: strings.repOffersAvailable(campaigns.length - 1),
      onSelected: (id) {
        if (id != null) onCampaignSelected(id);
      },
      dropdownMenuEntries: [
        for (final c in campaigns)
          DropdownMenuEntry<String>(
            value: c.id,
            label: c.label,
            leadingIcon: Icon(
              c.isAuto
                  ? Icons.auto_awesome_rounded
                  : (c.isWheel
                        ? Icons.donut_large_rounded
                        : Icons.card_giftcard_rounded),
              color: cs.onSurfaceVariant,
            ),
          ),
      ],
    );
  }

  // 3. C-08 text fields: label, leading icon, clear button, supporting text.
  Widget _customerFields(BuildContext context) {
    Widget clear(TextEditingController c, String tooltip) => IconButton(
      tooltip: tooltip,
      icon: const Icon(Icons.cancel_outlined),
      onPressed: () {
        c.clear();
        onFieldsChanged();
      },
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          identifier: E2eIds.promoterCustomerName,
          child: TextField(
            key: const ValueKey(E2eIds.promoterCustomerName),
            controller: nameController,
            textInputAction: TextInputAction.next,
            onChanged: (_) => onFieldsChanged(),
            decoration: InputDecoration(
              labelText: strings.customerNameOptional,
              prefixIcon: const Icon(Icons.person_outline_rounded),
              suffixIcon: nameController.text.isEmpty
                  ? null
                  : clear(
                      nameController,
                      strings.repClearName,
                    ),
            ),
          ),
        ),
        const SizedBox(height: TashilSpacing.md),
        Semantics(
          identifier: E2eIds.promoterCustomerPhone,
          child: TextField(
            key: const ValueKey(E2eIds.promoterCustomerPhone),
            controller: phoneController,
            keyboardType: TextInputType.phone,
            textInputAction: TextInputAction.done,
            inputFormatters: phoneFormatters,
            onChanged: (_) => onFieldsChanged(),
            decoration: InputDecoration(
              labelText: strings.customerPhoneLabel,
              prefixIcon: const Icon(Icons.phone_outlined),
              helperText:
                  phoneHint ??
                  (showWhatsappHint ? strings.repPhoneWhatsappHelper : null),
              helperMaxLines: 2,
              suffixIcon: phoneController.text.isEmpty
                  ? null
                  : clear(
                      phoneController,
                      strings.repClearPhone,
                    ),
            ),
          ),
        ),
      ],
    );
  }

  // 4. C-22 outlined card + P-06 empty state + C-01 buttons.
  Widget _emptyReceipt(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    const pos = Size.fromHeight(TashilSizes.posButtonHeight);
    // Mohamed (1 Dec): no big icon or headline here, only the two actions and
    // the long-receipt tip, so the page fits one phone screen.
    return Card.outlined(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(TashilSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FilledButton.icon(
              style: FilledButton.styleFrom(minimumSize: pos),
              onPressed: _isPreview ? null : onCamera,
              icon: const Icon(Icons.camera_alt_rounded),
              label: Text(strings.captureReceiptAction),
            ),
            const SizedBox(height: TashilSpacing.md),
            FilledButton.tonalIcon(
              style: FilledButton.styleFrom(minimumSize: pos),
              onPressed: _isPreview ? null : onGallery,
              icon: const Icon(Icons.photo_library_rounded),
              label: Text(strings.pickFromGalleryAction),
            ),
            if (onSyntheticReceipt != null) ...[
              const SizedBox(height: TashilSpacing.md),
              Semantics(
                identifier: E2eIds.useSyntheticReceipt,
                child: OutlinedButton.icon(
                  onPressed: onSyntheticReceipt,
                  icon: const Icon(Icons.science_rounded),
                  label: const Text('فاتورة تجريبية (emulator)'),
                ),
              ),
            ],
            const SizedBox(height: TashilSpacing.md),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.lightbulb_outline_rounded,
                  size: 18,
                  color: cs.onSurfaceVariant,
                ),
                const SizedBox(width: TashilSpacing.sm),
                Expanded(
                  child: Text(
                    strings.longReceiptTip,
                    style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // 5. Preview: P-02 status label, C-02 remove, C-01 tonal retake.
  Widget _preview(BuildContext context, {double? height = 320}) {
    final cs = Theme.of(context).colorScheme;
    return Card.outlined(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: SizedBox(
        height: height,
        child: Stack(
          fit: StackFit.expand,
          children: [
            ColoredBox(
              color: cs.surfaceContainerHighest,
              child: partImageBuilder(selectedPart, thumbnail: false),
            ),
            if (fillScreen && isScanning) const RepScanLine(),
            PositionedDirectional(
              top: TashilSpacing.sm,
              start: TashilSpacing.sm,
              child: SummaryLabel(
                strings.partOf(selectedPart + 1, partCount),
                container: cs.inverseSurface,
                onContainer: cs.onInverseSurface,
              ),
            ),
            if (!(fillScreen && isScanning))
              PositionedDirectional(
                top: TashilSpacing.xs,
                end: TashilSpacing.xs,
                child: IconButton.filled(
                  tooltip: strings.deletePartTooltip,
                  style: IconButton.styleFrom(
                    backgroundColor: cs.errorContainer,
                    foregroundColor: cs.onErrorContainer,
                  ),
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => onRemovePart(selectedPart),
                ),
              ),
            // The app has it under the photo, off the receipt's total.
            if (!fillScreen)
              PositionedDirectional(
                bottom: TashilSpacing.md,
                start: 0,
                end: 0,
                child: Center(child: _retakeButton(context)),
              ),
          ],
        ),
      ),
    );
  }

  Widget _retakeButton(BuildContext context) => FilledButton.tonalIcon(
    onPressed: () => onRetake(context),
    icon: const Icon(Icons.cached_rounded),
    label: Text(RepLabel.retake.or(context, _isAr ? 'إعادة التقاط / تغيير' : 'Retake / Change')),
  );

  // 6. Parts strip: selectable thumbnails.
  Widget _partsStrip(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return SizedBox(
      height: TashilSizes.thumbnail + TashilSpacing.xl,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: partCount,
        separatorBuilder: (_, _) => const SizedBox(width: TashilSpacing.sm),
        itemBuilder: (context, index) {
          final selected = index == selectedPart;
          return Semantics(
            selected: selected,
            button: true,
            label: strings.partIndexLabel(index + 1),
            child: InkWell(
              borderRadius: BorderRadius.circular(TashilRadius.medium),
              onTap: () => onSelectPart(index),
              child: Column(
                children: [
                  Container(
                    width: TashilSizes.thumbnail,
                    height: TashilSizes.thumbnail,
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      color: cs.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(TashilRadius.medium),
                      border: Border.all(
                        color: selected ? cs.primary : cs.outlineVariant,
                        width: selected ? 3 : 1,
                      ),
                    ),
                    child: partImageBuilder(index, thumbnail: true),
                  ),
                  const SizedBox(height: TashilSpacing.xs),
                  Text(
                    strings.partIndexLabel(index + 1),
                    style: tt.labelSmall?.copyWith(
                      color: selected ? cs.primary : cs.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // 8. C-01 filled button at the POS height; C-31 while scanning.
  Widget _scanButton(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Semantics(
      identifier: E2eIds.promoterScanReceipt,
      container: true,
      child: FilledButton.icon(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(TashilSizes.posButtonHeight),
        ),
        onPressed: isScanning || !canScan ? null : onScan,
        icon: isScanning
            ? SizedBox.square(
                dimension: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: cs.onSurfaceVariant,
                ),
              )
            : const Icon(Icons.auto_awesome_rounded),
        label: Text(scanLabel),
      ),
    );
  }
}

// 1. C-22 filled card, P-07 layout, kept short so the page fits one phone
// screen (Mohamed, 1 Dec): «أهلاً بك», the campaign name on a small line, one
// short prompt, and the minimum spend. The company logo shows only when the
// campaign has one (no placeholder icon taking the space).
class _CampaignCard extends StatelessWidget {
  const _CampaignCard({
    required this.title,
    required this.campaignName,
    required this.message,
    required this.logoUrl,
    required this.minSpendLabel,
    required this.minSpendText,
  });

  final String title;
  final String campaignName;
  final String message;
  final String logoUrl;
  final String minSpendLabel;
  final String? minSpendText;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    const logoSize = 48.0;
    return Card.filled(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(TashilSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                if (logoUrl.isNotEmpty) ...[
                  Container(
                    width: logoSize,
                    height: logoSize,
                    clipBehavior: Clip.antiAlias,
                    padding: const EdgeInsets.all(TashilSpacing.xs),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: cs.surface,
                    ),
                    child: Image.network(
                      logoUrl,
                      fit: BoxFit.contain,
                      errorBuilder: (_, _, _) =>
                          Icon(Icons.business_rounded, color: cs.primary),
                    ),
                  ),
                  const SizedBox(width: TashilSpacing.md),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: tt.titleLarge),
                      if (campaignName.isNotEmpty)
                        Text(
                          campaignName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: tt.bodySmall?.copyWith(
                            color: cs.onSurfaceVariant,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: TashilSpacing.sm),
            Text(message, style: tt.bodyMedium),
            if (minSpendText != null) ...[
              const SizedBox(height: TashilSpacing.sm),
              Row(
                children: [
                  Icon(Icons.local_offer_rounded, size: 20, color: cs.primary),
                  const SizedBox(width: TashilSpacing.sm),
                  Expanded(
                    child: Text(
                      minSpendLabel,
                      style: tt.bodyMedium?.copyWith(
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  ),
                  Text(
                    minSpendText!,
                    style: tt.titleMedium?.copyWith(color: cs.primary),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// 9. C-22 outlined card for the terms.
class _TermsCard extends StatelessWidget {
  const _TermsCard({required this.title, required this.terms});

  final String title;
  final String terms;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Card.outlined(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(TashilSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.gavel_rounded, color: cs.primary),
                const SizedBox(width: TashilSpacing.sm),
                Expanded(child: Text(title, style: tt.titleSmall)),
              ],
            ),
            const SizedBox(height: TashilSpacing.sm),
            Text(
              terms,
              style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}

/// Full-page wait while the campaign loads: C-31 loading indicator.
class RepCampaignLoadingView extends StatelessWidget {
  const RepCampaignLoadingView({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return M3Scope(
      child: Builder(
        builder: (context) {
          final cs = Theme.of(context).colorScheme;
          return Material(
            color: cs.surface,
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  LoadingIndicator(semanticsLabel: message),
                  const SizedBox(height: TashilSpacing.lg),
                  Text(
                    message,
                    style: Theme.of(
                      context,
                    ).textTheme.bodyLarge?.copyWith(color: cs.onSurfaceVariant),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// One of the campaign's reference actions (brief, gift balance, invoices
/// log), shown as a C-06 standard button group under the campaign card.
class RepPageAction {
  const RepPageAction({
    required this.identifier,
    required this.icon,
    required this.label,
    required this.tooltip,
    required this.onPressed,
  });

  /// Semantics identifier the Maestro journeys tap.
  final String identifier;
  final IconData icon;
  final String label;
  final String tooltip;
  final VoidCallback onPressed;
}

/// TAG-92: texts of the brand portal preview notice.
class RepPreviewNotice {
  const RepPreviewNotice({required this.title, required this.body});

  final String title;
  final String body;
}

/// TAG-119: text and actions for the in-app browser hint.
class RepInAppBrowserNotice {
  const RepInAppBrowserNotice({
    required this.title,
    required this.body,
    required this.copyLabel,
    required this.onCopy,
    this.openLabel,
    this.onOpen,
  });

  final String title;
  final String body;

  /// Android only: opens the page in Chrome.
  final String? openLabel;
  final VoidCallback? onOpen;

  final String copyLabel;
  final VoidCallback onCopy;
}

// TAG-119: same C-22 filled card as the preview notice, in the secondary
// container role (advice, not an error).
class _InAppBrowserCard extends StatelessWidget {
  const _InAppBrowserCard({required this.notice});

  final RepInAppBrowserNotice notice;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Card.filled(
      key: const ValueKey('in-app-browser-notice'),
      margin: EdgeInsets.zero,
      color: cs.secondaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(TashilSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.open_in_browser_rounded,
                    color: cs.onSecondaryContainer),
                const SizedBox(width: TashilSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        notice.title,
                        style: tt.titleSmall?.copyWith(
                          color: cs.onSecondaryContainer,
                        ),
                      ),
                      const SizedBox(height: TashilSpacing.xs),
                      Text(
                        notice.body,
                        style: tt.bodyMedium?.copyWith(
                          color: cs.onSecondaryContainer,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: TashilSpacing.md),
            Wrap(
              alignment: WrapAlignment.end,
              spacing: TashilSpacing.sm,
              runSpacing: TashilSpacing.sm,
              children: [
                TextButton.icon(
                  key: const ValueKey('in-app-browser-copy'),
                  onPressed: notice.onCopy,
                  icon: const Icon(Icons.copy_rounded),
                  label: Text(notice.copyLabel),
                ),
                if (notice.onOpen != null && notice.openLabel != null)
                  FilledButton.icon(
                    key: const ValueKey('in-app-browser-open'),
                    onPressed: notice.onOpen,
                    icon: const Icon(Icons.open_in_new_rounded),
                    label: Text(notice.openLabel!),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// TAG-92: C-22 filled card in the tertiary container role, so it reads as
// information, not as an error.
class _PreviewNoticeCard extends StatelessWidget {
  const _PreviewNoticeCard({required this.notice});

  final RepPreviewNotice notice;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Card.filled(
      key: const ValueKey('portal-preview-notice'),
      margin: EdgeInsets.zero,
      color: cs.tertiaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(TashilSpacing.lg),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.visibility_outlined, color: cs.onTertiaryContainer),
            const SizedBox(width: TashilSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    notice.title,
                    style: tt.titleSmall?.copyWith(
                      color: cs.onTertiaryContainer,
                    ),
                  ),
                  const SizedBox(height: TashilSpacing.xs),
                  Text(
                    notice.body,
                    style: tt.bodyMedium?.copyWith(
                      color: cs.onTertiaryContainer,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A receipt photo is far taller than the phone: its own height must not
/// stretch the page that is measuring it.
class _NoIntrinsicHeight extends SingleChildRenderObjectWidget {
  const _NoIntrinsicHeight({required super.child});

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderNoIntrinsicHeight();
}

class _RenderNoIntrinsicHeight extends RenderProxyBox {
  @override
  double computeMinIntrinsicHeight(double width) => 0;

  @override
  double computeMaxIntrinsicHeight(double width) => 0;
}

/// TAG-288: the offers menu is an overlay, not a page, so Android's back used
/// to leave the app while it was open. In the app, back closes the open menu.
/// Must sit inside the menu's anchor: that is where its open state is read.
class _BackClosesMenu extends StatefulWidget {
  const _BackClosesMenu({required this.child});

  final Widget child;

  @override
  State<_BackClosesMenu> createState() => _BackClosesMenuState();
}

class _BackClosesMenuState extends State<_BackClosesMenu> {
  bool _open = false;

  /// A back swipe starts with a touch on the screen's edge. That touch alone
  /// closes the menu, and the back that follows would leave the app. So back
  /// stays ours from the touch until it lifts as a normal tap. When the system
  /// takes the touch for a swipe it cancels it, and we wait for that back.
  int? _closingTouch;

  @override
  void initState() {
    super.initState();
    GestureBinding.instance.pointerRouter.addGlobalRoute(_onPointer);
  }

  @override
  void dispose() {
    GestureBinding.instance.pointerRouter.removeGlobalRoute(_onPointer);
    super.dispose();
  }

  void _onPointer(PointerEvent event) {
    if (event is PointerDownEvent) {
      if (_open || _closingTouch != null) setState(() => _closingTouch = _open ? event.pointer : null);
    } else if (event is PointerUpEvent && event.pointer == _closingTouch) {
      setState(() => _closingTouch = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    _open = MenuController.maybeIsOpenOf(context) ?? false;
    return PopScope(
      canPop: !_open && _closingTouch == null,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (_open) MenuController.maybeOf(context)?.close();
        if (_closingTouch != null) setState(() => _closingTouch = null);
      },
      child: widget.child,
    );
  }
}
