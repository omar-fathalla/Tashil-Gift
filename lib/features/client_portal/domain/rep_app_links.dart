import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_env.dart';
import 'rep_entry.dart';

/// TAG-244: rep links that Android opens in the app instead of the browser.
/// The rep app's home (RepHomePage) takes them from [waiting].
class RepAppLinks with WidgetsBindingObserver {
  RepAppLinks({this.env});

  /// Tests only; the build's own environment otherwise.
  final AppEnvironment? env;

  /// The last link that is not opened yet.
  final ValueNotifier<RepEntry?> waiting = ValueNotifier(null);

  /// Call before `runApp`: the first observer gets the link, so MaterialApp
  /// never puts a second rep page over the first.
  void start() {
    final binding = WidgetsBinding.instance;
    binding.addObserver(this);
    _read(binding.platformDispatcher.defaultRouteName);
  }

  void done() => waiting.value = null;

  @override
  Future<bool> didPushRouteInformation(RouteInformation info) async {
    _read(info.uri.toString());
    return true;
  }

  void _read(String route) {
    if (route == Navigator.defaultRouteName) return;
    final RepEntry? entry;
    try {
      entry = parseRepEntry(route, env: env ?? AppEnv.current).entry;
    } catch (e) {
      // A wrong APP_ENV: main() shows that message.
      debugPrint('[RepApp] link not read: $e');
      return;
    }
    if (entry == null) {
      debugPrint('[RepApp] not a rep link');
      return;
    }
    waiting.value = entry;
  }
}

/// Null everywhere but in the rep app (lib/main_rep.dart).
final repAppLinksProvider = Provider<RepAppLinks?>((_) => null);
