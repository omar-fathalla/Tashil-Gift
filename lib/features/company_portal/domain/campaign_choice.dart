/// Which campaign a company portal tab stays on (TAG-303, TAG-310).
///
/// The portal's default campaign moves when a campaign is added or closed. A
/// tab takes the default once, and after that only the user changes it.
class CampaignChoice {
  bool _allPicked = false;
  String? _shown;

  /// The user asked for all campaigns, so a default that arrives later is not
  /// taken.
  void pickAll() => _allPicked = true;

  /// The campaign to move to after the tab got new settings, or null to stay.
  String? next({
    required String? selected,
    required String? oldLocked,
    required String? locked,
    required String? initial,
  }) {
    if (id(locked) != id(oldLocked)) {
      _allPicked = false;
      _shown = null;
      return id(locked) ?? id(initial);
    }
    if (id(locked) != null || id(selected) != null || _allPicked) return null;
    return id(initial);
  }

  /// True when [selected] was on the screen and is not in [campaigns] any more.
  /// [confirmed]: the server said that this is the whole list.
  bool isDeleted(String? selected, Iterable<String> campaigns, {required bool confirmed}) {
    final wanted = id(selected);
    if (wanted == null) return false;
    if (campaigns.contains(wanted)) {
      _shown = wanted;
      return false;
    }
    return confirmed && _shown == wanted;
  }

  /// [value] as a campaign id; null when it means all campaigns.
  static String? id(String? value) {
    final v = value?.trim() ?? '';
    return v.isEmpty || v.toLowerCase() == 'all' ? null : v;
  }
}
