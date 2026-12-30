import 'dart:async';

import '../../features/admin/domain/event_model.dart';
import '../../features/admin/domain/retail_chain_model.dart';

/// TAG-164: the branches a scan sends to the reader (branch signatures),
/// shared across scans on the rep page.
///
/// Before this every scan re-read the campaign branches one doc at a time
/// with an 8s timeout, and the second attempt started all over again. On a
/// slow shop network more than half the scans waited 16s and went on with
/// no branch data.
///
/// Now: one load per scope, started when the page opens; a scan that finds
/// it still running waits on the same load; only a non-empty success is
/// kept, for [ttl].
class CampaignBranchCache {
  CampaignBranchCache._();

  static Duration ttl = const Duration(minutes: 30);

  /// Overridable clock for tests.
  static DateTime Function() now = DateTime.now;

  static final Map<String, _Entry> _done = {};
  static final Map<String, Future<List<BranchModel>>> _inflight = {};

  /// Where a [load] for [key] would come from right now:
  /// `cache`, `inflight` or `fresh`.
  static String sourceFor(String key) {
    if (peek(key) != null) return 'cache';
    if (_inflight.containsKey(key)) return 'inflight';
    return 'fresh';
  }

  /// The kept list for [key], or null when missing or expired.
  static List<BranchModel>? peek(String key) {
    final e = _done[key];
    if (e == null) return null;
    if (now().difference(e.at) > ttl) {
      _done.remove(key);
      return null;
    }
    return e.branches;
  }

  /// The cached list, the load already running for [key], or a new load
  /// with [loader]. A failed or empty load is not kept, so the next call
  /// starts a new one.
  static Future<List<BranchModel>> load(
    String key,
    Future<List<BranchModel>> Function() loader,
  ) {
    final cached = peek(key);
    if (cached != null) return Future.value(cached);
    final running = _inflight[key];
    if (running != null) return running;
    late final Future<List<BranchModel>> f;
    f = Future<List<BranchModel>>.sync(loader).then((list) {
      if (identical(_inflight[key], f)) _inflight.remove(key);
      if (list.isNotEmpty) _done[key] = _Entry(List.unmodifiable(list), now());
      return list;
    }, onError: (Object e, StackTrace s) {
      if (identical(_inflight[key], f)) _inflight.remove(key);
      return Future<List<BranchModel>>.error(e, s);
    });
    _inflight[key] = f;
    // A preload nobody awaits must not surface as an uncaught error.
    unawaited(f.then<void>((_) {}, onError: (_) {}));
    return f;
  }

  static void clear() {
    _done.clear();
    _inflight.clear();
  }
}

class _Entry {
  _Entry(this.branches, this.at);
  final List<BranchModel> branches;
  final DateTime at;
}

/// The branch inputs of a scan, built the same way for the scan and for the
/// page-open preload so both use the same cache key.
class CampaignBranchScope {
  CampaignBranchScope._({
    required this.branchIds,
    required this.branchNames,
    required this.chainIdsJoined,
    required this.eventId,
  });

  /// Campaign branch ids in campaign order, without duplicates.
  final List<String> branchIds;

  /// Names aligned with [branchIds] ('' when the campaign has none).
  final List<String> branchNames;

  /// Retail chain ids of the campaigns, comma-joined.
  final String chainIdsJoined;

  /// The scan's primary campaign id; used by the no-ids, no-chain path.
  final String eventId;

  /// No ids and no chain: the branches come from `listCampaignBranches`
  /// (anonymous) or `getBranchesForEvent`.
  bool get usesEventFallback => branchIds.isEmpty && chainIdsJoined.isEmpty;

  factory CampaignBranchScope.fromEvents(
    List<EventModel> events, {
    required EventModel primary,
  }) {
    final ids = <String>[];
    final names = <String>[];
    for (final ev in events) {
      for (int i = 0; i < ev.branchIds.length; i++) {
        final id = ev.branchIds[i].trim();
        if (id.isEmpty || ids.contains(id)) continue;
        ids.add(id);
        names.add(i < ev.branchNames.length ? ev.branchNames[i] : '');
      }
    }
    final chains = events
        .map((e) => e.retailChainId)
        .where((c) => c.trim().isNotEmpty)
        .join(',');
    return CampaignBranchScope._(
      branchIds: ids,
      branchNames: names,
      chainIdsJoined: chains,
      eventId: primary.id,
    );
  }

  /// TAG-338: every branch of [event], for the rep's own branch only. A
  /// campaign of the whole chain may still name a few branches; the scan's
  /// scope ([fromEvents]) reads those alone, and so it has another key.
  factory CampaignBranchScope.allOf(EventModel event) {
    final scan = CampaignBranchScope.fromEvents([event], primary: event);
    if (!event.isAllBranches || scan.chainIdsJoined.isEmpty) return scan;
    return CampaignBranchScope._(
      branchIds: const [],
      branchNames: const [],
      chainIdsJoined: scan.chainIdsJoined,
      eventId: event.id,
    );
  }

  /// Sorted ids + sorted chains; the event id only on the fallback path.
  String get cacheKey {
    final ids = [...branchIds]..sort();
    final chains = chainIdsJoined
        .split(RegExp(r'[,،]'))
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toSet()
        .toList()
      ..sort();
    final ev = usesEventFallback ? eventId : '';
    return 'ids=${ids.join('|')};chains=${chains.join('|')};ev=$ev';
  }
}
