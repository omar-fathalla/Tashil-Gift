import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/locale_provider.dart';
import '../../../core/theme/app_theme.dart' show themeModeProvider;
import '../../client_portal/domain/rep_app_update.dart';
import '../domain/account_controller.dart';
import 'account_home_page.dart';

/// TAG-324: the rep app, or a signed-in account's app in its place. Each has
/// its own navigator, so a window or page of the one can never run on the
/// other's Firebase app.
class AppRoot extends ConsumerStatefulWidget {
  const AppRoot({super.key, required this.rep, required this.account});

  final WidgetBuilder rep;
  final Widget Function(Widget home) account;

  @override
  ConsumerState<AppRoot> createState() => _AppRootState();
}

class _AppRootState extends ConsumerState<AppRoot> {
  late final AccountController? _account = ref.read(accountControllerProvider);
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onResume: () => unawaited(_account?.check()),
    );
    unawaited(_account?.resume());
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final account = _account;
    if (account == null) return widget.rep(context);
    return ListenableBuilder(
      listenable: account,
      builder: (context, _) => account.stage == AccountStage.none
          ? widget.rep(context)
          : AccountScope(
              key: ValueKey(account.open?.key ?? ''),
              account: account,
              child: widget.account(AccountHomePage(account: account)),
            ),
    );
  }
}

/// The providers of one (type, person, company), all of them new and on the
/// account's Firebase app.
///
/// A container of its own, not a `ProviderScope` under the rep's: there, a
/// provider that only watches an overridden one (`authClaimsProvider` watches
/// `firebaseAuthProvider`) would still come from the rep's container.
class AccountScope extends ConsumerStatefulWidget {
  const AccountScope({super.key, required this.account, required this.child});

  final AccountController account;
  final Widget child;

  @override
  ConsumerState<AccountScope> createState() => _AccountScopeState();
}

class _AccountScopeState extends ConsumerState<AccountScope> {
  late final ProviderContainer _container;

  @override
  void initState() {
    super.initState();
    final locale = ref.read(localeProvider);
    final theme = ref.read(themeModeProvider);
    _container = ProviderContainer(
      overrides: [
        ...widget.account.backend.overrides,
        accountControllerProvider.overrideWithValue(widget.account),
        repAppUpdateProvider.overrideWithValue(ref.read(repAppUpdateProvider)),
        localeProvider.overrideWith((ref) => locale),
        themeModeProvider.overrideWith((ref) => theme),
      ],
    );
    // What the person picks here stays when the account closes.
    _container
      ..listen(
        localeProvider,
        (_, now) => ref.read(localeProvider.notifier).state = now,
      )
      ..listen(
        themeModeProvider,
        (_, now) => ref.read(themeModeProvider.notifier).state = now,
      );
  }

  @override
  void dispose() {
    _container.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      UncontrolledProviderScope(container: _container, child: widget.child);
}
