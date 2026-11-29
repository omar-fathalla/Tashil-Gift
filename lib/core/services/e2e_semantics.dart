import 'package:flutter/semantics.dart';

import 'e2e_semantics_dom.dart'
    if (dart.library.js_interop) 'e2e_semantics_dom_web.dart';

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
  fixE2eSemanticsDomDirection();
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

  // Delegate (promoter) journey, TAG-90: /promoter/<slug> header buttons.
  static const promoterCampaignBrief = 'e2e-promoter-campaign-brief';
  static const promoterGiftBalance = 'e2e-promoter-gift-balance';
  static const promoterInvoicesLog = 'e2e-promoter-invoices-log';
  static const customerName = 'e2e-customer-name';
  static const customerPhone = 'e2e-customer-phone';

  /// Emulator builds only (FIREBASE_EMULATOR + SYNTHETIC_RECEIPT_FIXTURE):
  /// loads the synthetic receipt without the browser file chooser, which
  /// Maestro web cannot answer.
  static const syntheticReceipt = 'e2e-synthetic-receipt';
}
