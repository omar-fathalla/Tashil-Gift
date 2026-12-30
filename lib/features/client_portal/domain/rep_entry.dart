/// TAG-239: what the rep app opens on, from a typed company code or a pasted
/// rep link. Pure Dart. The links are the ones lib/main.dart opens on the web.
library;

import '../../../core/config/app_env.dart';
import '../../../core/services/anonymous_session_policy.dart'
    show entryRouteRoot, kRepLinkRoots;
import '../../../core/utils/app_url_paths.dart' show withLowercaseRouteRoot;
import '../../../core/utils/arabic_numbers_utils.dart';

/// A company code ([slug]), one campaign ([eventId]), or both.
class RepEntry {
  const RepEntry({this.slug = '', this.eventId = ''});

  /// Trimmed and lower case, like the rep screen reads it.
  final String slug;

  /// As written: campaign ids are case sensitive.
  final String eventId;

  bool get isEmpty => slug.isEmpty && eventId.isEmpty;

  @override
  bool operator ==(Object other) =>
      other is RepEntry && other.slug == slug && other.eventId == eventId;

  @override
  int get hashCode => Object.hash(slug, eventId);

  @override
  String toString() => 'RepEntry(slug: $slug, eventId: $eventId)';
}

enum RepEntryRejection {
  /// Nothing typed.
  empty,

  /// Not a code, and not a link of this system.
  invalid,

  /// A link of this system that is not for reps (portals, admin login).
  notRepLink,

  /// A production link in the dev app, or the other way round.
  otherEnvironment,
}

/// Exactly one of [entry] and [rejection] is set.
class RepEntryResult {
  const RepEntryResult.ok(RepEntry this.entry) : rejection = null;
  const RepEntryResult.rejected(RepEntryRejection this.rejection)
    : entry = null;

  final RepEntry? entry;
  final RepEntryRejection? rejection;
}

/// The sites each environment's rep links live on.
const Map<AppEnvironment, Set<String>> kRepLinkHosts = {
  AppEnvironment.dev: {
    'tashil-gift-dev.web.app',
    'tashil-gift-dev.firebaseapp.com',
  },
  AppEnvironment.prod: {
    'tashil-gift.web.app',
    'tashil-gift.firebaseapp.com',
    'gift.sw-point.com',
    'www.gift.sw-point.com',
  },
};

final RegExp _webLink = RegExp(r'https?://\S+', caseSensitive: false);
final RegExp _scheme = RegExp(r'^[a-z][a-z0-9+.-]*:', caseSensitive: false);
final RegExp _code = RegExp(r'^[\p{L}\p{N}_-]+$', unicode: true);

/// Reads [input] for a build of [env].
RepEntryResult parseRepEntry(String input, {required AppEnvironment env}) {
  const invalid = RepEntryResult.rejected(RepEntryRejection.invalid);
  var text = input.trim();
  if (text.isEmpty) {
    return const RepEntryResult.rejected(RepEntryRejection.empty);
  }
  // A whole message pasted around the link.
  text = _webLink.firstMatch(text)?.group(0) ?? text;

  final isPath = text.startsWith('/');
  if (!isPath && !_scheme.hasMatch(text) && !text.contains(RegExp('[./?#]'))) {
    final slug = _cleanSlug(text);
    return slug == null
        ? invalid
        : RepEntryResult.ok(RepEntry(slug: slug));
  }

  // "tashil-gift.web.app/c/x" is how a link looks when it is typed.
  if (!isPath && !_scheme.hasMatch(text)) text = 'https://$text';
  var uri = Uri.tryParse(text);
  if (uri == null) return invalid;
  if (!isPath) {
    if (uri.scheme != 'https' && uri.scheme != 'http') return invalid;
    if (!kRepLinkHosts[env]!.contains(uri.host)) {
      return kRepLinkHosts.values.any((hosts) => hosts.contains(uri!.host))
          ? const RepEntryResult.rejected(RepEntryRejection.otherEnvironment)
          : invalid;
    }
  }

  // Old links keep the route after a #: /#/c/2027.
  if (uri.fragment.isNotEmpty && (uri.path.isEmpty || uri.path == '/')) {
    final route = Uri.tryParse(uri.fragment.replaceFirst(RegExp(r'^!?/?'), '/'));
    if (route == null) return invalid;
    uri = route.query.isEmpty && uri.query.isNotEmpty
        ? route.replace(query: uri.query)
        : route;
  }
  uri = withLowercaseRouteRoot(uri);
  final root = entryRouteRoot(uri);
  if (!kRepLinkRoots.contains(root)) {
    return const RepEntryResult.rejected(RepEntryRejection.notRepLink);
  }

  final List<String> segments;
  final Map<String, String> query;
  try {
    segments = uri.pathSegments.where((s) => s.trim().isNotEmpty).toList();
    query = uri.queryParameters;
  } on FormatException {
    return invalid; // A broken % code.
  } on ArgumentError {
    return invalid;
  }
  final second = segments.length > 1 ? segments[1] : '';
  final String rawSlug;
  final String eventId;
  if (root == 'e' || root == 'event') {
    rawSlug = '';
    eventId = second.trim();
  } else {
    rawSlug = second.isNotEmpty
        ? second
        : (query['company'] ?? query['slug'] ?? '');
    eventId = (query['event'] ?? query['id'] ?? '').trim();
  }
  final slug = rawSlug.trim().isEmpty ? '' : _cleanSlug(rawSlug);
  // An event id is one Firestore document name.
  if (slug == null || eventId.contains('/')) return invalid;
  final entry = RepEntry(slug: slug, eventId: eventId);
  return entry.isEmpty ? invalid : RepEntryResult.ok(entry);
}

/// Null when [raw] cannot be a company code. Digits typed on an Arabic
/// keyboard are the same code.
String? _cleanSlug(String raw) {
  final slug = raw.toEnglishDigits().trim().toLowerCase();
  return _code.hasMatch(slug) ? slug : null;
}
