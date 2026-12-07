/// TAG-140: whether the rep page stays on «كل عروض الشركة (تلقائي)» after a
/// live update of the company's campaigns.
///
/// Any gift claim writes `allocatedPrizes` on its campaign document, so the
/// campaigns stream fires all day. A rep who picked one campaign must stay on
/// it; only the rep (`_onCampaignSelected`) turns auto mode off.
library;

/// Auto mode after a live snapshot.
///
/// * [currentAuto]: the mode before the snapshot (starts `true` on the page).
/// * [previousActiveId]: the campaign shown before the snapshot (`null` on the
///   first load).
/// * [campaignIds]: the campaigns the rep can use after the snapshot.
///
/// Auto comes back only when the campaign the rep had is gone from the list
/// (closed or paused for reps) and more than one campaign is left.
bool autoModeAfterSnapshot({
  required bool currentAuto,
  required String? previousActiveId,
  required List<String> campaignIds,
}) {
  if (currentAuto) return true;
  final stillThere = previousActiveId != null && campaignIds.contains(previousActiveId);
  if (stillThere) return false;
  return campaignIds.length > 1;
}
