/// How two branch names are compared, with no other import, so a screen that
/// only reads numbers does not pull in the service that gives gifts (TAG-326).
class BranchNames {
  const BranchNames._();

  /// Canonical Arabic-safe branch token normalizer (AIR-80 & Rule 8).
  /// Strips parenthetical governorates (e.g. "(الإسكندرية)", "(القاهرة)"), retail chain prefixes,
  /// and "فرع", while preserving all Arabic characters without destructive ASCII regexes.
  static String normalizeBranchToken(String raw) {
    // A few hundred branch names are compared thousands of times when a
    // branch index is built for all campaigns (TAG-341).
    if (_branchTokens.length > 5000) _branchTokens.clear();
    return _branchTokens.putIfAbsent(raw, () => _branchToken(raw));
  }

  static final _branchTokens = <String, String>{};

  static String _branchToken(String raw) {
    var s = raw
        .toLowerCase()
        .replaceAll(RegExp(r'[\u064B-\u065F\u0670\u0640]'), '')
        .replaceAll(RegExp(r'[أإآ]'), 'ا')
        .replaceAll('ة', 'ه')
        .replaceAll('ى', 'ي')
        .replaceAll('ؤ', 'و')
        .replaceAll('ئ', 'ي');
    // Strip parenthetical governorates and bracketed metadata first
    s = s.replaceAll(RegExp(r'\s*\([^)]*\)|\s*\[[^\]]*\]'), ' ');
    // Strip multi-word retail chain names
    for (final phrase in const [
      'اسواق فتح الله للجمله',
      'اسواق فتح الله',
      'فتح الله للجمله',
      'فتح الله',
      'جمله ماركت',
      'بيت الجمله',
      'خير زمان',
      'هايبر وان',
      'سوبر ماركت',
      'fatha..a',
      'fathalla',
    ]) {
      s = s.replaceAll(phrase, ' ');
    }
    s = s.replaceAll(RegExp(r'[^\w\s\d\u0600-\u06FF]'), ' ');
    const stopWords = {
      'اسواق',
      'سوق',
      'فتح',
      'الله',
      'للجمله',
      'كارفور',
      'سبينس',
      'زهران',
      'كازيون',
      'بيم',
      'هايبر',
      'سوبر',
      'ماركت',
      'سلسله',
      'فرع',
      'مفرع',
      'fathalla',
      'fatha',
      'gomla',
      'carrefour',
      'spinneys',
      'store',
      'branch',
      'pos',
    };
    final tokens = s
        .split(RegExp(r'\s+'))
        .where((t) => t.isNotEmpty && !stopWords.contains(t))
        .toList();
    return tokens.join(' ').trim();
  }

  /// True when [b1] and [b2] name the same branch: equal text, or equal
  /// after stripping the city in brackets, the chain name and "فرع".
  ///
  /// TAG-156: no partial match. «سموحة» is not «سموحة ميني», «نيس» is not
  /// «نيس2». A partial match let the balances screen write one branch's
  /// stock on another branch's row.
  static bool matchesBranchName(String b1, String b2) {
    final t1 = b1.trim().toLowerCase();
    final t2 = b2.trim().toLowerCase();
    if (t1.isEmpty || t2.isEmpty) return false;
    if (t1 == t2) return true;
    final c1 = normalizeBranchToken(b1);
    final c2 = normalizeBranchToken(b2);
    if (c1.isEmpty || c2.isEmpty) return false;
    return c1 == c2;
  }

  /// The one name in [candidates] that [raw] names, or null.
  ///
  /// Equal name first (see [matchesBranchName]). When none is equal, a
  /// candidate that holds [raw] as whole words is taken only if it is the
  /// only one: «سيدي جابر» against «سيدي جابر المحطة» and «سيدي جابر ميني»
  /// gives null, never a guess.
  static String? resolveBranchName(String raw, Iterable<String> candidates) {
    final list = candidates.where((c) => c.trim().isNotEmpty).toList();
    if (raw.trim().isEmpty || list.isEmpty) return null;
    final equal = list.where((c) => matchesBranchName(c, raw)).toSet().toList();
    if (equal.length == 1) return equal.first;
    if (equal.length > 1) return null;
    final r = normalizeBranchToken(raw);
    if (r.length < 3) return null;
    final words = r.split(' ');
    bool holds(String c) {
      final cw = normalizeBranchToken(c).split(' ');
      for (var i = 0; i + words.length <= cw.length; i++) {
        var ok = true;
        for (var j = 0; j < words.length; j++) {
          if (cw[i + j] != words[j]) {
            ok = false;
            break;
          }
        }
        if (ok) return true;
      }
      return false;
    }

    final holding = list.where(holds).toSet().toList();
    return holding.length == 1 ? holding.first : null;
  }

  /// The id of the branch named [name] in the parallel lists [names] /
  /// [ids], or '' when no single branch has that name.
  static String branchIdForName(String name, List<String> names, List<String> ids) {
    final hit = resolveBranchName(name, names);
    if (hit == null) return '';
    final i = names.indexOf(hit);
    return i >= 0 && i < ids.length ? ids[i].trim() : '';
  }

  /// True when a stock row (`rowBranchId` / `rowBranchName`) belongs to the
  /// branch `branchId` / `branchName`.
  ///
  /// TAG-156: each branch stands alone. When both sides carry a branch id the
  /// ids decide, whatever the names say (a row named «سموحة ميني» with the
  /// id of سموحة is سموحة's row). Names are compared only when one side has
  /// no id, and then only by [matchesBranchName].
  static bool isSameBranch({
    required String rowBranchId,
    required String rowBranchName,
    required String branchId,
    required String branchName,
  }) {
    final a = rowBranchId.trim(), b = branchId.trim();
    if (a.isNotEmpty && b.isNotEmpty) return a.toLowerCase() == b.toLowerCase();
    return matchesBranchName(rowBranchName, branchName);
  }
}
