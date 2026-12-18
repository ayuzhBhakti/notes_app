import 'package:evos/models/onboarding.dart';
import 'package:evos/models/remote_config.dart';
import 'package:evos/models/review_account.dart';
import 'package:evos/services/evos_backend.dart';
import 'package:evos/services/onboarding_store.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/harness.dart';

// Sign-in with the mobile number alone (owner's decision, 2026-12-17): while
// the backend's `login_otp_required` row is `false`, the number screen says
// "Continue" and the number alone signs in. The server decides: it can answer
// `otp_required`, and the app then sends a code as it always has.

const String _codeScreen = 'Enter the code';
const String _smsNote = "We'll send a 6-digit code by SMS.";
final Finder _home = find.bySemanticsIdentifier('house_home');
final Finder _button = find.bySemanticsIdentifier('send_code_button');

const Map<String, String> _switchOff = <String, String>{
  'login_otp_required': 'false',
};

/// The server's switch is off too, unless [server] says otherwise.
void _off(FakeBackend b, {bool server = true}) {
  b.config = _switchOff;
  b.numberSignIn = server;
}

Future<void> _continue(WidgetTester tester, [String number = phone]) async {
  await tester.enterText(find.byType(TextField), number);
  await tester.pump();
  await tester.ensureVisible(_button);
  await tester.pump();
  await tester.tap(_button);
  await tester.pumpAndSettle();
}

Future<OnboardingStage> _savedStage() async {
  final SharedPreferences prefs = await SharedPreferences.getInstance();
  return OnboardingState.decode(prefs.getString('onboarding_v1')).stage;
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues(<String, Object>{}));

  group('RemoteConfig.loginOtpRequired', () {
    test('only the word false turns the code off', () {
      expect(const RemoteConfig().loginOtpRequired, isTrue);
      expect(RemoteConfig.fromRows(const <String, String>{}).loginOtpRequired,
          isTrue);
      for (final String value in <String>['false', ' FALSE ', 'False']) {
        expect(
          RemoteConfig.fromRows(<String, String>{'login_otp_required': value})
              .loginOtpRequired,
          isFalse,
          reason: value,
        );
      }
      for (final String value in <String>['true', '', 'no', '0', 'maybe']) {
        expect(
          RemoteConfig.fromRows(<String, String>{'login_otp_required': value})
              .loginOtpRequired,
          isTrue,
          reason: value,
        );
      }
    });
  });

  group('switch off', () {
    testWidgets('Continue signs in with no code screen, onto the paywall',
        (tester) async {
      final Harness h = await launch(tester, setup: _off);

      expect(find.widgetWithText(FilledButton, 'Continue'), findsOneWidget);
      expect(find.text('Send code'), findsNothing);
      expect(find.text(_smsNote), findsNothing);

      await _continue(tester);

      expect(find.text(_codeScreen), findsNothing);
      expect(payNowButton, findsOneWidget);
      expect(h.backend.numberSignInsFor, <String>['+919876543210']);
      expect(h.backend.codesSentTo, isEmpty);
      expect(h.backend.isSignedIn, isTrue);
      expect(h.backend.subscriptionChecks, greaterThan(0));
      expect(await _savedStage(), OnboardingStage.paywall);
    });

    testWidgets('someone who already pays goes straight to the home',
        (tester) async {
      await launch(tester, setup: (FakeBackend b) {
        _off(b);
        b.subscribed = true;
      });

      await _continue(tester);

      expect(_home, findsOneWidget);
      expect(await _savedStage(), OnboardingStage.web);
    });

    testWidgets('identifies the account as a verified code does, with method '
        'number, and never sends the number', (tester) async {
      final Harness h = await launch(tester, setup: (FakeBackend b) {
        _off(b);
        b.newUser = true;
      });

      await _continue(tester);

      expect(h.recorder.otherMethods, contains('identify'));
      expect(h.recorder.otherMethods, contains('metaCompleteRegistration'));
      expect(h.recorder.events, isNot(contains('OTP Requested')));
      expect(h.recorder.properties('OTP Verified'), <String, Object?>{
        'new_user': true,
        'method': 'number',
      });
      expect(h.recorder.firebaseParameters('sign_up'), <String, Object?>{
        'method': 'phone_number',
      });
      for (final (String _, Map<String, Object?> arguments)
          in h.recorder.calls) {
        expect(arguments.toString(), isNot(contains('9876543210')));
      }
    });

    testWidgets('the server asking for a code opens the code screen, and the '
        'code signs in as before', (tester) async {
      final Harness h =
          await launch(tester, setup: (FakeBackend b) => _off(b, server: false));

      await _continue(tester);

      expect(find.text(_codeScreen), findsOneWidget);
      expect(h.backend.numberSignInsFor, <String>['+919876543210']);
      expect(h.backend.codesSentTo, <String>['+919876543210']);

      await enterCode(tester);

      expect(payNowButton, findsOneWidget);
      expect(h.recorder.properties('OTP Verified')['method'], 'otp');
    });

    testWidgets('the review number goes to the code screen, never by number',
        (tester) async {
      final Harness h = await launch(tester, setup: _off);

      await _continue(tester, kReviewPhone);

      expect(find.text(_codeScreen), findsOneWidget);
      expect(h.backend.numberSignInsFor, isEmpty);
      expect(h.backend.codesSentTo, <String>['+91$kReviewPhone']);

      await enterCode(tester);

      expect(_home, findsOneWidget);
      expect(h.recorder.events, contains('Review Account Signed In'));
      expect(h.recorder.otherMethods, isNot(contains('identify')));
    });

    testWidgets('a refusal stays on the number screen, says why, and can be '
        'retried', (tester) async {
      final Harness h = await launch(tester, setup: (FakeBackend b) {
        _off(b);
        b.numberError = BackendError.tooManyRequests;
      });

      await _continue(tester);

      expect(find.textContaining('Too many attempts.'), findsOneWidget);
      expect(find.text(_codeScreen), findsNothing);
      expect(h.backend.isSignedIn, isFalse);
      expect(h.recorder.properties('OTP Verify Failed')['method'], 'number');

      h.backend.numberError = null;
      await tester.ensureVisible(_button);
      await tester.tap(_button);
      await tester.pumpAndSettle();

      expect(payNowButton, findsOneWidget);
    });
  });

  group('switch on', () {
    for (final String? value in <String?>[null, 'true', 'garbage']) {
      testWidgets('(${value ?? 'no row'}) is unchanged: Send code and the '
          'code screen', (tester) async {
        final Harness h = await launch(tester, setup: (FakeBackend b) {
          if (value != null) b.config = <String, String>{'login_otp_required': value};
          // Even a server that would let the number in is not asked.
          b.numberSignIn = true;
        });

        expect(find.text('Send code'), findsOneWidget);
        expect(find.text(_smsNote), findsOneWidget);

        await signIn(tester);

        expect(payNowButton, findsOneWidget);
        expect(h.backend.numberSignInsFor, isEmpty);
        expect(h.backend.codesSentTo, <String>['+919876543210']);
        expect(h.recorder.properties('OTP Verified')['method'], 'otp');
      });
    }
  });

  group('test mode', () {
    test('never signs in by number: the code screen and 123456 stay',
        () async {
      final OnboardingStore store = await OnboardingStore.open();
      expect(
        await UnconfiguredEvosBackend(store).signInWithNumber('+919876543210'),
        isNull,
      );
      expect(store.loadSession(), isNull);
    });
  });
}
