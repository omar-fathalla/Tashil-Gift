import 'package:flutter/material.dart' as flutter show ThemeMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_version_config.dart';
import '../../../core/design/tokens.dart';
import '../../../core/design/widgets/sheets.dart';
import '../../../core/localization/app_strings.dart';
import '../../../core/localization/locale_provider.dart';
import '../../../core/services/e2e_semantics.dart';
import '../../../core/theme/app_theme.dart' show themeModeProvider;
import '../domain/account_controller.dart';

/// «المزيد» of an account's screens: language, look, sign-out and the version.
/// The same for every type of account.
class AccountMorePage extends ConsumerWidget {
  const AccountMorePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppStrings.of(ref);
    final theme = Theme.of(context);
    final lang = ref.watch(localeProvider).languageCode;
    return ListView(
      padding: const EdgeInsets.symmetric(vertical: TashilSpacing.sm),
      children: [
        Semantics(
          identifier: E2eIds.marketingLanguage,
          child: ListTile(
            key: const ValueKey(E2eIds.marketingLanguage),
            leading: const Icon(Icons.language),
            title: Text(strings.repMenuLanguage),
            subtitle: Text(
              AppLanguage.values.firstWhere((l) => l.code == lang).label,
            ),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () async {
              final picked = await showActionSheet<AppLanguage>(
                context: context,
                title: strings.repMenuLanguage,
                groups: [
                  [
                    for (final l in AppLanguage.values)
                      SheetAction(
                        label: l.label,
                        value: l,
                        selected: l.code == lang,
                      ),
                  ],
                ],
              );
              if (picked != null && context.mounted) {
                ref.setLocale(picked.code);
              }
            },
          ),
        ),
        Semantics(
          identifier: E2eIds.marketingDarkMode,
          child: SwitchListTile(
            key: const ValueKey(E2eIds.marketingDarkMode),
            secondary: const Icon(Icons.dark_mode_outlined),
            title: Text(strings.repMenuDarkMode),
            value: theme.brightness == Brightness.dark,
            onChanged: (dark) => ref.read(themeModeProvider.notifier).state =
                dark ? flutter.ThemeMode.dark : flutter.ThemeMode.light,
          ),
        ),
        Semantics(
          identifier: E2eIds.marketingSignOut,
          child: ListTile(
            key: const ValueKey(E2eIds.marketingSignOut),
            leading: const Icon(Icons.logout),
            title: Text(strings.accountSignOut),
            onTap: () => ref.read(accountControllerProvider)?.signOut(),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(TashilSpacing.lg),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            // The build number is for support only: a long press.
            child: Tooltip(
              message: AppVersionConfig.fullBuildDisplay,
              child: Text(
                AppVersionConfig.versionDisplay,
                textDirection: TextDirection.ltr,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
