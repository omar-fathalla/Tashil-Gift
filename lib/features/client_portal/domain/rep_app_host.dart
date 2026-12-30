import 'package:flutter/foundation.dart';

import 'campaign_load_state.dart';
import 'rep_queue.dart';

/// TAG-239: what the rep app (lib/main_rep.dart) adds to the rep screen. On
/// the web there is no host: the link itself says which company it is.
class RepAppHost {
  const RepAppHost({
    required this.onLoadState,
    required this.onChangeCompany,
    this.onSignOut,
    this.page,
    this.activity,
    this.queue,
    this.byCompany = false,
  });

  /// TAG-279: opened by a company code, so [onChangeCompany] asks for another
  /// company; after a branch sign-in it is about the branch.
  final bool byCompany;

  /// The outcome of each campaign load, after the frame that shows it. A
  /// paused campaign is never [CampaignLoadState.ok].
  final ValueChanged<CampaignLoadState> onLoadState;

  /// The rep asked for another company or branch, and agreed to lose what is
  /// typed. After a branch sign-in (TAG-270) it opens the branch's companies
  /// when there is a choice, else the sign-in with the branch still chosen;
  /// the phone stays signed in until another code works.
  final VoidCallback onChangeCompany;

  /// TAG-314: the rep signs out, after agreeing to it. Null when the phone was
  /// not signed in with a branch code. The server is asked first, so nobody is
  /// left outside without internet; [leave] is asked last, and when it says no
  /// the page stays as it is.
  final Future<RepSignOutResult> Function(bool Function() leave)? onSignOut;

  /// TAG-270: how the app asks the open rep screen if it may be closed.
  final RepPageProbe? page;

  /// Where the rep screen says if a receipt is open (TAG-244).
  final RepPageActivity? activity;

  /// Receipts taken with no network (TAG-271).
  final RepQueue? queue;
}

enum RepSignOutResult { done, offline, busy }

/// TAG-270: the app asks the open rep screen before it signs a stopped phone
/// out or shows the update page, so a scan, a game or a typed customer is
/// never cut off.
class RepPageProbe {
  Object? _page;
  bool Function()? _isIdle;

  void attach(Object page, bool Function() isIdle) {
    _page = page;
    _isIdle = isIdle;
  }

  /// The next page attaches before the old one is disposed. TAG-337: a closed
  /// page is never busy, or what waits for it waits for good.
  void detach(Object page) {
    if (!identical(_page, page)) return;
    _page = _isIdle = null;
  }

  bool get mayClose => _isIdle?.call() ?? true;
}

/// TAG-244: read when a link from another app wants to replace the page.
class RepPageActivity {
  Object? _page;
  bool Function()? _started;
  bool Function()? _saving;

  /// [started]: a photo, a customer or a scan would be lost. [saving]: the
  /// reading is over and the receipt is on its way to the server.
  void attach(
    Object page, {
    required bool Function() started,
    required bool Function() saving,
  }) {
    _page = page;
    _started = started;
    _saving = saving;
  }

  /// The next page attaches before the old one is disposed.
  void detach(Object page) {
    if (!identical(_page, page)) return;
    _page = _started = _saving = null;
  }

  bool get started => _started?.call() ?? false;
  bool get saving => _saving?.call() ?? false;
}
