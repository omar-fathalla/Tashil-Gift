/// Address-bar rules for the web app (TAG-178). Pure Dart, so they are tested
/// on the VM; url_strategy_web.dart applies them in the browser.
library;

/// The path Flutter should write to the browser history for [internalUrl].
///
/// On start Flutter writes an extra history entry with an empty URL under the
/// page's own entry. The stock path strategy turns that empty URL into `/`,
/// the admin login, so Back on `/c/<slug>` left the rep page on `/` and the
/// next reload opened the login. An empty URL keeps [currentPath] (path and
/// query) instead. An explicit `/` stays `/`.
String historyUrlFor(String internalUrl, {required String currentPath}) =>
    internalUrl.isEmpty ? currentPath : internalUrl;

final RegExp _routeRoot = RegExp(r'^/?[A-Za-z-]+(?=/|$)');

/// [uri] with its first path segment in lower case, so `/C/2027` opens the
/// same page as `/c/2027`. The slug, event id and query are left as they are.
Uri withLowercaseRouteRoot(Uri uri) {
  final path = uri.path.replaceFirstMapped(
    _routeRoot,
    (m) => m[0]!.toLowerCase(),
  );
  return path == uri.path ? uri : uri.replace(path: path);
}
