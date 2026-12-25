import '../../../core/services/company_gifts_service.dart';
import '../../../core/utils/store_code_branch_resolver.dart';
import '../../admin/domain/event_model.dart';

/// The campaigns with one name per branch id, and one id per name (TAG-197).
///
/// The reports group and filter by the branch name they show. The id decides
/// (TAG-156): a branch written in two ways gets the first name, and two
/// branches written the same way get their code after the name.
List<EventModel> withUniqueBranchNames(List<EventModel> events) {
  final nameById = <String, String>{};
  void add(String rawId, String rawName) {
    final id = rawId.trim().toLowerCase(), name = rawName.trim();
    if (id.isNotEmpty && name.isNotEmpty) nameById.putIfAbsent(id, () => name);
  }

  for (final e in events) {
    for (var i = 0; i < e.branchNames.length && i < e.branchIds.length; i++) {
      add(e.branchIds[i], e.branchNames[i]);
    }
  }
  for (final e in events) {
    for (final p in e.allocatedPrizes) {
      add(p.branchId, p.branchName);
    }
  }

  final uses = <String, int>{};
  for (final n in nameById.values) {
    uses[n] = (uses[n] ?? 0) + 1;
  }
  final labelById = nameById.map((id, name) {
    if (uses[name] == 1) return MapEntry(id, name);
    final code = StoreCodeBranchResolver.trailingDigits(id);
    return MapEntry(id, '$name (${code.isEmpty ? id : code})');
  });

  String label(String rawId, String rawName) {
    final name = rawName.trim();
    final byId = labelById[rawId.trim().toLowerCase()];
    if (byId != null) return byId;
    if (rawId.trim().isNotEmpty || name.isEmpty) return name;
    // A name with no id is the one branch it can mean, else it stays as it is.
    final same = [
      for (final e in nameById.entries)
        if (CompanyGiftsService.matchesBranchName(e.value, name)) e.key,
    ];
    return same.length == 1 ? labelById[same.single]! : name;
  }

  return [
    for (final e in events)
      e.copyWith(
        branchNames: [
          for (var i = 0; i < e.branchNames.length; i++)
            label(i < e.branchIds.length ? e.branchIds[i] : '', e.branchNames[i]),
        ],
        allocatedPrizes: [
          for (final p in e.allocatedPrizes) p.copyWith(branchName: label(p.branchId, p.branchName)),
        ],
      ),
  ];
}
