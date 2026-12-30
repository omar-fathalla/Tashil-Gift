import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// TAG-243: the phone app's side of ScreenWakeLock and PageVisibility.

/// The native side only sets and clears one flag (MainActivity.kt,
/// AppDelegate.swift); how many scans still need it is counted here.
@visibleForTesting
const MethodChannel screenAwakeChannel = MethodChannel('tashil/screen_awake');

final Set<Object> _held = {};

bool screenWakeLockSupported() =>
    !kIsWeb &&
    (defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS);

/// A new handle for each call. The flag goes on with the first one.
Future<Object?> requestScreenWakeLock() async {
  final handle = Object();
  _held.add(handle);
  if (_held.length > 1) return handle;
  try {
    await screenAwakeChannel.invokeMethod<void>('acquire');
    return handle;
  } catch (e) {
    debugPrint('ScreenWakeLock: not kept on: $e');
    _held.remove(handle);
    return null;
  }
}

/// The flag goes off with the last handle. A second release of the same
/// handle does nothing.
Future<void> releaseScreenWakeLock(Object handle) async {
  if (!_held.remove(handle) || _held.isNotEmpty) return;
  await screenAwakeChannel.invokeMethod<void>('release');
}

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
