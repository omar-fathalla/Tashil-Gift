import 'package:flutter/material.dart';

import '../../../../core/localization/app_strings.dart';
import '../../data/portal_people_service.dart';
import 'user_parts.dart';

/// The kind and the branch of one marketing person (TAG-367), for an edit or
/// before an approval. Returns the new choice, or null.
class UserMarketingDialog extends StatefulWidget {
  const UserMarketingDialog({
    super.key,
    required this.strings,
    required this.name,
    required this.branch,
    required this.manager,
    required this.chains,
    this.note,
  });

  final AppStrings strings;
  final String name;

  /// Null when one has to be picked.
  final PortalBranch? branch;
  final bool manager;
  final Future<List<PortalChain>> Function() chains;
  final String? note;

  @override
  State<UserMarketingDialog> createState() => _UserMarketingDialogState();
}

class _UserMarketingDialogState extends State<UserMarketingDialog> {
  late bool _manager = widget.manager;
  late PortalBranch? _branch = widget.branch;
  List<PortalChain>? _chains;
  String? _chainId;
  bool _failed = false;

  AppStrings get _strings => widget.strings;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final all = await widget.chains();
      if (!mounted) return;
      setState(() {
        _chains = all;
        // The chain they are in already, else the only one.
        _chainId =
            all.where((c) => c.name == _branch?.chain).firstOrNull?.id ?? (all.length == 1 ? all.single.id : null);
      });
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  /// One branch may have two documents: the same name in the same chain is it.
  bool _isMine(PortalBranch b) =>
      b.id == _branch?.id || (b.name == _branch?.name && b.chain == _branch?.chain);

  bool get _changed => _branch?.id != widget.branch?.id || _manager != widget.manager;

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.name),
    content: SizedBox(
      width: 480,
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            RadioGroup<bool>(
              groupValue: _manager,
              onChanged: (v) => setState(() => _manager = v ?? _manager),
              child: Column(
                children: [
                  for (final manager in [false, true])
                    RadioListTile<bool>(
                      value: manager,
                      contentPadding: EdgeInsets.zero,
                      title: Text(_strings.usersMarketingKind(manager)),
                      subtitle: Text(_strings.usersMarketingSees(manager)),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            ..._place(),
            if (widget.note != null) ...[const SizedBox(height: 16), Text(widget.note!)],
          ],
        ),
      ),
    ),
    actions: [
      TextButton(onPressed: () => Navigator.pop(context), child: Text(_strings.usersCancel)),
      FilledButton(
        // Saving ends the person's open sessions, so not without a change.
        onPressed: _branch == null || !_changed
            ? null
            : () => Navigator.pop<MarketingPlace>(context, (branch: _branch!, manager: _manager)),
        child: Text(_strings.usersSave),
      ),
    ],
  );

  List<Widget> _place() {
    if (_failed) {
      return [
        // The kind can still be changed for the branch they have.
        if (_branch != null) ...[UserBranch(_branch!), const SizedBox(height: 8)],
        UsersLoadError(
          text: _strings.usersLoadFailed,
          button: _strings.usersRetry,
          onRetry: () {
            setState(() => _failed = false);
            _load();
          },
        ),
      ];
    }
    final chains = _chains;
    if (chains == null) return const [LinearProgressIndicator()];
    final branches = chains.where((c) => c.id == _chainId).firstOrNull?.branches ?? const <PortalBranch>[];
    return [
      UsersMenu<String?>(
        label: _strings.usersChain,
        value: _chainId,
        items: [for (final c in chains) (c.id, c.name)],
        onChanged: (id) => setState(() {
          if (id == _chainId) return;
          _chainId = id;
          _branch = null;
        }),
      ),
      const SizedBox(height: 16),
      UsersMenu<String?>(
        key: ValueKey(_chainId),
        label: _strings.usersBranch,
        value: branches.where(_isMine).firstOrNull?.id,
        items: [for (final b in branches) (b.id, b.name)],
        onChanged: branches.isEmpty
            ? null
            : (id) => setState(() {
                final next = branches.firstWhere((b) => b.id == id);
                // The same branch under its other document is no change.
                final old = widget.branch;
                _branch = old != null && old.name == next.name && old.chain == next.chain ? old : next;
              }),
      ),
    ];
  }
}
