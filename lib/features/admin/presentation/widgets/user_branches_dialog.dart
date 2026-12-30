import 'package:flutter/material.dart';

import '../../../../core/localization/app_strings.dart';
import '../../data/portal_people_service.dart';
import 'user_parts.dart';

/// The branches of one marketing person (TAG-339), for an edit or before an
/// approval. Returns the full new list, or null.
class UserBranchesDialog extends StatefulWidget {
  const UserBranchesDialog({
    super.key,
    required this.strings,
    required this.name,
    required this.branches,
    required this.chains,
    this.note,
  });

  final AppStrings strings;
  final String name;
  final List<PortalBranch> branches;
  final Future<List<PortalChain>> Function() chains;
  final String? note;

  @override
  State<UserBranchesDialog> createState() => _UserBranchesDialogState();
}

class _UserBranchesDialogState extends State<UserBranchesDialog> {
  /// The server's limit.
  static const _max = 20;

  late final List<PortalBranch> _chosen = [...widget.branches];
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
            all.where((c) => _chosen.any((b) => b.chain == c.name)).firstOrNull?.id ??
            (all.length == 1 ? all.single.id : null);
      });
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  /// One branch may have two documents: the same name in the same chain is it.
  bool _has(PortalBranch b) => _chosen.any((x) => x.id == b.id || (x.name == b.name && x.chain == b.chain));

  bool get _changed {
    final ids = {for (final b in widget.branches) b.id};
    return _chosen.length != ids.length || !_chosen.every((b) => ids.contains(b.id));
  }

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
            for (final b in _chosen) ...[
              UserBranch(
                b,
                action: IconButton(
                  tooltip: _strings.usersRemoveBranch,
                  onPressed: () => setState(() => _chosen.remove(b)),
                  icon: const Icon(Icons.close_rounded),
                ),
              ),
              const SizedBox(height: 8),
            ],
            if (_chosen.isEmpty) ...[Text(_strings.usersNeedBranch), const SizedBox(height: 8)],
            if (_chosen.length < _max) ..._adding(),
            if (widget.note != null) ...[const SizedBox(height: 16), Text(widget.note!)],
          ],
        ),
      ),
    ),
    actions: [
      TextButton(onPressed: () => Navigator.pop(context), child: Text(_strings.usersCancel)),
      FilledButton(
        // Saving ends the person's open sessions, so not without a change.
        onPressed: _chosen.isEmpty || !_changed ? null : () => Navigator.pop(context, _chosen),
        child: Text(_strings.usersSave),
      ),
    ],
  );

  List<Widget> _adding() {
    if (_failed) {
      return [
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
    final chain = chains.where((c) => c.id == _chainId).firstOrNull;
    final free = [for (final b in chain?.branches ?? const <PortalBranch>[]) if (!_has(b)) b];
    return [
      const SizedBox(height: 8),
      UsersMenu<String?>(
        label: _strings.usersChain,
        value: _chainId,
        items: [for (final c in chains) (c.id, c.name)],
        onChanged: (id) => setState(() => _chainId = id),
      ),
      if (free.isNotEmpty) ...[
        const SizedBox(height: 16),
        UsersMenu<String?>(
          key: ValueKey((_chainId, _chosen.length)),
          label: _strings.usersAddBranch,
          value: null,
          items: [for (final b in free) (b.id, b.name)],
          onChanged: (id) => setState(() => _chosen.add(free.firstWhere((b) => b.id == id))),
        ),
      ],
    ];
  }
}
