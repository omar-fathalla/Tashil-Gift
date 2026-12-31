import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/daily_sales_aggregation_service.dart';
import '../../../core/services/firebase_service.dart';
import '../../../core/services/live_data_freshness.dart';
import '../../../core/services/live_queries.dart';
import '../../../core/services/pending_stock.dart';
import '../../../core/utils/cairo_day.dart';
import '../../../core/utils/memo.dart';
import '../../admin/domain/company_gift_model.dart';
import '../../admin/domain/event_model.dart';
import 'branch_sales_report.dart';
import 'branch_stock_report.dart';
import 'campaign_report.dart';
import 'campaign_stock_settlement_model.dart';
import 'daily_summary.dart';
import 'gift_stock_report.dart';
import 'portal_branch_filter.dart';
import 'portal_chain_branches.dart';
import 'portal_scope.dart';
import 'voucher_report.dart';

/// Where the numbers of one campaign stand.
enum CampaignNumbers {
  /// The phone does not know yet how they can be counted, or they are coming.
  loading,

  /// They can be counted now.
  ready,

  /// There are no ready totals: every receipt has to be downloaded, and that
  /// waits for the person to ask ([CompanyPhoneData.loadReceipts]).
  needsReceipts,

  /// They were asked for and did not come.
  failed,
}

/// What a page counts a campaign from, when its ready totals can be used.
enum CampaignNeed {
  /// The totals by the day printed on the receipt.
  totals,

  /// The totals by the day of the upload: the receipts page.
  uploads,

  /// The totals, for a campaign that was never settled.
  balances,
}

/// TAG-326: what the phone screens of a company read, and the numbers on them.
///
/// Every query is on the account's own Firebase app (the providers of its
/// scope) and goes through [PortalScope], as on the web portal; the numbers
/// come from the calculations the portal's pages use. Nothing is written here:
/// the agency's editing is `BalanceEditor` (TAG-327).
///
/// A campaign is counted from the server's ready totals (TAG-263). Without
/// them its receipts are downloaded only after [loadReceipts].
class CompanyPhoneData {
  CompanyPhoneData(
    this._providers, {
    required String companySlug,
    required this.onChanged,
    String? lockedEventId,
    this.isAgency = false,
  })  : slug = companySlug.trim().toLowerCase(),
        locked = PortalScope.lockedId(lockedEventId) {
    _base
      ..open(
        'events',
        _source,
        PortalScope.events(_db, slug, lockedEventId: locked),
        cacheKey: 'phone/events/$_scope',
      )
      ..open(
        'gifts',
        _source,
        _db.collection('company_gifts').where('companySlug', isEqualTo: slug),
        cacheKey: 'phone/gifts/$slug',
      );
  }

  final ProviderContainer _providers;

  /// Called when documents or their status changed.
  final void Function() onChanged;

  final String slug;

  /// The ad agency's pages (TAG-327), not the product company's.
  final bool isAgency;

  /// The only campaign of this session, or null.
  final String? locked;

  String get _scope => '$slug:${locked ?? ''}';
  FirebaseFirestore get _db => _providers.read(firestoreProvider);
  LiveQuerySource get _source => _providers.read(liveQuerySourceProvider);

  late final LiveQueries _base = LiveQueries(onChanged: onChanged, forgets: true);
  late final PortalChainBranches _chains = PortalChainBranches(onChanged: onChanged);
  late final PendingStock _pending = PendingStock(onChanged: onChanged);
  final Map<String, _CampaignSource> _campaigns = {};
  bool _disposed = false;

  void dispose() {
    _disposed = true;
    _base.dispose();
    _pending.dispose();
    for (final c in _campaigns.values) {
      c.dispose();
    }
    _campaigns.clear();
  }

  // --- The company ---

  /// The campaigns and gifts arrived, from the phone or from the server.
  bool get hasCompany => _base.docs('events') != null && _base.docs('gifts') != null;

  final _eventsMemo = Memo<List<EventModel>>();
  final _giftsMemo = Memo<List<CompanyGiftModel>>();

  /// Running campaigns first, then the newest.
  List<EventModel> get events => _eventsMemo.of([_base.docs('events'), _reads], () {
        final out = [
          for (final e in _parse(_base.docs('events'), EventModel.fromFirestore))
            if (_read[e.id] case final read? when read.stockRev > e.stockRev) read else e,
        ];
        final never = DateTime.fromMillisecondsSinceEpoch(0);
        DateTime made(EventModel e) => e.createdAt ?? e.startDate ?? never;
        return out
          ..sort((a, b) => a.isActive != b.isActive ? (a.isActive ? -1 : 1) : made(b).compareTo(made(a)));
      });

  List<CompanyGiftModel> get gifts =>
      _giftsMemo.of([_base.docs('gifts')], () => _parse(_base.docs('gifts'), CompanyGiftModel.fromFirestore));

  /// Campaigns read by [readCampaign], shown until the live query has the same
  /// save: every save of the balances adds one to `stockRev`.
  final Map<String, EventModel> _read = {};
  int _reads = 0;

  /// Asks the server for a campaign's balances of now (TAG-327). False when it
  /// did not answer: then nobody knows what a save left behind.
  Future<bool> readCampaign(String eventId) async {
    try {
      final docs = (await _source
              .fetchFromServer(PortalScope.events(_db, slug, lockedEventId: eventId))
              .timeout(LiveDataFreshness.refreshTimeout))
          .docs;
      if (_disposed) return false;
      final read = _parse(docs, EventModel.fromFirestore).firstOrNull;
      if (read != null) {
        _read[eventId] = read;
        _reads++;
        onChanged();
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  static List<T> _parse<T>(List<QueryDocumentSnapshot>? docs, T Function(QueryDocumentSnapshot d) read) {
    final out = <T>[];
    for (final d in docs ?? const <QueryDocumentSnapshot>[]) {
      try {
        out.add(read(d));
      } catch (_) {}
    }
    return out;
  }

  /// The company's portal is stopped, by the portal's own rule.
  bool get isSuspended {
    bool open(EventModel e) => isAgency ? e.isActive && e.isAgencyActive : e.isManagerActive;
    return events.isNotEmpty && (!open(events.first) || !events.any(open));
  }

  PortalBranchIndex _index = PortalBranchIndex.empty;

  PortalBranchIndex get index {
    for (final e in events.where(PortalBranchIndex.usesWholeChain)) {
      _chains.load(() => _db, e.retailChainId.trim());
    }
    if (PortalBranchIndex.signatureOf(events, _chains.byChain) != _index.signature) {
      _index = PortalBranchIndex.build(events, chainBranches: _chains.byChain);
    }
    return _index;
  }

  // --- Whether the numbers are the server's ---

  /// The worst of everything on screen.
  DataFreshness get freshness {
    const worstFirst = [
      DataFreshness.failed,
      DataFreshness.slow,
      DataFreshness.saved,
      DataFreshness.confirmed,
    ];
    final states = {
      _base.state,
      for (final c in _campaigns.values)
        for (final q in c.opened) q.state,
    };
    return worstFirst.firstWhere(states.contains, orElse: () => DataFreshness.idle);
  }

  /// What the screens show at once; more documents of the same kind may wait.
  Object get status => (
        _base.status,
        hasCompany,
        _pending.counted,
        index.signature,
        Object.hashAll([
          for (final c in _campaigns.values) ...[
            (c.eventId, c.ready, c.asked),
            for (final q in c.opened) q.status,
          ],
        ]),
      );

  Future<void> refresh() => Future.wait([
        _base.refresh(),
        for (final c in _campaigns.values)
          for (final q in c.opened) q.refresh(),
      ]);

  void retry() {
    _base.retry();
    for (final c in _campaigns.values) {
      for (final q in c.opened) {
        q.retry();
      }
    }
  }

  // --- One campaign ---

  /// Follows the campaigns on screen, and no other: a campaign left behind
  /// stops, but keeps the receipts the person asked for.
  void show(Iterable<EventModel> shown) {
    if (_disposed) return;
    final ids = {for (final e in shown) e.id};
    for (final id in _campaigns.keys.toList()) {
      if (!ids.contains(id) && !_campaigns[id]!.asked) _campaigns.remove(id)!.dispose();
    }
    for (final id in ids) {
      _campaigns.putIfAbsent(id, () => _CampaignSource(this, id));
    }
    _pending.follow(_db, shown);
  }

  void loadReceipts(String eventId) => _campaigns[eventId]?.loadReceipts();

  /// Opens what the page [need]s of a campaign on screen, and says whether its
  /// numbers can be shown.
  CampaignNumbers stateOf(String eventId, [CampaignNeed need = CampaignNeed.totals]) =>
      _campaigns[eventId]?.state(need) ?? CampaignNumbers.loading;

  // --- The numbers ---

  final Map<(String, String), Memo<Object?>> _memos = {};

  T _memo<T>(String page, String eventId, List<Object?> inputs, T Function() compute) {
    final c = _campaigns[eventId];
    return (_memos[(page, eventId)] ??= Memo<Object?>()).of([
      _base.docs('events'),
      _reads,
      _base.docs('gifts'),
      c?.receipts,
      c?.docs('totals'),
      c?.docs('uploads'),
      c?.docs('settlements'),
      index.signature,
      ...inputs,
    ], compute) as T;
  }

  PortalBranchFilter? filterOf(PortalBranchOption? branch) =>
      branch == null ? null : PortalBranchFilter(branch: branch, index: index);

  /// The report page. [day] is `yyyy-MM-dd` as printed on the receipts, null
  /// for every day.
  CampaignReportNumbers report(EventModel event, {PortalBranchOption? branch, String? day, required bool isAr}) =>
      _memo('report', event.id, [branch, day, isAr], () {
        final c = _campaigns[event.id]!;
        final filter = filterOf(branch);
        final receipts = c.receipts;
        if (receipts != null) {
          final ofDay = CampaignReport.ofDay(receipts, day);
          return CampaignReport.fromReceipts(
            filter?.split(ofDay).mine ?? ofDay,
            portalBranch: filter,
            index: index,
            isAr: isAr,
            isHi: false,
            companyOnly: true,
            productSortBy: 'QTY',
          );
        }
        final rows = [
          for (final r in DailySummary.rows(c.docs('totals') ?? const []))
            if (day == null || r.day == day) r,
        ];
        return CampaignReport.fromSummary(
          filter == null ? rows : DailySummary.split(rows, filter).mine,
          portalBranch: filter,
          index: index,
          isAr: isAr,
          isHi: false,
          companyOnly: true,
          productSortBy: 'QTY',
        );
      });

  /// The accepted receipts of the receipts page and their sales, uploaded on
  /// [day] or on any day. The day is Cairo's, as in the daily summary, not the
  /// phone's own.
  ({int accepted, double sales}) uploads(EventModel event, {PortalBranchOption? branch, DateTime? day}) =>
      _memo('uploads', event.id, [branch, day], () {
        final c = _campaigns[event.id]!;
        final filter = filterOf(branch);
        bool sameDay(DateTime? d) =>
            day == null || d == null || (d.year == day.year && d.month == day.month && d.day == day.day);
        var accepted = 0;
        var sales = 0.0;
        if (c.receipts case final receipts?) {
          for (final d in filter?.split(receipts).mine ?? receipts) {
            final data = d.data() as Map<String, dynamic>;
            final at = data['timestamp'];
            final instant = at is Timestamp ? at.toDate() : DateTime.tryParse('$at');
            if (!sameDay(instant == null ? null : cairoCalendarDay(instant))) continue;
            if (!DailySalesAggregationService.isValidInvoice(data)) continue;
            accepted++;
            sales += DailySalesAggregationService.extractSalesAmount(data);
          }
        } else {
          final rows = DailySummary.rows(c.docs('uploads') ?? const []);
          for (final r in filter == null ? rows : DailySummary.split(rows, filter).mine) {
            if (!sameDay(DateTime.tryParse(r.day))) continue;
            accepted += r.accepted;
            sales += r.sales;
          }
        }
        return (accepted: accepted, sales: sales);
      });

  /// Accepted receipts with no certain branch: they are in no branch's numbers.
  int unknownBranch(EventModel event, {required PortalBranchOption branch, String? day}) =>
      _memo('unknown', event.id, [branch, day], () {
        final c = _campaigns[event.id]!;
        final filter = filterOf(branch)!;
        if (c.receipts case final receipts?) {
          return filter.split(CampaignReport.ofDay(receipts, day)).unknownAccepted;
        }
        return DailySummary.split([
          for (final r in DailySummary.rows(c.docs('totals') ?? c.docs('uploads') ?? const []))
            if (day == null || r.day == day) r,
        ], filter).unknownAccepted;
      });

  /// The daily sales page: one record per branch and day.
  BranchSalesNumbers sales(EventModel event, {PortalBranchOption? branch, String? day}) =>
      _memo('sales', event.id, [branch, day], () {
        final c = _campaigns[event.id]!;
        return BranchSalesReport.compute(
          eventDocs: _base.docs('events') ?? const [],
          giftDocs: _base.docs('gifts') ?? const [],
          receiptDocs: c.receipts ?? c.docs('totals') ?? const [],
          fromSummary: c.receipts == null,
          slug: slug,
          eventId: event.id,
          lockedEventId: locked,
          day: day,
          portalBranch: filterOf(branch),
          portalIndex: index,
        );
      });

  /// Receipts, or the ready totals shaped like them.
  List<Map<String, dynamic>> _given(_CampaignSource c) => switch (c.receipts) {
        final docs? => [for (final d in docs) d.data() as Map<String, dynamic>],
        null => [for (final r in DailySummary.rows(c.docs('totals') ?? const [])) r.asReceipt],
      };

  /// With the gifts handed out that the campaign document does not show yet.
  List<EventModel> get _stockEvents => [
        for (final e in events) _campaigns.containsKey(e.id) ? _pending.apply(e) : e,
      ];

  BranchStock balances(EventModel event, {PortalBranchOption? branch, required bool isAr}) =>
      _memo('balances', event.id, [branch, isAr, _pending.revision], () {
        final c = _campaigns[event.id]!;
        return BranchStockReport.compute(
          events: [_pending.apply(event)],
          masterGifts: gifts,
          receipts: _given(c),
          settlements: _parse(c.docs('settlements'), CampaignStockSettlementModel.fromFirestore),
          isAr: isAr,
          portalBranch: filterOf(branch),
          chainBranches: {
            for (final chain in _chains.byChain.entries)
              chain.key: [for (final b in chain.value) MapEntry(b.id, b.name)],
          },
        );
      });

  VoucherNumbers<Map<String, dynamic>> vouchers(
    EventModel event, {
    PortalBranchOption? branch,
    required bool isAr,
  }) =>
      _memo('vouchers', event.id, [branch, isAr, _pending.revision], () => VoucherReport.compute(
            companyEvents: _stockEvents,
            masterGifts: gifts,
            txDocs: _given(_campaigns[event.id]!),
            dataOf: (r) => r,
            eventId: event.id,
            portalBranch: filterOf(branch),
            sharedIndex: index,
            isAr: isAr,
          ));

  GiftStockNumbers<Map<String, dynamic>> stock(
    EventModel event, {
    PortalBranchOption? branch,
    required bool isAr,
  }) =>
      _memo('stock', event.id, [branch, isAr, _pending.revision], () => GiftStockReport.compute(
            companyEvents: _stockEvents,
            masterGifts: gifts,
            transactionDocs: _given(_campaigns[event.id]!),
            dataOf: (r) => r,
            eventId: event.id,
            portalBranch: filterOf(branch),
            sharedIndex: index,
            isAr: isAr,
          ));

  // --- The receipts list ---

  /// Newest first, of one campaign or of the whole company, uploaded on [day]
  /// (a Cairo day) or any day. The list asks for 50 at a time.
  Query receiptsQuery({String? eventId, DateTime? day}) {
    Query q = PortalScope.receipts(_db, slug, campaignId: locked ?? eventId);
    if (day != null) {
      q = q
          .where('timestamp', isGreaterThanOrEqualTo: Timestamp.fromDate(cairoStartOfDay(day.year, day.month, day.day)))
          .where('timestamp', isLessThan: Timestamp.fromDate(cairoStartOfDay(day.year, day.month, day.day + 1)));
    }
    return q.orderBy('timestamp', descending: true);
  }

  LiveQuerySource get source => _source;
  FirebaseFirestore get db => _db;
}

/// The queries of one campaign, each opened when a page needs it.
class _CampaignSource {
  _CampaignSource(this._data, this.eventId) {
    _readySub = _data._providers.listen(
      dailySummaryReadyProvider(_scope),
      (_, now) {
        final next = _answer(now);
        if (next == null || next == ready) return;
        ready = next;
        _data.onChanged();
      },
    );
    ready = _answer(_readySub.read());
  }

  static bool? _answer(AsyncValue<bool> now) => now.hasError ? false : now.valueOrNull;

  final CompanyPhoneData _data;
  final String eventId;
  late final ProviderSubscription<AsyncValue<bool>> _readySub;
  final Map<String, LiveQueries> _open = {};

  DailySummaryScope get _scope => DailySummary.scope(_data.slug, eventId)!;

  /// The server's totals can be trusted; null while asking.
  bool? ready;

  /// The person asked for the receipts.
  bool asked = false;

  Iterable<LiveQueries> get opened => _open.values;

  LiveQueries _query(String name, Query Function() query) => _open.putIfAbsent(
        name,
        () => LiveQueries(onChanged: _data.onChanged, forgets: true)
          ..open(
            name,
            _data._source,
            query(),
            cacheKey: 'phone/$name/${_data.slug}:$eventId',
            // No receipt, or no settlement, is an answer once the server gives it.
            mayBeEmpty: name != 'receipts',
          ),
      );

  /// The documents of a query that was opened, null before they come.
  List<QueryDocumentSnapshot>? docs(String name) => _open[name]?.docs(name);

  List<QueryDocumentSnapshot>? get receipts => docs('receipts');

  CampaignNumbers _arrived(LiveQueries query, String name) => query.docs(name) != null
      ? CampaignNumbers.ready
      : query.state == DataFreshness.failed
          ? CampaignNumbers.failed
          : CampaignNumbers.loading;

  CampaignNumbers state(CampaignNeed need) {
    if (need == CampaignNeed.balances) {
      final settled = _arrived(
        _query(
          'settlements',
          () => PortalScope.byCampaign(
            _data._db.collection('campaign_stock_settlements').where('companySlug', isEqualTo: _data.slug),
            lockedEventId: eventId,
          ),
        ),
        'settlements',
      );
      if (settled != CampaignNumbers.ready) return settled;
    }
    if (asked) return _arrived(_open['receipts']!, 'receipts');
    if (ready == null) return CampaignNumbers.loading;
    // The totals have days, a settlement has a moment.
    if (ready == false || need == CampaignNeed.balances && docs('settlements')!.isNotEmpty) {
      return CampaignNumbers.needsReceipts;
    }
    final name = need == CampaignNeed.uploads ? 'uploads' : 'totals';
    return _arrived(
      _query(name, () => DailySummary.query(_data._db, _scope, byUploadDay: name == 'uploads')),
      name,
    );
  }

  void loadReceipts() {
    asked = true;
    _query('receipts', () => PortalScope.receipts(_data._db, _data.slug, campaignId: eventId));
    _data.onChanged();
  }

  void dispose() {
    _readySub.close();
    for (final q in _open.values) {
      q.dispose();
    }
  }
}
