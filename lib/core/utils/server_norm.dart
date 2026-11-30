/// TAG-99 (phase 2): the server's `norm()` (functions/consuming_spend_ladder.js)
/// in Dart. Product-set name keys (`normName`) are built with the server
/// version because the server decides the claim; the app's own
/// `PromotionalRuleMatcher._normalize` does more (diacritics, ؤ/ئ, unit
/// splitting ...) and must not be used for these keys.
///
/// Parity: test/fixtures/server_norm_cases.json (Dart and Node).
String serverNorm(Object? value) {
  return (value?.toString() ?? '')
      .replaceAll(RegExp('[أإآ]'), 'ا')
      .replaceAll('ة', 'ه')
      .replaceAll('ى', 'ي')
      .replaceAll(RegExp(r'[^\u0600-\u06FFa-zA-Z0-9]+'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim()
      .toLowerCase();
}
