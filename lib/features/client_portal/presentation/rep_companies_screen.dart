import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/tokens.dart';
import '../../../core/design/widgets/loading_indicator.dart';
import '../../../core/localization/app_strings.dart';
import '../../../core/services/e2e_semantics.dart';
import '../domain/rep_access.dart';
import 'rep_sign_in_screen.dart';
import 'widgets/rep_app_page.dart';

/// TAG-270: the companies with a campaign running in the rep's branch. Opened
/// only when there is not exactly one, or by «تغيير الشركة».
class RepCompaniesScreen extends ConsumerWidget {
  const RepCompaniesScreen({
    super.key,
    required this.branch,
    required this.companies,
    required this.error,
    required this.onOpen,
    required this.onRefresh,
    required this.onChangeBranch,
    this.onBack,
  });

  final RepBranch branch;

  /// Null while the server is asked.
  final List<RepCompany>? companies;
  final RepAccessException? error;
  final ValueChanged<RepCompany> onOpen;
  final VoidCallback onRefresh;
  final VoidCallback onChangeBranch;

  /// Back to the company that was open; null when there was none.
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppStrings.of(ref);
    final companies = this.companies;
    final error = this.error;
    final List<Widget> content;
    if (error != null) {
      content = [
        RepMessage(repAccessErrorText(strings, error)),
        const SizedBox(height: TashilSpacing.lg),
        FilledButton(
          style: RepAppPage.wideButton,
          onPressed: onRefresh,
          child: Text(strings.repSignInRetry),
        ),
      ];
    } else if (companies == null) {
      content = [
        Center(child: LoadingIndicator(semanticsLabel: strings.loading)),
      ];
    } else if (companies.isEmpty) {
      content = [
        RepMessage(strings.repCompaniesNone, isError: false),
        const SizedBox(height: TashilSpacing.lg),
        FilledButton(
          style: RepAppPage.wideButton,
          onPressed: onRefresh,
          child: Text(strings.repCompaniesRefresh),
        ),
      ];
    } else {
      content = [
        RepMessage(strings.repCompaniesTitle, isError: false),
        const SizedBox(height: TashilSpacing.lg),
        for (final c in companies)
          Padding(
            padding: const EdgeInsets.only(bottom: TashilSpacing.sm),
            child: FilledButton.tonal(
              style: RepAppPage.wideButton,
              onPressed: () => onOpen(c),
              child: Text(c.name.isEmpty ? c.slug : c.name),
            ),
          ),
      ];
    }
    return RepAppPage(
      body: branch.name,
      onBack: onBack,
      children: [
        ...content,
        const SizedBox(height: TashilSpacing.sm),
        Semantics(
          identifier: E2eIds.repChangeBranch,
          child: TextButton(
            key: const ValueKey(E2eIds.repChangeBranch),
            onPressed: onChangeBranch,
            child: Text(strings.repChangeBranch),
          ),
        ),
      ],
    );
  }
}
