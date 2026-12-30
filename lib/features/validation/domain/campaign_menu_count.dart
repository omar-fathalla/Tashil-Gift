/// The number of receipts the campaign lists may show, or null for none.
///
/// With one campaign picked only its receipts are loaded, so a count of any
/// other campaign, or of all of them, would be a false zero or a false total
/// (TAG-345). [campaignId] is null for the «all campaigns» line.
int? campaignMenuCount({
  required String selectedCampaignId,
  required int loaded,
  String? campaignId,
}) =>
    selectedCampaignId == 'all' || selectedCampaignId == campaignId ? loaded : null;
