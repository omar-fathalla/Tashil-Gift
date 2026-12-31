import 'package:flutter/semantics.dart';

import 'e2e_semantics_style.dart';

/// Maestro web (TAG-82 PR 3) reads the browser's accessibility tree, and
/// Flutter web builds that tree only after the user turns on accessibility.
/// An e2e build passes `--dart-define=E2E_SEMANTICS=true` to build it from the
/// start. A normal build (prod or dev) leaves this false and is unchanged.
const bool kE2eSemantics = bool.fromEnvironment('E2E_SEMANTICS');

SemanticsHandle? _e2eSemanticsHandle;

/// Call once in `main()` after `WidgetsFlutterBinding.ensureInitialized()`.
void enableE2eSemanticsIfRequested() {
  if (!kE2eSemantics || _e2eSemanticsHandle != null) return;
  _e2eSemanticsHandle = SemanticsBinding.instance.ensureSemantics();
  pinE2eSemanticsHostLeft();
}

/// Stable `Semantics(identifier: ...)` values the e2e flows select by, so a
/// flow does not depend on the Arabic text or the browser locale. Keep them in
/// sync with `maestro/**`.
abstract final class E2eIds {
  static const loginEmail = 'e2e-login-email';
  static const loginPassword = 'e2e-login-password';
  static const loginSubmit = 'e2e-login-submit';
  static const campaignCard = 'e2e-campaign-card';
  static const campaignActions = 'e2e-campaign-actions';
  static const campaignEdit = 'e2e-campaign-edit';
  static const campaignEditorTitle = 'e2e-campaign-editor-title';

  // TAG-90: delegate (promoter) journey.
  static const promoterBrief = 'e2e-promoter-brief';
  static const promoterBranch = 'e2e-promoter-branch';
  static const promoterGiftBalance = 'e2e-promoter-gift-balance';
  static const promoterInvoices = 'e2e-promoter-invoices';
  // TAG-105: the kit page's fields and scan button (text finders still work).
  static const promoterCustomerName = 'e2e-promoter-customer-name';
  static const promoterCustomerPhone = 'e2e-promoter-customer-phone';
  static const promoterScanReceipt = 'e2e-promoter-scan-receipt';
  static const useSyntheticReceipt = 'e2e-use-synthetic-receipt';

  // TAG-239: the rep app's start page.
  static const repEntryField = 'e2e-rep-entry-field';
  static const repEntrySubmit = 'e2e-rep-entry-submit';
  static const repChangeCompany = 'e2e-rep-change-company';
  static const repMenu = 'e2e-rep-menu';
  static const repCamera = 'e2e-rep-camera';
  static const repQueue = 'e2e-rep-queue';
  static const repTerms = 'e2e-rep-terms';
  static const repPrivacy = 'e2e-rep-privacy';
  static const repTermsPrivacy = 'e2e-rep-terms-privacy';
  static const repLanguage = 'e2e-rep-language';
  static const repCountry = 'e2e-rep-country';
  static const repDarkMode = 'e2e-rep-dark-mode';
  static const repSignOut = 'e2e-rep-sign-out';

  // TAG-270: the rep app's branch sign-in.
  static const repSignInChain = 'e2e-rep-sign-in-chain';
  static const repSignInBranch = 'e2e-rep-sign-in-branch';
  static const repSignInCode = 'e2e-rep-sign-in-code';
  static const repSignInSubmit = 'e2e-rep-sign-in-submit';
  static const repChangeBranch = 'e2e-rep-change-branch';

  // TAG-324: the app's sign-in for companies and marketing.
  static String accountChoice(String name) => 'e2e-account-choice-$name';
  static const accountPhone = 'e2e-account-phone';
  static const accountPassword = 'e2e-account-password';
  static const accountSubmit = 'e2e-account-submit';
  static const accountNew = 'e2e-account-new';
  static const accountOtherType = 'e2e-account-other-type';
  static const accountMenu = 'e2e-account-menu';
  static const accountPlace = 'e2e-account-place';
  static const accountSignOut = 'e2e-account-sign-out';
  static const companyCampaign = 'e2e-company-campaign';
  static const companyBranch = 'e2e-company-branch';
  static const companyDay = 'e2e-company-day';
  static const companyVouchers = 'e2e-company-vouchers';
  static const companyStock = 'e2e-company-stock';
  static String companyLoad(String eventId) => 'e2e-company-load-$eventId';

  // TAG-327: the agency changes balances.
  static String quota(String cell) => 'e2e-quota-$cell';
  static String quotaLess(String cell) => 'e2e-quota-less-$cell';
  static String quotaMore(String cell) => 'e2e-quota-more-$cell';
  static String quotaNumber(String cell) => 'e2e-quota-number-$cell';
  static const quotaField = 'e2e-quota-field';
  static const quotaDone = 'e2e-quota-done';
  static const quotaSave = 'e2e-balances-save';
  static const quotaUndo = 'e2e-balances-undo';
  static const quotaConfirm = 'e2e-balances-confirm';
  static const quotaCheck = 'e2e-balances-check';
  static const accountForgot = 'e2e-account-forgot';
  static const accountDelete = 'e2e-account-delete';
  static const accountDeletePassword = 'e2e-account-delete-password';
  static const accountDeleteConfirm = 'e2e-account-delete-confirm';
  static String accountCompany(String slug) => 'e2e-account-company-$slug';

  // TAG-395: «حسابي».
  static const accountMine = 'e2e-account-mine';
  static String accountRow(String name) => 'e2e-account-row-$name';
  static String accountField(String name) => 'e2e-account-field-$name';
  static const accountSave = 'e2e-account-save';

  // TAG-325: branch marketing.
  static String marketingTab(String name) => 'e2e-marketing-tab-$name';
  static String marketingCampaign(String id) => 'e2e-marketing-campaign-$id';
  static String marketingReceipt(String id) => 'e2e-marketing-receipt-$id';
  static const marketingBranchSearch = 'e2e-marketing-branch-search';
  static const marketingEnded = 'e2e-marketing-ended';
  static const marketingPickCampaign = 'e2e-marketing-pick-campaign';
  static const marketingPickDay = 'e2e-marketing-pick-day';
  static const marketingOlder = 'e2e-marketing-older';
  static const joinName = 'e2e-join-name';
  static const joinPhone = 'e2e-join-phone';
  static const joinPassword = 'e2e-join-password';
  static const joinChain = 'e2e-join-chain';
  static const joinBranch = 'e2e-join-branch';
  static const joinNext = 'e2e-join-next';
  static const joinCode = 'e2e-join-code';
  static const joinConfirm = 'e2e-join-confirm';
  static const joinResend = 'e2e-join-resend';
  static const joinChangePhone = 'e2e-join-change-phone';
  static const joinRefresh = 'e2e-join-refresh';
  static const joinEnter = 'e2e-join-enter';

  // TAG-245: the rep app's "update needed" page.
  static const repUpdate = 'e2e-rep-update';

  // TAG-91: agency (ops) portal journey. Every editable branch balance cell
  // carries this id; a flow picks one with `index:`.
  static const balanceCell = 'e2e-balance-cell';
  static const balancesSave = 'e2e-balances-save';
  static const portalUsername = 'e2e-portal-username';
  static const portalPassword = 'e2e-portal-password';
  static const portalSettings = 'e2e-portal-settings';

  /// Portal navigation rail item by tab index (agency: 0 invoices,
  /// 1 balances, 2 vouchers, 3 daily sales, 4 gift stock).
  static String portalTab(int index) => 'e2e-portal-tab-$index';
}
