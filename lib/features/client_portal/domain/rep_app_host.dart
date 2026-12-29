import 'package:flutter/foundation.dart';

import 'campaign_load_state.dart';

/// TAG-239: what the rep app (lib/main_rep.dart) adds to the rep screen. On
/// the web there is no host: the link itself says which company it is.
class RepAppHost {
  const RepAppHost({
    required this.onLoadState,
    required this.onChangeCompany,
    this.page,
  });

  /// The outcome of each campaign load, after the frame that shows it. A
  /// paused campaign is never [CampaignLoadState.ok].
  final ValueChanged<CampaignLoadState> onLoadState;

  /// The rep asked for another company or branch, and agreed to lose what is
  /// typed. After a branch sign-in (TAG-270) it opens the branch's companies
  /// when there is a choice, else the sign-in with the branch still chosen;
  /// the phone stays signed in until another code works.
  final VoidCallback onChangeCompany;

  /// TAG-270: how the app asks the open rep screen if it may be closed.
  final RepPageProbe? page;
}

/// TAG-270: the rep screen sets [isIdle]; the app reads it before it signs a
/// stopped phone out, so a scan, a game or a typed customer is never cut off.
class RepPageProbe {
  bool Function()? isIdle;

  bool get mayClose => isIdle?.call() ?? true;
}
