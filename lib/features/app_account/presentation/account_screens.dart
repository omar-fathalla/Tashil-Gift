import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/localization/app_strings.dart';
import '../../../core/services/e2e_semantics.dart';
import '../../../core/services/firebase_service.dart';
import '../../client_portal/presentation/widgets/rep_app_menu.dart' show RepMenuItem;
import '../../company_portal/domain/balance_editor.dart';
import '../../company_portal/presentation/phone/company_phone_page.dart';
import '../../company_portal/presentation/phone/phone_numbers.dart' show PhonePage, phoneExtraName;
import '../domain/account_controller.dart';
import '../domain/account_models.dart';
import 'marketing_screen.dart';

/// TAG-324: the one door to the company and marketing screens. The phone app
/// may import a company screen from this file only (tag239), and nothing it
/// reaches may call `scoped*()`: those give the rep's Firebase app. The
/// screens take Firebase from the providers (tag324).
///
/// [extra] is the page picked in the menu, for a company: see
/// [accountMenuItems].
Widget accountScreen(OpenAccount account, {AccountExtra? extra}) => switch (account.choice) {
  AccountChoice.product => CompanyPhonePage(account.company!.slug, extra: extra!),
  AccountChoice.marketing => const MarketingScreen(),
  AccountChoice.agency => _AgencyScreen(account.company!, extra: extra!),
  // The rep's app is not an account.
  AccountChoice.rep => const SizedBox.shrink(),
};

/// The page of the open account that was picked in the menu, or null.
typedef AccountExtra = ValueNotifier<PhonePage?>;

/// The account's own lines at the top of the menu (TAG-369): the pages that
/// have no place in the bar.
List<RepMenuItem> accountMenuItems(OpenAccount account, AppStrings strings, AccountExtra extra) => [
  if (account.company != null)
    for (final (page, id, icon) in const [
      (PhonePage.vouchers, E2eIds.companyVouchers, Icons.confirmation_number_outlined),
      (PhonePage.stock, E2eIds.companyStock, Icons.redeem_outlined),
    ])
      RepMenuItem(
        identifier: id,
        icon: icon,
        label: phoneExtraName(strings, page),
        onTap: () => extra.value = page,
      ),
];

/// TAG-327: the ad agency's pages of one company. Who may change balances gets
/// an editor on this session: its functions, and the company of its token.
class _AgencyScreen extends ConsumerStatefulWidget {
  const _AgencyScreen(this.company, {required this.extra});

  final AccountCompany company;
  final AccountExtra extra;

  @override
  ConsumerState<_AgencyScreen> createState() => _AgencyScreenState();
}

class _AgencyScreenState extends ConsumerState<_AgencyScreen> {
  late final AccountController? _account = ref.read(accountControllerProvider);
  BalanceEditor? _editor;

  @override
  void initState() {
    super.initState();
    if (!widget.company.canEdit) return;
    final auth = ref.read(firebaseAuthProvider);
    final functions = ref.read(firebaseFunctionsProvider);
    _editor = BalanceEditor(
      functions: () => functions,
      sessionCompany: () async =>
          (await auth.currentUser?.getIdTokenResult())?.claims?['companySlug']?.toString(),
      onNotAllowed: () => unawaited(_account?.check(force: true)),
    )..addListener(_tellAccount);
  }

  void _tellAccount() => _account?.unsaved.value = !(_editor?.isEmpty ?? true);

  @override
  void dispose() {
    _editor?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => CompanyPhonePage(
    widget.company.slug,
    companyName: widget.company.name,
    extra: widget.extra,
    agency: true,
    editor: _editor,
  );
}
