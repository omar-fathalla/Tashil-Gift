import 'package:flutter_test/flutter_test.dart';
import 'package:al_mraay/core/constants/ai_models.dart';
import 'package:al_mraay/core/services/ai_model_config_service.dart';

void main() {
  test('const labels match displayName(id)', () {
    expect(AiModels.gemini25FlashLabel, AiModels.displayName(AiModels.gemini25Flash));
    expect(AiModels.gemini36FlashLabel, AiModels.displayName(AiModels.gemini36Flash));
    expect(AiModels.gemini37FlashLabel, AiModels.displayName(AiModels.gemini37Flash));
    expect(AiModels.gemini38FlashLabel, AiModels.displayName(AiModels.gemini38Flash));
    expect(AiModels.gemini38ProLabel, AiModels.displayName(AiModels.gemini38Pro));
    expect(AiModels.helperServicesConstLabel, AiModels.helperServicesLabel);
    expect(AiModels.defaultPrimaryLabel, AiModels.displayName(AiModels.defaultPrimary));
  });
  test('runtime defaults unchanged', () {
    expect(AiModels.defaultPrimary, 'gemini-3.7-flash');
    expect(AiModels.defaultFallback, 'gemini-3.6-flash');
    expect(AiModels.defaultFastTier, 'gemini-3.7-flash');
    expect(AiModels.defaultDeepAudit, 'gemini-3.8-flash');
    expect(AiModels.helperServices, 'gemini-3.7-flash');
    expect(AiModels.familyName(AiModels.helperServices), 'Gemini 3.7');
  });
  test('gemini-helium is offered for trials but is no default', () {
    expect(AiModels.geminiHelium, 'gemini-helium');
    expect(GeminiModelPreset.presets.map((p) => p.id), contains(AiModels.geminiHelium));
    expect(AiModels.displayName(AiModels.geminiHelium), 'Gemini Helium');
    expect([
      AiModels.defaultPrimary,
      AiModels.defaultFallback,
      AiModels.defaultFastTier,
      AiModels.defaultDeepAudit,
      AiModels.helperServices,
      AiModels.helperServicesFallback,
    ], isNot(contains(AiModels.geminiHelium)));
  });

  group('TAG-116 deep audit model', () {
    test('default is not the unavailable gemini-3.8-pro', () {
      expect(AiModels.defaultDeepAudit, isNot('gemini-3.8-pro'));
      expect(AiModels.unavailableDeepAuditModels, contains('gemini-3.8-pro'));
    });
    test('fromMap: empty or unavailable deep_audit_model -> default', () {
      expect(AiModelConfig.fromMap({'agent_mode': 'x'}).deepAuditModel, AiModels.defaultDeepAudit);
      expect(AiModelConfig.fromMap({'deep_audit_model': ''}).deepAuditModel, AiModels.defaultDeepAudit);
      expect(AiModelConfig.fromMap({'deep_audit_model': 'gemini-3.8-pro'}).deepAuditModel, AiModels.defaultDeepAudit);
    });
    test('fromMap keeps any other value and does not touch other fields', () {
      final c = AiModelConfig.fromMap({
        'deep_audit_model': 'gemini-3.7-flash',
        'primary_model': 'gemini-3.8-pro',
        'custom_model_identifier': 'gemini-3.8-pro',
      });
      expect(c.deepAuditModel, 'gemini-3.7-flash');
      expect(c.primaryModel, 'gemini-3.8-pro');
      expect(c.customModelIdentifier, 'gemini-3.8-pro');
    });
    test('settings presets do not offer gemini-3.8-pro', () {
      expect(GeminiModelPreset.presets.map((p) => p.id), isNot(contains('gemini-3.8-pro')));
    });
  });
}
