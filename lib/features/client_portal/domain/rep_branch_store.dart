import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/services/company_gifts_service.dart';
import '../../../core/utils/receipt_branch_resolver.dart';
import '../../../core/utils/store_code_branch_resolver.dart';
import '../../admin/domain/event_model.dart';
import '../../admin/domain/retail_chain_model.dart';
import '../../company_portal/domain/portal_branch_filter.dart';

/// TAG-198: the branch the rep works in, as a helper only.
///
/// It never decides which branch a receipt belongs to, whether the receipt is
/// accepted or whose stock is spent: those come from the receipt itself.
///
/// One saved choice for the line on the page, «الرصيد» and «الفواتير». Each
/// save writes the choice for the campaign(s) on screen and as the phone's
/// last choice; the last choice wins wherever that branch is in the campaign.
/// The brand portal's preview must not use this class at all.
class RepBranchStore {
  RepBranchStore({Future<SharedPreferences> Function()? prefs})
      : _prefs = prefs ?? SharedPreferences.getInstance;

  final Future<SharedPreferences> Function() _prefs;

  static const String _global = 'rep_branch_v1:last';
  static String _eventKey(String eventId) => 'rep_branch_v1:event:$eventId';

  // Before TAG-198 the two dialogs saved the branch name alone.
  static const String _legacyGlobal = 'pinned_branch_global';
  static String _legacyEventKey(String eventId) => 'pinned_branch_event_$eventId';

  /// The branches of [events]. [loaded] holds, by campaign id, the branches
  /// read for a campaign that runs everywhere ([needsBranchList]); without them
  /// the index is open ([PortalBranchIndex.hasOpenEvents]).
  static PortalBranchIndex indexFor(
    Iterable<EventModel> events, {
    Map<String, List<BranchModel>> loaded = const {},
  }) {
    final chains = <String, List<PortalBranchOption>>{};
    for (final e in events) {
      if (needsBranchList(e)) continue;
      chains.putIfAbsent(e.retailChainId.trim(), () => []);
    }
    for (final e in events.where(needsBranchList)) {
      final key = e.retailChainId.trim();
      final list = loaded[e.id];
      if (list == null || list.isEmpty) {
        chains.remove(key);
        continue;
      }
      chains[key] = [for (final b in list) PortalBranchOption(id: b.id, name: b.branchName)];
    }
    return PortalBranchIndex.build(events, chainBranches: chains);
  }

  /// True when the branches have to be read: the campaign names none, or it
  /// runs in its whole chain and names a few (TAG-338). With no chain to read,
  /// the named ones are all that is known.
  static bool needsBranchList(EventModel e) =>
      e.branchNames.every((n) => n.trim().isEmpty) || (e.isAllBranches && e.retailChainId.trim().isNotEmpty);

  /// The saved branch as [events] write it, or null.
  ///
  /// A campaign's own choice is dropped once its branch left the campaign, but
  /// never while the branch list is not known, and the last choice is kept.
  Future<PortalBranchOption?> load(PortalBranchIndex index, List<EventModel> events) async {
    try {
      final prefs = await _prefs();
      final last = _decode(prefs.getString(_global)) ?? _legacy(prefs.getString(_legacyGlobal));
      if (last != null) {
        final hit = _find(index.branches, last);
        if (hit != null) return hit;
        // The campaign's branches are not known: nothing says it is not in it.
        if (index.hasOpenEvents) return last;
      }
      if (events.length != 1) return null;
      final id = events.single.id;
      final own = _decode(prefs.getString(_eventKey(id))) ?? _legacy(prefs.getString(_legacyEventKey(id)));
      if (own == null) return null;
      final hit = _find(index.branches, own);
      if (hit == null && index.hasOpenEvents) return own;
      if (hit == null && index.branches.isNotEmpty) {
        await prefs.remove(_eventKey(id));
        await prefs.remove(_legacyEventKey(id));
      }
      return hit;
    } catch (_) {
      return null;
    }
  }

  /// Saves [branch] for those of [events] that have it, and as the last choice.
  Future<void> save(PortalBranchOption branch, PortalBranchIndex index, List<EventModel> events) async {
    try {
      final prefs = await _prefs();
      final raw = jsonEncode(branch.toJson());
      for (final e in events) {
        if (index.inEvent(branch, e) == null) continue;
        await prefs.setString(_eventKey(e.id), raw);
        await prefs.remove(_legacyEventKey(e.id));
      }
      await prefs.setString(_global, raw);
      await prefs.remove(_legacyGlobal);
    } catch (_) {}
  }

  /// TAG-270: the branch the rep app signed in with becomes the last choice.
  Future<void> remember(PortalBranchOption branch) => save(branch, PortalBranchIndex.build(const []), const []);

  /// Forgets [branch] for [events], and as the last choice when it is that.
  Future<void> clear(PortalBranchOption branch, List<EventModel> events) async {
    try {
      final prefs = await _prefs();
      for (final e in events) {
        await prefs.remove(_eventKey(e.id));
        await prefs.remove(_legacyEventKey(e.id));
      }
      final last = _decode(prefs.getString(_global)) ?? _legacy(prefs.getString(_legacyGlobal));
      if (last != null && last.isSame(branch)) {
        await prefs.remove(_global);
        await prefs.remove(_legacyGlobal);
      }
    } catch (_) {}
  }

  static PortalBranchOption? _decode(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    try {
      return PortalBranchOption.fromJson(jsonDecode(raw));
    } catch (_) {
      return null;
    }
  }

  static PortalBranchOption? _legacy(String? name) {
    final n = (name ?? '').trim();
    return n.isEmpty ? null : PortalBranchOption(name: n);
  }

  /// The single branch that is [saved], or null. Names match in full only:
  /// «سموحة ميني» never becomes «سموحة».
  static PortalBranchOption? _find(List<PortalBranchOption> options, PortalBranchOption saved) {
    final hits = options.where(saved.isSame).toList();
    if (hits.length > 1) {
      // Two branches with one name: only the same id tells them apart.
      return null;
    }
    return hits.isEmpty ? null : hits.single;
  }
}

/// TAG-198: gifts left for [branch] in [event], from the campaign already in
/// memory. Null when the campaign tracks no stock.
int? repBranchUnits(EventModel event, PortalBranchOption branch) =>
    event.remainingUnitsForBranch(repBranchKey(event, branch));

/// What [branch] is called in [event]'s stock rows: its id where the campaign
/// knows it, else the campaign's name for it.
String repBranchKey(EventModel event, PortalBranchOption branch) {
  final id = branch.id.toLowerCase();
  final known = id.isNotEmpty &&
      (event.branchIds.any((b) => b.trim().toLowerCase() == id) ||
          event.stockBranches.any((b) => b.id.toLowerCase() == id));
  return known ? branch.id : branch.nameIn(event) ?? branch.name;
}

/// TAG-385: what [branch] is called on [event]'s receipts, or null when it is
/// not in the campaign. A campaign of a whole chain may name a few branches
/// only: another branch of its chain is in it too, once the chain's list was
/// read ([index]). Its stock row's name comes first, as the scan saves that.
String? repBranchName(PortalBranchIndex index, PortalBranchOption branch, EventModel event) {
  final named = branch.nameIn(event);
  if (named != null || !event.isAllBranches || index.isOpen(event)) return named;
  final own = index.inEvent(branch, event);
  if (own == null) return null;
  for (final row in event.stockBranches) {
    if (own.id.isNotEmpty && row.id.trim().toLowerCase() == own.id.toLowerCase() && row.name.trim().isNotEmpty) {
      return row.name.trim();
    }
  }
  return own.name;
}

/// TAG-385: whether a receipt is of [own], a branch [event] does not name: by
/// the saved id, else the store code in its number, else the full name.
bool isReceiptOfUnnamedBranch(
  PortalBranchOption own,
  EventModel event, {
  required String branchId,
  required String branchName,
  required String receiptNumber,
}) {
  if (branchId.trim().isNotEmpty) return own.id.toLowerCase() == branchId.trim().toLowerCase();
  if (own.id.isNotEmpty) {
    final i = StoreCodeBranchResolver.campaignBranchIndex(receiptNumber, [own.id, ...event.branchIds]);
    if (i != null) return i == 0;
  }
  return own.isSame(PortalBranchOption(name: branchName.trim()));
}

/// TAG-198: the receipt's branches that are certain and are not [mine]. More
/// than one only when several campaigns read the receipt's branch differently.
List<PortalBranchOption> receiptBranchesOtherThan(
  PortalBranchOption? mine,
  Iterable<ReceiptBranchResolution> receipt,
) {
  if (mine == null) return const [];
  final out = <PortalBranchOption>[];
  for (final r in receipt) {
    final name = r.name.trim();
    if (!r.certain || name.isEmpty) continue;
    var id = (r.id ?? '').trim();
    // A stock row with no id gives its name as the id.
    if (CompanyGiftsService.matchesBranchName(id, name)) id = '';
    final branch = PortalBranchOption(id: id, name: name);
    if (branch.isSame(mine) || out.any(branch.isSame)) continue;
    out.add(branch);
  }
  return out;
}
