import 'dart:math' as math;

import 'package:flutter/services.dart' show HapticFeedback;
import 'package:material_ui/material_ui.dart';

import '../../../../core/design/m3_scope.dart';
import '../../../../core/design/tokens.dart';
import '../../../../core/design/widgets/dialogs.dart';
import '../../../../core/design/widgets/loading_indicator.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../core/services/branch_quota.dart';
import '../../../../core/services/e2e_semantics.dart';
import '../../../../core/utils/arabic_numbers_utils.dart';
import '../../../admin/domain/event_model.dart';
import '../../../client_portal/presentation/widgets/quiet_line.dart';
import '../../domain/balance_editor.dart';
import '../../domain/branch_stock_report.dart';
import '../../domain/portal_branch_filter.dart';
import 'phone_parts.dart';

/// TAG-327: the agency changes the quota of every gift in every branch of one
/// campaign. Numbers typed here stay on the phone until they are saved.
const int _maxQuota = 9999999;

/// Whether the phone may change [event]. Stock that every branch shares is
/// changed on the web only: giving one branch its own ends the shared one.
bool phoneMayEdit(EventModel event, BranchStock stock) =>
    !event.allocatedPrizes.any((p) => p.isGeneral) &&
    !PortalBranchFilter.sharesStock(event) &&
    stock.allBranches.any((b) => !BranchQuota.sharedStockBranchNames.contains(b));

/// The branches of [event], each with all its gifts. [locked]: the server did
/// not confirm the numbers, or a save is running.
class PhoneBalanceCards extends StatelessWidget {
  const PhoneBalanceCards({
    super.key,
    required this.event,
    required this.stock,
    required this.editor,
    required this.strings,
    required this.locked,
  });

  final EventModel event;
  final BranchStock stock;
  final BalanceEditor editor;
  final AppStrings strings;
  final bool locked;

  @override
  Widget build(BuildContext context) {
    final gifts = {for (final g in stock.effectiveGifts) BranchQuota.giftKey(g): g};
    final branches = <String, List<(BalanceCell, StockCell)>>{};
    for (final c in stock.cells) {
      final gift = gifts[c.giftKey];
      if (gift == null || c.eventId != event.id || BranchQuota.sharedStockBranchNames.contains(c.branchName)) continue;
      (branches[c.branchName] ??= []).add((
        BalanceCell(
          eventId: event.id,
          gift: gift,
          branchName: c.branchName,
          branchId: stock.branchIdByName[c.branchName] ?? '',
        ),
        c,
      ));
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        QuietLine(strings.agencyQuotaHint),
        for (final MapEntry(key: branch, value: cells) in branches.entries)
          _branch(branch, cells, open: branches.length == 1),
      ],
    );
  }

  Widget _branch(String branch, List<(BalanceCell, StockCell)> cells, {required bool open}) {
    var quota = 0, left = 0;
    for (final (_, c) in cells) {
      quota += c.allocated;
      left += (c.allocated - c.claimed).clamp(0, c.allocated);
    }
    final edited = editor.countIn(cells.map((c) => c.$1));
    return Card.filled(
      key: ValueKey('phone_branch_$branch'),
      clipBehavior: Clip.antiAlias,
      margin: const EdgeInsetsDirectional.only(bottom: TashilSpacing.sm),
      child: ExpansionTile(
        // Without its own, it keeps its state in the page's place.
        key: PageStorageKey('phone_open_$branch'),
        shape: const Border(),
        initiallyExpanded: open,
        title: Text(branch),
        subtitle: Text([
          strings.phoneLeftOf(phoneNumber(left), phoneNumber(quota)),
          if (edited > 0) strings.agencyEdits(phoneNumber(edited)),
        ].join(' · ')),
        childrenPadding: const EdgeInsetsDirectional.fromSTEB(TashilSpacing.lg, 0, TashilSpacing.lg, TashilSpacing.sm),
        children: [
          for (final (cell, c) in cells)
            _QuotaRow(
              key: ValueKey(E2eIds.quota(cell.key)),
              cell: cell,
              stored: cell.quotaIn(event),
              given: c.claimed,
              editor: editor,
              strings: strings,
              locked: locked,
            ),
        ],
      ),
    );
  }
}

class _QuotaRow extends StatelessWidget {
  const _QuotaRow({
    super.key,
    required this.cell,
    required this.stored,
    required this.given,
    required this.editor,
    required this.strings,
    required this.locked,
  });

  final BalanceCell cell;
  final int stored;
  final int given;
  final BalanceEditor editor;
  final AppStrings strings;
  final bool locked;

  void _set(int to) {
    HapticFeedback.selectionClick();
    editor.change(cell, stored: stored, to: to);
  }

  Future<void> _type(BuildContext context, int now) async {
    final typed = await showTashilDialog<int>(
      context: context,
      builder: (_) => M3Scope(
        child: _QuotaDialog(cell: cell, now: now, given: given, strings: strings),
      ),
    );
    if (typed != null) editor.change(cell, stored: stored, to: typed);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final change = editor.of(cell);
    final now = change?.to ?? stored;
    final muted = theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    final names = MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: TashilSpacing.xs,
        children: [
          Text(cell.gift.giftName, style: theme.textTheme.bodyLarge),
          Text(
            strings.agencyGivenAndLeft(phoneNumber(given), phoneNumber(math.max(now - given, 0))),
            style: muted,
          ),
          if (change?.movedFrom case final seen?)
            Text(
              strings.agencyMoved(phoneNumber(seen), phoneNumber(change!.from)),
              style: muted?.copyWith(color: theme.colorScheme.error),
            )
          else if (change != null)
            Text(
              strings.agencyWas(phoneNumber(change.from)),
              style: muted?.copyWith(color: theme.colorScheme.primary),
            ),
        ],
      ),
    );
    Widget step(IconData icon, String label, String id, int to, bool may) => Semantics(
          identifier: id,
          child: IconButton.outlined(
            key: ValueKey(id),
            tooltip: label,
            onPressed: locked || !may ? null : () => _set(to),
            icon: Icon(icon),
          ),
        );
    final number = Text(phoneNumber(now), style: theme.textTheme.titleMedium);
    final type = locked ? null : () => _type(context, now);
    final id = E2eIds.quotaNumber(cell.key);
    final buttons = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        step(Icons.remove, strings.agencyLess, E2eIds.quotaLess(cell.key), now - 1, now > given),
        Semantics(
          identifier: id,
          label: strings.phoneQuota,
          child: change == null
              ? TextButton(key: ValueKey(id), onPressed: type, child: number)
              : FilledButton.tonal(key: ValueKey(id), onPressed: type, child: number),
        ),
        step(Icons.add, strings.agencyMore, E2eIds.quotaMore(cell.key), now + 1, now < _maxQuota),
      ],
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: TashilSpacing.sm),
      child: LayoutBuilder(
        builder: (context, box) => phoneFitsTwo(context, box.maxWidth)
            ? Row(spacing: TashilSpacing.sm, children: [Expanded(child: names), buttons])
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  names,
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: FittedBox(fit: BoxFit.scaleDown, child: buttons),
                  ),
                ],
              ),
      ),
    );
  }
}

/// In a dialog, so the keyboard never covers the row or the save button.
class _QuotaDialog extends StatefulWidget {
  const _QuotaDialog({required this.cell, required this.now, required this.given, required this.strings});

  final BalanceCell cell;
  final int now;
  final int given;
  final AppStrings strings;

  @override
  State<_QuotaDialog> createState() => _QuotaDialogState();
}

class _QuotaDialogState extends State<_QuotaDialog> {
  late final _text = TextEditingController(text: '${widget.now}')
    ..selection = TextSelection(baseOffset: 0, extentOffset: '${widget.now}'.length);

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.strings;
    final typed = int.tryParse(_text.text);
    // The number that is there now may be below what was given (old data).
    final tooLow = typed != null && typed < widget.given && typed != widget.now;
    final done = typed == null || tooLow || typed > _maxQuota ? null : () => Navigator.pop(context, typed);
    return AlertDialog(
      scrollable: true,
      title: Text(widget.cell.gift.giftName),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: TashilSpacing.lg,
        children: [
          Text(widget.cell.branchName),
          Semantics(
            identifier: E2eIds.quotaField,
            child: TextField(
              key: const ValueKey(E2eIds.quotaField),
              controller: _text,
              autofocus: true,
              keyboardType: TextInputType.number,
              textDirection: TextDirection.ltr,
              maxLength: '$_maxQuota'.length,
              inputFormatters: const [ArabicToEnglishDigitsFormatter.digitsOnly()],
              onChanged: (_) => setState(() {}),
              onSubmitted: (_) => done?.call(),
              decoration: InputDecoration(
                labelText: s.phoneQuota,
                counterText: '',
                helperText: s.agencyGiven(phoneNumber(widget.given)),
                errorText: tooLow ? s.agencyTooLow(phoneNumber(widget.given)) : null,
                errorMaxLines: 3,
              ),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(s.agencyCancel)),
        TextButton(
          key: const ValueKey(E2eIds.quotaDone),
          onPressed: done,
          child: Text(s.agencyDone),
        ),
      ],
    );
  }
}

/// What will be saved, cell by cell. True: save it.
Future<bool> confirmBalances(
  BuildContext context, {
  required String companyName,
  required String campaignName,
  required List<BalanceChange> changes,
  required AppStrings strings,
}) async {
  final branches = <String, List<BalanceChange>>{};
  for (final c in changes) {
    (branches[c.cell.branchName] ??= []).add(c);
  }
  final save = await showTashilDialog<bool>(
    context: context,
    builder: (c) => M3Scope(
      child: Builder(
        builder: (c) {
          final theme = Theme.of(c);
          return AlertDialog(
            scrollable: true,
            title: Text(strings.agencyConfirmTitle),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(companyName, style: theme.textTheme.titleMedium?.copyWith(color: theme.colorScheme.primary)),
                Text(campaignName, style: theme.textTheme.bodyLarge),
                for (final MapEntry(key: branch, value: cells) in branches.entries) ...[
                  const SizedBox(height: TashilSpacing.lg),
                  Text(branch, style: theme.textTheme.titleSmall),
                  for (final x in cells)
                    PhoneRow(
                      name: x.cell.gift.giftName,
                      value: strings.agencyFromTo(phoneNumber(x.from), phoneNumber(x.to)),
                      under: x.movedFrom == null
                          ? null
                          : strings.agencyMoved(phoneNumber(x.movedFrom!), phoneNumber(x.from)),
                    ),
                ],
                const SizedBox(height: TashilSpacing.sm),
                Text(
                  strings.agencyYourName,
                  style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                ),
              ],
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(c, false), child: Text(strings.accountKeepEditing)),
              Semantics(
                identifier: E2eIds.quotaConfirm,
                child: TextButton(
                  key: const ValueKey(E2eIds.quotaConfirm),
                  onPressed: () => Navigator.pop(c, true),
                  child: Text(strings.agencySave),
                ),
              ),
            ],
          );
        },
      ),
    ),
  );
  return save ?? false;
}

/// Under the list while there is something to save, or to say about a save.
class PhoneSaveBar extends StatelessWidget {
  const PhoneSaveBar({
    super.key,
    required this.editor,
    required this.strings,
    required this.locked,
    required this.onSave,
    required this.onCheck,
  });

  final BalanceEditor editor;
  final AppStrings strings;
  final bool locked;
  final VoidCallback onSave;
  final VoidCallback onCheck;

  static bool shows(BalanceEditor e) => !e.isEmpty || e.note != null || e.busy;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final note = switch (editor.note) {
      null => null,
      BalanceNote.saved => strings.agencySaved,
      BalanceNote.changed => strings.agencyChanged,
      // The server writes its reasons in Arabic.
      BalanceNote.refused => strings.isAr && editor.reason.isNotEmpty ? editor.reason : strings.agencyRefused,
      BalanceNote.lost => strings.agencyLost,
      BalanceNote.tooMany => strings.agencyTooMany,
      BalanceNote.notAllowed => strings.agencyNotAllowed,
      BalanceNote.device => strings.agencyDevice,
      BalanceNote.unknown => strings.agencyUnknown,
    };
    return Material(
      color: theme.colorScheme.surfaceContainerHigh,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: TashilSpacing.page, vertical: TashilSpacing.sm),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: TashilSpacing.sm,
          children: [
            if (note != null)
              Semantics(
                liveRegion: true,
                child: Text(
                  note,
                  key: const ValueKey('balances_note'),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: editor.note == BalanceNote.saved ? theme.colorScheme.primary : theme.colorScheme.error,
                  ),
                ),
              ),
            if (editor.busy)
              Center(child: LoadingIndicator(semanticsLabel: strings.loading))
            else if (editor.needsCheck)
              FilledButton(
                key: const ValueKey(E2eIds.quotaCheck),
                onPressed: onCheck,
                child: Text(strings.phoneRefresh),
              )
            else if (!editor.isEmpty)
              Row(
                spacing: TashilSpacing.sm,
                children: [
                  TextButton(
                    key: const ValueKey(E2eIds.quotaUndo),
                    onPressed: editor.clear,
                    child: Text(strings.agencyUndo),
                  ),
                  Expanded(
                    child: Semantics(
                      identifier: E2eIds.quotaSave,
                      child: FilledButton(
                        key: const ValueKey(E2eIds.quotaSave),
                        onPressed: locked ? null : onSave,
                        child: Text(strings.agencySave),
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
