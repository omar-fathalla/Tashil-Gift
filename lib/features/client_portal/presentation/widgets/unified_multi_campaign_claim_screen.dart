import 'package:al_mraay/core/services/rep_device_id.dart';
import 'package:al_mraay/core/constants/app_version_config.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../../core/localization/rep_label.dart';
import '../../../../core/widgets/rep_app_scope.dart';
import '../../../../core/utils/receipt_photo_upload.dart';
import '../../../../core/services/firebase_service.dart';
import '../../../../core/services/company_gifts_service.dart';
import '../../../../core/services/game_audio_service.dart';
import '../../../../core/services/ai_receipt_service.dart';
import '../../../../core/services/multi_campaign_receipt_evaluator.dart';
import '../../../../core/services/receipt_deduplication_helper.dart';
import '../../../../core/utils/error_handler.dart';
import '../../../../core/utils/claim_retry.dart';
import '../../domain/multi_campaign_claim_runner.dart';
import '../../../../core/utils/arabic_numbers_utils.dart';
import '../../../../core/animations/m3_motion.dart';
import '../../../../core/constants/country_currency_config.dart';
import '../../../games/presentation/winner_celebration_dialog.dart';
import '../../../company_portal/domain/whatsapp_gateway_service.dart';
import '../../../company_portal/domain/whatsapp_winner_notification_service.dart';

/// Helper for individual voucher serial input in multi-campaign view
class MultiCampaignVoucherSlot {
  final String campaignId;
  final String giftId;
  final String giftName;
  final double unitValue;
  final int indexInBundle;
  final TextEditingController controller;
  final FocusNode focusNode;

  MultiCampaignVoucherSlot({
    required this.campaignId,
    required this.giftId,
    required this.giftName,
    required this.unitValue,
    required this.indexInBundle,
    required this.controller,
    required this.focusNode,
  });
}

/// The three steps of a multi-campaign claim that talk to the backend.
/// [duplicateMessage] returns the rejection text, or null when not a duplicate.
class MultiCampaignClaimOps {
  const MultiCampaignClaimOps({
    required this.duplicateMessage,
    required this.createReceipt,
    required this.claim,
  });

  final Future<String?> Function() duplicateMessage;
  final CreateClaimReceipt createReceipt;
  final ClaimCampaignReceipt claim;
}

/// Unified screen to disburse rewards when a single receipt qualifies for
/// multiple concurrent company campaigns (e.g. Hair Care + Oral Care + Deos).
class UnifiedMultiCampaignClaimScreen extends ConsumerStatefulWidget {
  final String bundleGroupId;
  final String receiptNumber;
  final String customerPhone;
  final String customerName;
  final List<CampaignQualificationResult> qualifiedCampaigns;

  /// The receipt's photo parts, shared by the receipt of every campaign.
  final ReceiptPhotoUpload? photos;
  final Map<String, dynamic>? initialAiMetadata;
  final VoidCallback? onDisbursalCompleted;

  /// Tests only: replaces the duplicate check, the receipt create and the
  /// server claim.
  final MultiCampaignClaimOps? debugClaimOps;

  const UnifiedMultiCampaignClaimScreen({
    super.key,
    required this.bundleGroupId,
    required this.receiptNumber,
    required this.customerPhone,
    required this.customerName,
    required this.qualifiedCampaigns,
    this.photos,
    this.initialAiMetadata,
    this.onDisbursalCompleted,
    @visibleForTesting this.debugClaimOps,
  });

  @override
  ConsumerState<UnifiedMultiCampaignClaimScreen> createState() =>
      _UnifiedMultiCampaignClaimScreenState();
}

class _UnifiedMultiCampaignClaimScreenState
    extends ConsumerState<UnifiedMultiCampaignClaimScreen>
    with SingleTickerProviderStateMixin {
  ColorScheme get colorScheme => Theme.of(context).colorScheme;

  late AnimationController _animController;
  late Animation<double> _scaleAnimation;
  late Animation<double> _fadeAnimation;

  bool _isClaiming = false;
  bool _isClaimed = false;

  final List<MultiCampaignVoucherSlot> _voucherSlots = [];

  @override
  void initState() {
    super.initState();
    ref.read(gameAudioServiceProvider); // starts the sound download (TAG-251)
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    );
    _scaleAnimation = CurvedAnimation(
      parent: _animController,
      curve: M3Curves.emphasizedDecelerate,
    );
    _fadeAnimation = CurvedAnimation(
      parent: _animController,
      curve: Curves.easeIn,
    );
    _animController.forward();

    _setupVoucherSlots();

    // Play winning celebratory sound
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(gameAudioServiceProvider).playWinFanfare();
    });
  }

  void _setupVoucherSlots() {
    for (final q in widget.qualifiedCampaigns) {
      if (q.campaign.requireVoucherSerials) {
        if (q.resolvedLinkedGifts.isNotEmpty) {
          int slotIdx = 0;
          for (final gift in q.resolvedLinkedGifts) {
            if (gift.isVoucher) {
              for (int k = 0; k < gift.quantity; k++) {
                _voucherSlots.add(
                  MultiCampaignVoucherSlot(
                    campaignId: q.campaign.id,
                    giftId: gift.giftId,
                    giftName: gift.giftName,
                    unitValue: gift.unitValue,
                    indexInBundle: slotIdx++,
                    controller: TextEditingController(),
                    focusNode: FocusNode(),
                  ),
                );
              }
            }
          }
        } else if (q.resolvedIsVoucher) {
          for (int k = 0; k < q.promoQuantity; k++) {
            _voucherSlots.add(
              MultiCampaignVoucherSlot(
                campaignId: q.campaign.id,
                giftId: q.campaign.id,
                giftName: q.designatedPrize,
                unitValue: q.resolvedUnitValue ?? 50.0,
                indexInBundle: k,
                controller: TextEditingController(),
                focusNode: FocusNode(),
              ),
            );
          }
        }
      }
    }
  }

  @override
  void dispose() {
    _animController.dispose();
    for (final s in _voucherSlots) {
      s.controller.dispose();
      s.focusNode.dispose();
    }
    super.dispose();
  }

  Future<void> _handleConfirmAllDisbursals() {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';

    // 1. Validate all required voucher serials
    for (final slot in _voucherSlots) {
      final text = slot.controller.text.trim();
      if (text.isEmpty) {
        slot.focusNode.requestFocus();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isAr
                  ? 'برجاء إدخال الرقم التسلسلي (السيريال) لكارت: ${slot.giftName}'
                  : 'Please enter voucher serial for: ${slot.giftName}',
              style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
            ),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
        return Future.value();
      }
    }

    return _executeDisbursal();
  }

  /// TAG-130: one entry per qualified campaign, kept across retries so a
  /// retry only repeats the step that did not finish.
  List<MultiCampaignClaimEntry>? _claimEntries;

  bool get _claimRetryPending => MultiCampaignClaimRunner.leaveNeedsConfirm(_claimEntries);

  /// TAG-136: every exit goes through here. After a partial failure the rep
  /// must confirm, because the receipt cannot be claimed again for the
  /// campaigns left. «ارجع وأعد المحاولة» is the default.
  Future<void> _requestLeave() async {
    if (_isClaiming || _isClaimed) return;
    if (_claimRetryPending) {
      final leave = await _confirmLeave();
      if (!leave || !mounted) return;
    }
    if (!mounted) return;
    // canPop is false while a retry is pending, so pop past the guard.
    Navigator.of(context).pop();
  }

  Future<bool> _confirmLeave() async {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final left = (_claimEntries ?? const <MultiCampaignClaimEntry>[])
        .where((e) => !e.done)
        .map((e) => '«${e.campaignName}»')
        .join(isAr ? '، ' : ', ');
    final leave = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        key: const Key('multi-claim-leave-confirm'),
        icon: const Icon(Icons.warning_amber_rounded),
        title: Text(isAr ? 'فيه عروض ما اتصرفتش' : 'Some offers were not claimed'),
        content: Text(
          isAr
              ? 'العروض دي ما اتصرفتش: $left. لو خرجت مش هتقدر تصرفها من الفاتورة دي.'
              : 'Not claimed yet: $left. If you leave, you cannot claim them from this receipt.',
        ),
        actions: [
          TextButton(
            key: const Key('multi-claim-leave-anyway'),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(isAr ? 'اخرج' : 'Leave'),
          ),
          FilledButton(
            key: const Key('multi-claim-leave-stay'),
            autofocus: true,
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(RepLabel.retry.or(ctx, isAr ? 'ارجع وأعد المحاولة' : 'Go back and retry')),
          ),
        ],
      ),
    );
    return leave ?? false;
  }

  List<MultiCampaignClaimEntry> _entriesForClaim() {
    return _claimEntries ??= [
      for (final q in widget.qualifiedCampaigns)
        MultiCampaignClaimEntry(
          campaignId: q.campaign.id,
          campaignName: q.campaign.eventName,
          receiptId: ReceiptDeduplicationHelper.getDeterministicDocId(
            campaignId: q.campaign.id,
            receiptNumber: widget.receiptNumber,
          ),
          consuming: q.campaign.spendLadderMode == 'consuming',
          prizeSummary: '${q.campaign.eventName}: ${q.designatedPrize}',
        ),
    ];
  }

  CampaignQualificationResult _qualificationFor(MultiCampaignClaimEntry entry) =>
      widget.qualifiedCampaigns.firstWhere((q) => q.campaign.id == entry.campaignId);

  List<MultiCampaignVoucherSlot> _slotsFor(String campaignId) =>
      _voucherSlots.where((s) => s.campaignId == campaignId).toList();

  static List<String> _serialsOf(Iterable<MultiCampaignVoucherSlot> slots) => slots
      .map((s) => s.controller.text.toEnglishDigits(convertDecimal: false).trim())
      .where((t) => t.isNotEmpty)
      .toList();

  /// Gifts in the shape the server matches (`giftId`/`giftName`), with the
  /// serials of each gift so the server keeps them in `claimed_gifts`.
  List<Map<String, dynamic>> _claimedGiftsFor(CampaignQualificationResult q) {
    final slots = _slotsFor(q.campaign.id);
    if (q.resolvedLinkedGifts.isNotEmpty) {
      return [
        for (final g in q.resolvedLinkedGifts)
          multiCampaignClaimedGift(
            giftId: g.giftId,
            giftName: g.giftName,
            quantity: g.quantity,
            unitValue: g.unitValue,
            isVoucher: g.isVoucher,
            voucherSerials: _serialsOf(slots.where((s) => s.giftId == g.giftId)),
          ),
      ];
    }
    return [
      multiCampaignClaimedGift(
        giftId: '',
        giftName: q.designatedPrize,
        quantity: q.promoQuantity,
        unitValue: q.resolvedUnitValue,
        isVoucher: q.resolvedIsVoucher,
        voucherSerials: _serialsOf(slots),
      ),
    ];
  }

  List<Map<String, dynamic>> _decrementsFor(CampaignQualificationResult q) {
    if (q.resolvedLinkedGifts.isNotEmpty) {
      return [
        for (final g in q.resolvedLinkedGifts)
          {
            'prizeIdentifier': g.giftId.isNotEmpty ? g.giftId : g.giftName,
            'branchId': q.resolvedBranchId,
            'count': g.quantity,
            'unitValue': g.unitValue,
            'isVoucher': g.isVoucher,
            'gameType': 'directGift',
          },
      ];
    }
    return [
      {
        'prizeIdentifier': q.designatedPrize,
        'branchId': q.resolvedBranchId,
        'count': q.promoQuantity,
        'unitValue': q.resolvedUnitValue,
        'isVoucher': q.resolvedIsVoucher,
        'gameType': 'directGift',
      },
    ];
  }

  /// The receipt document the rep creates. A non-consuming campaign carries
  /// no claim field: the server writes those when it claims.
  Map<String, dynamic> _receiptDataFor(CampaignQualificationResult q) {
    final campaign = q.campaign;
    final consuming = campaign.spendLadderMode == 'consuming';
    final campaignSerials = _serialsOf(_slotsFor(campaign.id));
    final extractedRaw = widget.initialAiMetadata?['extracted_products'];
    final extractedProducts = <ExtractedProductItem>[
      if (extractedRaw is List)
        for (final item in extractedRaw)
          if (item is Map) ExtractedProductItem.fromJson(Map<String, dynamic>.from(item)),
    ];
    final spend = PromotionalRuleMatcher.spendTotals(
      products: extractedProducts,
      rules: campaign.promotionalRules,
      spendLadderMode: campaign.spendLadderMode,
    );
    final data = <String, dynamic>{
      'bundle_group_id': widget.bundleGroupId,
      'app_version': AppVersionConfig.appVersion,
      if (RepDeviceId.value.isNotEmpty) 'rep_device_id': RepDeviceId.value,
      'receipt_number': widget.receiptNumber,
      ...ReceiptDeduplicationHelper.componentFields(widget.receiptNumber),
      'campaignId': campaign.id,
      'submittedByUid': ref.read(firebaseAuthProvider).currentUser?.uid ?? '',
      'companySlug': campaign.companySlug,
      'targetCompany': campaign.targetCompany,
      'retail_chain_name': campaign.retailChainName,
      'customerPhone': widget.customerPhone,
      'customerName': widget.customerName,
      'unit_value': q.resolvedUnitValue,
      'is_voucher': q.resolvedIsVoucher,
      'linked_gifts': q.resolvedLinkedGifts.map((g) => g.toMap()).toList(),
      if (campaignSerials.isNotEmpty) 'voucher_serials': campaignSerials,
      if (campaignSerials.isNotEmpty) 'voucher_serial': campaignSerials.first,
      'is_valid': true,
      'status': 'accepted',
      'is_multi_campaign_bundle': true,
      'bundle_campaign_count': widget.qualifiedCampaigns.length,
      'timestamp': FieldValue.serverTimestamp(),
      'extracted_products': extractedRaw ?? const [],
      ...?widget.photos?.receiptFields,
      if (widget.initialAiMetadata != null) ...widget.initialAiMetadata!,
      // After AI metadata so a short sibling name cannot overwrite the id
      // or replace the consuming totals with the analysis gross.
      'branch_detected': q.resolvedBranchName ?? '',
      'canonical_branch': q.resolvedBranchName ?? '',
      'branch_id': q.resolvedBranchId ?? '',
      'game_type': consuming ? 'chooseGift' : 'directGift',
      'total_value': consuming ? spend.invoiceNet : q.qualifyingSpend,
      if (consuming) 'prize_won': '',
      if (consuming) 'game_played': false,
      if (consuming) 'target_company_total': spend.eligibleNet,
      if (consuming) 'remaining_chances': q.totalChances > 0 ? q.totalChances : 1,
    };
    return multiCampaignReceiptCreateData(data, consuming: consuming);
  }

  Map<String, dynamic> _claimPatchFor(CampaignQualificationResult q) {
    final serials = _serialsOf(_slotsFor(q.campaign.id));
    return {
      'game_played': true,
      'game_type': 'directGift',
      'prize_won': q.designatedPrize,
      'claimed_gifts': _claimedGiftsFor(q),
      if (serials.isNotEmpty) 'voucher_serials': serials,
      if (serials.isNotEmpty) 'voucher_serial': serials.first,
      'event_id': q.campaign.id,
      'branch_id': q.resolvedBranchId ?? '',
      'remaining_chances': 0,
      'claim_status': 'handed_over',
      'claimed_at': claimTimestampUtc(),
    };
  }

  Future<void> _executeDisbursal() async {
    setState(() => _isClaiming = true);
    final entries = _entriesForClaim();
    final isAr = Localizations.localeOf(context).languageCode == 'ar';

    try {
      // The duplicate check runs before the first write only: on a retry it
      // would find this bundle's own receipts.
      final primaryCompanySlug = widget.qualifiedCampaigns.isNotEmpty
          ? widget.qualifiedCampaigns.first.campaign.companySlug
          : '';
      final ops = widget.debugClaimOps ??
          MultiCampaignClaimOps(
            duplicateMessage: () async {
              final dupCheck = await ReceiptDeduplicationHelper.checkReceiptDuplicate(
                firestore: ref.read(firestoreProvider),
                receiptNumber: widget.receiptNumber,
                companySlug: primaryCompanySlug,
                isMultiScan: true,
              );
              return dupCheck.isDuplicate ? dupCheck.rejectionMessage : null;
            },
            createReceipt: (entry) {
              final receipt = ref
                  .read(firestoreProvider)
                  .collection('receipts_transactions')
                  .doc(entry.receiptId);
              final data = _receiptDataFor(_qualificationFor(entry));
              return widget.photos?.saveReceipt(receipt, data) ?? receipt.set(data);
            },
            claim: (entry) {
              final q = _qualificationFor(entry);
              return runClaimWithSingleRetry(() => ref.read(companyGiftsServiceProvider).claimCampaignPrizes(
                    eventId: entry.campaignId,
                    receiptId: entry.receiptId,
                    receiptPatch: _claimPatchFor(q),
                    decrements: _decrementsFor(q),
                  ));
            },
          );
      if (primaryCompanySlug.isNotEmpty && !MultiCampaignClaimRunner.started(entries)) {
        final dupMessage = await ops.duplicateMessage();
        if (dupMessage != null) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                dupMessage,
                style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
              ),
              backgroundColor: colorScheme.onSecondaryContainer,
              behavior: SnackBarBehavior.floating,
              duration: const Duration(seconds: 5),
            ),
          );
          setState(() => _isClaiming = false);
          return;
        }
      }

      final runner = MultiCampaignClaimRunner(
        createReceipt: ops.createReceipt,
        claim: ops.claim,
      );
      final allDone = await runner.run(entries);
      if (!mounted) return;

      if (!allDone) {
        setState(() => _isClaiming = false);
        final claimed = entries
            .where((e) => e.stage == MultiCampaignClaimStage.claimed)
            .map((e) => e.campaignName)
            .toList();
        final failed = entries.where((e) => !e.done).toList();
        final lines = <String>[
          if (claimed.isNotEmpty) (isAr ? 'اتصرف: ' : 'Claimed: ') + claimed.join(isAr ? '، ' : ', '),
          for (final e in failed)
            '${isAr ? 'لم يُصرف' : 'Not claimed'} «${e.campaignName}»: '
                '${AppErrorHandler.claimFailureMessage(e.error)}',
        ];
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(lines.join('\n'), style: GoogleFonts.cairo()),
            backgroundColor: Theme.of(context).colorScheme.error,
            duration: const Duration(seconds: 8),
          ),
        );
        return;
      }

      // Only campaigns the server claimed go into the winner message.
      final allAwardedPrizeSummaries = entries
          .where((e) => e.stage == MultiCampaignClaimStage.claimed)
          .map((e) => e.prizeSummary)
          .toList();
      final pendingConsumingCampaigns = entries
          .where((e) => e.stage == MultiCampaignClaimStage.deferred)
          .map((e) => e.campaignName)
          .toList();

      // Dispatch automated celebratory WhatsApp winner message
      final isAnyCampaignWhatsAppEnabled = widget.qualifiedCampaigns.any((q) => q.campaign.enableWhatsAppWinnerNotification);
      Future<WhatsAppGatewayResult?>? whatsappFuture;
      if (isAnyCampaignWhatsAppEnabled &&
          widget.customerPhone.isNotEmpty &&
          allAwardedPrizeSummaries.isNotEmpty) {
        final firstCampaign = widget.qualifiedCampaigns.first;
        final combinedPrizeName = allAwardedPrizeSummaries.join(' + ');
        whatsappFuture = ref.read(whatsappWinnerNotificationServiceProvider).sendWinnerNotification(
          toPhone: widget.customerPhone,
          prizeName: combinedPrizeName,
          customerName: widget.customerName,
          retailChain: firstCampaign.campaign.retailChainName,
          branchName: firstCampaign.resolvedBranchName,
          companyName: firstCampaign.campaign.targetCompany,
          receiptNumber: widget.receiptNumber,
          companySlug: firstCampaign.campaign.companySlug,
          isEnabledForCampaign: isAnyCampaignWhatsAppEnabled,
        );
      }

      if (!mounted) return;

      setState(() {
        _isClaiming = false;
        _isClaimed = true;
      });

      // Show celebratory completion
      final strings = AppStrings.fromLocale(Localizations.localeOf(context).languageCode);
      final pendingNote = pendingConsumingCampaigns.isEmpty
          ? ''
          : (Localizations.localeOf(context).languageCode == 'ar'
              ? 'محفوظة للمطالبة من الفاتورة: ${pendingConsumingCampaigns.join('، ')}'
              : 'Saved for claiming from the receipt: ${pendingConsumingCampaigns.join(', ')}');
      await showWinnerCelebrationDialog(
        context: context,
        prizeName: [
          if (allAwardedPrizeSummaries.isNotEmpty) allAwardedPrizeSummaries.map(strings.shownReward).join('\n• '),
          if (pendingNote.isNotEmpty) pendingNote,
        ].join('\n'),
        isVoucher: widget.qualifiedCampaigns.any((q) => q.resolvedIsVoucher),
        recipientPhone: widget.customerPhone.trim().isNotEmpty ? widget.customerPhone : null,
        whatsappEnabled: isAnyCampaignWhatsAppEnabled,
        whatsappDispatchFuture: whatsappFuture,
        onNextCustomer: () {},
      );

      widget.onDisbursalCompleted?.call();
      if (mounted) {
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _isClaiming = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppErrorHandler.claimFailureMessage(e),
            style: GoogleFonts.cairo(),
          ),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final app = RepAppScope.of(context);
    final activeCountry = ref.watch(activeCountryProvider);

    final totalGiftsCount = widget.qualifiedCampaigns.fold<int>(
      0,
      (acc, q) => acc + q.totalAwardedItemsCount,
    );

    return PopScope(
      canPop: !_isClaiming && !_claimRetryPending,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _requestLeave();
      },
      child: Scaffold(
        backgroundColor: colorScheme.surface,
        appBar: AppBar(
          title: Text(
            RepTitle.prizes.or(context, isAr ? 'سلة الجوائز الشاملة المجمعة' : 'Consolidated Prize Basket'),
            style: GoogleFonts.cairo(fontWeight: FontWeight.bold, fontSize: 18),
          ),
          centerTitle: true,
          // TAG-292: the phone's status bar icons follow this colour, and a
          // transparent one counts as dark.
          backgroundColor: app ? colorScheme.surface : Colors.transparent,
          elevation: 0,
          scrolledUnderElevation: app ? 0 : null,
          leading: IconButton(
            icon: Icon(
              app || !isAr ? Icons.arrow_back_rounded : Icons.arrow_forward_rounded,
            ),
            tooltip: isAr ? 'الرجوع لرفع الفاتورة' : 'Back to Upload',
            onPressed: (_isClaiming || _isClaimed) ? null : _requestLeave,
          ),
          actions: [
            // The app has the back arrow only; it does the same.
            if (!app) Padding(
              padding: const EdgeInsetsDirectional.only(end: 8),
              child: TextButton.icon(
                onPressed: (_isClaiming || _isClaimed) ? null : _requestLeave,
                icon: const Icon(Icons.close_rounded, size: 20),
                label: Text(
                  isAr ? 'إلغاء' : 'Cancel',
                  style: GoogleFonts.cairo(fontWeight: FontWeight.bold, fontSize: 13),
                ),
                style: TextButton.styleFrom(
                  foregroundColor: colorScheme.error,
                ),
              ),
            ),
          ],
        ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: FadeTransition(
              opacity: _fadeAnimation,
              child: ScaleTransition(
                scale: _scaleAnimation,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Header celebration banner
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              colorScheme.primary,
                              colorScheme.primary.withValues(alpha: 0.8),
                              colorScheme.secondary,
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(24),
                          boxShadow: [
                            BoxShadow(
                              color: colorScheme.primary.withValues(alpha: 0.25),
                              blurRadius: 18,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: Column(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.2),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.stars_rounded,
                                size: 44,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              isAr ? 'تهانينا! الفاتورة مؤهلة في عدة عروض' : 'Congratulations! Multi-Campaign Winner',
                              style: GoogleFonts.cairo(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              isAr
                                  ? 'استوفت هذه الفاتورة شروط (${widget.qualifiedCampaigns.length}) عروض متزامنة، واستحقت ($totalGiftsCount) جوائز فورية!'
                                  : 'This receipt qualifies for (${widget.qualifiedCampaigns.length}) concurrent campaigns with ($totalGiftsCount) total prizes!',
                              style: GoogleFonts.cairo(
                                fontSize: 13,
                                color: Colors.white.withValues(alpha: 0.9),
                              ),
                              textAlign: TextAlign.center,
                            ),
                            if (widget.receiptNumber.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  '${isAr ? 'رقم الفاتورة' : 'Receipt #'}: ${widget.receiptNumber}',
                                  // TAG-269: the rep app carries Cairo only.
                                  style: (RepAppScope.of(context) ? GoogleFonts.cairo : GoogleFonts.robotoMono)(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Itemized cards for each qualified campaign
                      ...widget.qualifiedCampaigns.map((q) => _buildCampaignCard(context, q, isAr, activeCountry)),

                      const SizedBox(height: 24),

                      // Grand action button
                      FilledButton.icon(
                        onPressed: (_isClaiming || _isClaimed) ? null : _handleConfirmAllDisbursals,
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          backgroundColor: colorScheme.tertiary,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(18),
                          ),
                          elevation: 4,
                        ),
                        icon: _isClaiming
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
                              )
                            : const Icon(Icons.check_circle_rounded, size: 24),
                        label: Text(
                          _isClaiming
                              ? RepLabel.giving.or(context, isAr ? 'جاري تسليم الجوائز وخصم المخزون...' : 'Disbursing prizes...')
                              : _claimRetryPending
                                  ? RepLabel.retry.or(context, isAr
                                      ? 'إعادة المحاولة للعروض اللي ماتصرفتش'
                                      : 'Retry the offers not claimed')
                                  : RepLabel.giveAll.or(context, isAr
                                      ? 'تأكيد وتسليم كافة الجوائز ($totalGiftsCount جوائز)'
                                      : 'Confirm & Disburse All ($totalGiftsCount Prizes)'),
                          style: GoogleFonts.cairo(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Secondary Return / Retake Receipt Button
                      OutlinedButton.icon(
                        onPressed: (_isClaiming || _isClaimed) ? null : _requestLeave,
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          foregroundColor: colorScheme.onSurfaceVariant,
                          side: BorderSide(
                            color: colorScheme.outline.withValues(alpha: 0.5),
                            width: 1.5,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(18),
                          ),
                        ),
                        icon: Icon(
                          app || !isAr ? Icons.arrow_back_rounded : Icons.arrow_forward_rounded,
                          size: 20,
                        ),
                        label: Text(
                          RepLabel.newReceipt.or(
                            context,
                            isAr
                                ? 'الرجوع وتصوير / رفع فاتورة أخرى'
                                : 'Back to Upload / Retake Receipt',
                          ),
                          style: GoogleFonts.cairo(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

  Widget _buildCampaignCard(
    BuildContext context,
    CampaignQualificationResult q,
    bool isAr,
    dynamic activeCountry,
  ) {
    final strings = AppStrings.fromLocale(Localizations.localeOf(context).languageCode);
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final campaignSlots = _voucherSlots.where((s) => s.campaignId == q.campaign.id).toList();

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: colorScheme.primary.withValues(alpha: 0.3),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Campaign title banner
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: colorScheme.primaryContainer.withValues(alpha: 0.4),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: colorScheme.primary,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.card_giftcard_rounded, size: 18, color: Colors.white),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        q.campaign.eventName,
                        style: GoogleFonts.cairo(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: colorScheme.onSurface,
                        ),
                      ),
                      if (q.resolvedBranchName != null && q.resolvedBranchName!.isNotEmpty)
                        Text(
                          '${isAr ? 'الفرع المعتمد' : 'Branch'}: ${q.resolvedBranchName}',
                          style: GoogleFonts.cairo(
                            fontSize: 11,
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: colorScheme.tertiaryContainer,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: colorScheme.tertiaryFixedDim),
                  ),
                  child: Text(
                    isAr ? 'مؤهل للفوز' : 'Qualified',
                    style: GoogleFonts.cairo(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: colorScheme.onTertiaryFixedVariant,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Prize and voucher breakdown
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (q.matchedRules.isNotEmpty)
                  ...q.matchedRules.map((r) {
                    final isVoucher = r.rule.rewardType == 'voucher' || r.totalRewardAmount > 0;
                    return Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: isVoucher
                            ? colorScheme.secondaryContainer.withValues(alpha: 0.5)
                            : colorScheme.surface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: isVoucher
                              ? colorScheme.primaryFixedDim
                              : colorScheme.primary.withValues(alpha: 0.2),
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: isVoucher
                                  ? colorScheme.secondaryContainer
                                  : colorScheme.primary.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(
                              isVoucher
                                  ? Icons.confirmation_number_outlined
                                  : Icons.redeem_rounded,
                              size: 22,
                              color: isVoucher ? colorScheme.onSecondaryContainer : colorScheme.primary,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  strings.shownReward(r.formattedPrizeSummary),
                                  style: GoogleFonts.cairo(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.bold,
                                    color: colorScheme.onSurface,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Padding(
                                      padding: const EdgeInsets.only(top: 2),
                                      child: Icon(
                                        Icons.check_circle_outline_rounded,
                                        size: 13,
                                        color: colorScheme.tertiary,
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    Expanded(
                                      child: Text(
                                        isAr ? r.qualifyingReasonText : r.qualifyingReasonTextEn,
                                        style: GoogleFonts.cairo(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w500,
                                          color: colorScheme.onSurfaceVariant,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                // TAG-139: the gift chips sit under the title and the
                                // reason at the card's full width; beside them they
                                // squeezed the reason to a word per line at 375dp.
                                if (r.multipliedLinkedGifts.isNotEmpty) ...[
                                  const SizedBox(height: 8),
                                  Wrap(
                                    spacing: 4,
                                    runSpacing: 4,
                                    children: r.multipliedLinkedGifts.map((g) {
                                      return Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: g.isVoucher ? colorScheme.secondaryContainer : colorScheme.surfaceContainerHighest,
                                          borderRadius: BorderRadius.circular(6),
                                          border: Border.all(
                                            color: g.isVoucher ? colorScheme.secondaryFixedDim : colorScheme.outlineVariant,
                                          ),
                                        ),
                                        child: Text(
                                          '${g.quantity} × ${g.giftName}',
                                          style: GoogleFonts.cairo(
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.bold,
                                            color: g.isVoucher ? colorScheme.onSecondaryContainer : colorScheme.onSurface,
                                          ),
                                        ),
                                      );
                                    }).toList(),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  })
                else
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: q.resolvedIsVoucher
                          ? colorScheme.secondaryContainer.withValues(alpha: 0.5)
                          : colorScheme.surface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: q.resolvedIsVoucher
                            ? colorScheme.primaryFixedDim
                            : colorScheme.primary.withValues(alpha: 0.2),
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: q.resolvedIsVoucher
                                ? colorScheme.secondaryContainer
                                : colorScheme.primary.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            q.resolvedIsVoucher
                                ? Icons.confirmation_number_outlined
                                : Icons.redeem_rounded,
                            size: 22,
                            color: q.resolvedIsVoucher ? colorScheme.onSecondaryContainer : colorScheme.primary,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                strings.shownReward(q.designatedPrize),
                                style: GoogleFonts.cairo(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.bold,
                                  color: colorScheme.onSurface,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Padding(
                                    padding: const EdgeInsets.only(top: 2),
                                    child: Icon(
                                      Icons.check_circle_outline_rounded,
                                      size: 13,
                                      color: colorScheme.tertiary,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  Expanded(
                                    child: Text(
                                      isAr
                                          ? (q.qualifyingSpend > 0
                                              ? 'استحقاق لتجاوز الحد الأدنى للمشتريات (${q.qualifyingSpend.toInt()} ج.م)'
                                              : 'استحقاق استيفاء شروط العرض')
                                          : (q.qualifyingSpend > 0
                                              ? 'Qualified for exceeding min spend (${q.qualifyingSpend.toInt()} EGP)'
                                              : 'Qualified for fulfilling promo criteria'),
                                      style: GoogleFonts.cairo(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w500,
                                        color: colorScheme.onSurfaceVariant,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              if (q.resolvedLinkedGifts.isNotEmpty) ...[
                                const SizedBox(height: 6),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 4,
                                  children: q.resolvedLinkedGifts.map((g) {
                                    return Chip(
                                      label: Text(
                                        '${g.quantity} × ${g.giftName}',
                                        style: GoogleFonts.cairo(fontSize: 11, fontWeight: FontWeight.bold),
                                      ),
                                      visualDensity: VisualDensity.compact,
                                      backgroundColor: g.isVoucher ? colorScheme.secondaryContainer : colorScheme.surface,
                                      side: BorderSide(color: colorScheme.outlineVariant),
                                      padding: EdgeInsets.zero,
                                    );
                                  }).toList(),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                // Voucher serial inputs if required
                if (campaignSlots.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  const Divider(height: 1),
                  const SizedBox(height: 12),
                  Text(
                    isAr ? 'أرقام السيريال لكروت الفواتشر:' : 'Voucher Serial Numbers:',
                    style: GoogleFonts.cairo(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ...campaignSlots.map((slot) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: TextFormField(
                          controller: slot.controller,
                          focusNode: slot.focusNode,
                          keyboardType: TextInputType.text,
                          decoration: InputDecoration(
                            isDense: true,
                            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                            labelText: '${slot.giftName} (#${slot.indexInBundle + 1})',
                            hintText: isAr ? 'أدخل رقم السيريال المطبوع على الكارت' : 'Enter voucher serial',
                            prefixIcon: const Icon(Icons.qr_code_scanner_rounded, size: 18),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                            filled: true,
                            fillColor: colorScheme.surface,
                          ),
                        ),
                      )),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
