import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/design/m3_scope.dart';
import '../../../../core/design/tokens.dart';
import '../../../../core/design/widgets/menus.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../core/localization/locale_provider.dart';

/// TAG-239: the frame of the rep app's pages before the rep screen: language
/// menu, logo, app name, one line of text, then [children].
class RepAppPage extends ConsumerWidget {
  const RepAppPage({
    super.key,
    required this.body,
    required this.children,
    this.onBack,
    this.choices,
  });

  /// Empty: no line.
  final String body;
  final List<Widget> children;

  /// Null: there is nothing to go back to.
  final VoidCallback? onBack;

  /// TAG-324: who is signing in, under the app name.
  final Widget? choices;

  static final ButtonStyle wideButton = FilledButton.styleFrom(
    minimumSize: const Size.fromHeight(TashilSizes.posButtonHeight),
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppStrings.of(ref);
    final language = ref.watch(localeProvider).languageCode;
    return M3Scope(
      child: Builder(
        builder: (context) {
          final theme = Theme.of(context);
          return PopScope(
            canPop: onBack == null,
            onPopInvokedWithResult: (didPop, _) {
              if (!didPop) onBack?.call();
            },
            child: Scaffold(
              appBar: AppBar(
                backgroundColor: theme.colorScheme.surface,
                leading: onBack == null ? null : BackButton(onPressed: onBack),
                actions: [
                  MenuButton(
                    icon: Icons.language,
                    tooltip: strings.repEntryLanguage,
                    style: groupedMenuStyle,
                    menuChildren: groupedMenuChildren(context, [
                      [
                        for (final l in AppLanguage.values)
                          MenuOption(
                            label: l.label,
                            selected: l.code == language,
                            onPressed: () => ref.setLocale(l.code),
                          ),
                      ],
                    ]),
                  ),
                  const SizedBox(width: TashilSpacing.xs),
                ],
              ),
              body: SafeArea(
                child: Center(
                  child: SingleChildScrollView(
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: const EdgeInsets.all(TashilSpacing.page),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 560),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Center(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(
                                TashilRadius.large,
                              ),
                              child: Image.asset(
                                'assets/branding/rep_app_logo.png',
                                width: 72,
                                height: 72,
                                excludeFromSemantics: true,
                              ),
                            ),
                          ),
                          const SizedBox(height: TashilSpacing.lg),
                          Text(
                            'Tashil Gift',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.headlineMedium,
                          ),
                          if (choices != null) ...[
                            const SizedBox(height: TashilSpacing.lg),
                            choices!,
                          ],
                          if (body.isNotEmpty) ...[
                            const SizedBox(height: TashilSpacing.sm),
                            Text(
                              body,
                              textAlign: TextAlign.center,
                              style: theme.textTheme.bodyLarge?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                          const SizedBox(height: TashilSpacing.xl),
                          ...children,
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
