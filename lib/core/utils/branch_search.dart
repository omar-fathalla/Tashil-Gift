import 'store_code_branch_resolver.dart';

/// True when a branch picker's search text [query] finds this branch, by part
/// of its name or of the store code its [id] ends with.
bool branchMatchesQuery({
  required String id,
  required String name,
  required String query,
}) {
  final q = _fold(query);
  return q.isEmpty ||
      _fold(name).contains(q) ||
      StoreCodeBranchResolver.trailingDigits(id).contains(q);
}

String _fold(String s) => s
    .trim()
    .toLowerCase()
    .replaceAll(RegExp('[أإآ]'), 'ا')
    .replaceAll('ة', 'ه')
    .replaceAll('ى', 'ي');
