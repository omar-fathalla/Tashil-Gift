import 'package:flutter/foundation.dart';

import 'campaign_load_state.dart';

/// TAG-239: what the rep app (lib/main_rep.dart) adds to the rep screen. On
/// the web there is no host: the link itself says which company it is.
class RepAppHost {
  const RepAppHost({required this.onLoadState, required this.onChangeCompany});

  /// The outcome of each campaign load, after the frame that shows it. A
  /// paused campaign is never [CampaignLoadState.ok].
  final ValueChanged<CampaignLoadState> onLoadState;

  /// The rep asked for another company, and agreed to lose what is typed.
  final VoidCallback onChangeCompany;
}
