/// TAG-36 (C-05 phase 2): the campaign page is split into steps.
///
/// The steps only decide what is shown: every step stays mounted, so the
/// form keeps all values when the admin goes back, and saving still checks
/// every field. The last step holds the draft / try / review-and-save actions.
class CampaignWizard {
  CampaignWizard._();

  static const List<CampaignWizardStep> steps = [
    CampaignWizardStep('بيانات الحملة', 'الاسم والشركة والمواعيد ونوع اللعبة وإعدادات البوابة'),
    CampaignWizardStep('الفروع', 'السلسلة والفروع المشاركة'),
    CampaignWizardStep('الهدايا والمخزون', 'توزيع الهدايا على الفروع'),
    CampaignWizardStep('القواعد', 'قواعد الصرف وتعليمات الذكاء الاصطناعي'),
    CampaignWizardStep('المراجعة والحفظ', 'حفظ كمسودة، تجربة على فاتورة، ومراجعة وتفعيل'),
  ];

  static int get last => steps.length - 1;

  static int clamp(int step) => step < 0 ? 0 : (step > last ? last : step);

  static bool isLast(int step) => step >= last;
}

class CampaignWizardStep {
  final String title;
  final String subtitle;
  const CampaignWizardStep(this.title, this.subtitle);
}
