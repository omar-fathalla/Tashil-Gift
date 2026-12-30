import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/tokens.dart';
import '../../../core/localization/app_strings.dart';
import '../../client_portal/presentation/widgets/rep_message.dart';
import '../../company_portal/presentation/phone/company_phone_page.dart';
import '../domain/account_models.dart';
import 'marketing_screen.dart';

/// TAG-324: the one door to the company and marketing screens. The phone app
/// may import a company screen from this file only (tag239), and nothing it
/// reaches may call `scoped*()`: those give the rep's Firebase app. The
/// screens take Firebase from the providers (tag324).
Widget accountScreen(OpenAccount account) => switch (account.choice) {
  AccountChoice.product => CompanyPhonePage(account.company!.slug),
  AccountChoice.marketing => const MarketingScreen(),
  // TAG-327 puts its screens here.
  AccountChoice.agency ||
  AccountChoice.rep => const _Soon(),
};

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
