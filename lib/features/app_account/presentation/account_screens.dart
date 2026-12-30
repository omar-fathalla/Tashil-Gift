import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/tokens.dart';
import '../../../core/localization/app_strings.dart';
import '../../../core/services/e2e_semantics.dart';
import '../../client_portal/presentation/widgets/rep_app_menu.dart' show RepMenuItem;
import '../../client_portal/presentation/widgets/rep_message.dart';
import '../../company_portal/presentation/phone/company_phone_page.dart';
import '../../company_portal/presentation/phone/phone_numbers.dart' show PhonePage, phoneExtraName;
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
  // TAG-327 puts its screens here.
  AccountChoice.agency ||
  AccountChoice.rep => const _Soon(),
};

/// The page of the open account that was picked in the menu, or null.
typedef AccountExtra = ValueNotifier<PhonePage?>;

/// The account's own lines at the top of the menu (TAG-369): the pages that
/// have no place in the bar.
List<RepMenuItem> accountMenuItems(OpenAccount account, AppStrings strings, AccountExtra extra) => [
  if (account.choice == AccountChoice.product)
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

class _Soon extends ConsumerWidget {
  const _Soon();

  @override
  Widget build(BuildContext context, WidgetRef ref) => Center(
    child: Padding(
      padding: const EdgeInsets.all(TashilSpacing.page),
      child: RepMessage(AppStrings.of(ref).accountSoon, isError: false),
    ),
  );
}
