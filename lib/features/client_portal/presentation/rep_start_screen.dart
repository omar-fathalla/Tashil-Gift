import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/config/app_env.dart';
import '../../../core/design/tokens.dart';
import '../../../core/design/widgets/text_fields.dart';
import '../../../core/localization/app_strings.dart';
import '../../../core/services/e2e_semantics.dart';
import '../domain/rep_entry.dart';
import 'widgets/rep_app_page.dart';

/// TAG-239: opens the rep app on a company code or link. Dev builds only since
/// TAG-270: reps sign in with their branch code (rep_sign_in_screen.dart).
class RepStartScreen extends ConsumerStatefulWidget {
  const RepStartScreen({
    super.key,
    required this.onEntry,
    this.initialText = '',
    this.noCampaign = false,
    this.env,
    this.onBack,
  });

  final void Function(RepEntry entry, String typed) onEntry;

  /// What the rep typed last time, when it opened nothing.
  final String initialText;

  /// True after [initialText] was tried and has no running campaign.
  final bool noCampaign;

  /// Null: the environment this build was made for.
  final AppEnvironment? env;
  final VoidCallback? onBack;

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
    return RepAppPage(
      body: strings.repEntryBody,
      onBack: widget.onBack,
      children: [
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
            style: RepAppPage.wideButton,
            onPressed: _submit,
            child: Text(strings.repEntrySubmit),
          ),
        ),
      ],
    );
  }
}
