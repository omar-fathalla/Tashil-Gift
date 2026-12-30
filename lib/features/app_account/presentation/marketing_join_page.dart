import 'dart:async';

import 'package:flutter/services.dart'
    show AutofillHints, FilteringTextInputFormatter, TextInput;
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
import '../../client_portal/presentation/widgets/rep_pick_menu.dart';
import '../domain/marketing_join.dart';
import '../domain/marketing_join_store.dart';

String joinProblemText(AppStrings strings, JoinProblem problem) =>
    switch (problem) {
      JoinProblem.badName => strings.joinBadName,
      JoinProblem.badPhone => strings.accountBadPhone,
      JoinProblem.passShort => strings.joinPassShort,
      JoinProblem.passDigits => strings.joinPassDigits,
      JoinProblem.passPhone => strings.joinPassPhone,
      JoinProblem.passSpace => strings.joinPassSpace,
      JoinProblem.passWeak => strings.joinPassWeak,
      JoinProblem.badBranch => strings.joinBadBranch,
      JoinProblem.codeWrong => strings.joinCodeWrong,
      JoinProblem.codeOld => strings.joinCodeOld,
      JoinProblem.tooMany => strings.joinTooMany,
      JoinProblem.noSms => strings.joinNoSms,
      JoinProblem.locked => strings.joinLocked,
      JoinProblem.inUse => strings.joinInUse,
      JoinProblem.member => strings.joinMember,
      JoinProblem.otherKind => strings.joinOtherKind,
      JoinProblem.stale => strings.joinStale,
      JoinProblem.device => strings.repSignInDevice,
      JoinProblem.offline => strings.accountOffline,
      JoinProblem.again => strings.joinAgain,
    };

/// TAG-325: a new branch marketing account: details, then the SMS code, once.
/// Pops with true when the request is in.
class MarketingJoinPage extends ConsumerStatefulWidget {
  const MarketingJoinPage({super.key});

  @override
  ConsumerState<MarketingJoinPage> createState() => _MarketingJoinPageState();
}

class _MarketingJoinPageState extends ConsumerState<MarketingJoinPage> {
  static const _resendAfter = Duration(seconds: 45);

  late final JoinBackend _backend = ref.read(joinBackendProvider);
  late final JoinFlow _flow = JoinFlow(_backend, ref.read(joinStoreProvider))
    ..addListener(_onFlow)
    ..onSent = _onSent;

  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  final _branchText = TextEditingController();
  final _code = TextEditingController();
  bool _hidden = true;
  List<JoinChain>? _chains;
  JoinProblem? _loadProblem;
  JoinChain? _chain;
  JoinBranch? _branch;

  /// What each field says after «التالي».
  JoinProblem? _badName, _badPhone, _badPassword, _badBranch;
  bool _shortCode = false;
  Timer? _second;
  JoinStep _shown = JoinStep.form;

  @override
  void initState() {
    super.initState();
    _branchText.addListener(_onBranchText);
    unawaited(_load());
  }

  @override
  void dispose() {
    _second?.cancel();
    _flow
      ..removeListener(_onFlow)
      ..dispose();
    for (final c in [_name, _phone, _password, _branchText, _code]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loadProblem = null);
    try {
      final chains = await _backend.branches();
      if (!mounted) return;
      setState(() {
        _chains = chains;
        _chain = defaultJoinChain(chains);
      });
    } catch (e) {
      if (mounted) {
        setState(() => _loadProblem = JoinException.from(e).problem);
      }
    }
  }

  void _onSent() {
    TextInput.finishAutofillContext();
    if (mounted) Navigator.of(context).pop(true);
  }

  void _onFlow() {
    if (!mounted) return;
    if (_flow.step != _shown) {
      _shown = _flow.step;
      _code.clear();
      _shortCode = false;
    }
    if (_flow.step == JoinStep.code && !(_second?.isActive ?? false)) {
      _second = Timer.periodic(const Duration(seconds: 1), (timer) {
        if (!mounted || _resendIn == 0) timer.cancel();
        if (mounted) setState(() {});
      });
    }
    // Under the field it is about.
    final problem = _flow.problem;
    setState(() {
      if (_flow.step != JoinStep.form || problem == null) return;
      if (problem == JoinProblem.badName) _badName = problem;
      if (problem == JoinProblem.badPhone) _badPhone = problem;
      if (problem == JoinProblem.badBranch) _badBranch = problem;
      if (problem.isPassword) _badPassword = problem;
    });
  }

  int get _resendIn {
    final sent = _flow.sentAt;
    if (sent == null) return 0;
    final left = _resendAfter - DateTime.now().difference(sent);
    return left.isNegative ? 0 : (left.inMilliseconds / 1000).ceil();
  }

  void _pickChain(String? id) {
    final chain = _chains?.where((c) => c.id == id).firstOrNull;
    if (chain == null || chain.id == _chain?.id) return;
    setState(() {
      _chain = chain;
      _branch = null;
    });
    _branchText.clear();
  }

  /// The field is typed in to search: a branch counts only while its whole
  /// name is there.
  void _onBranchText() {
    final text = _branchText.text.trim();
    if (text == (_branch?.name ?? '')) return;
    // The menu also writes its text while it is being built.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _branchText.text.trim() != text) return;
      if (text == _branch?.name) return;
      final hits = _chain?.branches.where((b) => b.name == text).toList();
      setState(() => _branch = hits?.length == 1 ? hits!.single : null);
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  void _typed(void Function() clear) {
    setState(clear);
    _flow.clearProblem();
  }

  void _next() {
    FocusScope.of(context).unfocus();
    final name = personName(_name.text);
    final phone = egyptMobile(_phone.text);
    final password = _password.text;
    final branch = _branch;
    setState(() {
      _badName = name == null ? JoinProblem.badName : null;
      _badPhone = phone == null ? JoinProblem.badPhone : null;
      _badPassword = passwordProblem(password, phone);
      _badBranch = branch == null ? JoinProblem.badBranch : null;
    });
    if (name == null ||
        phone == null ||
        branch == null ||
        _badPassword != null) {
      return;
    }
    unawaited(
      _flow.start(
        name: name,
        phone: phone,
        password: password,
        branchId: branch.id,
      ),
    );
  }

  void _confirm() {
    final code = _code.text.trim();
    if (code.length != 6) return setState(() => _shortCode = true);
    FocusScope.of(context).unfocus();
    unawaited(_flow.confirm(code));
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(ref);
    final code = _flow.step == JoinStep.code;
    return RepAppPage(
      body: code
          ? strings.joinCodeSent(Bidi.ltr(_flow.localPhone))
          : strings.accountNew,
      onBack: code && !_flow.busy
          ? _flow.editDetails
          : () => Navigator.of(context).pop(false),
      children: code ? _codeStep(strings) : _formStep(strings),
    );
  }

  Widget _mainButton(
    AppStrings strings, {
    required String id,
    required String label,
    required VoidCallback onPressed,
  }) => Semantics(
    identifier: id,
    child: FilledButton(
      key: ValueKey(id),
      style: RepAppPage.wideButton,
      onPressed: _flow.busy ? null : onPressed,
      child: _flow.busy
          ? LoadingIndicator(size: 32, semanticsLabel: strings.loading)
          : Text(label),
    ),
  );

  List<Widget> _formStep(AppStrings strings) {
    final chains = _chains;
    if (chains == null || chains.isEmpty) {
      final problem = _loadProblem;
      if (chains == null && problem == null) {
        return [
          Center(child: LoadingIndicator(semanticsLabel: strings.loading)),
        ];
      }
      return [
        RepMessage(
          problem == null
              ? strings.repSignInNoBranches
              : joinProblemText(strings, problem),
        ),
        const SizedBox(height: TashilSpacing.lg),
        FilledButton(
          style: RepAppPage.wideButton,
          onPressed: _load,
          child: Text(strings.repSignInRetry),
        ),
      ];
    }
    String? text(JoinProblem? p) =>
        p == null ? null : joinProblemText(strings, p);
    final enabled = !_flow.busy;
    final problem = _flow.problem;
    final underField = switch (problem) {
      JoinProblem.badName ||
      JoinProblem.badPhone ||
      JoinProblem.badBranch => true,
      _ => problem?.isPassword ?? false,
    };
    return [
      AutofillGroup(
        child: Column(
          spacing: TashilSpacing.lg,
          children: [
            Semantics(
              identifier: E2eIds.joinName,
              child: TashilTextField(
                key: const ValueKey(E2eIds.joinName),
                label: strings.joinName,
                controller: _name,
                enabled: enabled,
                leadingIcon: Icons.person_outlined,
                keyboardType: TextInputType.name,
                autofillHints: const [AutofillHints.name],
                errorText: text(_badName),
                onChanged: (_) => _typed(() => _badName = null),
              ),
            ),
            Semantics(
              identifier: E2eIds.joinPhone,
              child: TashilTextField(
                key: const ValueKey(E2eIds.joinPhone),
                label: strings.accountPhone,
                controller: _phone,
                enabled: enabled,
                leadingIcon: Icons.smartphone_outlined,
                keyboardType: TextInputType.phone,
                textDirection: TextDirection.ltr,
                autofillHints: const [AutofillHints.telephoneNumber],
                inputFormatters: const [ArabicToEnglishDigitsFormatter()],
                errorText: text(_badPhone),
                onChanged: (_) => _typed(() => _badPhone = null),
              ),
            ),
            Semantics(
              identifier: E2eIds.joinPassword,
              child: TashilTextField(
                key: const ValueKey(E2eIds.joinPassword),
                label: strings.accountPassword,
                controller: _password,
                enabled: enabled,
                leadingIcon: Icons.lock_outlined,
                supportingText: strings.joinPasswordNote,
                obscureText: _hidden,
                keyboardType: TextInputType.visiblePassword,
                textDirection: TextDirection.ltr,
                autofillHints: const [AutofillHints.newPassword],
                errorText: text(_badPassword),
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
                onChanged: (_) => _typed(() => _badPassword = null),
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: TashilSpacing.lg),
      RepPickMenu(
        id: E2eIds.joinChain,
        key: const ValueKey(E2eIds.joinChain),
        enabled: enabled,
        label: strings.repSignInChain,
        icon: Icons.storefront_outlined,
        selected: _chain?.id,
        options: [for (final c in chains) (c.id, c.label)],
        onSelected: _pickChain,
      ),
      const SizedBox(height: TashilSpacing.lg),
      RepPickMenu(
        id: E2eIds.joinBranch,
        key: ValueKey('${E2eIds.joinBranch}-${_chain?.id}'),
        enabled: enabled,
        label: strings.repSignInBranch,
        icon: Icons.location_on_outlined,
        controller: _branchText,
        selected: _branch?.id,
        errorText: text(_badBranch),
        options: [
          for (final b in _chain?.branches ?? const <JoinBranch>[])
            (b.id, b.name),
        ],
        onSelected: (id) => _typed(() {
          _branch = _chain?.branches.where((b) => b.id == id).firstOrNull;
          _badBranch = null;
        }),
      ),
      if (problem != null && !underField) ...[
        const SizedBox(height: TashilSpacing.md),
        RepMessage(joinProblemText(strings, problem)),
      ],
      const SizedBox(height: TashilSpacing.xl),
      _mainButton(
        strings,
        id: E2eIds.joinNext,
        label: strings.joinNext,
        onPressed: _next,
      ),
    ];
  }

  List<Widget> _codeStep(AppStrings strings) {
    final problem = _flow.problem;
    final wrong =
        problem == JoinProblem.codeWrong || problem == JoinProblem.codeOld;
    final wait = _resendIn;
    return [
      Semantics(
        identifier: E2eIds.joinCode,
        child: TashilTextField(
          key: const ValueKey(E2eIds.joinCode),
          label: strings.joinCodeTitle,
          controller: _code,
          enabled: !_flow.busy,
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
              ? joinProblemText(strings, problem!)
              : null,
          onChanged: (_) => _typed(() => _shortCode = false),
        ),
      ),
      if (problem != null && !wrong) ...[
        const SizedBox(height: TashilSpacing.md),
        RepMessage(joinProblemText(strings, problem)),
      ],
      const SizedBox(height: TashilSpacing.xl),
      _mainButton(
        strings,
        id: E2eIds.joinConfirm,
        label: strings.joinConfirm,
        onPressed: _confirm,
      ),
      const SizedBox(height: TashilSpacing.sm),
      if (wait > 0)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: TashilSpacing.md),
          child: Text(strings.joinResendIn(wait), textAlign: TextAlign.center),
        )
      else
        Semantics(
          identifier: E2eIds.joinResend,
          child: TextButton(
            key: const ValueKey(E2eIds.joinResend),
            onPressed: _flow.busy ? null : _flow.resend,
            child: Text(strings.joinResend),
          ),
        ),
      Semantics(
        identifier: E2eIds.joinChangePhone,
        child: TextButton(
          key: const ValueKey(E2eIds.joinChangePhone),
          onPressed: _flow.busy ? null : _flow.editDetails,
          child: Text(strings.joinChangePhone),
        ),
      ),
    ];
  }
}

/// The sent request, on the sign-in page in place of the fields. It is asked
/// about when it shows, then with «تحديث».
class MarketingJoinWaiting extends ConsumerStatefulWidget {
  const MarketingJoinWaiting({
    super.key,
    required this.ticket,
    required this.onSignIn,
    required this.onAgain,
  });

  final JoinTicket ticket;

  /// The request has its answer: to the phone and password.
  final VoidCallback onSignIn;

  /// A new request after a refusal.
  final VoidCallback onAgain;

  @override
  ConsumerState<MarketingJoinWaiting> createState() =>
      _MarketingJoinWaitingState();
}

class _MarketingJoinWaitingState extends ConsumerState<MarketingJoinWaiting> {
  JoinStatus _status = JoinStatus.pending;
  TimeOfDay? _checkedAt;
  bool _busy = false;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    unawaited(_refresh());
  }

  Future<void> _refresh() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _failed = false;
    });
    try {
      final status = await ref.read(joinBackendProvider).status(widget.ticket);
      if (!mounted) return;
      if (status == JoinStatus.unknown) return widget.onSignIn();
      setState(() {
        _status = status;
        _checkedAt = TimeOfDay.now();
      });
    } catch (e) {
      if (mounted) setState(() => _failed = true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(ref);
    final theme = Theme.of(context);
    final at = _checkedAt;
    final (icon, title, text) = switch (_status) {
      JoinStatus.approved => (
        Icons.check_circle_outline_rounded,
        strings.joinApprovedTitle,
        strings.joinApprovedText,
      ),
      JoinStatus.rejected => (
        Icons.cancel_outlined,
        strings.joinRejectedTitle,
        strings.joinRejectedText,
      ),
      _ => (
        Icons.hourglass_top_rounded,
        strings.joinPendingTitle,
        strings.joinPendingText,
      ),
    };
    final pending = _status == JoinStatus.pending;
    final rejected = _status == JoinStatus.rejected;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Icon(
          icon,
          size: TashilSpacing.xxl,
          color: rejected ? theme.colorScheme.error : theme.colorScheme.primary,
        ),
        const SizedBox(height: TashilSpacing.md),
        Semantics(
          header: true,
          liveRegion: true,
          child: Text(
            title,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleLarge,
          ),
        ),
        const SizedBox(height: TashilSpacing.sm),
        RepMessage(text, isError: false),
        if (_failed) ...[
          const SizedBox(height: TashilSpacing.md),
          RepMessage(strings.joinStatusFailed),
        ] else if (pending && at != null) ...[
          const SizedBox(height: TashilSpacing.md),
          RepMessage(
            strings.joinStill(
              MaterialLocalizations.of(context).formatTimeOfDay(at),
            ),
            isError: false,
          ),
        ],
        const SizedBox(height: TashilSpacing.xl),
        if (pending)
          Semantics(
            identifier: E2eIds.joinRefresh,
            child: FilledButton(
              key: const ValueKey(E2eIds.joinRefresh),
              style: RepAppPage.wideButton,
              onPressed: _busy ? null : _refresh,
              child: _busy
                  ? LoadingIndicator(size: 32, semanticsLabel: strings.loading)
                  : Text(strings.joinRefresh),
            ),
          )
        else
          Semantics(
            identifier: E2eIds.joinEnter,
            child: FilledButton(
              key: const ValueKey(E2eIds.joinEnter),
              style: RepAppPage.wideButton,
              onPressed: widget.onSignIn,
              child: Text(strings.joinEnter),
            ),
          ),
        const SizedBox(height: TashilSpacing.sm),
        if (rejected)
          Semantics(
            identifier: E2eIds.accountNew,
            child: TextButton(
              key: const ValueKey(E2eIds.accountNew),
              onPressed: widget.onAgain,
              child: Text(strings.accountNew),
            ),
          ),
      ],
    );
  }
}
