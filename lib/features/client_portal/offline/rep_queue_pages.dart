/// TAG-271: the pages of the offline queue, as Mohamed approved them
/// (8 drawings, 2026-12-29).
library;

import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart' as app show ScaffoldMessenger, SnackBar;
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/design/bidi.dart';
import '../../../core/design/m3_scope.dart';
import '../../../core/design/tokens.dart';
import '../../../core/design/widgets/dialogs.dart';
import '../../../core/design/widgets/summary_card.dart';
import '../../../core/utils/receipt_date_window.dart';
import '../domain/rep_queue.dart';
import 'rep_queue_controller.dart';
import 'rep_queue_item.dart';
import 'rep_queue_strings.dart';

/// Opens a queue page in the kit's theme, whatever page it opens from.
Future<T?> pushQueuePage<T>(BuildContext context, WidgetBuilder page) =>
    Navigator.of(context).push<T>(
      MaterialPageRoute<T>(
        builder: (_) => M3Scope(
          child: ScaffoldMessenger(child: Builder(builder: page)),
        ),
      ),
    );

/// A short message, on a queue page or on the rep screen under it.
void sayOnQueue(BuildContext context, String text) {
  final kit = ScaffoldMessenger.maybeOf(context);
  if (kit != null) {
    kit
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text), behavior: SnackBarBehavior.floating));
    return;
  }
  app.ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(app.SnackBar(content: Text(text)));
}

String _day(DateTime d) => '${d.day}/${d.month}';
String _two(int n) => '$n'.padLeft(2, '0');
String _dayTime(int? ms) {
  if (ms == null) return '';
  final t = DateTime.fromMillisecondsSinceEpoch(ms);
  return Bidi.ltr('${t.day}/${t.month} ${_two(t.hour)}:${_two(t.minute)}');
}

/// The last day the customer can play, or empty when the campaign has no end.
String lastPlayDayOf(RepQueueItem item) {
  final cutoff = item.cutoffMs;
  if (cutoff == null) return '';
  final last = cairoCalendarDay(
    DateTime.fromMillisecondsSinceEpoch(cutoff).subtract(const Duration(hours: 2)),
  );
  return _day(DateTime(last.year, last.month, last.day + kPlayDaysAfterCampaignEnd));
}

/// The look of a receipt: its icon, one line on what happens next or what is
/// wrong, and the line's colour. [onItsPage]: the page has its own heading
/// with the reason, so the line does not say it again.
(IconData, String, Color) _look(
  BuildContext context,
  RepQueueStrings s,
  RepQueueItem item, {
  required bool online,
  RepQueueStatus? status,
  bool onItsPage = false,
}) {
  final cs = Theme.of(context).colorScheme;
  final (icon, text) = switch (status ?? item.status) {
    RepQueueStatus.waiting => (Icons.schedule, online ? s.lineWaiting : s.lineWaitingNet),
    RepQueueStatus.sending => (Icons.sync, s.lineSending),
    RepQueueStatus.campaignPaused => (Icons.pause_circle_outline, s.linePaused),
    RepQueueStatus.arrived => (Icons.cloud_done_outlined, s.lineArrived),
    RepQueueStatus.accepted => (Icons.redeem, s.lineAccepted),
    RepQueueStatus.waitingStock => (Icons.inventory_2_outlined, s.lineStock),
    RepQueueStatus.refused => (
      Icons.close,
      onItsPage ? s.lineRefused : _orElse(item.reasonIn(s.lang), s.refusedTitle),
    ),
    RepQueueStatus.duplicate => (Icons.content_copy, s.lineDuplicate),
    RepQueueStatus.campaignEnded => (Icons.event_busy, s.lineEnded),
    RepQueueStatus.wrongRep => (
      Icons.no_accounts_outlined,
      onItsPage ? s.lineWrongRep : s.wrongRepTitle,
    ),
    RepQueueStatus.photoLost => (
      Icons.broken_image_outlined,
      onItsPage ? s.lineWrongRep : s.photoLostTitle,
    ),
  };
  final color = switch (status ?? item.status) {
    RepQueueStatus.accepted => TashilSemanticColors.of(context).success,
    RepQueueStatus.waitingStock => cs.error,
    final other when other.isFinal => cs.error,
    _ => cs.onSurfaceVariant,
  };
  return (icon, text, color);
}

String _orElse(String? text, String other) =>
    text == null || text.trim().isEmpty ? other : text;

/// The customer's name and phone in a light weight, and one small line under
/// them (TAG-314).
class _CustomerCard extends StatelessWidget {
  const _CustomerCard({
    required this.item,
    required this.strings,
    required this.look,
    this.facts = const [],
    this.action,
    this.hideCustomer = false,
  });

  final RepQueueItem item;
  final RepQueueStrings strings;
  final (IconData, String, Color) look;
  final List<SummaryFact> facts;
  final Widget? action;

  /// TAG-374: a receipt of another company shows its campaign instead.
  final bool hideCustomer;

  @override
  Widget build(BuildContext context) {
    final (icon, text, color) = look;
    final tt = Theme.of(context).textTheme;
    final name = hideCustomer
        ? _orElse(item.campaignName, strings.receipt)
        : _orElse(item.name, strings.customer);
    final phone = item.phone;
    return SummaryCard(
      icon: icon,
      title: name,
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(name, style: tt.bodyLarge, maxLines: 1, overflow: TextOverflow.ellipsis),
          Text(
            hideCustomer
                ? strings.otherCompanyLine
                : phone == null || phone.isEmpty
                ? strings.tail(item.phoneTail)
                : Bidi.ltr(phone),
            style: tt.bodyMedium?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: TashilSpacing.xs),
          Text(
            text,
            style: tt.bodySmall?.copyWith(color: color),
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
      facts: facts,
      action: action,
    );
  }
}

const _gap = SizedBox(height: TashilSpacing.lg);

Widget _head(BuildContext c, String t) => Text(t, style: Theme.of(c).textTheme.titleLarge);

Widget _note(BuildContext c, String t) => Text(
  t,
  style: Theme.of(
    c,
  ).textTheme.bodyMedium?.copyWith(color: Theme.of(c).colorScheme.onSurfaceVariant),
);

Widget _line(IconData icon, String text) =>
    ListTile(contentPadding: EdgeInsets.zero, leading: Icon(icon), title: Text(text));

Widget _main(IconData icon, String label, VoidCallback? onTap) => FilledButton.icon(
  style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(TashilSizes.posButtonHeight)),
  onPressed: onTap,
  icon: Icon(icon),
  label: Text(label),
);

Widget _second(IconData icon, String label, VoidCallback? onTap) => OutlinedButton.icon(
  style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(TashilSizes.minTouch)),
  onPressed: onTap,
  icon: Icon(icon),
  label: Text(label),
);

class _QueueScaffold extends StatelessWidget {
  const _QueueScaffold({
    required this.title,
    required this.body,
    this.buttons = const [],
    this.back = true,
  });

  final String title;
  final List<Widget> body;
  final List<Widget> buttons;
  final bool back;

  @override
  Widget build(BuildContext context) {
    Widget width(Widget child) => Align(
      alignment: Alignment.topCenter,
      heightFactor: 1,
      child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 640), child: child),
    );
    return Scaffold(
      appBar: AppBar(automaticallyImplyLeading: back, title: Text(title)),
      body: ListView(
        padding: const EdgeInsets.all(TashilSpacing.page),
        children: [width(Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: body))],
      ),
      bottomNavigationBar: buttons.isEmpty
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(TashilSpacing.page),
                child: width(
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: TashilSpacing.sm,
                    children: buttons,
                  ),
                ),
              ),
            ),
    );
  }
}

/// Drawing 1: the line on the rep screen.
class RepQueueHomeCard extends StatelessWidget {
  const RepQueueHomeCard({
    super.key,
    required this.icon,
    required this.title,
    required this.body,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String body;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => SummaryCard(
    key: const ValueKey('rep-queue-card'),
    icon: icon,
    title: title,
    subtitle: body,
    onTap: onTap,
    margin: EdgeInsets.zero,
  );
}

class _Photos extends StatelessWidget {
  const _Photos(this.photos);

  final List<Uint8List> photos;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: MediaQuery.sizeOf(context).height * .42,
    child: PageView(
      children: [
        for (final photo in photos)
          ClipRRect(
            borderRadius: BorderRadius.circular(TashilRadius.medium),
            child: InteractiveViewer(
              maxScale: 5,
              child: Image.memory(photo, fit: BoxFit.contain, cacheWidth: 1440),
            ),
          ),
      ],
    ),
  );
}

/// Drawing 2: is the photo good enough? Nobody can read it now.
class RepQueueCheckPage extends StatelessWidget {
  const RepQueueCheckPage({super.key, required this.strings, required this.photos});

  final RepQueueStrings strings;
  final List<Uint8List> photos;

  @override
  Widget build(BuildContext context) => _QueueScaffold(
    title: strings.checkTitle,
    body: [
      _Photos(photos),
      _gap,
      _head(context, strings.checkQuestion),
      _line(Icons.receipt_long_outlined, strings.checkNumber),
      _line(Icons.sell_outlined, strings.checkItems),
      _note(context, strings.checkNote),
    ],
    buttons: [
      _main(Icons.check, strings.checkYes, () => Navigator.pop(context, true)),
      _second(
        Icons.photo_camera_outlined,
        strings.photographAgain,
        () => Navigator.pop(context, false),
      ),
    ],
  );
}

/// Drawing 3: what the customer must hear before leaving.
class RepQueueKeptPage extends StatelessWidget {
  const RepQueueKeptPage({super.key, required this.strings, required this.item});

  final RepQueueStrings strings;
  final RepQueueItem item;

  bool get _endsSoon {
    final cutoff = item.cutoffMs;
    return cutoff != null && cutoff - item.capturedAtMs < const Duration(hours: 24).inMilliseconds;
  }

  @override
  Widget build(BuildContext context) {
    // The rep says it to the customer, then taps: back does not skip it.
    return PopScope(
      canPop: false,
      child: _QueueScaffold(
        title: strings.keptTitle,
        back: false,
        body: [
          _CustomerCard(
            item: item,
            strings: strings,
            look: (
              Icons.schedule,
              strings.notAcceptedYet,
              Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          _gap,
          if (_endsSoon) ...[_line(Icons.warning_amber_rounded, strings.endsSoon), _gap],
          _head(context, strings.tellCustomer),
          _line(Icons.hourglass_empty, strings.tellNotSure),
          _line(Icons.event_outlined, strings.tellBefore(lastPlayDayOf(item))),
          _line(Icons.redeem_outlined, strings.tellStock),
          _line(Icons.phone_outlined, strings.tellCall),
          _line(Icons.receipt_long_outlined, strings.tellPaper),
        ],
        buttons: [_main(Icons.check, strings.told, () => Navigator.pop(context))],
      ),
    );
  }
}

/// Drawing 4: every kept receipt.
class RepQueueListPage extends StatelessWidget {
  const RepQueueListPage({super.key, required this.queue, required this.formStarted});

  final RepQueueController queue;
  final bool Function() formStarted;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: queue,
    builder: (context, _) {
      final s = queue.stringsOf(context);
      final items = queue.items;
      return _QueueScaffold(
        title: s.listTitle,
        body: [
          if (queue.unreadable > 0) ...[
            SummaryCard(
              icon: Icons.lock_reset,
              title: s.unreadableTitle,
              labels: [Text(s.unreadable(queue.unreadable))],
              action: TextButton(onPressed: queue.closeUnreadable, child: Text(s.unreadableOk)),
            ),
            _gap,
          ],
          if (queue.purged > 0) ...[_note(context, s.purged(queue.purged)), _gap],
          if (items.isEmpty && queue.unreadable == 0)
            _note(context, s.listEmpty)
          else if (queue.notSent > 0) ...[
            _note(
              context,
              !queue.online
                  ? s.listOffline
                  : queue.allPaused
                  ? s.listPaused
                  : s.listSending,
            ),
            _gap,
          ],
          for (final item in items)
            _CustomerCard(
              item: item,
              strings: s,
              look: _look(context, s, item, online: queue.online),
              hideCustomer: queue.isOfAnotherCompany(item),
              action: switch (item.status) {
                RepQueueStatus.waiting ||
                RepQueueStatus.sending ||
                RepQueueStatus.campaignPaused => null,
                // TAG-390: a receipt of another company can't be checked here;
                // «افتحها» says why.
                RepQueueStatus.arrived when !queue.isOfAnotherCompany(item) => TextButton(
                  onPressed: () => _open(context, item.id),
                  child: Text(s.actionCheck),
                ),
                _ => TextButton(onPressed: () => _page(context, item), child: Text(s.actionOpen)),
              },
            ),
        ],
      );
    },
  );

  Future<void> _open(BuildContext context, String id, {bool here = false}) async {
    if (!await _mayLeaveForm(context) || !context.mounted) return;
    await queue.open(context, id, customerIsHere: here);
  }

  void _page(BuildContext context, RepQueueItem item) {
    if (queue.refuseOtherCompany(context, item)) return;
    unawaited(
      pushQueuePage<void>(
        context,
        (_) => RepQueueItemPage(queue: queue, id: item.id, formStarted: formStarted),
      ),
    );
  }

  Future<bool> _mayLeaveForm(BuildContext context) =>
      formStarted() ? confirmReplaceForm(context, queue.stringsOf(context)) : Future.value(true);
}

/// The rep screen holds a photo or a customer: the opened receipt replaces it.
Future<bool> confirmReplaceForm(BuildContext context, RepQueueStrings s) =>
    _confirm(context, s, s.replaceTitle, s.replaceBody);

Future<bool> confirmLeaveCompany(BuildContext context, RepQueueStrings s, int waiting) =>
    _confirm(context, s, s.changeTitle, s.changeCompany(waiting));

Future<bool> _confirm(BuildContext context, RepQueueStrings s, String title, String body) async =>
    await showTashilDialog<bool>(
      context: context,
      builder: (_) => M3Scope(
        child: Builder(
          builder: (c) => AlertDialog(
            title: Text(title),
            content: Text(body),
            actions: [
              TextButton(onPressed: () => Navigator.pop(c, false), child: Text(s.cancel)),
              TextButton(onPressed: () => Navigator.pop(c, true), child: Text(s.goOn)),
            ],
          ),
        ),
      ),
    ) ??
    false;

/// Drawings 5 to 8: one receipt and the one thing to do with it.
class RepQueueItemPage extends StatefulWidget {
  const RepQueueItemPage({
    super.key,
    required this.queue,
    required this.id,
    this.formStarted,
    this.accepted,
  });

  final RepQueueController queue;
  final String id;
  final bool Function()? formStarted;

  /// Set right after the receipt was read: the chances it won. The page then
  /// answers its caller instead of opening the receipt again.
  final int? accepted;

  @override
  State<RepQueueItemPage> createState() => _RepQueueItemPageState();
}

class _RepQueueItemPageState extends State<RepQueueItemPage> {
  RepQueueController get queue => widget.queue;
  bool _busy = false;
  List<Uint8List> _photos = const [];

  @override
  void initState() {
    super.initState();
    unawaited(_loadPhotos());
    unawaited(queue.markSeen(widget.id));
  }

  /// Only a receipt that cannot be sent still has its photos here (TAG-374).
  Future<void> _loadPhotos() async {
    final item = queue.itemOf(widget.id);
    if (item?.status != RepQueueStatus.wrongRep) return;
    final photos = await queue.keptPhotos(item!);
    if (mounted) setState(() => _photos = photos);
  }

  Future<void> _do(Future<void> Function() job) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await job();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<bool> _mayLeaveForm() async =>
      !(widget.formStarted?.call() ?? false) ||
      await confirmReplaceForm(context, queue.stringsOf(context));

  VoidCallback _open({required bool here}) =>
      () => _do(() async {
        if (!await _mayLeaveForm() || !mounted) return;
        await queue.open(context, widget.id, customerIsHere: here);
      });

  void _retake() => _do(() async {
    if (!await _mayLeaveForm() || !mounted) return;
    await queue.photographAgain(context, widget.id);
  });

  void _close() => _do(() async {
    await queue.close(widget.id);
    if (mounted) Navigator.pop(context);
  });

  void _call(RepQueueItem item) => _do(() async {
    final s = queue.stringsOf(context);
    final phone = await queue.phoneOf(item);
    if (phone == null || phone.isEmpty) {
      if (mounted) sayOnQueue(context, s.noPhone);
      return;
    }
    await launchUrl(Uri(scheme: 'tel', path: phone));
  });

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: queue,
    builder: (context, _) {
      final item = queue.itemOf(widget.id);
      final s = queue.stringsOf(context);
      if (item == null) return _QueueScaffold(title: s.listTitle, body: const []);
      final accepted = widget.accepted != null;
      final status = accepted ? RepQueueStatus.accepted : item.status;
      final (facts, body, buttons) = switch (status) {
        RepQueueStatus.accepted => _accepted(context, s, item),
        RepQueueStatus.waitingStock => _stock(context, s, item),
        RepQueueStatus.campaignEnded => _ended(context, s, item),
        _ => _refused(context, s, item),
      };
      return _QueueScaffold(
        title: s.receiptOf(item.name.isEmpty ? s.customer : item.name),
        body: [
          _CustomerCard(
            item: item,
            strings: s,
            look: _look(
              context,
              s,
              item,
              status: status,
              online: queue.online,
              onItsPage: true,
            ),
            facts: facts,
          ),
          _gap,
          ...body,
        ],
        buttons: buttons,
      );
    },
  );

  Widget _callButton(RepQueueStrings s, RepQueueItem item) =>
      _second(Icons.phone_outlined, s.call, _busy ? null : () => _call(item));

  Widget _closeButton(RepQueueStrings s) =>
      TextButton(onPressed: _busy ? null : _close, child: Text(s.close));

  (List<SummaryFact>, List<Widget>, List<Widget>) _accepted(
    BuildContext context,
    RepQueueStrings s,
    RepQueueItem item,
  ) {
    final chances = widget.accepted ?? item.chances ?? 1;
    final day = lastPlayDayOf(item);
    return (
      [
        SummaryFact(label: s.chances, value: '$chances', icon: Icons.casino_outlined),
        if (day.isNotEmpty)
          SummaryFact(label: s.lastPlayDay, value: Bidi.ltr(day), icon: Icons.event_outlined),
      ],
      [
        _head(context, s.callToReturn),
        _line(Icons.touch_app_outlined, s.gameNeedsTap),
        _line(Icons.person_off_outlined, s.noGiftWithout),
      ],
      [
        _main(
          Icons.play_arrow,
          s.customerHere,
          _busy
              ? null
              : widget.accepted != null
              ? () => Navigator.pop(context, true)
              : _open(here: true),
        ),
        _callButton(s, item),
      ],
    );
  }

  (List<SummaryFact>, List<Widget>, List<Widget>) _stock(
    BuildContext context,
    RepQueueStrings s,
    RepQueueItem item,
  ) => (
    [
      if ((item.branch ?? '').isNotEmpty) SummaryFact(label: s.branch, value: item.branch!),
      SummaryFact(label: s.branchGifts, value: '0'),
    ],
    [
      _head(context, s.stockTitle),
      _line(Icons.bookmark_outline, s.stockKept),
      _line(Icons.refresh, s.stockRetry),
      _line(Icons.block, s.stockNoOther),
    ],
    [_main(Icons.refresh, s.tryAgain, _busy ? null : _open(here: false)), _callButton(s, item)],
  );

  (List<SummaryFact>, List<Widget>, List<Widget>) _ended(
    BuildContext context,
    RepQueueStrings s,
    RepQueueItem item,
  ) => (
    [
      SummaryFact(label: s.photographed, value: _dayTime(item.capturedAtMs)),
      SummaryFact(label: s.arrivedAt, value: _dayTime(item.arrivedAtMs)),
    ],
    [
      _head(context, s.endedTitle),
      _line(Icons.block, s.endedNoGift),
      _line(Icons.cloud_done_outlined, s.endedClock),
    ],
    [_main(Icons.phone_outlined, s.call, _busy ? null : () => _call(item)), _closeButton(s)],
  );

  (List<SummaryFact>, List<Widget>, List<Widget>) _refused(
    BuildContext context,
    RepQueueStrings s,
    RepQueueItem item,
  ) {
    String money(double v) => v == v.roundToDouble() ? '${v.toInt()}' : v.toStringAsFixed(2);
    final counted = item.counted, required = item.required;
    final (title, why) = switch (item.status) {
      RepQueueStatus.wrongRep => (s.wrongRepTitle, s.wrongRepBody),
      RepQueueStatus.photoLost => (s.photoLostTitle, s.photoLostBody),
      _ => (item.reasonIn(s.lang) ?? s.refusedTitle, null),
    };
    final kept = _photos.isNotEmpty;
    return (
      [
        if (counted != null && required != null && required > 0) ...[
          SummaryFact(label: s.counted, value: money(counted)),
          SummaryFact(label: s.needed, value: money(required)),
        ],
      ],
      [
        if (kept) ...[_Photos(_photos), _gap],
        _head(context, title),
        if (why != null) _line(Icons.block, why),
        if (kept) _line(Icons.image_outlined, s.wrongRepKept),
        if (item.status != RepQueueStatus.duplicate)
          _line(Icons.photo_camera_outlined, s.retakeHint),
        _line(Icons.delete_outline, kept ? s.closeHintPhoto : s.closeHint),
      ],
      [
        if (item.status != RepQueueStatus.duplicate)
          _main(Icons.photo_camera, s.photographAgain, _busy ? null : _retake),
        _callButton(s, item),
        _closeButton(s),
      ],
    );
  }
}
