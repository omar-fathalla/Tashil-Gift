"use strict";

/**
 * Brand names the client knows (CampaignAiAssistantService.knownCompanySubBrands,
 * PromotionalRuleMatcher._brandRoots and the tenant competitor guards in
 * ai_receipt_service.dart). Used only to recognise a line that NAMES a brand
 * the campaign does not cover; it never puts a line into a campaign.
 * Words that are also everyday Arabic words (حلوة، المطبخ، الملكة، سيد …) are
 * left out so a generic line is not mistaken for another brand.
 */
const { norm } = require("./consuming_spend_ladder");

// TAG-159: shared with the app (lib/core/constants/known_brands.dart, generated
// by tool/gen_known_brands.dart; test/tag159_known_brands_parity_test.dart).
const COMPANY_BRANDS = require("./known_brands.json");

const GROUPS = COMPANY_BRANDS.map((group) => ({
  company: group.company.map(norm).filter(Boolean),
  brands: group.company.concat(group.brands).map(norm).filter(Boolean),
}));

function hasWords(text, token) {
  return ` ${text} `.includes(` ${token} `);
}

/**
 * Whether the line name contains a known brand that none of the campaign's
 * scope texts (rule brands, trigger, catalog names, required products) covers.
 * A company name in the scope covers all of that company's brands.
 */
function namesBrandOutsideCampaign(lineName, scopeTexts) {
  const name = norm(lineName);
  if (!name) return false;
  const scope = (scopeTexts || []).map(norm).filter(Boolean);
  const covered = (token) => scope.some((text) => hasWords(text, token));
  for (const group of GROUPS) {
    const companyCovered = group.company.some(covered);
    for (const token of group.brands) {
      if (hasWords(name, token) && !companyCovered && !covered(token)) return true;
    }
  }
  return false;
}

/** Every company / brand token of GROUPS (TAG-99: covered-token summary of a product set). */
const GROUP_TOKENS = [...new Set(GROUPS.flatMap((group) => group.brands))];

module.exports = { namesBrandOutsideCampaign, hasWords, GROUP_TOKENS };
