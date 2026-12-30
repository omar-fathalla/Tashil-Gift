import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/tokens.dart';
import '../../../core/design/widgets/loading_indicator.dart';
import '../../../core/design/widgets/text_fields.dart';
import '../../../core/localization/app_strings.dart';
import '../../../core/services/e2e_semantics.dart';
import '../../client_portal/presentation/widgets/rep_message.dart';
import '../domain/account_controller.dart';
import '../domain/account_models.dart';
import 'account_sign_in_form.dart' show accountErrorText;

/// [finished] after a deletion, [ended] when the session was over anyway.
typedef AccountDeleteAnswer = ({bool? finished, AccountException? ended});

/// TAG-328: the person deletes their own account: what goes, what stays, and
/// the password once more. Pops null when nothing happened.
class AccountDeleteDialog extends ConsumerStatefulWidget {
  const AccountDeleteDialog({super.key, required this.account});

  final AccountController account;

  @override
  ConsumerState<AccountDeleteDialog> createState() =>
      _AccountDeleteDialogState();
}

class _AccountDeleteDialogState extends ConsumerState<AccountDeleteDialog> {
  final _password = TextEditingController();
  bool _busy = false;
  AccountException? _error;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _delete() async {
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    AccountDeleteAnswer? answer;
    try {
      final finished = await widget.account.requestDelete(_password.text);
      answer = (finished: finished, ended: null);
    } catch (e) {
      final error = AccountException.from(e);
      if (error.endsSession) {
        answer = (finished: null, ended: error);
      } else {
        _error = error;
      }
    }
    if (!mounted) return;
    setState(() => _busy = false);
    if (answer != null) Navigator.of(context).pop(answer);
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(ref);
    final scheme = Theme.of(context).colorScheme;
    final error = _error;
    final wrong = error?.problem == AccountProblem.badLogin;
    return PopScope(
      canPop: !_busy,
      child: AlertDialog(
        scrollable: true,
        title: Text(strings.accountDeleteTitle),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(strings.accountDeleteBody),
            const SizedBox(height: TashilSpacing.lg),
            Semantics(
              identifier: E2eIds.accountDeletePassword,
              child: TashilTextField(
                key: const ValueKey(E2eIds.accountDeletePassword),
                label: strings.accountPassword,
                controller: _password,
                enabled: !_busy,
                obscureText: true,
                keyboardType: TextInputType.visiblePassword,
                textDirection: TextDirection.ltr,
                errorText: wrong ? strings.accountDeleteWrong : null,
                onChanged: (_) => setState(() => _error = null),
              ),
            ),
            if (error != null && !wrong) ...[
              const SizedBox(height: TashilSpacing.md),
              RepMessage(accountErrorText(strings, error)),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: _busy ? null : () => Navigator.of(context).pop(),
            child: Text(strings.accountDeleteNo),
          ),
          Semantics(
            identifier: E2eIds.accountDeleteConfirm,
            child: TextButton(
              key: const ValueKey(E2eIds.accountDeleteConfirm),
              style: TextButton.styleFrom(foregroundColor: scheme.error),
              onPressed: _busy || _password.text.isEmpty ? null : _delete,
              child: _busy
                  ? LoadingIndicator(size: 24, semanticsLabel: strings.loading)
                  : Text(strings.accountDeleteYes),
            ),
          ),
        ],
      ),
    );
  }
}
