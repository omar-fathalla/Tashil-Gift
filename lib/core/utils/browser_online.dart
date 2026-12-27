import 'package:flutter/foundation.dart';

import 'browser_online_stub.dart'
    if (dart.library.js_interop) 'browser_online_web.dart' as platform;

/// Whether the browser says it has a network (TAG-228). True means only that
/// it is not surely offline. Always true off the web; tests set the value.
final ValueNotifier<bool> browserOnline = _follow();

ValueNotifier<bool> _follow() {
  final online = ValueNotifier<bool>(platform.isBrowserOnline());
  platform.onBrowserOnlineChanged((value) => online.value = value);
  return online;
}
