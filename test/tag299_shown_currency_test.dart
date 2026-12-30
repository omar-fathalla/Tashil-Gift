// TAG-299: a receipt under the minimum is saved with the same text whatever
// the language; only what the rep reads has the currency of the language.
import 'dart:io';
import 'dart:typed_data';

import 'package:al_mraay/core/design/app_localizations.dart';
import 'package:al_mraay/core/localization/locale_provider.dart';
import 'package:al_mraay/core/services/ai_receipt_service.dart';
import 'package:al_mraay/core/services/camera_recovery.dart';
import 'package:al_mraay/core/services/firebase_service.dart';
import 'package:al_mraay/features/admin/domain/event_model.dart';
import 'package:al_mraay/features/client_portal/presentation/client_receipt_upload_screen.dart';
import 'package:al_mraay/features/client_portal/presentation/widgets/receipt_issue_dialog.dart';
import 'package:al_mraay/features/client_portal/presentation/widgets/rep_receipt_capture_view.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
// ignore: depend_on_referenced_packages
import 'package:image_picker_platform_interface/image_picker_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A good receipt with 200 of the company's products.
class _Reader extends Fake implements AiReceiptService {
  @override
  dynamic noSuchMethod(Invocation call) {
    if (call.memberName != #analyzeReceiptImage) return super.noSuchMethod(call);
    return Future.value(
      AiReceiptAnalysisResult(
        isValid: true,
        receiptNumber: '145/1/243/301226',
        targetCompanyTotal: 200,
        message: 'ok',
      ),
    );
  }
}

class _NoStorage extends Fake implements FirebaseStorage {
  @override
  Reference ref([String? path]) => throw StateError('no storage in this test');
}

class _Camera extends ImagePickerPlatform {
  _Camera(this.path);
  final String path;
  @override
  Future<XFile?> getImageFromSource({
    required ImageSource source,
    ImagePickerOptions options = const ImagePickerOptions(),
  }) async => XFile(path);
}

void main() {
  late Directory dir;
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    dir = Directory.systemTemp.createTempSync('tag299');
  });
  tearDown(() => dir.deleteSync(recursive: true));

  for (final lang in ['ar', 'en', 'hi']) {
    testWidgets('under the minimum, $lang', (t) async {
      Future<void> settle(bool Function() until) async {
        for (var i = 0; i < 1000 && !until(); i++) {
          await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 10)));
          await t.pump(const Duration(milliseconds: 20));
        }
        expect(until(), isTrue);
      }

      t.view.physicalSize = const Size(390, 844);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final shot = File('${dir.path}/shot.jpg')
        ..writeAsBytesSync(Uint8List.fromList(img.encodeJpg(img.Image(width: 600, height: 800))));
      ImagePickerPlatform.instance = _Camera(shot.path);
      final fs = FakeFirebaseFirestore();
      await t.pumpWidget(
        ProviderScope(
          overrides: [
            firestoreProvider.overrideWithValue(fs),
            firebaseStorageProvider.overrideWithValue(_NoStorage()),
            firebaseAuthProvider.overrideWithValue(
              MockFirebaseAuth(signedIn: true, mockUser: MockUser(isAnonymous: true, uid: 'rep')),
            ),
            aiReceiptServiceProvider.overrideWithValue(_Reader()),
            cameraRecoveryProvider.overrideWithValue(null),
            localeProvider.overrideWith((ref) => Locale(lang)),
          ],
          child: MaterialApp(
            locale: Locale(lang),
            supportedLocales: const [Locale('ar'), Locale('en'), Locale('hi')],
            localizationsDelegates: const [
              WesternDigitsMaterialLocalizations.delegate,
              ...GlobalMaterialLocalizations.delegates,
            ],
            home: ClientReceiptUploadScreen(
              event: EventModel(
                id: 'acme-1',
                eventName: 'Winter',
                targetCompany: 'Acme',
                companySlug: 'acme',
                minimumSpend: 1000,
                createdAt: DateTime(2026, 12, 1),
              ),
            ),
          ),
        ),
      );
      RepReceiptCaptureView view() => t.widget(find.byType(RepReceiptCaptureView));
      await settle(() => find.byType(RepReceiptCaptureView).evaluate().isNotEmpty);
      view().onCamera();
      await settle(() => view().partCount == 1);
      view().nameController.text = 'Mona';
      view().phoneController.text = '01000000482';
      view().onFieldsChanged();
      await t.pump();
      view().onScan();
      final saved = <Map<String, dynamic>>[];
      fs.collection('receipts_transactions').snapshots().listen(
            (s) => saved
              ..clear()
              ..addAll(s.docs.map((d) => d.data())),
          );
      await settle(() => saved.isNotEmpty && find.byType(ReceiptIssueDialog).evaluate().isNotEmpty);

      expect(saved.single['rejection_reason'], 'الحد الأدنى لقيمة المشتريات غير مستوفى (200.0 / 1000.0 ج.م)');
      expect(saved.single['unfulfilled_conditions'], [
        'إجمالي مشتريات منتجات Acme في الفاتورة (200.0 ج.م) أقل من الحد الأدنى المطلوب لدخول السحب (1000.0 ج.م).',
      ]);

      final dialog = t.widget<ReceiptIssueDialog>(find.byType(ReceiptIssueDialog));
      final shown = [
        ...dialog.extraReasons,
        for (final c in dialog.chips) c.value ?? '',
        dialog.currency,
      ].join('\n');
      expect(shown, contains(lang == 'ar' ? 'ج.م' : 'EGP'));
      expect(shown, isNot(contains(lang == 'ar' ? 'EGP' : 'ج.م')));
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 1));
    });
  }
}
