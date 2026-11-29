import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:al_mraay/features/company_portal/domain/whatsapp_gateway_service.dart';
import 'package:al_mraay/features/games/presentation/winner_celebration_dialog.dart';

/// TAG-93: the winner dialog must only say a WhatsApp message was sent when a
/// dispatch result actually has `isSuccess == true`.
void main() {
  const phone = '01001234567';
  const sentTitle = 'تم إرسال الواتساب بنجاح';
  const disabledTitle = 'إشعار الواتساب غير مفعّل لهذه الحملة';
  const notConfirmedTitle = 'لم يتم تأكيد إرسال رسالة الواتساب';
  const noPhoneTitle = 'لم يتم إدخال رقم هاتف العميل';
  const pendingTitle = 'إرسال الواتساب بعد اكتمال باقي السحوبات';

  Future<void> pumpDialog(
    WidgetTester tester, {
    String? recipientPhone,
    bool? whatsappEnabled,
    Future<WhatsAppGatewayResult?>? future,
    int remainingChances = 0,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: Scaffold(
            body: WinnerCelebrationDialog(
              prizeName: 'هدية',
              onNextCustomer: () {},
              onNextChance: remainingChances > 0 ? () {} : null,
              remainingChances: remainingChances,
              recipientPhone: recipientPhone,
              whatsappEnabled: whatsappEnabled,
              whatsappDispatchFuture: future,
            ),
          ),
        ),
      ),
    );
    // The confetti animation repeats forever, so pump a few frames instead of settling.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
  }

  Finder textContaining(String s) => find.textContaining(s);

  group('WinnerCelebrationDialog WhatsApp card (TAG-93)', () {
    testWidgets('(a) phone + campaign disabled + no future: no success, says disabled', (tester) async {
      await pumpDialog(tester, recipientPhone: phone, whatsappEnabled: false);

      expect(find.text(sentTitle), findsNothing);
      expect(textContaining('تم إرسال رسالة التهنئة'), findsNothing);
      expect(find.text(disabledTitle), findsOneWidget);
    });

    testWidgets('phone + enabled + no future: neutral, no success', (tester) async {
      await pumpDialog(tester, recipientPhone: phone, whatsappEnabled: true);

      expect(find.text(sentTitle), findsNothing);
      expect(find.text(notConfirmedTitle), findsOneWidget);
      expect(find.text(disabledTitle), findsNothing);
    });

    testWidgets('(b) future completes with null (skipped / in-progress): neutral, no success, no reason', (tester) async {
      await pumpDialog(
        tester,
        recipientPhone: phone,
        whatsappEnabled: true,
        future: Future<WhatsAppGatewayResult?>.value(null),
      );
      await tester.pump();

      expect(find.text(sentTitle), findsNothing);
      expect(textContaining('تم إرسال'), findsNothing);
      expect(find.text(disabledTitle), findsNothing);
      expect(find.text(notConfirmedTitle), findsOneWidget);
    });

    testWidgets('(c) future returns success: success text', (tester) async {
      final completer = Completer<WhatsAppGatewayResult?>();
      await pumpDialog(tester, recipientPhone: phone, whatsappEnabled: true, future: completer.future);

      expect(find.text('جاري إرسال رسالة الواتساب...'), findsOneWidget);
      expect(find.text(sentTitle), findsNothing);

      completer.complete(WhatsAppGatewayResult.success(recipientPhone: phone));
      await tester.pump();
      await tester.pump();

      expect(find.text(sentTitle), findsOneWidget);
      expect(textContaining('تم إرسال رسالة التهنئة وتفاصيل الهدية للعميل على الرقم ($phone)'), findsOneWidget);
    });

    testWidgets('(d) future returns failure: failure text', (tester) async {
      await pumpDialog(
        tester,
        recipientPhone: phone,
        whatsappEnabled: true,
        future: Future.value(WhatsAppGatewayResult.failure(error: 'boom', recipientPhone: phone)),
      );
      await tester.pump();

      expect(find.text(sentTitle), findsNothing);
      expect(find.text('تعذر وصول الرسالة إلى الرقم $phone'), findsOneWidget);
    });

    testWidgets('(e) future throws: treated as failure, no success', (tester) async {
      final completer = Completer<WhatsAppGatewayResult?>();
      await pumpDialog(tester, recipientPhone: phone, whatsappEnabled: true, future: completer.future);
      completer.completeError(StateError('network'));
      await tester.pump();
      await tester.pump();

      expect(find.text(sentTitle), findsNothing);
      expect(find.text('تعذر وصول الرسالة إلى الرقم $phone'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('(f) remaining chances + campaign disabled: no sending promise', (tester) async {
      await pumpDialog(tester, recipientPhone: phone, whatsappEnabled: false, remainingChances: 2);

      expect(find.text(pendingTitle), findsNothing);
      expect(textContaining('سيتم إرسال'), findsNothing);
      expect(find.text(disabledTitle), findsOneWidget);
    });

    testWidgets('remaining chances + enabled: keeps the sending promise', (tester) async {
      await pumpDialog(tester, recipientPhone: phone, whatsappEnabled: true, remainingChances: 2);

      expect(find.text(pendingTitle), findsOneWidget);
      expect(textContaining('سيتم إرسال رسالة التهنئة بكافة الجوائز على الرقم ($phone)'), findsOneWidget);
    });

    testWidgets('enabled + no phone: keeps the no-phone card', (tester) async {
      await pumpDialog(tester, whatsappEnabled: true);

      expect(find.text(noPhoneTitle), findsOneWidget);
      expect(find.text(sentTitle), findsNothing);
    });

    testWidgets('disabled + no phone: says disabled, not "no phone"', (tester) async {
      await pumpDialog(tester, whatsappEnabled: false);

      expect(find.text(disabledTitle), findsOneWidget);
      expect(find.text(noPhoneTitle), findsNothing);
    });

    group('mystery box compatibility (no phone, no future, no flag)', () {
      for (final remaining in [0, 2]) {
        testWidgets('remainingChances=$remaining: no WhatsApp card at all', (tester) async {
          await pumpDialog(tester, remainingChances: remaining);

          expect(find.text(noPhoneTitle), findsNothing);
          expect(find.text(sentTitle), findsNothing);
          expect(find.text(pendingTitle), findsNothing);
          expect(find.text(disabledTitle), findsNothing);
          expect(find.text(notConfirmedTitle), findsNothing);
          expect(find.text('تهانينا! ألف مبروك'), findsOneWidget);
        });
      }
    });
  });
}
