import 'dart:async';

import 'package:flutter/widgets.dart';

/// Non-web: no browser wake lock. Shown or hidden comes from the app's life
/// cycle (the same code as on dev, TAG-243); web builds never use this file.
bool screenWakeLockSupported() => false;

Future<Object?> requestScreenWakeLock() async => null;

Future<void> releaseScreenWakeLock(Object handle) async {}

/// Shown or hidden, from the app's life cycle. `inactive` (the notification
/// shade, a permission question, or on the way back) changes nothing.
class _AppVisibility with WidgetsBindingObserver {
  _AppVisibility._(WidgetsBinding binding) {
    final now = binding.lifecycleState;
    if (now != null) didChangeAppLifecycleState(now);
    binding.addObserver(this);
  }

  static _AppVisibility? _instance;
  static _AppVisibility get instance =>
      _instance ??= _AppVisibility._(WidgetsBinding.instance);

  final StreamController<bool> changes = StreamController<bool>.broadcast();
  bool visible = true;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final next = switch (state) {
      AppLifecycleState.resumed => true,
      AppLifecycleState.hidden || AppLifecycleState.paused => false,
      AppLifecycleState.inactive || AppLifecycleState.detached => visible,
    };
    if (next == visible) return;
    visible = next;
    changes.add(next);
  }
}

bool isPageVisible() => _AppVisibility.instance.visible;

Stream<bool> pageVisibilityChanges() => _AppVisibility.instance.changes.stream;
