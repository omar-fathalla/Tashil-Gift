import 'package:flutter/foundation.dart';

import 'campaign_load_state.dart';

/// TAG-239: what the rep app (lib/main_rep.dart) adds to the rep screen. On
/// the web there is no host: the link itself says which company it is.
class RepAppHost {
  const RepAppHost({
    required this.onLoadState,
    required this.onChangeCompany,
    this.onChangeBranch,
    this.page,
  });

  /// The outcome of each campaign load, after the frame that shows it. A
  /// paused campaign is never [CampaignLoadState.ok].
  final ValueChanged<CampaignLoadState> onLoadState;

  /// The rep asked for another company, and agreed to lose what is typed.
  final VoidCallback onChangeCompany;

  /// TAG-270: opens the branch sign-in with the chain and branch still chosen.
  /// The phone stays signed in until another code works. Null when the app was
  /// opened with a link and not with a branch code.
  final VoidCallback? onChangeBranch;

  /// TAG-270: how the app asks the open rep screen if it may be closed.
  final RepPageProbe? page;
}

/// TAG-270: the rep screen sets [isIdle]; the app reads it before it signs a
/// stopped phone out, so a scan, a game or a typed customer is never cut off.
class RepPageProbe {
  bool Function()? isIdle;

  bool get mayClose => isIdle?.call() ?? true;
}
