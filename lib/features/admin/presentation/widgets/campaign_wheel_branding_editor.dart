import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../../../../core/design/color_schemes.dart';
import '../../../games/domain/wheel_palette.dart';
import '../../domain/campaign_branding.dart';

/// An image the wheel page can show in every browser, by its first bytes (a
/// file name can lie). SVG and HEIC are not in the list: storage refuses the
/// first and most browsers cannot draw the second.
enum WheelLogoType {
  png('png', 'image/png'),
  jpeg('jpg', 'image/jpeg'),
  webp('webp', 'image/webp'),
  gif('gif', 'image/gif');

  const WheelLogoType(this.extension, this.contentType);

  final String extension;
  final String contentType;

  static WheelLogoType? of(Uint8List bytes) {
    bool at(int offset, List<int> magic) {
      if (bytes.length < offset + magic.length) return false;
      for (var i = 0; i < magic.length; i++) {
        if (bytes[offset + i] != magic[i]) return false;
      }
      return true;
    }

    if (at(0, const [0x89, 0x50, 0x4E, 0x47])) return png;
    if (at(0, const [0xFF, 0xD8, 0xFF])) return jpeg;
    if (at(0, const [0x52, 0x49, 0x46, 0x46]) && at(8, const [0x57, 0x45, 0x42, 0x50])) return webp;
    if (at(0, const [0x47, 0x49, 0x46, 0x38])) return gif;
    return null;
  }
}

typedef PickedLogo = ({String name, Uint8List bytes});

/// TAG-169: the optional look of this campaign's wheel page: a brand colour
/// and up to [CampaignBranding.maxWheelLogos] logos. A picked logo is uploaded
/// at once, so a failure is shown here and never saved in silence.
class CampaignWheelBrandingEditor extends StatefulWidget {
  const CampaignWheelBrandingEditor({
    super.key,
    required this.brandColor,
    required this.logoUrls,
    required this.onColorChanged,
    required this.onLogosChanged,
    required this.onBusyChanged,
    required this.upload,
    this.pick = pickLogoFiles,
  });

  /// `#RRGGBB` or empty.
  final String brandColor;
  final List<String> logoUrls;
  final ValueChanged<String> onColorChanged;
  final ValueChanged<List<String>> onLogosChanged;
  final ValueChanged<bool> onBusyChanged;

  /// Stores one image and returns its https link.
  final Future<String> Function(Uint8List bytes, WheelLogoType type) upload;
  final Future<List<PickedLogo>> Function() pick;

  /// The app's own limit per logo, below the one of storage.rules.
  static const int maxLogoBytes = 2 * 1024 * 1024;

  static Future<List<PickedLogo>> pickLogoFiles() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['png', 'jpg', 'jpeg', 'webp', 'gif'],
      allowMultiple: true,
      withData: true,
    );
    return [
      for (final file in result?.files ?? const <PlatformFile>[])
        if (file.bytes != null) (name: file.name, bytes: file.bytes!),
    ];
  }

  @override
  State<CampaignWheelBrandingEditor> createState() => _CampaignWheelBrandingEditorState();
}

class _CampaignWheelBrandingEditorState extends State<CampaignWheelBrandingEditor> {
  late final TextEditingController _hex = TextEditingController(text: widget.brandColor);
  bool _uploading = false;
  List<String> _problems = const [];

  @override
  void didUpdateWidget(CampaignWheelBrandingEditor old) {
    super.didUpdateWidget(old);
    if (old.brandColor != widget.brandColor &&
        CampaignBranding.normalizeColor(_hex.text) != widget.brandColor) {
      _hex.text = widget.brandColor;
    }
  }

  @override
  void dispose() {
    _hex.dispose();
    super.dispose();
  }

  void _setColor(String value) {
    setState(() => _hex.text = value);
    widget.onColorChanged(value);
  }

  /// TAG-174: also run by the campaign form, so a half typed colour stops the
  /// save instead of being dropped in silence.
  String? _hexError() => _hex.text.trim().isNotEmpty && CampaignBranding.normalizeColor(_hex.text).isEmpty
      ? 'اكتبه بالشكل #RRGGBB'
      : null;

  void _onHexTyped(String text) {
    // While a colour is half typed the last good one stays.
    if (_hexError() == null) widget.onColorChanged(CampaignBranding.normalizeColor(text));
  }

  Future<void> _addLogos() async {
    final problems = <String>[];
    setState(() => _problems = const []);
    final List<PickedLogo> files;
    try {
      files = await widget.pick();
    } catch (_) {
      if (mounted) setState(() => _problems = const ['تعذر فتح الصور. جرّب تاني.']);
      return;
    }
    if (files.isEmpty || !mounted) return;

    setState(() => _uploading = true);
    widget.onBusyChanged(true);
    try {
      final urls = [...widget.logoUrls];
      for (final file in files) {
        if (urls.length >= CampaignBranding.maxWheelLogos) {
          problems.add('أقصى عدد ${CampaignBranding.maxWheelLogos} لوجوهات، فالباقي ما اتضافش.');
          break;
        }
        final type = WheelLogoType.of(file.bytes);
        if (type == null) {
          problems.add('«${file.name}» نوعه مش مدعوم. استخدم PNG أو JPG أو WebP أو GIF.');
          continue;
        }
        if (file.bytes.length > CampaignWheelBrandingEditor.maxLogoBytes) {
          problems.add('«${file.name}» أكبر من 2 ميجا. صغّره وارفعه تاني.');
          continue;
        }
        try {
          urls.add(await widget.upload(file.bytes, type));
          if (!mounted) return;
          widget.onLogosChanged(List.unmodifiable(urls));
        } catch (_) {
          problems.add('«${file.name}» ما اترفعش. راجع النت وجرّب تاني.');
          if (!mounted) return;
        }
      }
    } finally {
      // TAG-174: also when the editor closed during the upload.
      widget.onBusyChanged(false);
      if (mounted) {
        setState(() {
          _uploading = false;
          _problems = problems;
        });
      }
    }
  }

  void _remove(int index) => widget.onLogosChanged([...widget.logoUrls]..removeAt(index));

  void _moveEarlier(int index) {
    final urls = [...widget.logoUrls];
    urls.insert(index - 1, urls.removeAt(index));
    widget.onLogosChanged(urls);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final brand = CampaignBranding.parseColor(widget.brandColor);
    final count = widget.logoUrls.length;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('شكل صفحة عجلة الحظ (اختياري)', style: theme.textTheme.titleMedium),
          const SizedBox(height: 4),
          Text(
            'اللون واللوجوهات بيظهروا في عجلة الحملة دي بس.',
            style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 16),
          Text('لون البراند', style: theme.textTheme.titleSmall),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              ChoiceChip(
                label: const Text('لون التطبيق'),
                selected: brand == null,
                onSelected: (_) => _setColor(''),
              ),
              for (final color in storeColorPresets) _swatch(scheme, color, color == brand),
              SizedBox(
                width: 176,
                child: FormField<String>(
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  validator: (_) => _hexError(),
                  builder: (field) => TextField(
                    key: const ValueKey('wheel_brand_hex'),
                    controller: _hex,
                    onChanged: (text) {
                      field.didChange(text);
                      _onHexTyped(text);
                    },
                    textDirection: TextDirection.ltr,
                    decoration: InputDecoration(
                      labelText: 'لون تاني',
                      hintText: '#RRGGBB',
                      isDense: true,
                      border: const OutlineInputBorder(),
                      errorText: field.errorText,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Row(
              children: [
                for (final color in WheelPalette.of(brand ?? scheme.primary).slices(8))
                  Expanded(child: ColoredBox(color: color, child: const SizedBox(height: 24))),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'لوجوهات تحت العجلة ($count من ${CampaignBranding.maxWheelLogos})',
            style: theme.textTheme.titleSmall,
          ),
          const SizedBox(height: 4),
          Text(
            'كلها بتظهر في مربعات بنفس المقاس. PNG أو JPG أو WebP أو GIF لحد 2 ميجا للصورة.',
            style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
          ),
          if (count > 0) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                for (var i = 0; i < count; i++) _logo(scheme, i),
              ],
            ),
          ],
          const SizedBox(height: 12),
          FilledButton.tonalIcon(
            onPressed: _uploading || count >= CampaignBranding.maxWheelLogos ? null : _addLogos,
            icon: _uploading
                ? const SizedBox.square(dimension: 16, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.add_photo_alternate_rounded),
            label: Text(_uploading ? 'جاري رفع اللوجوهات...' : 'إضافة لوجوهات'),
          ),
          for (final problem in _problems)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(problem, style: theme.textTheme.bodySmall?.copyWith(color: scheme.error)),
            ),
        ],
      ),
    );
  }

  Widget _swatch(ColorScheme scheme, Color color, bool isSelected) {
    final hex = CampaignBranding.toHex(color);
    return Semantics(
      button: true,
      selected: isSelected,
      label: hex,
      child: InkWell(
        key: ValueKey('wheel_brand_$hex'),
        customBorder: const CircleBorder(),
        onTap: () => _setColor(hex),
        child: Container(
          width: 48,
          height: 48,
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: isSelected ? scheme.onSurface : Colors.transparent, width: 2),
          ),
          child: DecoratedBox(
            decoration: BoxDecoration(shape: BoxShape.circle, color: color),
            child: isSelected ? const Icon(Icons.check_rounded, color: Colors.white) : null,
          ),
        ),
      ),
    );
  }

  Widget _logo(ColorScheme scheme, int index) {
    return Column(
      key: ValueKey('wheel_logo_edit_$index'),
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 96,
          height: 96,
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: scheme.outlineVariant),
          ),
          child: Image.network(
            widget.logoUrls[index],
            fit: BoxFit.contain,
            webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
            errorBuilder: (_, _, _) => Icon(Icons.broken_image_outlined, color: scheme.error),
          ),
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              tooltip: 'قدّم اللوجو',
              onPressed: _uploading || index == 0 ? null : () => _moveEarlier(index),
              icon: const Icon(Icons.arrow_back_rounded),
            ),
            IconButton(
              tooltip: 'شيل اللوجو',
              color: scheme.error,
              onPressed: _uploading ? null : () => _remove(index),
              icon: const Icon(Icons.delete_outline_rounded),
            ),
          ],
        ),
      ],
    );
  }
}
