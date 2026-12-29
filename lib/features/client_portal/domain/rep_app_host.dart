import 'package:flutter/foundation.dart';

import 'campaign_load_state.dart';
import 'rep_queue.dart';

/// TAG-239: what the rep app (lib/main_rep.dart) adds to the rep screen. On
/// the web there is no host: the link itself says which company it is.
class RepAppHost {
  const RepAppHost({
    required this.onLoadState,
    required this.onChangeCompany,
    this.activity,
    this.queue,
  });

  /// The outcome of each campaign load, after the frame that shows it. A
  /// paused campaign is never [CampaignLoadState.ok].
  final ValueChanged<CampaignLoadState> onLoadState;

  /// The rep asked for another company, and agreed to lose what is typed.
  final VoidCallback onChangeCompany;

  /// Where the rep screen says if a receipt is open (TAG-244).
  final RepPageActivity? activity;

  /// Receipts taken with no network (TAG-271).
  final RepQueue? queue;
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
