import 'dart:async';

import 'package:flutter/services.dart' show AutofillHints, TextInput;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/design/tokens.dart';
import '../../../core/design/widgets/loading_indicator.dart';
import '../../../core/design/widgets/text_fields.dart';
import '../../../core/localization/app_strings.dart';
import '../../../core/services/e2e_semantics.dart';
import '../../../core/utils/arabic_numbers_utils.dart';
import '../../../core/config/app_env.dart';
import '../../client_portal/domain/rep_entry.dart' show kRepLinkHosts;
import '../../client_portal/presentation/widgets/rep_message.dart';
import '../../client_portal/presentation/widgets/rep_app_page.dart';
import '../domain/account_controller.dart';
import '../domain/account_models.dart';
import '../domain/marketing_join_store.dart';
import 'account_choices.dart';
import 'marketing_join_page.dart';

String accountErrorText(AppStrings strings, AccountException error) =>
    switch (error.problem) {
      AccountProblem.badPhone => strings.accountBadPhone,
      AccountProblem.badLogin => strings.accountBadLogin,
      AccountProblem.pending => strings.accountPending,
      AccountProblem.stopped => strings.accountStopped,
      AccountProblem.ended => strings.accountEnded,
      AccountProblem.companyRemoved => strings.accountCompanyRemoved,
      AccountProblem.agencyOnWeb => strings.accountAgencyOnWeb,
      AccountProblem.tooManyTries => strings.repSignInTooMany(
        ((error.retryAfter ?? const Duration(minutes: 1)).inSeconds / 60)
            .ceil()
            .clamp(1, 24 * 60),
      ),
      AccountProblem.device => strings.repSignInDevice,
      AccountProblem.offline => strings.accountOffline,
      AccountProblem.noAnswer => strings.repSignInNoAnswer,
      AccountProblem.notWiped => strings.accountNotWiped,
      AccountProblem.noBranch => strings.marketingNoBranch,
      AccountProblem.campaignGone => strings.marketingCampaignGone,
      AccountProblem.weakPassword => strings.joinPassWeak,
      AccountProblem.samePhone => strings.accountSamePhone,
      AccountProblem.phoneInUse => strings.joinInUse,
      AccountProblem.badEmail => strings.accountBadEmail,
      AccountProblem.phoneNotConfirmed => strings.accountPhoneNotConfirmed,
    };

/// TAG-324: phone and password of a company or marketing person.
class AccountSignInForm extends ConsumerStatefulWidget {
  const AccountSignInForm({super.key, required this.account});

  final AccountController account;

  @override
  ConsumerState<AccountSignInForm> createState() => _AccountSignInFormState();
}

class _AccountSignInFormState extends ConsumerState<AccountSignInForm> {
  final _phone = TextEditingController();
  final _password = TextEditingController();
  late final Listenable _typed = Listenable.merge([_phone, _password]);
  bool _hidden = true;
  bool _busy = false;
  bool _newAccount = false;
  bool _pageFailed = false;
  AccountException? _error;

  /// The real type of the account, after a right password only.
  AccountChoice? _other;

  /// TAG-325: a sent request to join marketing, until it is answered.
  JoinTicket? _ticket;

  @override
  void initState() {
    super.initState();
    _error = widget.account.error;
    widget.account.addListener(_onChoice);
    _shownChoice = widget.account.choice;
    unawaited(_loadTicket());
  }

  late AccountChoice _shownChoice;

  void _onChoice() {
    if (_shownChoice == widget.account.choice) return;
    _shownChoice = widget.account.choice;
    _clear();
  }

  @override
  void dispose() {
    widget.account.removeListener(_onChoice);
    _phone.dispose();
    _password.dispose();
    super.dispose();
  }

  void _clear() {
    if (!mounted) return;
    if (_error == null && _other == null && !_newAccount && !_pageFailed) {
      return;
    }
    setState(() {
      _pageFailed = false;
      _error = null;
      _other = null;
      _newAccount = false;
    });
  }

  Future<void> _loadTicket() async {
    final ticket = await ref.read(joinStoreProvider).load();
    if (mounted && ticket != null) setState(() => _ticket = ticket);
  }

  Future<void> _leaveTicket() async {
    setState(() => _ticket = null);
    await ref.read(joinStoreProvider).clear();
  }

  Future<void> _new() async {
    if (widget.account.choice != AccountChoice.marketing) {
      return setState(() => _newAccount = true);
    }
    final sent = await Navigator.of(
      context,
    ).push<bool>(MaterialPageRoute(builder: (_) => const MarketingJoinPage()));
    if (sent != true || !mounted) return;
    _clear();
    await _loadTicket();
  }

  Future<void> _run(Future<AccountChoice?> Function() work) async {
    if (_busy) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _pageFailed = false;
      _error = null;
      _other = null;
      _newAccount = false;
    });
    try {
      final other = await work();
      if (!mounted) return;
      setState(() => _other = other);
    } catch (e) {
      if (mounted) setState(() => _error = AccountException.from(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _submit() => _run(() async {
    final other = await widget.account.signIn(
      _phone.text.trim().toEnglishDigits(convertDecimal: false),
      _password.text,
    );
    if (other == null) TextInput.finishAutofillContext();
    return other;
  });

  Future<void> _continueAs(AccountChoice choice) => _run(() async {
    await widget.account.continueAs(choice);
    return null;
  });

  static String get _passwordPage =>
      '${kRepLinkHosts[AppEnv.current]!.first}/account/password';

  /// TAG-328: the web page sends the phone code. A phone sign-in never runs in
  /// the app, so it can never take the place of the rep's session.
  Future<void> _forgot() async {
    var opened = false;
    try {
      opened = await launchUrl(
        Uri.parse('https://$_passwordPage'),
        mode: LaunchMode.externalApplication,
      );
    } catch (_) {}
    if (mounted) setState(() => _pageFailed = !opened);
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(ref);
    final deleted = widget.account.deleted;
    final error = _error;
    final other = _other;
    final badPhone = error?.problem == AccountProblem.badPhone;
    final ticket = _ticket;
    if (ticket != null && widget.account.choice == AccountChoice.marketing) {
      return RepAppPage(
        body: '',
        choices: AccountChoices(account: widget.account),
        children: [
          MarketingJoinWaiting(
            key: ValueKey(ticket.requestId),
            ticket: ticket,
            onSignIn: () => unawaited(_leaveTicket()),
            onAgain: () async {
              await _leaveTicket();
              if (mounted) await _new();
            },
          ),
        ],
      );
    }
    return RepAppPage(
      body: '',
      choices: AccountChoices(account: widget.account, enabled: !_busy),
      children: [
        if (deleted != null) ...[
          RepMessage(
            deleted ? strings.accountDeleted : strings.accountClosing,
            isError: false,
          ),
          const SizedBox(height: TashilSpacing.lg),
        ],
        AutofillGroup(
          child: Column(
            children: [
              Semantics(
                identifier: E2eIds.accountPhone,
                child: TashilTextField(
                  key: const ValueKey(E2eIds.accountPhone),
                  label: strings.accountPhone,
                  controller: _phone,
                  enabled: !_busy,
                  leadingIcon: Icons.smartphone_outlined,
                  keyboardType: TextInputType.phone,
                  textDirection: TextDirection.ltr,
                  autofillHints: const [AutofillHints.telephoneNumber],
                  inputFormatters: const [ArabicToEnglishDigitsFormatter()],
                  errorText: badPhone ? strings.accountBadPhone : null,
                  onChanged: (_) => _clear(),
                ),
              ),
              const SizedBox(height: TashilSpacing.lg),
              Semantics(
                identifier: E2eIds.accountPassword,
                child: TashilTextField(
                  key: const ValueKey(E2eIds.accountPassword),
                  label: strings.accountPassword,
                  controller: _password,
                  enabled: !_busy,
                  leadingIcon: Icons.lock_outlined,
                  obscureText: _hidden,
                  keyboardType: TextInputType.visiblePassword,
                  textDirection: TextDirection.ltr,
                  autofillHints: const [AutofillHints.password],
                  trailing: IconButton(
                    tooltip: _hidden
                        ? strings.accountShowPassword
                        : strings.accountHidePassword,
                    icon: Icon(
                      _hidden
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                    ),
                    onPressed: () => setState(() => _hidden = !_hidden),
                  ),
                  onChanged: (_) => _clear(),
                ),
              ),
            ],
          ),
        ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: Semantics(
            identifier: E2eIds.accountForgot,
            child: TextButton(
              key: const ValueKey(E2eIds.accountForgot),
              onPressed: _busy ? null : _forgot,
              child: Text(strings.accountForgot),
            ),
          ),
        ),
        if (_pageFailed) RepMessage(strings.accountOpenPage(_passwordPage)),
        if (error != null && !badPhone) ...[
          const SizedBox(height: TashilSpacing.md),
          RepMessage(accountErrorText(strings, error)),
        ],
        if (other != null) ...[
          const SizedBox(height: TashilSpacing.md),
          RepMessage(
            strings.accountIsOther(accountChoiceName(strings, other)),
            isError: false,
          ),
          const SizedBox(height: TashilSpacing.sm),
          Semantics(
            identifier: E2eIds.accountOtherType,
            child: FilledButton.tonal(
              key: const ValueKey(E2eIds.accountOtherType),
              style: RepAppPage.wideButton,
              onPressed: () => _continueAs(other),
              child: Text(accountChoiceName(strings, other)),
            ),
          ),
        ],
        const SizedBox(height: TashilSpacing.xl),
        Semantics(
          identifier: E2eIds.accountSubmit,
          child: ListenableBuilder(
            listenable: _typed,
            builder: (context, _) => FilledButton(
              key: const ValueKey(E2eIds.accountSubmit),
              style: RepAppPage.wideButton,
              onPressed:
                  _busy || _phone.text.trim().isEmpty || _password.text.isEmpty
                  ? null
                  : _submit,
              child: _busy
                  ? LoadingIndicator(size: 32, semanticsLabel: strings.loading)
                  : Text(strings.repEntrySubmit),
            ),
          ),
        ),
        const SizedBox(height: TashilSpacing.sm),
        Semantics(
          identifier: E2eIds.accountNew,
          child: TextButton(
            key: const ValueKey(E2eIds.accountNew),
            onPressed: _busy ? null : _new,
            child: Text(strings.accountNew),
          ),
        ),
        if (_newAccount) RepMessage(strings.accountNewCompany, isError: false),
      ],
    );
  }
}
