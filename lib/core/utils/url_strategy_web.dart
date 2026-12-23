import 'package:flutter_web_plugins/url_strategy.dart';

import 'app_url_paths.dart';

/// Web implementation of URL strategy configuring clean paths without hash (#).
void configureAppPathUrlStrategy() {
  setUrlStrategy(_AppPathUrlStrategy());
}

/// TAG-178: keeps the opened link in the history entry Flutter adds under the
/// page (see [historyUrlFor]).
class _AppPathUrlStrategy extends PathUrlStrategy {
  @override
  String prepareExternalUrl(String internalUrl) => super.prepareExternalUrl(
        historyUrlFor(internalUrl, currentPath: getPath()),
      );
}
