import '../../../core/services/company_gifts_service.dart';

/// The branches listed by the balances screen, each once (TAG-199).
///
/// Campaigns of one company can write the same branch differently («فرع سموحة»
/// and «فرع سموحة (الاسكندرية)»). The id decides (TAG-156); the first name seen
/// is the one shown, and any other name of that branch leads to it. A name is
/// compared only when one side has no id, and then never by a part of it.
class BranchColumns {
  final List<String> names = [];

  /// Shown name -> branch id, for the branches that have one.
  final Map<String, String> idByName = {};
  final Map<String, String> _nameById = {};
  final Map<String, String> _alias = {};

  void add(String rawName, String rawId) {
    final name = rawName.trim(), id = rawId.trim();
    if (name.isEmpty) return;
    final known = id.isEmpty ? null : _nameById[id.toLowerCase()];
    if (known != null) {
      _addAlias(name, known);
      return;
    }
    if (names.contains(name)) {
      if (id.isNotEmpty && !idByName.containsKey(name)) _setId(name, id);
      return;
    }
    final same = [
      for (final n in names)
        if (CompanyGiftsService.matchesBranchName(n, name)) n,
    ];
    if (id.isEmpty) {
      if (same.isEmpty) {
        names.add(name);
      } else if (same.length == 1) {
        _addAlias(name, same.single);
      }
      return;
    }
    // Listed before without an id: this is its id.
    final noId = same.where((n) => !idByName.containsKey(n)).toList();
    if (noId.length == 1) {
      _setId(noId.single, id);
      _addAlias(name, noId.single);
      return;
    }
    names.add(name);
    _setId(name, id);
  }

  void _setId(String name, String id) {
    idByName[name] = id;
    _nameById[id.toLowerCase()] = name;
  }

  void _addAlias(String name, String shown) {
    if (name != shown && !names.contains(name)) _alias.putIfAbsent(name, () => shown);
  }

  /// The shown name of a receipt's branch: by id, then by the one branch the
  /// name can mean. Null when that is not certain.
  String? shownNameOf({required String id, required String name}) {
    final byId = _nameById[id.trim().toLowerCase()];
    if (byId != null) return byId;
    final byName = CompanyGiftsService.resolveBranchName(name, names);
    if (byName != null) return byName;
    final other = CompanyGiftsService.resolveBranchName(name, _alias.keys);
    return other == null ? null : _alias[other];
  }
}
