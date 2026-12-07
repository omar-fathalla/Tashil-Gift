import '../../../core/utils/receipt_date_window.dart';
import 'event_model.dart';

/// C-05: what the admin sees before a campaign is published, and the risky
/// settings worth a second look. Pure: no Firestore, no widgets.
enum ReviewLevel { danger, warning, info }

class ReviewWarning {
  final ReviewLevel level;
  final String message;
  const ReviewWarning(this.level, this.message);
}

class CampaignActivationReview {
  /// Label used for stock rows that are not tied to one branch.
  static const String generalPool = 'كل الفروع (رصيد عام)';

  final EventModel event;
  final bool isNew;
  final Map<String, List<AllocatedPrize>> stockByBranch;
  final List<ReviewWarning> warnings;

  /// TAG-112: an edited campaign that is off, not stopped by an admin
  /// (pausedManually) and whose dates cover today (Cairo day). The review then
  /// offers «حفظ وتفعيل دلوقتي» instead of waiting for the 00:10 job.
  final bool canActivateNow;

  const CampaignActivationReview._(this.event, this.isNew, this.stockByBranch, this.warnings,
      {this.canActivateNow = false});

  int get totalAllocated => event.allocatedPrizes.fold(0, (s, p) => s + p.allocatedQuantity);
  int get totalRemaining => event.allocatedPrizes.fold(0, (s, p) => s + p.remainingQuantity);
  bool get hasDanger => warnings.any((w) => w.level == ReviewLevel.danger);

  static String _branchOf(AllocatedPrize p) {
    final name = p.branchName.trim();
    if (name.isNotEmpty) return name;
    return p.branchId.trim().isEmpty ? generalPool : p.branchId;
  }

  static String _num(double v) => v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(2);

  /// yyyy-MM-dd of [d], which must already be a calendar day
  /// (see [campaignFirstDay] / [campaignLastDay] / [cairoCalendarDay]).
  static String _day(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  /// [willBeActive]: the campaign is live right after saving (a new campaign
  /// is created active; an edit keeps its current state).
  /// [pausedManually]: TAG-18, an admin turned it off from the dashboard switch,
  /// so the daily auto-activate will not turn it on.
  factory CampaignActivationReview.of(
    EventModel e, {
    required bool isNew,
    bool? willBeActive,
    bool? pausedManually,
    DateTime? now,
  }) {
    final today = now ?? DateTime.now();
    final active = willBeActive ?? (isNew ? true : e.isActive);
    final byBranch = <String, List<AllocatedPrize>>{};
    for (final p in e.allocatedPrizes) {
      byBranch.putIfAbsent(_branchOf(p), () => []).add(p);
    }

    final w = <ReviewWarning>[];
    if (e.eventName.trim().isEmpty) {
      w.add(const ReviewWarning(ReviewLevel.danger, 'اسم الحملة فاضي.'));
    }
    if (e.companySlug.trim().isEmpty) {
      w.add(const ReviewWarning(ReviewLevel.danger, 'معرّف الشركة في الرابط فاضي؛ روابط الحملة مش هتشتغل.'));
    }

    // Dates.
    if (active && (e.startDate == null || e.endDate == null)) {
      final missing = [
        if (e.startDate == null) 'تاريخ البداية',
        if (e.endDate == null) 'آخر يوم في الحملة',
      ].join(' و');
      w.add(ReviewWarning(ReviewLevel.danger,
          'لم يتم تحديد $missing. الحملة مفعّلة، لذلك ستبقى مفتوحة بلا حد زمني وتُقبل الفواتير بأي تاريخ.'));
    }
    // TAG-97: every day here is a Cairo calendar day. The form stores the
    // picked day as Cairo 00:00 (a UTC instant on the previous day), and the
    // admin device may not be on Cairo time.
    final todayDay = cairoCalendarDay(today);
    final end = campaignLastDay(e.endDate);
    final start = campaignFirstDay(e.startDate);
    if (end != null) {
      if (end.isBefore(todayDay)) {
        w.add(ReviewWarning(ReviewLevel.danger,
            'آخر يوم في الحملة (${_day(end)}) فات؛ الإغلاق التلقائي هيقفلها ومش هتقبل فواتير.'));
      }
    }
    if (start != null) {
      if (start.isAfter(todayDay)) {
        w.add(ReviewWarning(ReviewLevel.info,
            'الحملة تبدأ يوم ${_day(start)}؛ الفواتير قبل اليوم ده هتترفض.'));
      }
    }

    // Conditions.
    final hasRules = e.promotionalRules.isNotEmpty;
    if (e.minimumSpend <= 0 && e.requiredProducts.where((p) => p.trim().isNotEmpty).isEmpty && !hasRules) {
      w.add(const ReviewWarning(ReviewLevel.danger,
          'مفيش أي شرط (لا حد أدنى للشراء ولا منتجات مطلوبة ولا قواعد)؛ أي فاتورة هتبقى مؤهلة.'));
    }
    for (final r in e.promotionalRules) {
      final title = r.ruleTitle.trim().isNotEmpty ? r.ruleTitle.trim() : r.id;
      if (r.conditionType != 'by_quantity' && r.minSpend <= 0) {
        w.add(ReviewWarning(ReviewLevel.warning, 'القاعدة "$title" حدها الأدنى للشراء صفر.'));
      }
      if (r.conditionType == 'by_quantity' && r.minQuantity <= 0) {
        w.add(ReviewWarning(ReviewLevel.warning, 'القاعدة "$title" الحد الأدنى للكمية فيها صفر.'));
      }
      final scoped = r.requiredBrands.any((b) => b.trim().isNotEmpty) ||
          r.selectedBarcodes.any((b) => b.trim().isNotEmpty) ||
          r.selectedProductNames.any((b) => b.trim().isNotEmpty) ||
          r.selectedProductIds.any((b) => b.trim().isNotEmpty) ||
          r.triggerProduct.trim().isNotEmpty;
      if (!scoped) {
        w.add(ReviewWarning(ReviewLevel.warning, 'القاعدة "$title" مش مربوطة بأي منتج؛ أي صنف في الفاتورة بيتحسب.'));
      }
    }
    // TAG-78: spend rules form one ladder (top tier + one remainder tier) only
    // when their product lists are identical. Overlapping but different lists
    // are separate offers, and the low one can repeat on the whole receipt.
    if (e.spendLadderMode != 'consuming') {
      final spend = e.promotionalRules.where((r) =>
          r.conditionType != 'by_quantity' && r.conditionType != 'combo_spend' && r.minSpend > 0 &&
          r.selectedBarcodes.any((b) => b.trim().isNotEmpty)).toList();
      Set<String> codes(PromotionalRuleItem r) =>
          r.selectedBarcodes.map((b) => b.trim()).where((b) => b.isNotEmpty).toSet();
      String label(PromotionalRuleItem r) => r.ruleTitle.trim().isNotEmpty ? r.ruleTitle.trim() : r.id;
      final reported = <String>{};
      for (var i = 0; i < spend.length; i++) {
        for (var j = i + 1; j < spend.length; j++) {
          final a = codes(spend[i]), b = codes(spend[j]);
          if (a.length == b.length && a.containsAll(b)) continue;
          if (a.intersection(b).isEmpty) continue;
          final key = '${spend[i].id}|${spend[j].id}';
          if (!reported.add(key)) continue;
          final onlyA = a.difference(b).length, onlyB = b.difference(a).length;
          w.add(ReviewWarning(ReviewLevel.warning,
              'القاعدتين "${label(spend[i])}" و"${label(spend[j])}" بيشتركوا في منتجات بس لستة المنتجات مش متطابقة '
              '($onlyA صنف في الأولى بس، و$onlyB في التانية بس). كده مش هيتحسبوا سلم شرائح واحد، وكل قاعدة '
              'هتتحسب لوحدها وممكن تتكرر على الفاتورة. خلّي قواعد الإنفاق بنفس المنتجات.'));
        }
      }
    }
    if (e.allowMultipleChances && e.maxChancesPerReceipt <= 0) {
      w.add(const ReviewWarning(ReviewLevel.warning,
          'تعدد الفرص مفعّل من غير حد أقصى للفرص في الفاتورة الواحدة.'));
    }

    // TAG-45 (Mohamed, 25 Nov): no stock warnings when creating or editing a
    // campaign (no stock distributed, sold-out rows, branches without stock,
    // tier gifts without a matching stock row). Stock is managed on its own
    // screens and the server still decides every claim.

    // Behaviour worth knowing about.
    if (e.customPrompt.trim().isEmpty) {
      w.add(const ReviewWarning(ReviewLevel.warning, 'تعليمات قراءة الفواتير بالذكاء الاصطناعي فاضية.'));
    }
    if (e.enableWhatsAppWinnerNotification) {
      w.add(const ReviewWarning(ReviewLevel.info, 'هيتبعت للفائزين رسالة واتساب تلقائيًا.'));
    }
    if (e.allowComplementaryReceipts) {
      w.add(const ReviewWarning(ReviewLevel.info, 'الفواتير التكميلية مسموحة (أكتر من فاتورة لنفس العميل).'));
    }
    // TAG-18: an off campaign whose dates cover today or later.
    if (!active && end != null) {
      if (!end.isBefore(todayDay)) {
        if (pausedManually ?? e.pausedManually) {
          w.add(const ReviewWarning(ReviewLevel.warning,
              'الحملة متوقفة يدويًا، فمش هتتفعّل تلقائيًا في مواعيدها. لو عايزها تشتغل، فعّلها من مفتاح الحالة في لوحة التحكم.'));
        } else if (start != null) {
          final tomorrow = DateTime(todayDay.year, todayDay.month, todayDay.day + 1);
          final on = start.isAfter(todayDay) ? start : tomorrow;
          final openToday = !isNew && !start.isAfter(todayDay);
          w.add(ReviewWarning(ReviewLevel.info, openToday
              ? 'الحملة متوقفة دلوقتي، وهتتفعّل تلقائيًا يوم ${_day(on)} الساعة 12:10 بعد نص الليل. لو عايزها تشتغل من دلوقتي، اختار «حفظ وتفعيل دلوقتي».'
              : 'الحملة متوقفة دلوقتي، وهتتفعّل تلقائيًا يوم ${_day(on)} الساعة 12:10 بعد نص الليل. لو عايزها تشتغل قبل كده، فعّلها من مفتاح الحالة في لوحة التحكم.'));
        }
      }
    }
    if (active) {
      w.add(ReviewWarning(ReviewLevel.info,
          isNew ? 'الحملة هتتفعّل وتظهر للمندوبين والفروع فورًا.' : 'الحملة مفعّلة؛ التعديل هيوصل للمندوبين والفروع فورًا.'));
    }

    w.sort((a, b) => a.level.index.compareTo(b.level.index));
    // TAG-112: same rule as the nightly auto-activate (Cairo window, both
    // dates set, not paused by an admin), offered only on an edit.
    final canActivateNow = !isNew &&
        !active &&
        !(pausedManually ?? e.pausedManually) &&
        start != null &&
        end != null &&
        !start.isAfter(todayDay) &&
        !end.isBefore(todayDay);
    return CampaignActivationReview._(e, isNew, byBranch, w, canActivateNow: canActivateNow);
  }

  /// Arabic name of the prize game (the stored value is an internal code).
  static String gameLabel(String gameType) => switch (gameType) {
        'wheel' => 'عجلة الحظ',
        'scratch' => 'امسح واربح',
        'directGift' => 'هدية فورية مباشرة',
        'chooseGift' => 'اختر هديتك',
        _ => 'حسب إعداد الحملة',
      };

  /// One line per rule, for the summary.
  static String describeRule(PromotionalRuleItem r) {
    final title = r.ruleTitle.trim().isNotEmpty ? r.ruleTitle.trim() : r.id;
    final scope = [
      ...r.requiredBrands.where((b) => b.trim().isNotEmpty),
      ...r.selectedProductNames.where((b) => b.trim().isNotEmpty),
    ];
    final cond = r.conditionType == 'by_quantity'
        ? 'كمية ${r.minQuantity} على الأقل'
        : 'شراء بـ ${_num(r.minSpend)} على الأقل${r.maxSpend != null ? ' وحتى ${_num(r.maxSpend!)}' : ''}';
    // TAG-128: «every company product except the items of rule X».
    final productScope = r.productScope;
    if (productScope != null) {
      return '$title: $cond من كل منتجات الشركة ما عدا أصناف: ${productScope.excludeRuleIds.join('، ')}';
    }
    final products = scope.isEmpty
        ? (r.selectedBarcodes.isNotEmpty ? ' (${r.selectedBarcodes.length} باركود)' : '')
        : ' من: ${scope.take(4).join('، ')}${scope.length > 4 ? '…' : ''}';
    return '$title: $cond$products';
  }
}
