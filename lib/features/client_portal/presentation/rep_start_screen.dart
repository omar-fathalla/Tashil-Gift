import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/config/app_env.dart';
import '../../../core/design/m3_scope.dart';
import '../../../core/design/tokens.dart';
import '../../../core/design/widgets/menus.dart';
import '../../../core/design/widgets/text_fields.dart';
import '../../../core/localization/app_strings.dart';
import '../../../core/localization/locale_provider.dart';
import '../../../core/services/e2e_semantics.dart';
import '../domain/rep_entry.dart';

/// TAG-239: the rep app's first page. The rep types the company code or pastes
/// the link once; [onEntry] opens it.
class RepStartScreen extends ConsumerStatefulWidget {
  const RepStartScreen({
    super.key,
    required this.onEntry,
    this.initialText = '',
    this.noCampaign = false,
    this.env,
  });

  final void Function(RepEntry entry, String typed) onEntry;

  /// What the rep typed last time, when it opened nothing.
  final String initialText;

  /// True after [initialText] was tried and has no running campaign.
  final bool noCampaign;

  /// Null: the environment this build was made for.
  final AppEnvironment? env;

  @override
  ConsumerState<RepStartScreen> createState() => _RepStartScreenState();
}

class _RepStartScreenState extends ConsumerState<RepStartScreen> {
  late final _text = TextEditingController(text: widget.initialText);
  late bool _noCampaign = widget.noCampaign;
  RepEntryRejection? _rejection;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _clearError() {
    if (!_noCampaign && _rejection == null) return;
    setState(() {
      _noCampaign = false;
      _rejection = null;
    });
  }

  Future<void> _paste() async {
    final text = (await Clipboard.getData(Clipboard.kTextPlain))?.text?.trim();
    if (!mounted || text == null || text.isEmpty) return;
    _text.text = text;
    _clearError();
  }

  void _submit() {
    final result = parseRepEntry(_text.text, env: widget.env ?? AppEnv.current);
    final entry = result.entry;
    if (entry == null) {
      setState(() {
        _noCampaign = false;
        _rejection = result.rejection;
      });
      return;
    }
    FocusScope.of(context).unfocus();
    widget.onEntry(entry, _text.text.trim());
  }

  String? _error(AppStrings strings) => _noCampaign
      ? strings.repEntryNoCampaign
      : switch (_rejection) {
          null => null,
          RepEntryRejection.empty => strings.repEntryEmpty,
          RepEntryRejection.invalid => strings.repEntryInvalid,
          RepEntryRejection.notRepLink => strings.repEntryNotRepLink,
          RepEntryRejection.otherEnvironment =>
            strings.repEntryOtherEnvironment,
        };

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(ref);
    final language = ref.watch(localeProvider).languageCode;
    return M3Scope(
      child: Builder(
        builder: (context) {
          final theme = Theme.of(context);
          return Scaffold(
            appBar: AppBar(
              backgroundColor: theme.colorScheme.surface,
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
                        const SizedBox(height: TashilSpacing.sm),
                        Text(
                          strings.repEntryBody,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyLarge?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: TashilSpacing.xl),
                        Semantics(
                          identifier: E2eIds.repEntryField,
                          child: TashilTextField(
                            key: const ValueKey(E2eIds.repEntryField),
                            label: strings.repEntryField,
                            controller: _text,
                            errorText: _error(strings),
                            leadingIcon: Icons.storefront_outlined,
                            clearable: true,
                            keyboardType: TextInputType.url,
                            textDirection: TextDirection.ltr,
                            onChanged: (_) => _clearError(),
                            trailing: IconButton(
                              tooltip: strings.repEntryPaste,
                              icon: const Icon(Icons.content_paste),
                              onPressed: _paste,
                            ),
                          ),
                        ),
                        const SizedBox(height: TashilSpacing.lg),
                        Semantics(
                          identifier: E2eIds.repEntrySubmit,
                          child: FilledButton(
                            key: const ValueKey(E2eIds.repEntrySubmit),
                            style: FilledButton.styleFrom(
                              minimumSize: const Size.fromHeight(
                                TashilSizes.posButtonHeight,
                              ),
                            ),
                            onPressed: _submit,
                            child: Text(strings.repEntrySubmit),
                          ),
                        ),
                      ],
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
