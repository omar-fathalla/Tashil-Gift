import '../../../core/scan/condition_kind.dart';
import '../../../core/scan/refusal.dart';

/// TAG-307: a refusal's message as the server's scan sent it. A reason this
/// app does not know is shown with the server's own words.
class ServerIssue {
  const ServerIssue._(this.code, this.titles, this.hints, this.action);

  final String code;
  final Map<String, String> titles;
  final Map<String, String> hints;

  /// A scan's answer has nothing to continue a game with, so anything other
  /// than a new photo or a new try closes the message.
  final ReceiptIssueAction action;

  static ServerIssue? parse(Object? raw) {
    if (raw is! Map) return null;
    final code = '${raw['code'] ?? ''}'.trim();
    if (code.isEmpty) return null;
    Map<String, String> texts(Object? v) => {
          if (v is Map)
            for (final e in v.entries)
              if (e.value is String && (e.value as String).trim().isNotEmpty)
                '${e.key}': (e.value as String).trim(),
        };
    return ServerIssue._(code, texts(raw['title']), texts(raw['hint']), switch (raw['action']) {
      'retake' => ReceiptIssueAction.retake,
      'tryAgain' => ReceiptIssueAction.tryAgain,
      _ => ReceiptIssueAction.close,
    });
  }

  bool get isKnown => refusalTexts.keys.any((k) => k.name == code);

  ReceiptIssueKind get kind =>
      refusalTexts.keys.firstWhere((k) => k.name == code, orElse: () => ReceiptIssueKind.generic);

  /// The language of the whole message for a rep who reads [lang]: Hindi only
  /// when nothing of it is missing.
  String messageLang(String lang) => switch (lang) {
        'ar' => 'ar',
        'hi' when titles.containsKey('hi') && hints.containsKey('hi') => 'hi',
        _ => 'en',
      };
}
