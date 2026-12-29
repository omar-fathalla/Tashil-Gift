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
  final stillThere =
      previousActiveId != null && campaignIds.contains(previousActiveId);
  if (stillThere) return false;
  return campaignIds.length > 1;
}

/// TAG-143: the picker shows «كل عروض الشركة (تلقائي)» only when auto mode is
/// on and the company has more than one campaign for reps.
bool isAutoAllSelected({required bool autoMode, required int campaignCount}) =>
    autoMode && campaignCount > 1;

/// TAG-143: the campaign line and minimum spend on the rep page's welcome card.
///
/// In auto mode every campaign is checked with its own minimum (the scan uses
/// 0 for the combined pass), so the card names all the company's offers and
/// shows no single minimum; each campaign's minimum is next to its name in
/// the picker. On one campaign the card keeps its name and minimum.
({String name, double? minSpend}) repWelcomeCampaignLine({
  required bool autoAll,
  required String campaignName,
  required double minimumSpend,
  required String autoAllLabel,
}) {
  if (autoAll) return (name: autoAllLabel, minSpend: null);
  return (name: campaignName, minSpend: minimumSpend > 0 ? minimumSpend : null);
}

/// TAG-259: whether the line under the customer's phone may promise the gift
/// message on WhatsApp. It follows the campaigns' own WhatsApp switch: the
/// chosen campaign's, or in auto mode any of the offered campaigns.
bool showsWhatsappHint({
  required bool autoAll,
  required bool selectedEnabled,
  required Iterable<bool> offeredEnabled,
}) => autoAll ? offeredEnabled.any((on) => on) : selectedEnabled;
