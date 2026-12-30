import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_version_config.dart';
import '../../../../core/constants/country_currency_config.dart';
import '../../../../core/design/m3_scope.dart';
import '../../../../core/design/tokens.dart';
import '../../../../core/design/widgets/sheets.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../core/localization/locale_provider.dart';
import '../../../../core/services/e2e_semantics.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/enter_motion.dart';
import '../../../../core/widgets/switch_point_branding.dart';
import '../../../../core/widgets/tashil_gift_logo.dart';
import 'privacy_policy_tile.dart';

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
    this.onSignOut,
    this.onTerms,
    this.byCompany = false,
    this.changeLabel,
    this.lastItems = const [],
    this.branchName,
  });

  final List<RepMenuItem> items;

  /// Null: this account has nothing to change to (TAG-368).
  final VoidCallback? onChangeBranch;

  /// Null when the phone was not signed in with a branch code (TAG-314).
  final VoidCallback? onSignOut;

  /// The offer terms, only to read, inside the settings (TAG-272).
  final VoidCallback? onTerms;

  /// The change is of the company, not the branch (TAG-279).
  final bool byCompany;

  /// The change in other words than [byCompany] gives (TAG-368).
  final String? changeLabel;

  /// After the sign-out (TAG-368).
  final List<RepMenuItem> lastItems;
  final String? branchName;

  /// Where the text of every line starts: the tile's margin and padding, its
  /// icon and the gap after it.
  static const double _textStart = TashilSpacing.md + 16 + 24 + 16;
  static const _settingPadding = EdgeInsetsDirectional.only(
    start: _textStart - TashilSpacing.md,
    end: TashilSpacing.lg,
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final strings = AppStrings.of(ref);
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
                    if (items.isNotEmpty)
                      const Divider(
                        height: TashilSpacing.lg,
                        indent: TashilSpacing.xl,
                        endIndent: TashilSpacing.xl,
                      ),
                    if (onChangeBranch case final change?)
                      _tile(
                        context,
                        items.length,
                        RepMenuItem(
                          identifier: E2eIds.repChangeCompany,
                          icon: Icons.swap_horiz_rounded,
                          label:
                              changeLabel ??
                              (byCompany
                                  ? strings.repSwitchCompany
                                  : strings.repChangeCompany),
                          onTap: change,
                        ),
                      ),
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
                    if (onSignOut case final signOut?)
                      _tile(
                        context,
                        items.length + 2,
                        RepMenuItem(
                          identifier: E2eIds.repSignOut,
                          icon: Icons.logout_rounded,
                          label: strings.repSignOut,
                          onTap: signOut,
                        ),
                      ),
                    for (final (i, item) in lastItems.indexed)
                      _tile(context, items.length + 3 + i, item),
                  ],
                ),
              ),
              // Always on screen, whatever is open above them.
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: TashilSpacing.md,
                ),
                child: Semantics(
                  identifier: E2eIds.repDarkMode,
                  child: SwitchListTile(
                    key: const ValueKey(E2eIds.repDarkMode),
                    shape: const StadiumBorder(),
                    secondary: const Icon(Icons.dark_mode_outlined),
                    title: Text(
                      strings.repMenuDarkMode,
                      style: theme.textTheme.titleMedium,
                    ),
                    value: theme.brightness == Brightness.dark,
                    onChanged: (dark) =>
                        ref.read(themeModeProvider.notifier).state = dark
                        ? ThemeMode.dark
                        : ThemeMode.light,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(
                  _textStart,
                  TashilSpacing.xs,
                  TashilSpacing.xl,
                  TashilSpacing.lg,
                ),
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  // The build number is for support only: a long press.
                  child: Tooltip(
                    message: AppVersionConfig.fullBuildDisplay,
                    child: Text(
                      AppVersionConfig.versionDisplay,
                      key: const ValueKey('rep_menu_version'),
                      textDirection: TextDirection.ltr,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: cs.onSurfaceVariant,
                      ),
                    ),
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

  /// One line per setting, with its value; a tap opens the choices (TAG-314).
  List<Widget> _settings(
    BuildContext context,
    WidgetRef ref,
    AppStrings strings,
  ) {
    final lang = ref.watch(localeProvider).languageCode;
    final country = ref.watch(activeCountryProvider);
    String nameOf(CountryCurrency c) =>
        '${c.name(lang)} (${c.currencySymbolFor(lang)})';
    return [
      _choice<AppLanguage>(
        identifier: E2eIds.repLanguage,
        title: strings.repMenuLanguage,
        value: AppLanguage.values.firstWhere((l) => l.code == lang),
        values: AppLanguage.values,
        nameOf: (l) => l.label,
        onPicked: (l) => ref.setLocale(l.code),
      ),
      _choice<CountryCurrency>(
        identifier: E2eIds.repCountry,
        title: strings.repMenuCountry,
        value: country,
        values: CountryCurrencyConfig.supportedCountries,
        nameOf: nameOf,
        onPicked: (c) => ref.read(activeCountryProvider.notifier).state = c,
      ),
      if (onTerms case final open?)
        Semantics(
          identifier: E2eIds.repTerms,
          child: ListTile(
            key: const ValueKey(E2eIds.repTerms),
            contentPadding: _settingPadding,
            title: Text(strings.repTermsTitle),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () {
              Scaffold.of(context).closeDrawer();
              open();
            },
          ),
        ),
      const PrivacyPolicyTile(
        identifier: E2eIds.repPrivacy,
        contentPadding: _settingPadding,
      ),
    ];
  }

  Widget _choice<T>({
    required String identifier,
    required String title,
    required T value,
    required List<T> values,
    required String Function(T) nameOf,
    required ValueChanged<T> onPicked,
  }) => M3Scope(
    child: Builder(
      builder: (context) => Semantics(
        identifier: identifier,
        child: ListTile(
          key: ValueKey(identifier),
          contentPadding: _settingPadding,
          title: Text(title),
          subtitle: Text(nameOf(value)),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () async {
            final picked = await showActionSheet<T>(
              context: context,
              title: title,
              groups: [
                [
                  for (final v in values)
                    SheetAction(
                      label: nameOf(v),
                      value: v,
                      selected: v == value,
                    ),
                ],
              ],
            );
            if (picked != null && context.mounted) onPicked(picked);
          },
        ),
      ),
    ),
  );
}
