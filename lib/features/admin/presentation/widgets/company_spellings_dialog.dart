import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/utils/error_handler.dart';
import '../../../../core/utils/responsive.dart';
import '../../data/company_spellings_service.dart';

/// TAG-308: the ways the reading writes one item's name, and adding or stopping
/// one. A change reaches the running campaigns at once, so it is confirmed with
/// their names first.
class CompanySpellingsDialog extends ConsumerStatefulWidget {
  const CompanySpellingsDialog({
    super.key,
    required this.companySlug,
    required this.barcode,
    required this.productName,
  });

  final String companySlug;
  final String barcode;
  final String productName;

  @override
  ConsumerState<CompanySpellingsDialog> createState() => _CompanySpellingsDialogState();
}

class _CompanySpellingsDialogState extends ConsumerState<CompanySpellingsDialog> {
  final _text = TextEditingController();
  List<CompanySpelling>? _spellings;
  String? _loadError;
  String? _error;
  bool _busy = false;

  CompanySpellingsService get _service => ref.read(companySpellingsServiceProvider);

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  /// The server's own sentence when it refused for a reason the admin can act on.
  static String _message(Object e) {
    if (e is FirebaseFunctionsException && const {'failed-precondition', 'invalid-argument'}.contains(e.code)) {
      final text = serverSentence(e.message);
      return text.isEmpty ? 'حاول تاني' : text;
    }
    return AppErrorHandler.getFriendlyMessage(e, defaultMessage: 'ما حصلش حفظ، حاول تاني');
  }

  Future<void> _load() async {
    setState(() => _loadError = null);
    try {
      final list = await _service.list(companySlug: widget.companySlug, barcode: widget.barcode);
      if (mounted) setState(() => _spellings = list);
    } catch (e) {
      debugPrint('[CompanySpellings] list failed: $e');
      if (mounted) setState(() => _loadError = 'القايمة ما اتحمّلتش');
    }
  }

  /// Asks, shows the campaigns it reaches, then writes. True once written.
  Future<bool> _write(Future<List<String>?> Function(bool confirm) write) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final campaigns = await write(false);
      if (campaigns != null) {
        if (!mounted || !await _confirm(campaigns)) return false;
        await write(true);
      }
      if (!mounted) return true;
      await _load();
      return true;
    } catch (e) {
      debugPrint('[CompanySpellings] write failed: $e');
      if (mounted) setState(() => _error = _message(e));
      return false;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<bool> _confirm(List<String> campaigns) async =>
      await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          scrollable: true,
          title: const Text('تأكيد'),
          content: Text(
            campaigns.isEmpty
                ? 'مفيش حملة شغالة هتتأثر دلوقتي.'
                : 'الاسم ده هيتحسب على الصنف في ساعتها في:\n${campaigns.map((c) => '• $c').join('\n')}',
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('إلغاء')),
            FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('تأكيد')),
          ],
        ),
      ) ??
      false;

  Future<void> _add() async {
    final spelling = _text.text.trim();
    if (_busy) return;
    if (spelling.isEmpty) {
      setState(() => _error = 'اكتب الاسم زي ما طلع في القراية');
      return;
    }
    final done = await _write(
      (confirm) => _service.add(
        companySlug: widget.companySlug,
        barcode: widget.barcode,
        spelling: spelling,
        confirm: confirm,
      ),
    );
    if (done && mounted) _text.clear();
  }

  Future<void> _setActive(CompanySpelling s, bool active) => _write(
    (confirm) => _service.setActive(
      companySlug: widget.companySlug,
      barcode: widget.barcode,
      spelling: s.spelling,
      active: active,
      confirm: confirm,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final spellings = _spellings;
    return AlertDialog(
      scrollable: true,
      title: const Text('كتابات الاسم'),
      content: SizedBox(
        width: 480,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(widget.productName, style: theme.textTheme.titleMedium),
            const SizedBox(height: M3Spacing.xs),
            const Text('لو القراية كتبت اسم الصنف بشكل غلط، ضيفه هنا علشان يتحسب على الصنف ده.'),
            const SizedBox(height: M3Spacing.md),
            TextField(
              key: const ValueKey('company-spelling-field'),
              controller: _text,
              enabled: !_busy,
              maxLength: 200,
              onSubmitted: (_) => _add(),
              decoration: InputDecoration(
                labelText: 'الاسم زي ما طلع في القراية',
                errorText: _error,
                errorMaxLines: 3,
              ),
            ),
            if (_loadError != null)
              Row(
                children: [
                  Expanded(child: Text(_loadError!)),
                  TextButton(onPressed: _load, child: const Text('حاول تاني')),
                ],
              )
            else if (spellings == null)
              const Center(child: CircularProgressIndicator())
            else if (spellings.isEmpty)
              const Text('مفيش كتابات متسجلة للصنف ده.')
            else
              for (final s in spellings)
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(s.spelling),
                  subtitle: Text(s.active ? 'شغالة' : 'موقوفة'),
                  value: s.active,
                  onChanged: _busy ? null : (v) => _setActive(s, v),
                ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('إغلاق')),
        FilledButton(onPressed: _busy ? null : _add, child: const Text('إضافة')),
      ],
    );
  }
}
