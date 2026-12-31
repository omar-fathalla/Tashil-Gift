import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/bidi.dart';
import '../../../core/design/tokens.dart';
import '../../../core/design/widgets/loading_indicator.dart';
import '../../../core/design/widgets/text_fields.dart';
import '../../../core/localization/app_strings.dart';
import '../../../core/services/e2e_semantics.dart';
import '../../../core/utils/arabic_numbers_utils.dart';
import '../../client_portal/presentation/widgets/rep_app_page.dart';
import '../../client_portal/presentation/widgets/rep_message.dart';
import '../domain/account_controller.dart';
import '../domain/account_models.dart';
import '../domain/marketing_account.dart';
import '../domain/marketing_join.dart';
import 'account_sign_in_form.dart' show accountErrorText;
import 'marketing_join_page.dart' show joinProblemText;

/// The body of one change in «حسابي» (TAG-395): what it does, the fields and
/// one button. It moves up with the keyboard and scrolls when it must.
class _Sheet extends ConsumerWidget {
  const _Sheet({
    required this.title,
    required this.text,
    required this.fields,
    required this.button,
    required this.busy,
    required this.onSave,
    this.error,
    this.after = const [],
  });

  final String title;
  final String text;
  final List<Widget> fields;
  final String button;
  final bool busy;
  final VoidCallback onSave;

  /// What is about no field.
  final String? error;
  final List<Widget> after;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final error = this.error;
    return PopScope(
      canPop: !busy,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          TashilSpacing.xl,
          0,
          TashilSpacing.xl,
          TashilSpacing.xl + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(title, style: theme.textTheme.titleLarge),
            ),
            const SizedBox(height: TashilSpacing.sm),
            Text(
              text,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: TashilSpacing.xl),
            AutofillGroup(
              child: Column(spacing: TashilSpacing.lg, children: fields),
            ),
            if (error != null) ...[
              const SizedBox(height: TashilSpacing.md),
              RepMessage(error),
            ],
            const SizedBox(height: TashilSpacing.xl),
            Semantics(
              identifier: E2eIds.accountSave,
              child: FilledButton(
                key: const ValueKey(E2eIds.accountSave),
                style: RepAppPage.wideButton,
                onPressed: busy ? null : onSave,
                child: busy
                    ? LoadingIndicator(
                        size: 32,
                        semanticsLabel: AppStrings.of(ref).loading,
                      )
                    : Text(button),
              ),
            ),
            ...after,
          ],
        ),
      ),
    );
  }
}

/// A password that can be shown.
class _PasswordField extends ConsumerStatefulWidget {
  const _PasswordField({
    required this.id,
    required this.label,
    required this.controller,
    required this.enabled,
    required this.onChanged,
    this.errorText,
    this.note,
    this.isNew = false,
  });

  final String id;
  final String label;
  final TextEditingController controller;
  final bool enabled;
  final VoidCallback onChanged;
  final String? errorText;
  final String? note;
  final bool isNew;

  @override
  ConsumerState<_PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends ConsumerState<_PasswordField> {
  bool _hidden = true;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(ref);
    final id = E2eIds.accountField(widget.id);
    return Semantics(
      identifier: id,
      child: TashilTextField(
        key: ValueKey(id),
        label: widget.label,
        controller: widget.controller,
        enabled: widget.enabled,
        leadingIcon: Icons.lock_outlined,
        supportingText: widget.note,
        errorText: widget.errorText,
        obscureText: _hidden,
        keyboardType: TextInputType.visiblePassword,
        textDirection: TextDirection.ltr,
        autofillHints: [
          widget.isNew ? AutofillHints.newPassword : AutofillHints.password,
        ],
        trailing: IconButton(
          tooltip: _hidden
              ? strings.accountShowPassword
              : strings.accountHidePassword,
          icon: Icon(
            _hidden ? Icons.visibility_outlined : Icons.visibility_off_outlined,
          ),
          onPressed: () => setState(() => _hidden = !_hidden),
        ),
        onChanged: (_) => widget.onChanged(),
      ),
    );
  }
}

/// What the three sheets share: one question at a time, and what went wrong.
mixin _Change<T extends ConsumerStatefulWidget> on ConsumerState<T> {
  bool busy = false;

  /// An [AccountException] or a [JoinException].
  Object? error;

  AccountProblem? get problem => switch (error) {
    AccountException(:final problem) => problem,
    _ => null,
  };

  JoinProblem? get codeProblem => switch (error) {
    JoinException(:final problem) => problem,
    _ => null,
  };

  void typed() {
    if (mounted) setState(() => error = null);
  }

  void refuse(Object why) => setState(() => error = why);

  Future<void> run(Future<void> Function() work) async {
    if (busy) return;
    if (mounted) {
      FocusScope.of(context).unfocus();
      setState(() {
        busy = true;
        error = null;
      });
    }
    Object? failed;
    try {
      await work();
    } catch (e) {
      failed = e is JoinException ? e : AccountException.from(e);
    }
    busy = false;
    error = failed;
    if (mounted) setState(() {});
  }

  /// Before the page hears of it, so its message shows on the page.
  void close() {
    if (!mounted) return;
    setState(() => busy = false);
    final route = ModalRoute.of(context);
    if (route?.isCurrent ?? false) Navigator.of(context).pop();
  }

  String errorText(AppStrings strings) => switch (error) {
    JoinException(:final problem) => joinProblemText(strings, problem),
    final e => accountErrorText(strings, AccountException.from(e!)),
  };

  String? wrongPassword(AppStrings strings) =>
      problem == AccountProblem.badLogin ? strings.accountDeleteWrong : null;
}

class ChangePasswordSheet extends ConsumerStatefulWidget {
  const ChangePasswordSheet({
    super.key,
    required this.account,
    required this.mine,
    required this.onDone,
  });

  final AccountController account;
  final MarketingAccount mine;
  final VoidCallback onDone;

  @override
  ConsumerState<ChangePasswordSheet> createState() =>
      _ChangePasswordSheetState();
}

class _ChangePasswordSheetState extends ConsumerState<ChangePasswordSheet>
    with _Change {
  final _now = TextEditingController();
  final _next = TextEditingController();

  @override
  void dispose() {
    _now.dispose();
    _next.dispose();
    super.dispose();
  }

  void _save() {
    final now = _now.text, next = _next.text;
    if (now.isEmpty) {
      return refuse(const AccountException(AccountProblem.badLogin));
    }
    final bad = passwordProblem(next, widget.mine.phone);
    if (bad != null) return refuse(JoinException(bad));
    unawaited(
      run(() async {
        await widget.account.changePassword(now, next);
        TextInput.finishAutofillContext();
        close();
        widget.onDone();
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(ref);
    final badNew =
        problem == AccountProblem.weakPassword ||
        (codeProblem?.isPassword ?? false);
    final badNow = problem == AccountProblem.badLogin;
    return _Sheet(
      title: strings.accountPasswordTitle,
      text: strings.accountPasswordText,
      button: strings.save,
      busy: busy,
      onSave: _save,
      error: error == null || badNew || badNow ? null : errorText(strings),
      fields: [
        _PasswordField(
          id: 'password',
          label: strings.accountPasswordNow,
          controller: _now,
          enabled: !busy,
          errorText: wrongPassword(strings),
          onChanged: typed,
        ),
        _PasswordField(
          id: 'new-password',
          label: strings.accountPasswordNew,
          controller: _next,
          enabled: !busy,
          isNew: true,
          note: strings.joinPasswordNote,
          errorText: badNew ? errorText(strings) : null,
          onChanged: typed,
        ),
      ],
    );
  }
}

class ChangeEmailSheet extends ConsumerStatefulWidget {
  const ChangeEmailSheet({
    super.key,
    required this.account,
    required this.mine,
    required this.onDone,
  });

  final AccountController account;
  final MarketingAccount mine;
  final ValueChanged<String> onDone;

  @override
  ConsumerState<ChangeEmailSheet> createState() => _ChangeEmailSheetState();
}

class _ChangeEmailSheetState extends ConsumerState<ChangeEmailSheet>
    with _Change {
  late final _email = TextEditingController(text: widget.mine.email);

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  void _save() {
    final email = _email.text.trim();
    if (email == widget.mine.email) return close();
    unawaited(
      run(() async {
        final kept = await widget.account.changeEmail(email);
        close();
        widget.onDone(kept);
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(ref);
    final bad = problem == AccountProblem.badEmail;
    final id = E2eIds.accountField('email');
    return _Sheet(
      title: strings.accountEmailTitle,
      text: strings.accountEmailText,
      button: strings.save,
      busy: busy,
      onSave: _save,
      error: error == null || bad ? null : errorText(strings),
      fields: [
        Semantics(
          identifier: id,
          child: TashilTextField(
            key: ValueKey(id),
            label: strings.accountEmail,
            controller: _email,
            enabled: !busy,
            clearable: true,
            leadingIcon: Icons.mail_outlined,
            keyboardType: TextInputType.emailAddress,
            textDirection: TextDirection.ltr,
            autofillHints: const [AutofillHints.email],
            errorText: bad ? errorText(strings) : null,
            onChanged: (_) => typed(),
          ),
        ),
      ],
    );
  }
}

/// The new number and the password, then the code that proves the number.
class ChangePhoneSheet extends ConsumerStatefulWidget {
  const ChangePhoneSheet({
    super.key,
    required this.account,
    required this.mine,
    required this.onDone,
  });

  final AccountController account;
  final MarketingAccount mine;
  final ValueChanged<String> onDone;

  @override
  ConsumerState<ChangePhoneSheet> createState() => _ChangePhoneSheetState();
}

class _ChangePhoneSheetState extends ConsumerState<ChangePhoneSheet>
    with _Change {
  static const _resendAfter = Duration(seconds: 45);

  late final NewPhoneBackend _codes;
  final _phone = TextEditingController();
  final _password = TextEditingController();
  final _code = TextEditingController();
  Timer? _second;
  DateTime? _sentAt;
  bool _onCode = false;
  bool _shortCode = false;
  bool _closed = false;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _codes = ref.read(newPhoneBackendProvider);
  }

  @override
  void dispose() {
    _closed = true;
    _second?.cancel();
    if (!_submitting) unawaited(_signOut());
    for (final c in [_phone, _password, _code]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _signOut() async {
    try {
      await _codes.signOut();
    } catch (e) {
      debugPrint('[NewPhone] sign-out failed: ${e.runtimeType}');
    }
  }

  int get _resendIn {
    final sent = _sentAt;
    if (sent == null) return 0;
    final left = _resendAfter - DateTime.now().difference(sent);
    return left.isNegative ? 0 : (left.inMilliseconds / 1000).ceil();
  }

  void _start() {
    final phone = egyptMobile(_phone.text);
    if (phone == null) {
      return refuse(const AccountException(AccountProblem.badPhone));
    }
    if (phone == widget.mine.phone) {
      return refuse(const AccountException(AccountProblem.samePhone));
    }
    final password = _password.text;
    if (password.isEmpty) {
      return refuse(const AccountException(AccountProblem.badLogin));
    }
    unawaited(
      run(() async {
        await widget.account.checkNewPhone(password, phone);
        await _send(phone, password);
      }),
    );
  }

  Future<void> _send(String phone, String password) async {
    if (_closed) return;
    // Nothing left of a change that was closed half way.
    await _signOut();
    final confirmed = await _codes.sendCode(
      phone,
      onConfirmed: () => unawaited(run(() => _submit(password))),
    );
    if (_closed) return _signOut();
    _sentAt = DateTime.now();
    _onCode = true;
    _code.clear();
    _second?.cancel();
    _second = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_resendIn == 0) timer.cancel();
      if (mounted) setState(() {});
    });
    if (confirmed) await _submit(password);
  }

  void _resend() {
    final phone = egyptMobile(_phone.text)!, password = _password.text;
    unawaited(run(() => _send(phone, password)));
  }

  void _confirm() {
    final code = _code.text.trim(), password = _password.text;
    if (code.length != 6) return setState(() => _shortCode = true);
    unawaited(
      run(() async {
        await _codes.confirm(code);
        await _submit(password);
      }),
    );
  }

  /// The number is confirmed. From here every end signs it out.
  Future<void> _submit(String password) async {
    if (_closed) return _signOut();
    _submitting = true;
    final String phone;
    try {
      phone = await widget.account.changePhone(
        password,
        await _codes.idToken(),
      );
    } catch (_) {
      _onCode = false;
      rethrow;
    } finally {
      _submitting = false;
      await _signOut();
    }
    close();
    widget.onDone(phone);
  }

  void _back() {
    setState(() {
      _onCode = false;
      error = null;
    });
    unawaited(_signOut());
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(ref);
    return _onCode ? _codeStep(strings) : _formStep(strings);
  }

  Widget _formStep(AppStrings strings) {
    final badPhone = switch (problem) {
      AccountProblem.badPhone ||
      AccountProblem.samePhone ||
      AccountProblem.phoneInUse => true,
      _ => codeProblem == JoinProblem.badPhone,
    };
    final badPassword = problem == AccountProblem.badLogin;
    final id = E2eIds.accountField('phone');
    return _Sheet(
      title: strings.accountPhoneTitle,
      text: strings.accountPhoneText,
      button: strings.accountPhoneSend,
      busy: busy,
      onSave: _start,
      error: error == null || badPhone || badPassword
          ? null
          : errorText(strings),
      fields: [
        Semantics(
          identifier: id,
          child: TashilTextField(
            key: ValueKey(id),
            label: strings.accountPhoneNew,
            controller: _phone,
            enabled: !busy,
            leadingIcon: Icons.smartphone_outlined,
            keyboardType: TextInputType.phone,
            textDirection: TextDirection.ltr,
            inputFormatters: const [ArabicToEnglishDigitsFormatter()],
            errorText: badPhone ? errorText(strings) : null,
            onChanged: (_) => typed(),
          ),
        ),
        _PasswordField(
          id: 'password',
          label: strings.accountPasswordNow,
          controller: _password,
          enabled: !busy,
          errorText: wrongPassword(strings),
          onChanged: typed,
        ),
      ],
    );
  }

  Widget _codeStep(AppStrings strings) {
    final wrong =
        codeProblem == JoinProblem.codeWrong ||
        codeProblem == JoinProblem.codeOld;
    final wait = _resendIn;
    final id = E2eIds.accountField('code');
    return _Sheet(
      title: strings.accountPhoneTitle,
      text: strings.joinCodeSent(Bidi.ltr(_phone.text.trim())),
      button: strings.joinConfirm,
      busy: busy,
      onSave: _confirm,
      error: error == null || wrong ? null : errorText(strings),
      fields: [
        Semantics(
          identifier: id,
          child: TashilTextField(
            key: ValueKey(id),
            label: strings.joinCodeTitle,
            controller: _code,
            enabled: !busy,
            leadingIcon: Icons.sms_outlined,
            keyboardType: TextInputType.number,
            textDirection: TextDirection.ltr,
            autofillHints: const [AutofillHints.oneTimeCode],
            maxLength: 6,
            inputFormatters: [
              const ArabicToEnglishDigitsFormatter(),
              FilteringTextInputFormatter.digitsOnly,
            ],
            errorText: _shortCode
                ? strings.joinCodeLength
                : wrong
                ? errorText(strings)
                : null,
            onChanged: (text) {
              _shortCode = false;
              typed();
              // The iPhone number pad has no «done» key.
              if (text.length == 6) FocusScope.of(context).unfocus();
            },
          ),
        ),
      ],
      after: [
        const SizedBox(height: TashilSpacing.sm),
        if (wait > 0)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: TashilSpacing.md),
            child: Text(
              strings.joinResendIn(wait),
              textAlign: TextAlign.center,
            ),
          )
        else
          Semantics(
            identifier: E2eIds.joinResend,
            child: TextButton(
              key: const ValueKey(E2eIds.joinResend),
              onPressed: busy ? null : _resend,
              child: Text(strings.joinResend),
            ),
          ),
        Semantics(
          identifier: E2eIds.joinChangePhone,
          child: TextButton(
            key: const ValueKey(E2eIds.joinChangePhone),
            onPressed: busy ? null : _back,
            child: Text(strings.joinChangePhone),
          ),
        ),
      ],
    );
  }
}
