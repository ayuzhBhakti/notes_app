import 'package:evos/services/sms_code_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/harness.dart';

const String _codeScreen = 'Enter the code';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues(<String, Object>{}));

  group('isSmsCode', () {
    test('accepts exactly six digits', () {
      expect(isSmsCode('123456'), isTrue);
      expect(isSmsCode('12345'), isFalse);
      expect(isSmsCode('1234567'), isFalse);
      expect(isSmsCode('12a456'), isFalse);
      expect(isSmsCode(''), isFalse);
    });
  });

  group('code from the SMS', () {
    testWidgets('waits for the SMS once the code screen opens', (tester) async {
      final Harness h = await launch(tester);
      expect(h.sms.listening, isFalse);

      await sendCode(tester);

      expect(find.text(_codeScreen), findsOneWidget);
      expect(h.sms.listening, isTrue);
      expect(
        find.text('We fill it in for you when the SMS arrives'),
        findsOneWidget,
      );
    });

    testWidgets('an allowed SMS fills the boxes and signs in', (tester) async {
      final Harness h = await launch(tester);
      await sendCode(tester);

      h.sms.deliver(rightCode);
      await tester.pumpAndSettle();

      expect(find.text(_codeScreen), findsNothing);
      expect(h.sms.listening, isFalse, reason: 'stopped when the screen left');
    });

    testWidgets('a wrong code from the SMS is cleared like a typed one',
        (tester) async {
      final Harness h = await launch(tester);
      await sendCode(tester);

      h.sms.deliver('000000');
      await tester.pumpAndSettle();

      expect(find.text(_codeScreen), findsOneWidget);
      final TextField field = tester.widget(find.byType(TextField));
      expect(field.controller!.text, isEmpty);
    });

    testWidgets('a new code asked for is listened for again', (tester) async {
      final Harness h = await launch(tester);
      await sendCode(tester);
      final int before = h.sms.starts;

      await tester.pump(const Duration(seconds: 31));
      await tester.tap(find.text('Resend code'));
      await tester.pumpAndSettle();

      expect(h.sms.starts, before + 1);
      expect(h.sms.listening, isTrue);
    });

    testWidgets('Change goes back to the number and stops listening',
        (tester) async {
      final Harness h = await launch(tester);
      await sendCode(tester);

      await tester.tap(find.bySemanticsIdentifier('otp_change_number'));
      await tester.pumpAndSettle();

      expect(find.text(_codeScreen), findsNothing);
      expect(h.sms.listening, isFalse);
    });
  });
}
