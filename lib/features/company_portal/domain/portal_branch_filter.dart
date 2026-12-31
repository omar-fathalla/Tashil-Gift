import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart' show QueryDocumentSnapshot;
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/utils/branch_names.dart';
import '../../../core/services/daily_sales_aggregation_service.dart';
import '../../../core/utils/branch_search.dart';
import '../../../core/utils/store_code_branch_resolver.dart';
import '../../admin/domain/event_model.dart';
import '../../admin/domain/retail_chain_model.dart';

/// TAG-193: one branch of the company, as the brand portal's branch picker
/// shows it.
@immutable
class PortalBranchOption {
  const PortalBranchOption({this.id = '', required this.name});

  final String id;
  final String name;

  /// Same branch: the ids decide when both have one, else the full name.
  bool isSame(PortalBranchOption other) => BranchNames.isSameBranch(
        rowBranchId: id,
        rowBranchName: name,
        branchId: other.id,
        branchName: other.name,
      );

  /// Store code at the end of the id (`fathalla_224` -> `224`), or ''.
  String get code => StoreCodeBranchResolver.trailingDigits(id);

  /// True when the picker's search text [query] finds this branch.
  bool matchesQuery(String query) =>
      branchMatchesQuery(id: id, name: name, query: query);

  Map<String, String> toJson() => {'id': id, 'name': name};

  static PortalBranchOption? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final name = (raw['name'] ?? '').toString().trim();
    final id = (raw['id'] ?? '').toString().trim();
    if (name.isEmpty) return null;
    return PortalBranchOption(id: id, name: name);
  }

  /// This branch's name as [event] lists it, or null when it lists others only.
  String? nameIn(EventModel event) {
    final names = event.branchNames.map((n) => n.trim()).where((n) => n.isNotEmpty);
    if (names.isEmpty) return name;
    for (var i = 0; i < event.branchNames.length; i++) {
      final rowId = i < event.branchIds.length ? event.branchIds[i].trim() : '';
      if (isSame(PortalBranchOption(id: rowId, name: event.branchNames[i].trim()))) return event.branchNames[i].trim();
    }
    return null;
  }

  @override
  bool operator ==(Object other) => other is PortalBranchOption && other.id == id && other.name == name;

  @override
  int get hashCode => Object.hash(id, name);
}

/// Receipts of the picked branch, and how many of the rest name no branch of
/// their campaign (shown as a count, never added to a branch).
typedef PortalBranchSplit<T> = ({List<T> mine, int unknown, int unknownAccepted});

/// The branches of the company's campaigns, and which branch each receipt
/// belongs to.
///
/// Built once by the portal and shared by all its sections, so they cannot
/// disagree. A receipt's branch is decided in this order: the saved branch id,
/// the store code printed in the receipt number, then the full branch name.
/// Nothing is guessed: a receipt that fits no single branch has no branch.
class PortalBranchIndex {
  PortalBranchIndex._(this._byEvent, this._openEvents, this._events, this.signature);

  /// [chainBranches] is keyed by `retailChainId` as written on the campaign;
  /// a chain that is not in the map has not loaded (or could not be read).
  factory PortalBranchIndex.build(
    Iterable<EventModel> events, {
    Map<String, List<PortalBranchOption>> chainBranches = const {},
  }) {
    final byEvent = <String, List<PortalBranchOption>>{};
    final open = <String>{};
    for (final e in events) {
      final options = <PortalBranchOption>[];
      for (var i = 0; i < e.branchNames.length; i++) {
        _add(options, i < e.branchIds.length ? e.branchIds[i] : '', e.branchNames[i]);
      }
      if (usesWholeChain(e)) {
        final chain = chainBranches[e.retailChainId.trim()];
        if (chain == null) {
          open.add(e.id);
        } else {
          for (final b in chain) {
            _add(options, b.id, b.name);
          }
        }
      }
      for (final b in e.stockBranches) {
        _add(options, b.id, b.name);
      }
      byEvent[e.id] = List.unmodifiable(options);
    }
    return PortalBranchIndex._(byEvent, open, events.toList(), signatureOf(events, chainBranches));
  }

  static final empty = PortalBranchIndex.build(const []);

  final Map<String, List<PortalBranchOption>> _byEvent;

  /// Campaigns that run in every branch of a chain whose list is not known.
  final Set<String> _openEvents;
  final List<EventModel> _events;

  /// Changes only when a branch list changes, not with every stock update.
  final String signature;

  final Map<String, PortalBranchOption?> _memo = {};
  final Map<PortalBranchOption, PortalBranchOption> _companyMemo = {};

  static bool usesWholeChain(EventModel e) => e.isAllBranches || e.branchNames.every((n) => n.trim().isEmpty);

  /// The chains a campaign's `retailChainId` names (it can hold several).
  static List<String> chainIdsOf(String key) =>
      key.split(RegExp(r'[,،]')).map((s) => s.trim()).where((s) => s.isNotEmpty).take(30).toList();

  /// A chain's branch under the display name the campaign editor saves in
  /// `branchNames`; null when it has no name.
  static PortalBranchOption? chainOption({required String id, required String branchName, required String city}) {
    final name = branchName.trim(), place = city.trim();
    if (name.isEmpty) return null;
    final display = place.isNotEmpty && !name.contains(place) && !name.contains('(') ? '$name ($place)' : name;
    return PortalBranchOption(id: id, name: display);
  }

  /// `chainBranches` for [build] out of [branches] already in memory. A chain
  /// with no branch there stays out of the map: its list is not known yet.
  static Map<String, List<PortalBranchOption>> chainBranchesFrom(
    Iterable<EventModel> events,
    Iterable<BranchModel> branches,
  ) {
    final out = <String, List<PortalBranchOption>>{};
    for (final e in events.where(usesWholeChain)) {
      final key = e.retailChainId.trim();
      if (key.isEmpty || out.containsKey(key)) continue;
      final ids = chainIdsOf(key).toSet();
      final options = [
        for (final b in branches)
          if (ids.contains(b.retailChainId.trim()))
            ?chainOption(id: b.id, branchName: b.branchName, city: b.city),
      ];
      if (options.isNotEmpty) out[key] = options;
    }
    return out;
  }

  static String signatureOf(Iterable<EventModel> events, Map<String, List<PortalBranchOption>> chainBranches) {
    final b = StringBuffer();
    for (final e in events) {
      b.write('${e.id}|${e.isAllBranches}|${e.retailChainId}|${e.branchIds.join(',')}|${e.branchNames.join(',')}|');
      final rows = {for (final s in e.stockBranches) '${s.id}~${s.name}'}.toList()..sort();
      b.write('${rows.join(',')};');
    }
    for (final c in chainBranches.entries) {
      b.write('${c.key}:${c.value.map((o) => '${o.id}~${o.name}').join(',')};');
    }
    return b.toString();
  }

  static void _add(List<PortalBranchOption> options, String rawId, String rawName) {
    final id = rawId.trim(), name = rawName.trim();
    if (id.isEmpty && name.isEmpty) return;
    if (id.isNotEmpty && options.any((o) => o.id.toLowerCase() == id.toLowerCase())) return;
    if (name.isEmpty) {
      options.add(PortalBranchOption(id: id, name: id));
      return;
    }
    final sameName = <int>[
      for (var i = 0; i < options.length; i++)
        if (BranchNames.matchesBranchName(options[i].name, name)) i,
    ];
    if (id.isEmpty) {
      if (sameName.isEmpty) options.add(PortalBranchOption(name: name));
      return;
    }
    final noId = sameName.where((i) => options[i].id.isEmpty).toList();
    if (noId.length == 1) {
      options[noId.first] = PortalBranchOption(id: id, name: options[noId.first].name);
      return;
    }
    options.add(PortalBranchOption(id: id, name: name));
  }

  /// Every branch of the company, each once, by name.
  late final List<PortalBranchOption> branches = () {
    final out = <PortalBranchOption>[];
    final all = _byEvent.values.expand((o) => o).toList();
    for (final o in all.where((o) => o.id.isNotEmpty)) {
      _add(out, o.id, o.name);
    }
    for (final o in all.where((o) => o.id.isEmpty)) {
      _add(out, o.id, o.name);
    }
    out.sort((a, b) => a.name.compareTo(b.name));
    return List<PortalBranchOption>.unmodifiable(out);
  }();

  /// True while the branch list of some campaign is not known.
  bool get hasOpenEvents => _openEvents.isNotEmpty;

  /// True while the branch list of [event] is not known.
  bool isOpen(EventModel event) => _openEvents.contains(event.id) || !_byEvent.containsKey(event.id);

  List<PortalBranchOption> _optionsOf(EventModel event) => _byEvent[event.id] ?? const [];

  /// [branch] as [event] writes it, or null when it is not in the campaign.
  /// While the campaign's branch list is not known the branch counts as in it.
  PortalBranchOption? inEvent(PortalBranchOption branch, EventModel event) {
    final hit = _unique(_optionsOf(event), branch.isSame);
    if (hit != null) return hit;
    return isOpen(event) ? branch : null;
  }

  /// [branch] with its current name (a branch renamed since it was saved).
  PortalBranchOption refresh(PortalBranchOption branch) => _unique(branches, branch.isSame) ?? branch;

  static PortalBranchOption? _unique(List<PortalBranchOption> options, bool Function(PortalBranchOption) test) {
    PortalBranchOption? hit;
    for (final o in options) {
      if (!test(o)) continue;
      if (hit != null) return null;
      hit = o;
    }
    return hit;
  }

  static String _first(Map<String, dynamic> data, List<String> keys) {
    for (final k in keys) {
      final v = (data[k] ?? '').toString().trim();
      if (v.isNotEmpty) return v;
    }
    return '';
  }

  /// The branch a receipt belongs to, or null when that is not certain.
  PortalBranchOption? branchOf(Map<String, dynamic> data) {
    final eventId = _first(data, const ['campaignId', 'campaign_id', 'event_id', 'eventId']);
    final id = _first(data, const ['branch_id', 'branchId']);
    final number = _first(data, const ['receipt_number', 'receiptNumber']);
    final name = _first(
      data,
      const ['canonical_branch', 'branch_detected', 'branch_name', 'branchName', 'branch'],
    );
    return _memo.putIfAbsent('$eventId\u0001$id\u0001$number\u0001$name', () {
      final known = _byEvent.containsKey(eventId);
      return _resolve(
        known ? _byEvent[eventId]! : branches,
        open: known ? _openEvents.contains(eventId) : hasOpenEvents,
        id: id,
        number: number,
        name: name,
      );
    });
  }

  /// True when the receipt's branch, as [branchOf] gave it, is the branch of a
  /// stock row (TAG-195). A receipt with no certain branch is on no row. A row
  /// that names no branch takes every receipt, but only where the campaign's
  /// whole stock is shared.
  static bool isRowReceipt(
    PortalBranchOption? receiptBranch,
    EventModel event, {
    required String rowBranchId,
    required String rowBranchName,
  }) {
    final row = PortalBranchOption(id: rowBranchId.trim(), name: rowBranchName.trim());
    if (row.id.isEmpty && row.name.isEmpty) return PortalBranchFilter.sharesStock(event);
    return receiptBranch != null && receiptBranch.isSame(row);
  }

  /// [branchOf] as the company's picker lists it, so one branch keeps one
  /// name across campaigns that write it differently.
  PortalBranchOption? companyBranchOf(Map<String, dynamic> data) {
    final b = branchOf(data);
    return b == null ? null : _companyMemo.putIfAbsent(b, () => refresh(b));
  }

  PortalBranchOption? _resolve(
    List<PortalBranchOption> options, {
    required bool open,
    required String id,
    required String number,
    required String name,
  }) {
    PortalBranchOption? byName(String n) =>
        n.isEmpty ? null : _unique(options, (o) => BranchNames.matchesBranchName(o.name, n));

    if (id.isNotEmpty) {
      final byId = _unique(options, (o) => o.id.toLowerCase() == id.toLowerCase());
      if (byId != null) return byId;
      // Some old receipts hold the branch name in the id field.
      final idAsName = byName(id);
      if (idAsName != null) return idAsName;
      // The id is a real one the list cannot confirm: a list still loading,
      // or a campaign saved without ids.
      if (open) return PortalBranchOption(id: id, name: name.isEmpty ? id : name);
      final named = byName(name);
      return named != null && named.id.isEmpty ? named : null;
    }

    final i = StoreCodeBranchResolver.campaignBranchIndex(number, [for (final o in options) o.id]);
    if (i != null) return options[i];
    final named = byName(name);
    if (named != null) return named;
    final ambiguous = options.any((o) => BranchNames.matchesBranchName(o.name, name));
    return open && name.isNotEmpty && !ambiguous ? PortalBranchOption(name: name) : null;
  }

  Iterable<EventModel> get events => _events;
}

/// The picked branch applied to campaigns and receipts.
class PortalBranchFilter {
  PortalBranchFilter({required this.index, required this.branch});

  final PortalBranchIndex index;
  final PortalBranchOption branch;

  /// For the screens' in-memory caches: another branch, or a changed branch
  /// list, never reads the numbers cached for this one.
  String get cacheKey => 'branch:${branch.id}:${branch.name}:${index.signature.hashCode}';

  bool hasBranch(EventModel event) => index.inEvent(branch, event) != null;

  bool belongs(Map<String, dynamic> data) => index.branchOf(data)?.isSame(branch) ?? false;

  /// The campaign as this branch sees it: only its own name, id and stock
  /// rows. A campaign without the branch keeps no rows.
  EventModel narrow(EventModel event) {
    final own = index.inEvent(branch, event);
    final rows = own == null
        ? const <AllocatedPrize>[]
        : [
            for (final p in event.allocatedPrizes)
              if (!p.isGeneral && _isOwnRow(p, own, event))
                p.copyWith(branchId: branch.id, branchName: branch.name),
          ];
    return event.copyWith(
      branchNames: own == null ? const [] : [branch.name],
      branchIds: own == null || branch.id.isEmpty ? const [] : [branch.id],
      isAllBranches: false,
      allocatedPrizes: rows,
    );
  }

  bool _isOwnRow(AllocatedPrize p, PortalBranchOption own, EventModel event) {
    final row = PortalBranchOption(id: p.branchId.trim(), name: p.branchName.trim());
    if (!row.isSame(own)) return false;
    if (row.id.isNotEmpty) return true;
    // A row with a name only, where two branches share that name.
    return index._optionsOf(event).where(row.isSame).length <= 1;
  }

  /// True when a branch is picked and none of [events] has it.
  static bool missingIn(PortalBranchFilter? filter, Iterable<EventModel> events) =>
      filter != null && events.isNotEmpty && !events.any(filter.hasBranch);

  /// All its stock rows are shared by every branch (no row names a branch).
  static bool sharesStock(EventModel event) =>
      event.allocatedPrizes.isNotEmpty && event.allocatedPrizes.every((p) => p.isGeneral);

  PortalBranchSplit<T> splitBy<T>(Iterable<T> items, Map<String, dynamic> Function(T) dataOf) {
    final mine = <T>[];
    var unknown = 0, unknownAccepted = 0;
    for (final item in items) {
      final data = dataOf(item);
      final b = index.branchOf(data);
      if (b == null) {
        unknown++;
        if (DailySalesAggregationService.isValidInvoice(data)) unknownAccepted++;
      } else if (b.isSame(branch)) {
        mine.add(item);
      }
    }
    return (mine: mine, unknown: unknown, unknownAccepted: unknownAccepted);
  }

  PortalBranchSplit<T> split<T extends QueryDocumentSnapshot>(Iterable<T> docs) =>
      splitBy(docs, (d) => (d.data() as Map<String, dynamic>?) ?? const {});

  /// The branch name in a file name.
  String get filePart => branch.name
      .replaceAll(RegExp(r'[^\w\s\u0600-\u06FF]'), ' ')
      .trim()
      .replaceAll(RegExp(r'\s+'), '_');
}

/// The picked branch, kept on this device for one company's brand portal.
class PortalBranchFilterStore {
  const PortalBranchFilterStore._();

  static String keyFor(String companySlug) => 'portal_branch_filter_${companySlug.trim().toLowerCase()}_brand';

  static Future<PortalBranchOption?> load(String companySlug) async {
    try {
      final raw = (await SharedPreferences.getInstance()).getString(keyFor(companySlug));
      return raw == null ? null : PortalBranchOption.fromJson(jsonDecode(raw));
    } catch (_) {
      return null;
    }
  }

  /// The next person to sign in on this device starts from all branches.
  static Future<void> clear(Iterable<String> companySlugs) async {
    for (final slug in {...companySlugs}) {
      if (slug.isNotEmpty) await save(slug, null);
    }
  }

  static Future<void> save(String companySlug, PortalBranchOption? branch) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (branch == null) {
        await prefs.remove(keyFor(companySlug));
      } else {
        await prefs.setString(keyFor(companySlug), jsonEncode(branch.toJson()));
      }
    } catch (_) {}
  }
}
