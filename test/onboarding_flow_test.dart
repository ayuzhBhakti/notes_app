import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:evos/models/onboarding.dart';
import 'package:evos/models/review_account.dart';
import 'package:evos/services/deep_link_service.dart';
import 'package:evos/services/evos_backend.dart';
import 'package:evos/services/payment_gateway.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/harness.dart';

const String _googleSignIn = 'Continue with Google';
const String _phoneScreen = 'Welcome to Ghar AI';
const String _codeScreen = 'Enter the code';
/// The house-plan home: where everyone who is signed in ends up, whether
/// they paid (stage `web`) or were never asked to (stage `notes`).
final Finder _home = find.bySemanticsIdentifier('house_home');

/// What a device holds after signing in and reaching [stage].
Map<String, Object> _saved(OnboardingStage stage, {bool signedIn = true}) =>
    <String, Object>{
      'onboarding_v1': OnboardingState(stage: stage).encode(),
      if (signedIn) 'evos_session_v1': 'fake-session',
    };

Future<OnboardingState> _savedState() async {
  final SharedPreferences prefs = await SharedPreferences.getInstance();
  return OnboardingState.decode(prefs.getString('onboarding_v1'));
}

Future<OnboardingStage> _savedStage() async => (await _savedState()).stage;

/// Log out lives on the Profile screen, behind the home's settings button.
Future<void> _logOutNotes(WidgetTester tester) async {
  await tester.tap(find.bySemanticsIdentifier('house_settings_button'));
  await tester.pumpAndSettle();
  await tester.tap(find.widgetWithText(OutlinedButton, 'Log out'));
  await tester.pumpAndSettle();
  await tester.tap(find.widgetWithText(FilledButton, 'Log out'));
  await tester.pumpAndSettle();
}


void main() {
  setUp(() => SharedPreferences.setMockInitialValues(<String, Object>{}));

  group('start', () {
    testWidgets('an ordinary launch shows the mobile-number screen',
        (tester) async {
      await launch(tester);

      expect(find.text(_phoneScreen), findsOneWidget);
      expect(find.text(_googleSignIn), findsNothing);
    });

    testWidgets('a cold-start onboarding link is reported and changes nothing',
        (tester) async {
      final Harness h = await launch(tester, coldStartLink: onboardingLink);

      expect(find.text(_phoneScreen), findsOneWidget);
      expect(h.recorder.properties('Deep Link Opened')['after_install'], false);
      // The link must not have been pushed as a named route.
      expect(tester.takeException(), isNull);
    });

    testWidgets('a link opened while running keeps the screen',
        (tester) async {
      final Harness h = await launch(tester);
      await sendCode(tester);

      await openLinkWhileRunning(tester, 'notes://onboarding');

      expect(find.text(_codeScreen), findsOneWidget);
      expect(h.recorder.events, contains('Deep Link Opened'));
      expect(tester.takeException(), isNull);
    });

    testWidgets('a link to anywhere else is not reported', (tester) async {
      final Harness h = await launch(
        tester,
        coldStartLink: 'https://$kDeepLinkHost/other',
      );

      expect(find.text(_phoneScreen), findsOneWidget);
      expect(h.recorder.events, isNot(contains('Deep Link Opened')));
      expect(tester.takeException(), isNull);
    });

    testWidgets('an install from a Play Store onboarding link is reported',
        (tester) async {
      final Harness h = await launch(
        tester,
        installReferrer: 'utm_source=mail&flow=onboarding',
      );

      expect(find.text(_phoneScreen), findsOneWidget);
      expect(h.recorder.properties('Deep Link Opened')['after_install'], true);
    });
  });

  group('review account', () {
    // Since our own login (2026-12-14) the server knows the review number: it
    // sends no SMS, takes the fixed code, and hands back a real session. The
    // app only decides where the number lands.
    testWidgets('signs in through the server like any number, past the '
        'paywall onto notes', (tester) async {
      final Harness h = await launch(tester);

      await sendCode(tester, kReviewPhone);
      expect(find.text(_codeScreen), findsOneWidget);
      await enterCode(tester, rightCode);

      expect(_home, findsOneWidget);
      expect(payNowButton, findsNothing);
      expect(h.backend.codesSentTo, <String>['+91$kReviewPhone']);
      expect(h.backend.isSignedIn, isTrue);
      // Nobody is going to charge it: the server is not asked.
      expect(h.backend.subscriptionChecks, 0);
      expect(h.recorder.events, contains('Review Account Signed In'));
      // No account to tie events to.
      expect(h.recorder.otherMethods, isNot(contains('identify')));
      final OnboardingState saved = await _savedState();
      expect(saved.stage, OnboardingStage.notes);
      expect(saved.reviewAccount, isTrue);
    });

    testWidgets('any other code is wrong', (tester) async {
      await launch(tester);
      await sendCode(tester, kReviewPhone);

      await enterCode(tester, '654321');

      expect(find.textContaining("That code isn't right"), findsOneWidget);
      expect(find.text(_codeScreen), findsOneWidget);
    });

    testWidgets('the same number from another country is an ordinary number',
        (tester) async {
      final Harness h = await launch(tester);
      await tester.tap(find.bySemanticsIdentifier('country_picker'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, 'united states');
      await tester.pumpAndSettle();
      await tester.tap(find.text('United States').first);
      await tester.pumpAndSettle();

      await sendCode(tester, kReviewPhone);

      expect(h.backend.codesSentTo, <String>['+1$kReviewPhone']);
    });

    testWidgets('stays on notes across a restart, and the server is not '
        'asked about a subscription', (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'onboarding_v1': const OnboardingState(
          stage: OnboardingStage.notes,
          reviewAccount: true,
        ).encode(),
        'evos_session_v1': 'fake-session',
      });

      final Harness h = await launch(
        tester,
        setup: (FakeBackend b) => b.subscriptionError = BackendError.signedOut,
      );

      expect(_home, findsOneWidget);
      expect(h.backend.subscriptionChecks, 0);
    });

    // Saved by a version before our own login, when the review number had no
    // session at all. It signs in again, with the same number and code.
    testWidgets('without a session it is back at the mobile number',
        (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'onboarding_v1': const OnboardingState(
          stage: OnboardingStage.notes,
          reviewAccount: true,
        ).encode(),
      });

      await launch(tester);

      expect(find.text(_phoneScreen), findsOneWidget);
    });

    testWidgets('Log out ends the session on the server too', (tester) async {
      final Harness h = await launch(tester);
      await sendCode(tester, kReviewPhone);
      await enterCode(tester, rightCode);

      await _logOutNotes(tester);

      expect(find.text(_phoneScreen), findsOneWidget);
      expect(h.backend.signOuts, 1);
      expect(h.backend.isSignedIn, isFalse);
      expect(await _savedState(), isA<OnboardingState>()
          .having((OnboardingState s) => s.reviewAccount, 'review', isFalse));
    });

    testWidgets('Settings shows the account, today, and help and policy sheets',
        (tester) async {
      await launch(tester);
      await sendCode(tester, kReviewPhone);
      await enterCode(tester, rightCode);
      await tester.tap(find.bySemanticsIdentifier('house_settings_button'));
      await tester.pumpAndSettle();

      expect(find.text('Settings'), findsOneWidget);
      expect(find.text('Signed in with your mobile number'), findsOneWidget);
      // The review number never paid: no Premium pill.
      expect(find.text('Premium'), findsNothing);
      expect(find.text('plans left today'), findsOneWidget);
      expect(find.text('plots saved'), findsOneWidget);
      expect(find.textContaining('Ghar AI'), findsWidgets);

      await tester.tap(find.bySemanticsIdentifier('profile_help_row'));
      await tester.pumpAndSettle();
      expect(find.text('Call us'), findsOneWidget);
      expect(find.text('WhatsApp'), findsOneWidget);
      // No app for tel/https in a widget test: this must not crash.
      await tester.tap(find.bySemanticsIdentifier('help_whatsapp_row'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('WhatsApp'), findsNothing);

      await tester.tap(find.bySemanticsIdentifier('profile_policies_row'));
      await tester.pumpAndSettle();
      for (final String page in <String>[
        'Terms of Service',
        'Privacy Policy',
        'Refund Policy',
        'Cancellation Policy',
      ]) {
        expect(find.text(page), findsOneWidget);
      }
      await tester.tap(find.text('Refund Policy'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.tap(find.bySemanticsIdentifier('profile_email_row'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Settings'), findsOneWidget);
    });

    testWidgets('a subscriber sees Premium in Settings', (tester) async {
      await launch(tester, setup: (FakeBackend b) => b.subscribed = true);
      await signIn(tester);
      await tester.tap(find.bySemanticsIdentifier('house_settings_button'));
      await tester.pumpAndSettle();

      expect(find.text('Premium'), findsOneWidget);
    });
  });

  // Only the review number skips the paywall (owner's decision, 2026-12-14).
  // Until then an install straight from the Play Store skipped it too.
  group('every other number is asked to pay', () {
    for (final String? source in <String?>['google-play', 'filmyface', null]) {
      testWidgets('installed from ${source ?? 'an unknown source'}',
          (tester) async {
        final Harness h = await launch(tester, installSource: source);

        await signIn(tester);

        expect(payNowButton, findsOneWidget);
        expect(_home, findsNothing);
        expect(h.backend.subscriptionChecks, greaterThan(0));
        expect(await _savedStage(), OnboardingStage.paywall);
      });
    }

    for (final bool paid in <bool>[false, true]) {
      testWidgets('a phone let in free by an older version, '
          '${paid ? 'having paid since, stays in' : 'gets the paywall'}',
          (tester) async {
        SharedPreferences.setMockInitialValues(<String, Object>{
          'onboarding_v1': '{"stage":"notes","direct":true}',
          'evos_session_v1': 'fake-session',
        });

        await launch(
          tester,
          installSource: 'google-play',
          setup: (FakeBackend b) => b.subscribed = paid,
        );

        expect(_home, paid ? findsOneWidget : findsNothing);
        expect(payNowButton, paid ? findsNothing : findsOneWidget);
      });
    }
  });

  group('mobile number', () {
    testWidgets('the sign-in screen shows the Terms and Privacy consent line',
        (tester) async {
      await launch(tester);

      expect(
        find.textContaining(
          'By continuing, you agree to our Terms of Service and Privacy Policy.',
          findRichText: true,
        ),
        findsOneWidget,
      );
      expect(find.bySemanticsIdentifier('legal_consent_text'), findsOneWidget);
    });

    testWidgets('Send code stays off until the number is valid',
        (tester) async {
      final Harness h = await launch(tester);
      FilledButton button() =>
          tester.widget<FilledButton>(find.byType(FilledButton));

      expect(button().onPressed, isNull);

      await tester.enterText(find.byType(TextField), '98765');
      await tester.pump();
      expect(button().onPressed, isNull);
      // Not an error yet: the number is still being typed.
      expect(find.text('Enter a valid 10-digit mobile number.'), findsNothing);

      await tester.enterText(find.byType(TextField), '1234567890');
      await tester.pump();
      expect(button().onPressed, isNull);
      expect(find.text('Enter a valid 10-digit mobile number.'), findsOneWidget);

      await tester.enterText(find.byType(TextField), phone);
      await tester.pump();
      expect(button().onPressed, isNotNull);
      expect(h.backend.codesSentTo, isEmpty);
    });

    testWidgets('a pasted number loses its country code, not its digits',
        (tester) async {
      await launch(tester);

      await tester.enterText(find.byType(TextField), '+91 98765 43210');
      await tester.pump();

      expect(find.text(phone), findsOneWidget);
    });

    testWidgets('an autofilled 91-prefixed number keeps all 10 national digits',
        (tester) async {
      await launch(tester);

      // A keyboard suggestion / autofill of the full number, no + or spaces
      // (the case that used to keep only the first 10: 9198765432).
      await tester.enterText(find.byType(TextField), '919876543210');
      await tester.pump();

      expect(find.text(phone), findsOneWidget);
    });

    testWidgets('a leading trunk 0 is dropped', (tester) async {
      await launch(tester);

      await tester.enterText(find.byType(TextField), '09876543210');
      await tester.pump();

      expect(find.text(phone), findsOneWidget);
    });

    testWidgets('Send code texts the number and opens the code screen',
        (tester) async {
      final Harness h = await launch(tester);

      await tester.enterText(find.byType(TextField), phone);
      await tester.pump();
      await tester.ensureVisible(find.text('Send code'));
      await tester.tap(find.text('Send code'));
      await tester.pump();

      // Still here, busy, while the request is in flight.
      expect(find.text(_phoneScreen), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      await tester.pumpAndSettle();

      expect(find.text(_codeScreen), findsOneWidget);
      expect(find.text('Sent by SMS to +91 98765 43210'), findsOneWidget);
      expect(h.backend.codesSentTo, <String>['+919876543210']);
    });

    testWidgets('a failed send shows why, stays, and can be retried',
        (tester) async {
      final Harness h = await launch(
        tester,
        setup: (FakeBackend b) => b.sendError = BackendError.network,
      );

      await sendCode(tester);

      expect(find.textContaining("We couldn't reach the server."),
          findsOneWidget);
      expect(find.text(_phoneScreen), findsOneWidget);
      // What was typed is still there.
      expect(find.text(phone), findsOneWidget);

      h.backend.sendError = null;
      await tester.tap(find.text('Send code'));
      await tester.pumpAndSettle();

      expect(find.text(_codeScreen), findsOneWidget);
    });

    testWidgets('another country can be chosen, and its code is used',
        (tester) async {
      final Harness h = await launch(tester);
      expect(find.text('+91'), findsOneWidget);

      await tester.tap(find.bySemanticsIdentifier('country_picker'));
      await tester.pumpAndSettle();
      expect(find.text('Choose your country'), findsOneWidget);
      await tester.enterText(find.byType(TextField).last, 'united king');
      await tester.pumpAndSettle();
      await tester.tap(find.text('United Kingdom'));
      await tester.pumpAndSettle();

      expect(find.text('+44'), findsOneWidget);
      await sendCode(tester, '07911 123456');

      // The leading 0 is how the number is dialled inside the country only.
      expect(h.backend.codesSentTo, <String>['+447911123456']);
      expect(find.text('Sent by SMS to +44 7911123456'), findsOneWidget);
    });

    testWidgets('the country search finds a calling code', (tester) async {
      await launch(tester);
      await tester.tap(find.bySemanticsIdentifier('country_picker'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField).last, '+971');
      await tester.pumpAndSettle();

      expect(find.text('United Arab Emirates'), findsOneWidget);
      expect(find.text('India'), findsNothing);
    });

    testWidgets('a country codes cannot reach is said plainly',
        (tester) async {
      await launch(
        tester,
        setup: (FakeBackend b) =>
            b.sendError = BackendError.countryNotSupported,
      );

      await sendCode(tester);

      expect(find.textContaining("We can't send codes to this country yet."),
          findsOneWidget);
    });

    testWidgets('too many requests is said plainly', (tester) async {
      await launch(
        tester,
        setup: (FakeBackend b) => b.sendError = BackendError.tooManyRequests,
      );

      await sendCode(tester);

      expect(find.textContaining('Too many attempts.'), findsOneWidget);
    });
  });

  group('login carousel', () {
    const Map<String, String> slides = <String, String>{
      'login_slide_images': 'https://cdn.example.com/1.png|'
          'https://cdn.example.com/2.png|https://cdn.example.com/3.png',
      'login_slide_titles': 'Hear every payment|Your language|Track growth',
    };

    testWidgets('shows the backend slides and moves on by itself',
        (tester) async {
      await launch(
        tester,
        setup: (FakeBackend b) => b.config = slides,
      );

      expect(find.bySemanticsIdentifier('login_carousel'), findsOneWidget);
      expect(find.text('Hear every payment'), findsOneWidget);
      expect(find.text(_phoneScreen), findsOneWidget);

      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(find.text('Your language'), findsOneWidget);

      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      // Round again to the first.
      expect(find.text('Hear every payment'), findsOneWidget);
    });

    testWidgets('a swipe moves to the next slide', (tester) async {
      await launch(
        tester,
        setup: (FakeBackend b) => b.config = slides,
      );

      await tester.fling(
        find.bySemanticsIdentifier('login_carousel'),
        const Offset(-400, 0),
        1000,
      );
      await tester.pumpAndSettle();

      expect(find.text('Your language'), findsOneWidget);
    });

    testWidgets('steps aside for the keyboard, which stays open',
        (tester) async {
      await launch(
        tester,
        setup: (FakeBackend b) => b.config = slides,
      );
      addTearDown(tester.view.resetViewInsets);

      await tester.tap(find.byType(TextField));
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      await tester.pumpAndSettle();

      expect(find.bySemanticsIdentifier('login_carousel'), findsNothing);
      expect(tester.testTextInput.isVisible, isTrue);
      await tester.enterText(find.byType(TextField), phone);
      await tester.pump();
      expect(find.text(phone), findsOneWidget);

      tester.view.resetViewInsets();
      await tester.pumpAndSettle();
      expect(find.bySemanticsIdentifier('login_carousel'), findsOneWidget);
    });

    testWidgets(
        'a first launch waits for slow settings, then shows the carousel '
        'with the keyboard closed', (tester) async {
      await launch(
        tester,
        setup: (FakeBackend b) => b
          ..config = slides
          ..configDelay = const Duration(seconds: 1),
        settle: false,
      );

      // No form yet: drawn now, it would have no carousel and open the
      // keyboard, and the carousel would arrive behind it.
      expect(find.text(_phoneScreen), findsNothing);
      expect(find.byType(TextField), findsNothing);

      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();

      expect(find.bySemanticsIdentifier('login_carousel'), findsOneWidget);
      expect(find.text('Hear every payment'), findsOneWidget);
      expect(find.text(_phoneScreen), findsOneWidget);
      expect(tester.testTextInput.isVisible, isFalse);
    });

    testWidgets('settings that never answer still show the form',
        (tester) async {
      await launch(
        tester,
        setup: (FakeBackend b) =>
            b.configDelay = const Duration(seconds: 30),
        settle: false,
      );
      expect(find.text(_phoneScreen), findsNothing);

      await tester.pump(const Duration(seconds: 4));
      await tester.pump();

      expect(find.text(_phoneScreen), findsOneWidget);
      expect(find.bySemanticsIdentifier('login_carousel'), findsNothing);
      // Let the slow answer arrive before the test ends.
      await tester.pump(const Duration(seconds: 30));
    });

    testWidgets('with no slides from the backend there is no carousel',
        (tester) async {
      await launch(tester);
      expect(find.bySemanticsIdentifier('login_carousel'), findsNothing);
    });

    testWidgets('slides arriving after the form is shown do not rearrange it',
        (tester) async {
      // A saved config with no slides settles at once, so the form shows
      // without a carousel; the refresh then brings slides.
      SharedPreferences.setMockInitialValues(<String, Object>{
        'evos_config_v1': '{"app_name":"Ghar AI"}',
      });

      await launch(
        tester,
        setup: (FakeBackend b) => b.config = <String, String>{
          'login_slide_images': 'https://cdn.example.com/1.png',
          'login_slide_titles': 'Hear every payment',
        },
      );

      // The late slides must not swap in the carousel layout under the user.
      expect(find.text(_phoneScreen), findsOneWidget);
      expect(find.bySemanticsIdentifier('login_carousel'), findsNothing);
      expect(find.text('Hear every payment'), findsNothing);
    });
  });

  group('code', () {
    testWidgets('the sixth digit signs in without a button', (tester) async {
      await launch(tester);
      await sendCode(tester);

      await tester.enterText(find.byType(TextField), '12345');
      await tester.pumpAndSettle();
      expect(find.text(_codeScreen), findsOneWidget);

      await enterCode(tester);

      expect(payNowButton, findsOneWidget);
      expect(await _savedStage(), OnboardingStage.paywall);
    });

    testWidgets('a wrong code says so, empties the boxes, and can be retried',
        (tester) async {
      await launch(tester);
      await sendCode(tester);

      await enterCode(tester, '000000');

      expect(find.textContaining("That code isn't right"), findsOneWidget);
      expect(find.text(_codeScreen), findsOneWidget);
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        isEmpty,
      );

      await enterCode(tester);

      expect(payNowButton, findsOneWidget);
    });

    testWidgets('Change number goes back with the number still filled in',
        (tester) async {
      await launch(tester);
      await sendCode(tester);

      await tester.tap(find.byTooltip('Change number'));
      await tester.pumpAndSettle();

      expect(find.text(_phoneScreen), findsOneWidget);
      expect(find.text(phone), findsOneWidget);
    });

    testWidgets('a new code can be asked for after the wait, not before',
        (tester) async {
      final Harness h = await launch(tester);
      await sendCode(tester);

      expect(find.text('Resend code'), findsNothing);
      expect(find.textContaining('Resend code in 0:'), findsOneWidget);

      await tester.pump(const Duration(seconds: 31));

      await tester.tap(find.text('Resend code'));
      await tester.pumpAndSettle();

      expect(h.backend.codesSentTo, hasLength(2));
      // And the wait starts again.
      expect(find.text('Resend code'), findsNothing);
    });

    testWidgets('someone who already pays skips the paywall', (tester) async {
      await launch(
        tester,
        setup: (FakeBackend b) => b.subscribed = true,
      );

      await signIn(tester);

      expect(_home, findsOneWidget);
      expect(payNowButton, findsNothing);
    });
  });

  group('paywall', () {
    testWidgets('shows the name, prices and words the backend sent',
        (tester) async {
      await launch(
        tester,
        setup: (FakeBackend b) => b.config = <String, String>{
          'app_name': 'Zed',
          'paywall_title_prefix': '7-Day',
          'paywall_title_suffix': 'Pass',
          'cashfree_trial_amount': '5',
          'cashfree_recurring_amount': '499',
          'paywall_features': 'Alpha|Beta',
          'paywall_rating_value': '4.6',
          'paywall_rating_caption': '(2,000 ratings)',
          'paywall_social_proofs': 'Asha just joined',
        },
      );
      expect(find.text('Welcome to Zed'), findsOneWidget);

      await signIn(tester);

      // No name header on the paywall since 6D (2026-12-17): the title
      // carries the offer.
      expect(find.text('7-Day'), findsOneWidget);
      expect(find.text('Pass'), findsOneWidget);
      // The large price; no struck-through monthly price.
      expect(
          tester.widget<Text>(find.byKey(const ValueKey<String>('paywall_price_amount'))).data,
          '5');
      expect(find.text('₹499'), findsNothing);
      // Features are still read from the backend, but no longer shown.
      expect(find.text('Alpha'), findsNothing);
      expect(find.text('Beta'), findsNothing);
      expect(find.text('4.6'), findsOneWidget);
      expect(find.text('(2,000 ratings)'), findsOneWidget);
      expect(find.text('Asha just joined'), findsOneWidget);
      expect(find.text('Pay Now ₹5'), findsOneWidget);
      expect(
        find.text('then ₹499/month by UPI AutoPay · Cancel anytime'),
        findsOneWidget,
      );
    });

    testWidgets('a video that cannot play leaves a working paywall',
        (tester) async {
      // No video plugin answers in a widget test, which is the same to the
      // paywall as a video that fails to load on a phone.
      final Harness h = await launch(
        tester,
        setup: (FakeBackend b) => b.config = <String, String>{
          'paywall_video_url': 'https://cdn.example.com/preview.mp4',
        },
      );
      await signIn(tester);

      expect(tester.takeException(), isNull);
      expect(find.bySemanticsIdentifier('paywall_video'), findsNothing);
      await tapTryNow(tester);
      expect(h.gateway.paidWith, <String>['PhonePe']);
    });

    testWidgets('the video card has the backend shape even when it fails',
        (tester) async {
      await launch(
        tester,
        setup: (FakeBackend b) => b.config = <String, String>{
          'paywall_video_url': 'https://cdn.example.com/preview.mp4',
          'paywall_preview_image_url': 'https://cdn.example.com/poster.jpg',
          'paywall_video_aspect_ratio': '9:16',
        },
      );
      await signIn(tester);

      // The 800 x 600 test screen: at most 40% of 600 tall, so a 9:16 card
      // is 240 tall and 135 wide. The picture stands in for the video in
      // the same box.
      expect(tester.getSize(find.byType(Image)), const Size(135, 240));
    });

    group('on a phone', () {
      const Map<String, String> settings = <String, String>{
        'paywall_preview_image_url': 'https://cdn.example.com/plan.jpg',
        'paywall_title_prefix': '1-Day',
        'paywall_title_suffix': 'Trial',
      };

      void phone(WidgetTester tester, Size size) {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
      }

      testWidgets('name, square picture, title, price, then one pay button, '
          'the AutoPay line and the links', (tester) async {
        phone(tester, const Size(384, 853));
        await launch(
          tester,
          gateway: FakeGateway(isSimulated: true),
          setup: (FakeBackend b) => b.config = settings,
        );
        await signIn(tester);

        final Rect picture = tester.getRect(find.byType(Image));
        expect(picture.width, closeTo(384 * 0.62, 0.01));
        expect(picture.height, closeTo(picture.width, 0.01));
        expect(picture.center.dx, 192);

        final Rect price = tester.getRect(
            find.byKey(const ValueKey<String>('paywall_price_amount')));
        final Rect button = tester.getRect(payNowButton);
        final double title = tester.getCenter(find.text('1-Day')).dy;
        expect(picture.bottom, lessThan(title));
        expect(title, lessThan(price.top));
        // The "Paying with" row sits between the price and the button,
        // centred over it, compact, and inside its width.
        final Rect row = tester.getRect(upiSelector);
        expect(price.bottom, lessThan(row.top));
        expect(row.bottom, lessThanOrEqualTo(button.top));
        expect(row.center.dx, closeTo(button.center.dx, 0.5));
        expect(row.width, lessThanOrEqualTo(button.width));
        expect(row.height, lessThanOrEqualTo(60));
        expect(
          find.textContaining('Paying with PhonePe', findRichText: true),
          findsOneWidget,
        );
        // One button, the whole width, with the price on it.
        expect(button.width, closeTo(384 - 40, 0.01));
        expect(find.text('Pay Now ₹3'), findsOneWidget);

        // What will be charged every month is right under the button, then
        // the links.
        final Rect autoPay = tester.getRect(
          find.text('then ₹299/month by UPI AutoPay · Cancel anytime'),
        );
        expect(autoPay.top, greaterThanOrEqualTo(button.bottom));
        expect(autoPay.bottom, lessThanOrEqualTo(853));
        for (final Finder link in <Finder>[
          find.bySemanticsIdentifier('paywall_terms_link'),
          find.bySemanticsIdentifier('paywall_privacy_link'),
        ]) {
          expect(tester.getRect(link).top, greaterThanOrEqualTo(autoPay.bottom));
          expect(tester.getRect(link).bottom, lessThanOrEqualTo(853));
        }

        // No feature badges.
        for (final Finder gone in <Finder>[
          find.text('House floor plan'),
          find.text('Cancel anytime'),
          find.byIcon(Icons.architecture_rounded),
          find.byIcon(Icons.calculate_rounded),
        ]) {
          expect(gone, findsNothing);
        }
      });

      for (final double scale in <double>[1, 1.5, 2]) {
        testWidgets('a small phone at text size $scale does not overflow',
            (tester) async {
          await launch(
            tester,
            gateway: FakeGateway(
              failure: const PaymentFailure(PaymentError.declined),
            ),
            setup: (FakeBackend b) => b.config = settings,
          );
          await signIn(tester);
          // Only the paywall is under test, so it shrinks after sign-in.
          phone(tester, const Size(320, 568));
          tester.platformDispatcher.textScaleFactorTestValue = scale;
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
          await tester.pumpAndSettle();
          await tapTryNow(tester);

          expect(tester.takeException(), isNull);
          expect(find.textContaining("didn't go through"), findsOneWidget);
          expect(payNowButton.hitTestable(), findsOneWidget);
          expect(upiSelector.hitTestable(), findsOneWidget);
        });
      }

      testWidgets('a 360 dp phone with two apps and an icon does not overflow',
          (tester) async {
        await launch(
          tester,
          gateway: FakeGateway(apps: <UpiApp>[kPhonePeWithIcon, kGooglePay]),
          setup: (FakeBackend b) => b.config = settings,
        );
        await signIn(tester);
        // Only the paywall is under test, so it shrinks after sign-in.
        phone(tester, const Size(360, 640));
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(upiSelector.hitTestable(), findsOneWidget);
        expect(payNowButton.hitTestable(), findsOneWidget);

        await openUpiSheet(tester);
        expect(tester.takeException(), isNull);
        expect(find.text('Google Pay'), findsOneWidget);
      });
    });

    testWidgets('a badge the backend sends is drawn in the title',
        (tester) async {
      await launch(
        tester,
        setup: (FakeBackend b) =>
            b.config = <String, String>{'paywall_title_badge': 'FREE'},
      );
      await signIn(tester);

      expect(find.text('FREE'), findsOneWidget);
    });

    testWidgets('every word and icon can come from the backend',
        (tester) async {
      await launch(
        tester,
        gateway: FakeGateway(
          apps: const <UpiApp>[kPhonePe, kGooglePay],
          failure: const PaymentCanceled(),
        ),
        setup: (FakeBackend b) => b.config = <String, String>{
          'cashfree_trial_amount': '5',
          'cashfree_recurring_amount': '499',
          'paywall_subtitle': 'Everything, for one rupee a day',
          'paywall_features': 'Alpha|Beta',
          'paywall_feature_icons': 'lock|',
          'paywall_show_strike_price': 'false',
          'paywall_autopay_text': 'Pay {trial} now, then {recurring} a month.',
          'paywall_social_proofs': 'Asha just joined',
          'paywall_social_proof_icon': 'bolt',
          'paywall_cta_text': 'Start now',
          'paywall_upi_select_text': 'Choose an app',
          'paywall_upi_sheet_title': 'Pick your UPI app',
        },
      );
      await signIn(tester);

      expect(find.text('Everything, for one rupee a day'), findsOneWidget);
      // The features (and their icons) are not shown any more.
      expect(find.byIcon(Icons.lock_rounded), findsNothing);
      expect(find.byIcon(Icons.bolt_rounded), findsOneWidget);
      // No struck-through monthly price.
      expect(find.text('₹499'), findsNothing);
      expect(find.text('Pay ₹5 now, then ₹499 a month.'), findsOneWidget);
      expect(find.text('Pay Now ₹5'), findsNothing);
      expect(find.text('Start now'), findsOneWidget);

      await openUpiSheet(tester);
      expect(find.text('Pick your UPI app'), findsOneWidget);
      expect(find.text('Choose an app'), findsOneWidget);
    });

    testWidgets("the backend's button text gets the trial price",
        (tester) async {
      await launch(
        tester,
        setup: (FakeBackend b) => b.config = <String, String>{
          'cashfree_trial_amount': '1',
          'paywall_cta_text': 'Start for {trial}',
        },
      );
      await signIn(tester);

      expect(find.text('Start for ₹1'), findsOneWidget);
    });

    testWidgets('takes its colour from the backend', (tester) async {
      await launch(
        tester,
        setup: (FakeBackend b) =>
            b.config = <String, String>{'theme_color': '#0B7A5C'},
      );

      final ThemeData theme =
          Theme.of(tester.element(find.text(_phoneScreen)));
      // Exactly the colour that was sent: buttons are that colour.
      expect(theme.colorScheme.primary, const Color(0xFF0B7A5C));
      // And not the notes app's indigo.
      expect(
        theme.colorScheme.primary,
        isNot(ColorScheme.fromSeed(seedColor: Colors.indigo).primary),
      );
    });

    testWidgets('with nothing sent, shows no rating and no social proof',
        (tester) async {
      await launch(tester);
      await signIn(tester);

      expect(find.byIcon(Icons.star_rounded), findsNothing);
      expect(find.byIcon(Icons.auto_awesome), findsNothing);
      // The price is drawn as a raised ₹ and a large amount.
      expect(find.text('₹'), findsOneWidget);
      expect(find.text('3'), findsOneWidget);
      // The app's own title and button.
      expect(find.text('Unlock Ghar AI'), findsOneWidget);
      expect(find.text('Pay Now ₹3'), findsOneWidget);
      // The struck-through monthly price is off unless the backend turns it on.
      expect(find.text('₹299'), findsNothing);
    });

    testWidgets('the backend can turn the struck-through price back on',
        (tester) async {
      await launch(
        tester,
        setup: (FakeBackend b) => b.config = <String, String>{
          'paywall_show_strike_price': 'true',
        },
      );
      await signIn(tester);
      expect(find.text('₹299'), findsOneWidget);
    });

    testWidgets('with one UPI app, Pay Now pays with it straight away',
        (tester) async {
      final Harness h = await launch(tester);
      await signIn(tester);
      // The row names the app Pay Now will use.
      expect(find.textContaining('PhonePe', findRichText: true), findsOneWidget);

      await tester.tap(payNowButton);
      await tester.pump();
      // The processing screen covers the paywall, not a button spinner.
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.textContaining('payment'), findsWidgets);
      await tester.pumpAndSettle();

      expect(_home, findsOneWidget);
      expect(h.gateway.paidWith, <String>['PhonePe']);
      expect(h.gateway.stages, contains(CheckoutStage.confirming));
      expect(await _savedStage(), OnboardingStage.web);
    });

    testWidgets('Back on the processing screen stops the payment and stays',
        (tester) async {
      final Harness h = await launch(tester);
      await signIn(tester);

      await tester.tap(payNowButton);
      await tester.pump();
      expect(find.text('Getting your payment ready'), findsOneWidget);

      // The system back button, which PopScope turns into "leave".
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(payNowButton, findsOneWidget);
      expect(find.text('Getting your payment ready'), findsNothing);
      expect(_home, findsNothing);
      expect(h.gateway.paidWith, isEmpty);
    });

    testWidgets('a late approval after a cancel lets the user in by itself',
        (tester) async {
      final Harness h = await launch(
        tester,
        gateway: FakeGateway(failure: const PaymentCanceled())
          ..lateConfirm = true,
      );
      await signIn(tester);

      await tapTryNow(tester);

      expect(h.gateway.lateChecks, 1);
      expect(_home, findsOneWidget);
    });

    testWidgets('with two UPI apps, Pay Now pays with the first at once',
        (tester) async {
      final Harness h = await launch(
        tester,
        gateway: FakeGateway(apps: const <UpiApp>[kPhonePe, kGooglePay]),
      );
      await signIn(tester);
      expect(find.textContaining('PhonePe', findRichText: true), findsOneWidget);
      expect(find.textContaining('Google Pay', findRichText: true), findsNothing);

      await tapTryNow(tester);

      // No sheet: straight to the payment.
      expect(find.text('Pay with UPI AutoPay'), findsNothing);
      expect(h.gateway.paidWith, <String>['PhonePe']);
      expect(_home, findsOneWidget);
    });

    testWidgets('the row shows the real icon, else a letter badge',
        (tester) async {
      await launch(
        tester,
        gateway: FakeGateway(apps: <UpiApp>[kPhonePeWithIcon, kGooglePay]),
      );
      await signIn(tester);

      final Finder rowImage = find.descendant(
        of: upiSelector,
        matching: find.byWidgetPredicate((Widget w) =>
            w is Image && w.image is MemoryImage),
      );
      expect(rowImage, findsOneWidget);
      expect(
        (tester.widget<Image>(rowImage).image as MemoryImage).bytes,
        kFakeIconPng,
      );
      expect(
        find.descendant(
          of: upiSelector,
          matching: find.byKey(const ValueKey<String>('upi_app_badge')),
        ),
        findsNothing,
      );

      // Google Pay has no icon: its letter.
      await openUpiSheet(tester);
      await tester.tap(find.text('Google Pay'));
      await tester.pumpAndSettle();
      expect(rowImage, findsNothing);
      expect(
        find.descendant(of: upiSelector, matching: find.text('G')),
        findsOneWidget,
      );
      expect(find.textContaining('Google Pay', findRichText: true), findsOneWidget);
    });

    testWidgets('the sheet shows each app with its icon or its letter',
        (tester) async {
      await launch(
        tester,
        gateway: FakeGateway(apps: <UpiApp>[kPhonePeWithIcon, kGooglePay]),
      );
      await signIn(tester);

      await openUpiSheet(tester);

      final Finder sheet = find.byType(BottomSheet);
      expect(
        find.descendant(
          of: sheet,
          matching: find.byWidgetPredicate((Widget w) =>
              w is Image && w.image is MemoryImage && w.width == 44),
        ),
        findsOneWidget,
      );
      expect(find.descendant(of: sheet, matching: find.text('G')),
          findsOneWidget);
      // The app Pay Now would use is ticked.
      expect(find.descendant(of: sheet, matching: find.byIcon(Icons.check)),
          findsOneWidget);
    });

    testWidgets('picking an app in the row changes it, and Pay Now uses it',
        (tester) async {
      final Harness h = await launch(
        tester,
        gateway: FakeGateway(apps: const <UpiApp>[kPhonePe, kGooglePay]),
      );
      await signIn(tester);

      await openUpiSheet(tester);
      expect(find.text('Pay with UPI AutoPay'), findsOneWidget);
      expect(find.text('Select UPI App'), findsOneWidget);
      await tester.tap(find.text('Google Pay'));
      await tester.pumpAndSettle();

      // Choosing pays nothing; the row now names Google Pay.
      expect(h.gateway.paidWith, isEmpty);
      expect(find.text('Pay with UPI AutoPay'), findsNothing);
      expect(
        find.descendant(
          of: upiSelector,
          matching: find.textContaining('Google Pay', findRichText: true),
        ),
        findsOneWidget,
      );

      await tapTryNow(tester);

      expect(h.gateway.paidWith, <String>['Google Pay']);
      expect(_home, findsOneWidget);
    });

    testWidgets('closing the sheet pays nothing and keeps the app',
        (tester) async {
      final Harness h = await launch(
        tester,
        gateway: FakeGateway(apps: const <UpiApp>[kPhonePe, kGooglePay]),
      );
      await signIn(tester);

      await openUpiSheet(tester);
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();

      expect(find.text('Pay with UPI AutoPay'), findsNothing);
      expect(h.gateway.paidWith, isEmpty);
      expect(payNowButton, findsOneWidget);
      expect(
        find.descendant(
          of: upiSelector,
          matching: find.textContaining('PhonePe', findRichText: true),
        ),
        findsOneWidget,
      );
    });

    testWidgets('the app picked last time is first and ticked', (tester) async {
      final Harness h = await launch(
        tester,
        gateway: FakeGateway(
          apps: const <UpiApp>[kPhonePe, kGooglePay],
          failure: const PaymentCanceled(),
        ),
      );
      await signIn(tester);

      await openUpiSheet(tester);
      final Finder sheet = find.byType(BottomSheet);
      Finder inSheet(String name) =>
          find.descendant(of: sheet, matching: find.text(name));
      // The first installed app is the default, and ticked.
      expect(
        tester.getTopLeft(inSheet('PhonePe')).dy,
        lessThan(tester.getTopLeft(inSheet('Google Pay')).dy),
      );
      await tester.tap(inSheet('Google Pay'));
      await tester.pumpAndSettle();
      await tapTryNow(tester);
      expect(h.gateway.paidWith, isEmpty); // Cancelled in the UPI app.

      await openUpiSheet(tester);
      expect(
        tester.getTopLeft(inSheet('Google Pay')).dy,
        lessThan(tester.getTopLeft(inSheet('PhonePe')).dy),
      );
      expect(find.descendant(of: sheet, matching: find.byIcon(Icons.check)),
          findsOneWidget);
    });

    testWidgets('with no UPI app, Pay Now says what to install and pays nothing',
        (tester) async {
      final Harness h = await launch(
        tester,
        gateway: FakeGateway(apps: const <UpiApp>[]),
      );
      await signIn(tester);
      // The row has no app: the rupee mark and the backend's "Select" text.
      expect(
        find.descendant(of: upiSelector, matching: find.text('Select UPI App')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: upiSelector,
          matching: find.byIcon(Icons.currency_rupee_rounded),
        ),
        findsOneWidget,
      );
      expect(find.text('Paying with'), findsNothing);

      await tapTryNow(tester);

      expect(find.textContaining('No UPI app was found'), findsOneWidget);
      expect(h.gateway.paidWith, isEmpty);
    });

    testWidgets('a declined payment shows an error and stays', (tester) async {
      await launch(
        tester,
        gateway: FakeGateway(
          failure: const PaymentFailure(PaymentError.declined),
        ),
      );
      await signIn(tester);

      await tapTryNow(tester);

      expect(find.textContaining("The payment didn't go through."),
          findsOneWidget);
      expect(payNowButton, findsOneWidget);
      expect(_home, findsNothing);
    });

    testWidgets('a cancelled payment stays without an error', (tester) async {
      await launch(
        tester,
        gateway: FakeGateway(failure: const PaymentCanceled()),
      );
      await signIn(tester);

      await tapTryNow(tester);

      expect(payNowButton, findsOneWidget);
      expect(find.textContaining("didn't go through"), findsNothing);
      expect(_home, findsNothing);
    });

    testWidgets('a server failure shows the code the server gave',
        (tester) async {
      final Harness h = await launch(
        tester,
        gateway: FakeGateway(
          failure: const BackendFailure(
            BackendError.server,
            code: 'cashfree_auth_failed',
          ),
        ),
      );
      await signIn(tester);

      await tapTryNow(tester);

      expect(
        find.text('Something went wrong on our side. Try again. '
            'Error code: cashfree_auth_failed'),
        findsOneWidget,
      );
      expect(h.recorder.properties('Checkout Failed')['reason'],
          'cashfree_auth_failed');
    });

    testWidgets('a payment still being confirmed is not called a failure',
        (tester) async {
      await launch(
        tester,
        gateway: FakeGateway(
          failure: const PaymentFailure(PaymentError.pending),
        ),
      );
      await signIn(tester);

      await tapTryNow(tester);

      expect(find.textContaining("We're still confirming your payment."),
          findsOneWidget);
    });

    testWidgets('paying when already subscribed just lets the user in',
        (tester) async {
      await launch(
        tester,
        gateway: FakeGateway(
          failure: const BackendFailure(BackendError.alreadySubscribed),
        ),
      );
      await signIn(tester);

      await tapTryNow(tester);

      expect(_home, findsOneWidget);
    });

    testWidgets('only a simulated gateway shows the test-mode notice',
        (tester) async {
      await launch(
        tester,
        gateway: FakeGateway(isSimulated: true),
      );
      await signIn(tester);
      expect(find.text('Test mode: no payment is taken.'), findsOneWidget);
    });

    testWidgets('a real gateway shows no test-mode notice', (tester) async {
      await launch(tester);
      await signIn(tester);
      expect(find.text('Test mode: no payment is taken.'), findsNothing);
    });

    testWidgets('has no Log out', (tester) async {
      await launch(tester);
      await signIn(tester);

      expect(payNowButton, findsOneWidget);
      expect(find.text('Log out'), findsNothing);
    });

  });

  group('restart', () {
    testWidgets('the stage survives a restart', (tester) async {
      SharedPreferences.setMockInitialValues(_saved(OnboardingStage.paywall));

      await launch(tester);

      expect(payNowButton, findsOneWidget);
    });

    testWidgets('a device saved at maintenance by an older build opens the '
        'web page', (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'onboarding_v1': '{"stage":"maintenance"}',
        'evos_session_v1': 'fake-session',
      });

      await launch(tester, setup: (FakeBackend b) => b.subscribed = true);

      expect(_home, findsOneWidget);
    });

    testWidgets('a device that was on the notes app signs in by phone',
        (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'onboarding_v1': '{"stage":"inactive"}',
      });

      await launch(tester);

      expect(find.text(_phoneScreen), findsOneWidget);
    });

    testWidgets('the saved settings brand the very first frame',
        (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        ..._saved(OnboardingStage.signIn, signedIn: false),
        'evos_config_v1': '{"app_name":"Zed"}',
      });

      // The server cannot be reached, so only what was saved can show.
      await launch(
        tester,
        setup: (FakeBackend b) => b.configError = BackendError.network,
      );

      expect(find.text('Welcome to Zed'), findsOneWidget);
    });

    testWidgets('a paid stage with no sign-in on the device signs in again',
        (tester) async {
      SharedPreferences.setMockInitialValues(
        _saved(OnboardingStage.web, signedIn: false),
      );

      await launch(tester);

      expect(find.text(_phoneScreen), findsOneWidget);
    });

    testWidgets('a stage saved by the details-form build signs in',
        (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'onboarding_v1': '{"stage":"member","planId":"yearly","details":null}',
      });

      await launch(tester);

      expect(find.text(_phoneScreen), findsOneWidget);
    });

    testWidgets('a subscription that has ended returns to the paywall',
        (tester) async {
      SharedPreferences.setMockInitialValues(
        _saved(OnboardingStage.web),
      );

      await launch(tester, setup: (FakeBackend b) => b.subscribed = false);

      expect(payNowButton, findsOneWidget);
      expect(await _savedStage(), OnboardingStage.paywall);
    });

    testWidgets('a payment the device never heard about is found at start',
        (tester) async {
      SharedPreferences.setMockInitialValues(_saved(OnboardingStage.paywall));

      await launch(tester, setup: (FakeBackend b) => b.subscribed = true);

      expect(_home, findsOneWidget);
    });

    testWidgets('offline, a subscriber is not sent back to the paywall',
        (tester) async {
      SharedPreferences.setMockInitialValues(
        _saved(OnboardingStage.web),
      );

      await launch(
        tester,
        setup: (FakeBackend b) => b
          ..configError = BackendError.network
          ..subscriptionError = BackendError.network,
      );

      expect(_home, findsOneWidget);
    });

    testWidgets('a sign-in the server no longer accepts signs in again',
        (tester) async {
      SharedPreferences.setMockInitialValues(
        _saved(OnboardingStage.web),
      );

      await launch(
        tester,
        setup: (FakeBackend b) => b.subscriptionError = BackendError.signedOut,
      );

      expect(find.text(_phoneScreen), findsOneWidget);
    });

    testWidgets('opening the link again keeps the progress made',
        (tester) async {
      await launch(tester);
      await signIn(tester);
      expect(payNowButton, findsOneWidget);

      await openLinkWhileRunning(tester, onboardingLink);

      expect(payNowButton, findsOneWidget);
    });

    testWidgets('no screen offers Google sign-in', (tester) async {
      await launch(tester);
      expect(find.text(_googleSignIn), findsNothing);
      await signIn(tester);
      expect(find.text(_googleSignIn), findsNothing);
      await tapTryNow(tester);
      expect(find.text(_googleSignIn), findsNothing);
    });
  });
}
