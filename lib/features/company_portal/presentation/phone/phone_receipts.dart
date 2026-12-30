import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/design/bidi.dart';
import '../../../../core/design/tokens.dart';
import '../../../../core/design/widgets/button_group.dart';
import '../../../../core/design/widgets/loading_indicator.dart';
import '../../../../core/services/daily_sales_aggregation_service.dart';
import '../../../../core/services/newest_first_source.dart';
import '../../../../core/utils/receipt_photo_upload.dart';
import '../../../../core/utils/superseded_refusals.dart';
import '../../../client_portal/presentation/widgets/branch_spend_view.dart' show QuietLine;
import '../../../client_portal/presentation/widgets/rep_message.dart';
import '../../domain/company_phone_data.dart';
import '../../domain/portal_branch_filter.dart';
import '../../domain/receipt_gift.dart';
import 'phone_parts.dart';

String _s(Object? v) => (v ?? '').toString().trim();

DateTime? _uploadedAt(Map<String, dynamic> r) =>
    switch (r['timestamp']) { final Timestamp t => t.toDate(), final v => DateTime.tryParse(_s(v)) };

String _time(DateTime t) {
  String two(int n) => '$n'.padLeft(2, '0');
  return Bidi.ltr('${two(t.day)}/${two(t.month)}/${t.year} ${two(t.hour)}:${two(t.minute)}');
}

enum _Status { accepted, refused, waiting }

_Status _statusOf(Map<String, dynamic> r) => DailySalesAggregationService.isValidInvoice(r)
    ? _Status.accepted
    : _s(r['status']) == 'pending_review'
        ? _Status.waiting
        : _Status.refused;

/// The receipts, newest first and 50 at a time: older ones only when asked.
class PhoneReceiptsList extends StatefulWidget {
  const PhoneReceiptsList({
    super.key,
    required this.data,
    required this.eventId,
    required this.day,
    required this.branch,
    required this.text,
    required this.onOpen,
  });

  final CompanyPhoneData data;

  /// Null: every campaign of the company.
  final String? eventId;
  final DateTime? day;
  final PortalBranchFilter? branch;
  final PhoneText text;
  final ValueChanged<Map<String, dynamic>> onOpen;

  @override
  State<PhoneReceiptsList> createState() => _PhoneReceiptsListState();
}

class _PhoneReceiptsListState extends State<PhoneReceiptsList> {
  NewestWindow? _window;
  List<Map<String, dynamic>>? _receipts;
  bool _failed = false;
  bool _growing = false;
  _Status _status = _Status.accepted;

  @override
  void initState() {
    super.initState();
    _open();
  }

  @override
  void didUpdateWidget(PhoneReceiptsList old) {
    super.didUpdateWidget(old);
    if (old.data != widget.data || old.eventId != widget.eventId || old.day != widget.day) _open();
  }

  @override
  void dispose() {
    _window?.close();
    super.dispose();
  }

  void _open() {
    _window?.close();
    _receipts = null;
    _failed = false;
    _growing = false;
    late final NewestWindow window;
    window = NewestWindow(
      widget.data.source,
      widget.data.receiptsQuery(eventId: widget.eventId, day: widget.day),
      onDocs: (docs) {
        if (!mounted || _window != window) return;
        setState(() {
          _failed = false;
          _receipts = withoutSupersededRefusals([
            for (final d in docs) {...d.data() as Map<String, dynamic>, 'id': d.id},
          ]);
        });
      },
      onFailed: () {
        if (mounted && _window == window) setState(() => _failed = true);
      },
    );
    _window = window;
    window.open();
  }

  Future<void> _older() async {
    final window = _window!;
    setState(() => _growing = true);
    try {
      await window.grow();
      if (mounted && _window == window) setState(() => _failed = false);
    } catch (_) {
      if (mounted && _window == window) setState(() => _failed = true);
    }
    if (mounted && _window == window) setState(() => _growing = false);
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.text.strings;
    final all = _receipts;
    if (all == null || all.isEmpty && !(_window?.isAnswered ?? false)) {
      return PhoneNumbersMissing(
        state: _failed ? CampaignNumbers.failed : CampaignNumbers.loading,
        strings: s,
        onLoad: () {},
        onRetry: () => setState(_open),
      );
    }
    final mine = widget.branch?.splitBy(all, (r) => r).mine ?? all;
    final waiting = mine.any((r) => _statusOf(r) == _Status.waiting);
    final status = _status == _Status.waiting && !waiting ? _Status.accepted : _status;
    final shown = [
      for (final r in mine)
        if (_statusOf(r) == status) r,
    ];
    final more = _window!.isFull;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: TashilSpacing.md),
        ButtonGroup<_Status>(
          variant: ButtonGroupVariant.connected,
          expand: true,
          selected: {status},
          onSelectionChanged: (v) => setState(() => _status = v.first),
          items: [
            ButtonGroupItem(value: _Status.accepted, label: s.phoneAcceptedOne),
            ButtonGroupItem(value: _Status.refused, label: s.phoneRefused),
            if (waiting) ButtonGroupItem(value: _Status.waiting, label: s.phoneUnderReview),
          ],
        ),
        QuietLine(s.phoneShown(phoneNumber(shown.length), more)),
        if (shown.isEmpty) RepMessage(more ? s.phoneNoReceiptsYet : s.phoneNoReceipts, isError: false),
        for (final r in shown) _tile(context, r),
        if (_failed)
          Padding(
            padding: const EdgeInsets.only(top: TashilSpacing.md),
            child: RepMessage(s.phoneFailed),
          ),
        if (more)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: TashilSpacing.md),
            child: _growing
                ? Center(child: LoadingIndicator(semanticsLabel: s.loading))
                : FilledButton.tonal(
                    key: const ValueKey('phone_older'),
                    onPressed: _older,
                    child: Text(s.phoneOlder),
                  ),
          ),
      ],
    );
  }

  Widget _tile(BuildContext context, Map<String, dynamic> r) {
    final theme = Theme.of(context);
    final at = _uploadedAt(r);
    final branch = widget.data.index.branchOf(r);
    return Card.filled(
      margin: const EdgeInsetsDirectional.only(bottom: TashilSpacing.sm),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        key: ValueKey('phone_receipt_${r['id']}'),
        onTap: () => widget.onOpen(r),
        title: Text(branch?.name ?? widget.text.strings.phoneBranchUnknown),
        subtitle: Text(
          [
            Bidi.ltr(_s(r['receipt_number'])),
            if (at != null) _time(at),
          ].join('\n'),
        ),
        trailing: Text(
          widget.text.money(DailySalesAggregationService.extractSalesAmount(r)),
          style: theme.textTheme.titleMedium?.copyWith(color: theme.colorScheme.primary),
        ),
      ),
    );
  }
}

/// One receipt: what was read from it, its gifts and its photo. Nothing here
/// can be changed.
class PhoneReceiptDetails extends StatefulWidget {
  const PhoneReceiptDetails({super.key, required this.data, required this.receipt, required this.text});

  final CompanyPhoneData data;
  final Map<String, dynamic> receipt;
  final PhoneText text;

  @override
  State<PhoneReceiptDetails> createState() => _PhoneReceiptDetailsState();
}

class _PhoneReceiptDetailsState extends State<PhoneReceiptDetails> {
  /// A photo that is still on its way to the server is next to the receipt.
  late final Future<Map<String, dynamic>> _photos =
      PendingReceiptPhotos.resolve(widget.data.db, _s(widget.receipt['id']), widget.receipt);

  @override
  Widget build(BuildContext context) {
    final r = widget.receipt;
    final text = widget.text;
    final s = text.strings;
    final at = _uploadedAt(r);
    final status = _statusOf(r);
    final event = widget.data.events.where((e) => e.id == _s(r['campaignId'])).firstOrNull;
    final reasons = {
      for (final c in r['unfulfilled_conditions'] is List ? r['unfulfilled_conditions'] as List : const [])
        if (_s(c).isNotEmpty) _s(c),
      if (_s(r['rejection_reason']).isNotEmpty) _s(r['rejection_reason']),
    };
    final gifts = ReceiptGift.wasGiven(r)
        ? [
            for (final g in r['claimed_gifts'] is List ? r['claimed_gifts'] as List : const [])
              if (g is Map) ReceiptGift.fromMap(g),
          ]
        : const <ReceiptGift>[];
    final lines = [
      for (final l in r['extracted_products'] is List ? r['extracted_products'] as List : const [])
        if (l is Map && l['isTargetCompany'] == true) DailySalesAggregationService.productOf(l),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PhoneSection(
          title: switch (status) {
            _Status.accepted => s.phoneAcceptedOne,
            _Status.refused => s.phoneRefused,
            _Status.waiting => s.phoneUnderReview,
          },
          children: [
            for (final (label, value) in [
              (s.phoneReceiptNumber, Bidi.ltr(_s(r['receipt_number']))),
              (s.phoneReceiptDate, Bidi.ltr(_s(r['receipt_date']))),
              (s.phoneUploadedAt, at == null ? '' : _time(at)),
              (s.phoneCampaign, event?.eventName ?? ''),
              (s.phoneBranch, widget.data.index.branchOf(r)?.name ?? s.phoneBranchUnknown),
              (s.phoneCustomer, _s(r['customerName'])),
              (s.phoneCustomerPhone, Bidi.ltr(_s(r['customerPhone']))),
              (s.phoneReceiptTotal, r['total_value'] is num ? text.money(r['total_value'] as num) : ''),
              (s.phoneCompanyTotal, text.money(DailySalesAggregationService.extractSalesAmount(r))),
            ])
              if (value.isNotEmpty && value != Bidi.ltr(''))
                _Fact(label: label, value: value),
          ],
        ),
        if (status != _Status.accepted && reasons.isNotEmpty)
          PhoneSection(
            title: s.phoneReason,
            children: [
              // Kept in Arabic whatever the language of the app is.
              for (final reason in reasons) Text(reason, textDirection: Bidi.directionOf(reason)),
            ],
          ),
        if (gifts.isNotEmpty)
          PhoneSection(
            title: s.phoneGifts,
            children: [for (final g in gifts) PhoneRow(name: g.name, value: phoneNumber(g.quantity))],
          ),
        if (lines.isNotEmpty)
          PhoneSection(
            title: s.phoneCompanyItems,
            children: [
              for (final l in lines)
                PhoneRow(name: l.name, value: phoneNumber(l.quantity), under: text.money(l.price * l.quantity)),
            ],
          ),
        PhoneSection(
          title: s.phonePhoto,
          children: [
            FutureBuilder(
              future: _photos,
              builder: (context, photo) {
                if (!photo.hasData && !photo.hasError) {
                  return Center(child: LoadingIndicator(semanticsLabel: s.loading));
                }
                final urls = PendingReceiptPhotos.urlsOf(photo.data ?? r);
                if (urls.isEmpty) return RepMessage(s.phoneNoPhoto, isError: false);
                return Column(
                  spacing: TashilSpacing.md,
                  children: [
                    for (final url in urls)
                      InteractiveViewer(
                        maxScale: 5,
                        child: Image(
                          image: url.startsWith('data:')
                              ? MemoryImage(base64Decode(url.split(',').last))
                              : NetworkImage(url) as ImageProvider,
                          semanticLabel: s.phonePhoto,
                          loadingBuilder: (_, child, progress) => progress == null
                              ? child
                              : Center(child: LoadingIndicator(semanticsLabel: s.loading)),
                          errorBuilder: (_, _, _) => RepMessage(s.phoneNoPhoto, isError: false),
                        ),
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      ],
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: TashilSpacing.xs),
      child: MergeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
            Text(value, style: theme.textTheme.bodyLarge),
          ],
        ),
      ),
    );
  }
}
