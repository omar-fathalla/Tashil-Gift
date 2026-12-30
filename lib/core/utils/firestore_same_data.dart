/// Whether two documents hold the same data. A listener that also hears about
/// metadata uses it to skip a snapshot that changed nothing (TAG-278).
bool sameFirestoreData(Object? a, Object? b) {
  if (identical(a, b)) return true;
  if (a is Map && b is Map) {
    if (a.length != b.length) return false;
    for (final e in a.entries) {
      if (!b.containsKey(e.key) || !sameFirestoreData(e.value, b[e.key])) {
        return false;
      }
    }
    return true;
  }
  if (a is List && b is List) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (!sameFirestoreData(a[i], b[i])) return false;
    }
    return true;
  }
  return a == b;
}
