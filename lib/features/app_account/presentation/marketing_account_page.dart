import 'dart:async';

import 'package:flutter/material.dart' as flutter show showModalBottomSheet;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/bidi.dart';
import '../../../core/design/m3_scope.dart';
import '../../../core/design/tokens.dart';
import '../../../core/design/widgets/loading_indicator.dart';
import '../../../core/design/widgets/snackbars.dart';
import '../../../core/localization/app_strings.dart';
import '../../../core/services/e2e_semantics.dart';
import '../../client_portal/presentation/widgets/rep_app_page.dart';
import '../../client_portal/presentation/widgets/rep_message.dart';
import '../domain/account_controller.dart';
import '../domain/account_models.dart';
import '../domain/marketing_account.dart';
import '../domain/marketing_store.dart';
import 'account_sign_in_form.dart' show accountErrorText;
import 'marketing_account_sheets.dart';

/// TAG-395: «حسابي»: who the person is, and their own number, email and
/// password, each with its edit.
class MarketingAccountPage extends ConsumerStatefulWidget {
  const MarketingAccountPage({super.key});

  @override
  ConsumerState<MarketingAccountPage> createState() =>
      _MarketingAccountPageState();
}

class _MarketingAccountPageState extends ConsumerState<MarketingAccountPage> {
  late final AccountController _account = ref.read(accountControllerProvider)!;
  MarketingAccount? _mine;
  AccountException? _error;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    if (_error != null) setState(() => _error = null);
    try {
      final mine = await _account.readMine();
      if (mounted) setState(() => _mine = mine);
    } catch (e) {
      if (mounted) setState(() => _error = AccountException.from(e));
    }
  }

  /// The sheet reports by itself: it may be pulled down before the answer.
  Future<void> _edit(
    BuildContext context,
    Widget Function(void Function(MarketingAccount mine, String said) done)
    sheet,
  ) => flutter.showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    builder: (_) => M3Scope(
      child: Material(
        type: MaterialType.transparency,
        child: sheet((mine, said) {
          if (!mounted) return;
          setState(() => _mine = mine);
          showTashilSnackBar(context, said);
        }),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(ref);
    final mine = _mine;
    final error = _error;
    return M3Scope(
      child: ScaffoldMessenger(
        child: Scaffold(
          appBar: AppBar(title: Text(strings.accountMine)),
          body: SafeArea(
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: TashilSizes.compactMax,
                ),
                child: Builder(
                  builder: (context) => ListView(
                    padding: const EdgeInsets.all(TashilSpacing.page),
                    children: mine != null
                        ? _details(context, strings, mine)
                        : error != null
                        ? [
                            RepMessage(accountErrorText(strings, error)),
                            const SizedBox(height: TashilSpacing.lg),
                            FilledButton(
                              style: RepAppPage.wideButton,
                              onPressed: _load,
                              child: Text(strings.repSignInRetry),
                            ),
                          ]
                        : [
                            Center(
                              child: LoadingIndicator(
                                semanticsLabel: strings.loading,
                              ),
                            ),
                          ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _details(
    BuildContext context,
    AppStrings strings,
    MarketingAccount mine,
  ) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final branch = ref.watch(marketingStoreProvider).branches.firstOrNull;
    return [
      Center(
        child: CircleAvatar(
          radius: TashilSizes.thumbnail / 2,
          backgroundColor: cs.primaryContainer,
          foregroundColor: cs.onPrimaryContainer,
          child: const Icon(Icons.person_outlined),
        ),
      ),
      const SizedBox(height: TashilSpacing.md),
      Text(
        mine.name,
        textAlign: TextAlign.center,
        style: theme.textTheme.titleLarge,
      ),
      const SizedBox(height: TashilSpacing.xs),
      Text(
        strings.usersMarketingKind(mine.manager),
        textAlign: TextAlign.center,
        style: theme.textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
      ),
      const SizedBox(height: TashilSpacing.xl),
      _Rows([
        _Row(
          id: E2eIds.accountRow('phone'),
          icon: Icons.phone_outlined,
          label: strings.accountPhoneRow,
          value: Bidi.ltr(spacedPhone(mine.phone)),
          edit: strings.accountPhoneTitle,
          onTap: () => _edit(
            context,
            (done) => ChangePhoneSheet(
              account: _account,
              mine: mine,
              onDone: (phone) => done(
                _mine!.copyWith(phone: phone),
                strings.accountPhoneSaved,
              ),
            ),
          ),
        ),
        _Row(
          id: E2eIds.accountRow('email'),
          icon: Icons.mail_outlined,
          label: strings.accountEmail,
          value: mine.email.isEmpty
              ? strings.accountNoEmail
              : Bidi.ltr(mine.email),
          edit: strings.accountEmailTitle,
          onTap: () => _edit(
            context,
            (done) => ChangeEmailSheet(
              account: _account,
              mine: mine,
              onDone: (email) => done(
                _mine!.copyWith(email: email),
                strings.accountEmailSaved,
              ),
            ),
          ),
        ),
        _Row(
          id: E2eIds.accountRow('password'),
          icon: Icons.lock_outlined,
          label: strings.accountPassword,
          value: '••••••••',
          edit: strings.accountPasswordTitle,
          onTap: () => _edit(
            context,
            (done) => ChangePasswordSheet(
              account: _account,
              mine: mine,
              onDone: () => done(_mine!, strings.accountPasswordSaved),
            ),
          ),
        ),
      ]),
      if (branch != null) ...[
        const SizedBox(height: TashilSpacing.md),
        _Rows([
          _Row(
            id: E2eIds.accountRow('branch'),
            icon: Icons.storefront_outlined,
            label: strings.usersBranch,
            value: branch.name,
          ),
        ]),
      ],
    ];
  }
}

/// `010 0000 0000`.
String spacedPhone(String phone) {
  final m = RegExp(r'^\+20(\d{2})(\d{4})(\d{4})$').firstMatch(phone);
  return m == null ? phone : '0${m[1]} ${m[2]} ${m[3]}';
}

class _Rows extends StatelessWidget {
  const _Rows(this.rows);

  final List<Widget> rows;

  @override
  Widget build(BuildContext context) => Card.filled(
    margin: EdgeInsets.zero,
    clipBehavior: Clip.antiAlias,
    child: Column(children: rows),
  );
}

class _Row extends StatelessWidget {
  const _Row({
    required this.id,
    required this.icon,
    required this.label,
    required this.value,
    this.edit,
    this.onTap,
  });

  final String id;
  final IconData icon;
  final String label;
  final String value;

  /// What a tap does, for a screen reader. Null: only to read.
  final String? edit;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return MergeSemantics(
      child: Semantics(
        identifier: id,
        hint: edit,
        child: ListTile(
          key: ValueKey(id),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: TashilSpacing.lg,
            vertical: TashilSpacing.sm,
          ),
          leading: Icon(icon),
          title: Text(
            label,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: cs.onSurfaceVariant,
            ),
          ),
          subtitle: Text(
            value,
            style: theme.textTheme.bodyLarge?.copyWith(color: cs.onSurface),
          ),
          trailing: onTap == null ? null : const Icon(Icons.edit_outlined),
          onTap: onTap,
        ),
      ),
    );
  }
}
