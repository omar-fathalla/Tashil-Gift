import 'package:al_mraay/core/constants/ai_models.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/localization/locale_provider.dart';
import '../../../../core/services/ai_model_config_service.dart';
import '../../../../core/theme/admin_look.dart';

class AiModelSwitcherDialog extends ConsumerStatefulWidget {
  const AiModelSwitcherDialog({super.key});

  static Future<void> show(BuildContext context) {
    return showDialog(
      context: context,
      barrierDismissible: true,
      builder: (context) => const AiModelSwitcherDialog(),
    );
  }

  @override
  ConsumerState<AiModelSwitcherDialog> createState() => _AiModelSwitcherDialogState();
}

class _AiModelSwitcherDialogState extends ConsumerState<AiModelSwitcherDialog> {
  ColorScheme get colorScheme => adminColors(context);

  late String _selectedPrimaryModel;
  late String _selectedFallbackModel;
  late AiAgentMode _selectedAgentMode;
  late int _thinkingBudget;
  bool _isCustomModel = false;
  final TextEditingController _customModelController = TextEditingController();
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final currentConfig = ref.read(aiModelConfigStreamProvider).valueOrNull ?? const AiModelConfig();
    _selectedPrimaryModel = currentConfig.primaryModel;
    _selectedFallbackModel = currentConfig.fallbackModel;
    _selectedAgentMode = currentConfig.agentMode;
    _thinkingBudget = currentConfig.thinkingBudget;

    if (currentConfig.customModelIdentifier != null && currentConfig.customModelIdentifier!.isNotEmpty) {
      _isCustomModel = true;
      _customModelController.text = currentConfig.customModelIdentifier!;
    } else {
      // Check if primaryModel is not in known presets
      final isPreset = GeminiModelPreset.presets.any((p) => p.id == _selectedPrimaryModel);
      if (!isPreset) {
        _isCustomModel = true;
        _customModelController.text = _selectedPrimaryModel;
      }
    }
  }

  @override
  void dispose() {
    _customModelController.dispose();
    super.dispose();
  }

  Future<void> _handleSave() async {
    setState(() => _isSaving = true);
    final isAr = ref.read(localeProvider).languageCode == 'ar';

    try {
      final service = ref.read(aiModelConfigServiceProvider);
      final customName = _isCustomModel ? _customModelController.text.trim() : null;

      await service.updateConfig(
        primaryModel: _selectedPrimaryModel,
        fallbackModel: _selectedFallbackModel,
        agentMode: _selectedAgentMode,
        thinkingBudget: _thinkingBudget,
        customModelIdentifier: customName,
        updatedBy: 'admin',
      );

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            content: Row(
              children: [
                Icon(Icons.bolt_rounded, color: adminColors(context).onInverseSurface, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    isAr
                        ? 'تم تحديث نموذج ووكيل الذكاء الاصطناعي المركزي بنجاح وتطبيقه عبر النظام كاملاً! 🚀'
                        : 'Global AI model & agent updated and propagated successfully! 🚀',
                    style: adminText(context, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSaving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: adminColors(context).error,
            content: Text('خطأ في حفظ الإعدادات: $e', style: adminText(context)),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = adminColors(context);
    final isAr = ref.isArabic;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      backgroundColor: colorScheme.surface,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 680, maxHeight: 720),
        child: Column(
          children: [
            // 1. Header Banner
            _buildDialogHeader(colorScheme, isAr),

            // 2. Scrollable Body
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Section 1: Primary Model Selection
                    _buildSectionTitle(
                      title: isAr ? '1. اختيار النموذج الأساسي (Primary Model)' : '1. Select Primary Model',
                      subtitle: isAr
                          ? 'النموذج الذي يعتمد عليه النظام في الفحص واستخراج البونات ومحادثة الاستوديو'
                          : 'The core AI model powering receipt analysis and co-pilot studio',
                      icon: Icons.bolt_rounded,
                      colorScheme: colorScheme,
                    ),
                    const SizedBox(height: 12),
                    ...GeminiModelPreset.presets.map((preset) => _buildModelRadioCard(preset, colorScheme, isAr)),

                    // Custom Model Option
                    _buildCustomModelCard(colorScheme, isAr),

                    const SizedBox(height: 24),
                    const Divider(height: 1),
                    const SizedBox(height: 24),

                    // Section 2: Agent Mode Selection
                    _buildSectionTitle(
                      title: isAr ? '2. اختيار نمط الوكيل المتخصص (Specialized Agent Mode)' : '2. Specialized Agent Mode',
                      subtitle: isAr
                          ? 'توجيه عقل الذكاء الاصطناعي للتركيز على مهمة محددة وفق طبيعة عمليات الحملات'
                          : 'Fine-tunes the AI engine behavior for specific campaign operational focus',
                      icon: Icons.psychology_rounded,
                      colorScheme: colorScheme,
                    ),
                    const SizedBox(height: 12),
                    ...AiAgentMode.values.map((mode) => _buildAgentModeRadioCard(mode, colorScheme, isAr)),

                    const SizedBox(height: 24),
                    const Divider(height: 1),
                    const SizedBox(height: 24),

                    // Section 3: Fallback Model
                    _buildSectionTitle(
                      title: isAr ? '3. النموذج الاحتياطي التلقائي (Automated Fallback)' : '3. Automated Fallback Model',
                      subtitle: isAr
                          ? 'يتم تفعيله فورياً وبشكل صامت عند أي بطء في الشبكة أو ضغط على السيرفرات'
                          : 'Automatically triggered on network latency or rate limit quotas',
                      icon: Icons.shield_rounded,
                      colorScheme: colorScheme,
                    ),
                    const SizedBox(height: 12),
                    _buildFallbackSelector(colorScheme, isAr),
                  ],
                ),
              ),
            ),

            // 3. Action Footer
            _buildDialogFooter(colorScheme, isAr),
          ],
        ),
      ),
    );
  }

  Widget _buildDialogHeader(ColorScheme colorScheme, bool isAr) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        border: Border(bottom: BorderSide(color: colorScheme.outlineVariant.withValues(alpha: 0.4))),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: colorScheme.primary,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(Icons.tune_rounded, color: colorScheme.onPrimary, size: 24),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isAr ? 'إعدادات محرك ووكيل الذكاء الاصطناعي المركزي' : 'Global AI Model & Agent Settings',
                  style: adminText(
                    context,
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: colorScheme.onSurface,
                  ),
                ),
                Text(
                  isAr
                      ? 'التحكم الفوري في نموذج Gemini ونمط التدقيق عبر كافة التابلت والكاونترات سحابياً'
                      : 'Real-time cloud control for Gemini model & agent modes across all devices',
                  style: adminText(
                    context,
                    fontSize: 12,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.close_rounded),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle({
    required String title,
    required String subtitle,
    required IconData icon,
    required ColorScheme colorScheme,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 18, color: colorScheme.primary),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                title,
                style: adminText(
                  context,
                  fontSize: 14.5,
                  fontWeight: FontWeight.bold,
                  color: colorScheme.onSurface,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Padding(
          padding: const EdgeInsetsDirectional.only(start: 26),
          child: Text(
            subtitle,
            style: adminText(context, fontSize: 11.5, color: colorScheme.onSurfaceVariant),
          ),
        ),
      ],
    );
  }

  Widget _buildModelRadioCard(GeminiModelPreset preset, ColorScheme colorScheme, bool isAr) {
    final isSelected = !_isCustomModel && _selectedPrimaryModel == preset.id;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: () {
          setState(() {
            _isCustomModel = false;
            _selectedPrimaryModel = preset.id;
          });
        },
        borderRadius: BorderRadius.circular(12),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: isSelected
                ? colorScheme.primaryContainer.withValues(alpha: 0.35)
                : colorScheme.surfaceContainerHighest.withValues(alpha: 0.25),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected ? colorScheme.primary : colorScheme.outlineVariant.withValues(alpha: 0.4),
              width: isSelected ? 2 : 1,
            ),
          ),
          child: Row(
            children: [
              Icon(
                isSelected ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded,
                color: isSelected ? colorScheme.primary : colorScheme.onSurfaceVariant,
                size: 20,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            isAr ? preset.titleAr : preset.titleEn,
                            style: adminText(
                              context,
                              fontWeight: FontWeight.bold,
                              fontSize: 13.5,
                              color: isSelected ? colorScheme.primary : colorScheme.onSurface,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: preset.isLatest
                                ? colorScheme.tertiary.withValues(alpha: 0.15)
                                : colorScheme.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: preset.isLatest
                                  ? colorScheme.tertiary.withValues(alpha: 0.5)
                                  : colorScheme.outlineVariant.withValues(alpha: 0.5),
                            ),
                          ),
                          child: Text(
                            preset.badge,
                            style: adminText(
                              context,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: preset.isLatest ? colorScheme.onTertiaryFixedVariant : colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      isAr ? preset.descriptionAr : preset.id,
                      style: adminText(
                        context,
                        fontSize: 11,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCustomModelCard(ColorScheme colorScheme, bool isAr) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: () {
          setState(() => _isCustomModel = true);
        },
        borderRadius: BorderRadius.circular(12),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: _isCustomModel
                ? colorScheme.primaryContainer.withValues(alpha: 0.35)
                : colorScheme.surfaceContainerHighest.withValues(alpha: 0.25),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: _isCustomModel ? colorScheme.primary : colorScheme.outlineVariant.withValues(alpha: 0.4),
              width: _isCustomModel ? 2 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    _isCustomModel ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded,
                    color: _isCustomModel ? colorScheme.primary : colorScheme.onSurfaceVariant,
                    size: 20,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      isAr ? 'نموذج مخصص (+ Custom Model Identifier)' : 'Custom Model Identifier (+)',
                      style: adminText(
                        context,
                        fontWeight: FontWeight.bold,
                        fontSize: 13.5,
                        color: _isCustomModel ? colorScheme.primary : colorScheme.onSurface,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: colorScheme.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: colorScheme.primary.withValues(alpha: 0.3)),
                    ),
                    child: Text(
                      isAr ? 'أي موديل مستقبلي ✨' : 'Future-Proof ✨',
                      style: adminText(
                        context,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: colorScheme.primary,
                      ),
                    ),
                  ),
                ],
              ),
              if (_isCustomModel) ...[
                const SizedBox(height: 12),
                TextField(
                  controller: _customModelController,
                  autofocus: true,
                  style: adminText(context, fontSize: 13),
                  decoration: InputDecoration(
                    hintText: isAr
                        ? 'اكتب اسم الموديل كما في Google AI Studio (مثلاً: ${AiModels.customExamples.take(2).join(', ')}, إلخ)'
                        : 'e.g. ${AiModels.customExamples.join(', ')}',
                    hintStyle: adminText(context, fontSize: 11.5, color: colorScheme.onSurfaceVariant),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    prefixIcon: const Icon(Icons.code_rounded, size: 18),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAgentModeRadioCard(AiAgentMode mode, ColorScheme colorScheme, bool isAr) {
    final isSelected = _selectedAgentMode == mode;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: () {
          setState(() => _selectedAgentMode = mode);
        },
        borderRadius: BorderRadius.circular(12),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: isSelected
                ? colorScheme.primary.withValues(alpha: 0.12)
                : colorScheme.surfaceContainerHighest.withValues(alpha: 0.25),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected ? colorScheme.primary : colorScheme.outlineVariant.withValues(alpha: 0.4),
              width: isSelected ? 2 : 1,
            ),
          ),
          child: Row(
            children: [
              Icon(
                isSelected ? Icons.check_circle_rounded : Icons.radio_button_off_rounded,
                color: isSelected ? colorScheme.primary : colorScheme.onSurfaceVariant,
                size: 20,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  isAr ? mode.displayNameAr : mode.displayNameEn,
                  style: adminText(
                    context,
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                    fontSize: 13,
                    color: isSelected ? colorScheme.primary : colorScheme.onSurface,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFallbackSelector(ColorScheme colorScheme, bool isAr) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colorScheme.outlineVariant.withValues(alpha: 0.5)),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: _selectedFallbackModel,
          isExpanded: true,
          style: adminText(context, fontSize: 13, color: colorScheme.onSurface, fontWeight: FontWeight.bold),
          icon: const Icon(Icons.arrow_drop_down_rounded),
          items: const [
            DropdownMenuItem(
              value: AiModels.gemini36Flash,
              child: Text('جيميناي 3.6 فلاش (موصى به للاحتياطي - عالي الاعتمادية)'),
            ),
            DropdownMenuItem(
              value: AiModels.gemini25Flash,
              child: Text('جيميناي 2.5 فلاش (احتياطي ثانوي خفيف)'),
            ),
            DropdownMenuItem(
              value: AiModels.gemini37Flash,
              child: Text('جيميناي 3.7 فلاش (عند تشغيل 3.8 كنموذج أساسي)'),
            ),
          ],
          onChanged: (val) {
            if (val != null) setState(() => _selectedFallbackModel = val);
          },
        ),
      ),
    );
  }

  Widget _buildDialogFooter(ColorScheme colorScheme, bool isAr) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(24)),
        border: Border(top: BorderSide(color: colorScheme.outlineVariant.withValues(alpha: 0.4))),
      ),
      child: Wrap(
        alignment: WrapAlignment.end,
        spacing: 12,
        crossAxisAlignment: WrapCrossAlignment.center,
        runSpacing: 8,
        children: [
          OutlinedButton(
            onPressed: _isSaving ? null : () => Navigator.pop(context),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            ),
            child: Text(isAr ? 'إلغاء' : 'Cancel', style: adminText(context)),
          ),
          FilledButton.icon(
            onPressed: _isSaving ? null : _handleSave,
            icon: _isSaving
                ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.cloud_done_rounded, size: 18),
            label: Text(
              isAr ? 'حفظ وتطبيق على السيستم فوراً' : 'Save & Propagate Globally',
              style: adminText(context, fontWeight: FontWeight.bold),
            ),
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
          ),
        ],
      ),
    );
  }
}
