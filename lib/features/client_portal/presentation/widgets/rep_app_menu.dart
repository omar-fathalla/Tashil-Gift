import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_version_config.dart';
import '../../../../core/constants/country_currency_config.dart';
import '../../../../core/design/tokens.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../core/localization/locale_provider.dart';
import '../../../../core/services/e2e_semantics.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/enter_motion.dart';
import '../../../../core/widgets/switch_point_branding.dart';
import '../../../../core/widgets/tashil_gift_logo.dart';

/// One line of the rep app's menu.
class RepMenuItem {
  const RepMenuItem({
    required this.identifier,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final String identifier;
  final IconData icon;
  final String label;
  final VoidCallback onTap;
}

/// TAG-278: the rep app's menu, on the side the language starts from. It holds
/// what the web page shows as buttons and in its header.
class RepAppMenu extends ConsumerWidget {
  const RepAppMenu({
    super.key,
    required this.items,
    required this.onChangeBranch,
    this.byCompany = false,
    this.branchName,
  });

  final List<RepMenuItem> items;
  final VoidCallback onChangeBranch;

  /// The change is of the company, not the branch (TAG-279).
  final bool byCompany;
  final String? branchName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final strings = AppStrings.of(ref);
    final change = RepMenuItem(
      identifier: E2eIds.repChangeCompany,
      icon: Icons.swap_horiz_rounded,
      label: byCompany ? strings.repSwitchCompany : strings.repChangeCompany,
      onTap: onChangeBranch,
    );
    // An open drawer alone does not tell Android that the app handles "back",
    // so newer Android versions closed the whole app from the menu.
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Scaffold.of(context).closeDrawer();
      },
      child: Drawer(
        width: 320,
        child: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.only(bottom: TashilSpacing.lg),
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(TashilSpacing.xl),
                      child: Row(
                        spacing: TashilSpacing.lg,
                        children: [
                          const TashilGiftLogo(size: 56),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  SwitchPointInfo.platformName,
                                  style: theme.textTheme.titleLarge,
                                ),
                                if (branchName != null)
                                  Text(
                                    branchName!,
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      color: cs.onSurfaceVariant,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    for (final (i, item) in items.indexed) _tile(context, i, item),
                    const Divider(
                      height: TashilSpacing.lg,
                      indent: TashilSpacing.xl,
                      endIndent: TashilSpacing.xl,
                    ),
                    _tile(context, items.length, change),
                    EnterMotion(
                      order: items.length + 1,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: TashilSpacing.md,
                        ),
                        child: ExpansionTile(
                          shape: const Border(),
                          leading: const Icon(Icons.settings_outlined),
                          title: Text(
                            strings.repMenuSettings,
                            style: theme.textTheme.titleMedium,
                          ),
                          children: _settings(context, ref, strings),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              // Always on screen, whatever is open above it.
              Padding(
                padding: const EdgeInsets.all(TashilSpacing.md),
                child: Text(
                  AppVersionConfig.fullBuildDisplay,
                  key: const ValueKey('rep_menu_version'),
                  textDirection: TextDirection.ltr,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: cs.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tile(BuildContext context, int order, RepMenuItem item) =>
      EnterMotion(
        order: order,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: TashilSpacing.md,
            vertical: 2,
          ),
          child: Semantics(
            identifier: item.identifier,
            child: ListTile(
              key: ValueKey(item.identifier),
              minTileHeight: 60,
              shape: const StadiumBorder(),
              leading: Icon(item.icon),
              title: Text(
                item.label,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              onTap: () {
                Scaffold.of(context).closeDrawer();
                item.onTap();
              },
            ),
          ),
        ),
      );

  List<Widget> _settings(
    BuildContext context,
    WidgetRef ref,
    AppStrings strings,
  ) {
    final cs = Theme.of(context).colorScheme;
    final lang = ref.watch(localeProvider).languageCode;
    final country = ref.watch(activeCountryProvider);
    return [
      SwitchListTile(
        title: Text(strings.repMenuDarkMode),
        value: Theme.of(context).brightness == Brightness.dark,
        onChanged: (dark) => ref.read(themeModeProvider.notifier).state = dark
            ? ThemeMode.dark
            : ThemeMode.light,
      ),
      for (final l in AppLanguage.values)
        ListTile(
          title: Text(l.label),
          selected: lang == l.code,
          trailing: lang == l.code
              ? Icon(Icons.check_rounded, color: cs.primary)
              : null,
          onTap: () => ref.setLocale(l.code),
        ),
      ListTile(
        title: Text(strings.repMenuCountry),
        subtitle: Text(
          '${country.fullName(lang)} (${country.currencySymbolFor(lang)})',
        ),
        onTap: () async {
          final picked = await showDialog<CountryCurrency>(
            context: context,
            builder: (c) => SimpleDialog(
              title: Text(strings.repMenuCountry),
              children: [
                for (final o in CountryCurrencyConfig.supportedCountries)
                  ListTile(
                    title: Text(
                      '${o.fullName(lang)} (${o.currencySymbolFor(lang)})',
                    ),
                    selected: o.code == country.code,
                    onTap: () => Navigator.pop(c, o),
                  ),
              ],
            ),
          );
          if (picked != null && context.mounted) {
            ref.read(activeCountryProvider.notifier).state = picked;
          }
        },
      ),
    ];
  }
}
