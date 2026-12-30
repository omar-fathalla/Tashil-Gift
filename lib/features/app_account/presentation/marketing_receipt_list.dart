import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/tokens.dart';
import '../../../core/design/widgets/sheets.dart';
import '../../../core/localization/app_strings.dart';
import '../../../core/localization/rep_label.dart';
import '../../../core/services/e2e_semantics.dart';
import '../domain/marketing_models.dart';
import '../domain/marketing_store.dart';
import 'marketing_cards.dart';
import 'marketing_parts.dart';
import 'marketing_receipt_page.dart';

/// The receipts of a branch, by day and status, for any page that lists them.
mixin MarketingReceiptList<W extends ConsumerStatefulWidget>
    on ConsumerState<W> {
  /// A Cairo day; null: every day.
  DateTime? receiptDay;
  MarketingStatus? receiptStatus;

  ReceiptQuery receiptQuery(MarketingStore store);

  Future<void> loadReceipts({bool older = false}) {
    final store = ref.read(marketingStoreProvider);
    return store.loadReceipts(
      receiptQuery(store),
      wanted: receiptStatus,
      older: older,
    );
  }

  /// After coming back to the app. A list that was read further down stays as
  /// it is.
  Future<void> reloadReceipts() async {
    final store = ref.read(marketingStoreProvider);
    final list = store.receipts(receiptQuery(store)).data;
    if ((list?.items.length ?? 0) <= MarketingStore.pageSize) {
      await loadReceipts();
    }
  }

  /// The filters, the receipts that pass them and the way to the older ones.
  List<Widget> receiptItems(
    AppStrings strings,
    MarketingStore store, {
    Widget? campaignField,
  }) {
    final query = receiptQuery(store);
    final answer = store.receipts(query);
    final data = answer.data;
    final shown = [
      for (final r in data?.items ?? const <MarketingReceipt>[])
        if (receiptStatus == null || r.status == receiptStatus) r,
    ];
    return [
      Row(
        spacing: TashilSpacing.md,
        children: [
          if (campaignField != null) Expanded(child: campaignField),
          Expanded(
            child: MarketingPickField(
              id: E2eIds.marketingPickDay,
              label: strings.marketingDay,
              value: _dayName(context, strings, store),
              onTap: () => _pickDay(strings, store),
            ),
          ),
        ],
      ),
      Wrap(
        spacing: TashilSpacing.sm,
        children: [
          for (final s in [MarketingStatus.accepted, MarketingStatus.rejected])
            FilterChip(
              label: Text(marketingStatusText(strings, s)),
              selected: receiptStatus == s,
              onSelected: (on) {
                setState(() => receiptStatus = on ? s : null);
                // The pages so far may hold few of them.
                if (on &&
                    data != null &&
                    data.hasMore &&
                    data.items.where((r) => r.status == s).length <
                        MarketingStore.enoughRows) {
                  unawaited(loadReceipts(older: true));
                }
              },
            ),
        ],
      ),
      MarketingAsk(
        key: ValueKey(('receipts', store.branch?.id)),
        of: query,
        needed: store.isStale(answer),
        ask: loadReceipts,
        child: data == null
            ? MarketingNoData(
                answer: answer,
                onRetry: () => unawaited(loadReceipts()),
              )
            : Text(
                shown.isEmpty && !data.hasMore
                    ? strings.marketingNoReceipts
                    : strings.marketingReceipts(
                        shown.length,
                        more: data.hasMore,
                      ),
                style: Theme.of(context).textTheme.titleMedium,
              ),
      ),
      for (final r in shown)
        MarketingReceiptCard(
          key: ValueKey(r.id),
          receipt: r,
          campaign: store.campaign(r.campaignId),
          showDay: receiptDay == null,
        ),
      if (data != null) ...[
        if (data.hasMore)
          Center(
            child: Semantics(
              identifier: E2eIds.marketingOlder,
              child: FilledButton.tonal(
                key: const ValueKey(E2eIds.marketingOlder),
                onPressed: answer.loading
                    ? null
                    : () => unawaited(loadReceipts(older: true)),
                child: Text(strings.marketingOlder),
              ),
            ),
          ),
        MarketingFreshness(
          answer: answer,
          onRetry: () => unawaited(loadReceipts()),
        ),
        MarketingNote(
          strings.marketingUnknownBranch,
          icon: Icons.info_outline_rounded,
        ),
      ],
    ];
  }

  String _dayName(
    BuildContext context,
    AppStrings strings,
    MarketingStore store,
  ) {
    final day = receiptDay, today = store.today;
    if (day == null) return strings.repGivenAll;
    if (day == today) return RepLabel.today.or(context, strings.todayShortcut);
    if (day == DateTime(today.year, today.month, today.day - 1)) {
      return strings.repGivenYesterday;
    }
    return marketingDate(day);
  }

  Future<void> _pickDay(AppStrings strings, MarketingStore store) async {
    final today = store.today;
    final yesterday = DateTime(today.year, today.month, today.day - 1);
    final other =
        receiptDay != null && receiptDay != today && receiptDay != yesterday;
    final picked = await showActionSheet<Future<(DateTime?,)?> Function()>(
      context: context,
      title: strings.marketingDay,
      groups: [
        [
          SheetAction(
            label: RepLabel.today.or(context, strings.todayShortcut),
            value: () async => (today,),
            selected: receiptDay == today,
          ),
          SheetAction(
            label: strings.repGivenYesterday,
            value: () async => (yesterday,),
            selected: receiptDay == yesterday,
          ),
          SheetAction(
            label: strings.repGivenAll,
            value: () async => (null,),
            selected: receiptDay == null,
          ),
          SheetAction(
            label: strings.marketingOtherDay,
            selected: other,
            value: () async {
              final day = await showDatePicker(
                context: context,
                initialDate: receiptDay ?? today,
                firstDate: DateTime(today.year - 1, today.month, today.day),
                lastDate: today,
                initialEntryMode: DatePickerEntryMode.calendarOnly,
              );
              return day == null
                  ? null
                  : (DateTime(day.year, day.month, day.day),);
            },
          ),
        ],
      ],
    );
    if (picked == null || !mounted) return;
    final day = await picked();
    if (day != null && mounted) setState(() => receiptDay = day.$1);
  }
}
