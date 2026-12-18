import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:evos/models/attribution.dart';
import 'package:evos/models/install_source.dart';
import 'package:evos/models/review_account.dart';
import 'package:evos/services/analytics.dart';
import 'package:evos/services/evos_backend.dart';
import 'package:evos/services/payment_gateway.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/harness.dart';

void main() {
  group('InstallSource.parse', () {
    test('no referrer is an organic install from an unknown source', () {
      for (final String? referrer in <String?>[null, '', '   ']) {
        final InstallSource source = InstallSource.parse(referrer);
        expect(source.source, 'unknown');
        expect(source.isOrganic, isTrue);
      }
    });

    test("Play's own store-search referrer is organic", () {
      final InstallSource source =
          InstallSource.parse('utm_source=google-play&utm_medium=organic');
      expect(source.source, 'google-play');
      expect(source.isOrganic, isTrue);
    });

    test('a link that names only its source is still a link', () {
      final InstallSource source = InstallSource.parse(
        'utm_source=whatsapp&utm_campaign=diwali&flow=onboarding',
      );
      expect(source.source, 'whatsapp');
      expect(source.medium, 'link');
      expect(source.isOrganic, isFalse);
      expect(source.campaign, 'diwali');
    });

    test('a Google Ads click is paid, and the click id is not kept', () {
      final InstallSource source = InstallSource.parse('gclid=abc123');
      expect(source.source, 'google-ads');
      expect(source.medium, 'cpc');
      expect(source.isOrganic, isFalse);
    });

    test('reads a referrer handed over still encoded', () {
      final InstallSource source = InstallSource.parse(
        'utm_source%3Dmail%26utm_medium%3Dnewsletter%26utm_term%3Da%2520b',
      );
      expect(source.source, 'mail');
      expect(source.medium, 'newsletter');
      expect(source.term, 'a b');
    });

    test('drops unset values and survives junk', () {
      final InstallSource source = InstallSource.parse(
        'utm_source=mail&utm_campaign=(not set)&utm_content=%E0%A4%A&=x&novalue',
      );
      expect(source.campaign, isNull);
      // Malformed percent-encoding is kept as typed, not thrown on.
      expect(source.content, '%E0%A4%A');
    });

    test('cuts an over-long value', () {
      final InstallSource source =
          InstallSource.parse('utm_source=${'x' * 300}');
      expect(source.source.length, 100);
    });
  });

  group('Analytics', () {
    test('registerAttribution sends the latest ad, and the first touch with '
        'install_source', () {
      final Recorder recorder = Recorder();
      Analytics(recorder).registerAttribution(
        latest: Attribution.fromReferrer('utm_source=yt&utm_content=v2'),
        first: Attribution.fromReferrer('gclid=abc'),
      );
      expect(recorder.otherMethods, <String>['setAttribution']);
      expect(recorder.calls.single.$2, <String, Object?>{
        'latest': <String, Object>{
          'install_source': 'other',
          'utm_source': 'yt',
          'utm_content': 'v2',
        },
        'first': <String, Object>{
          'first_utm_source': 'google',
          'first_utm_medium': 'paid',
          'install_source': 'google_ads',
        },
      });
    });

    test('a simulated purchase is never reported to Meta as revenue', () {
      final Recorder recorder = Recorder();
      Analytics(recorder).subscriptionSucceeded(
        planId: 'yearly',
        amount: 1499,
        currency: 'INR',
        simulated: true,
        planPeriod: 'month',
      );

      expect(recorder.events, <String>['Subscription Succeeded']);
      expect(recorder.properties('Subscription Succeeded')['simulated'], true);
      expect(recorder.otherMethods, isEmpty);
    });

    test('a real trial authorisation is reported to Meta as StartTrial', () {
      final Recorder recorder = Recorder();
      Analytics(recorder).subscriptionSucceeded(
        planId: 'yearly',
        amount: 1499,
        currency: 'INR',
        simulated: false,
        planPeriod: 'month',
      );

      expect(recorder.otherMethods, <String>['metaStartTrial']);
      expect(
          recorder.calls
              .firstWhere(((String, Map<String, Object?>) c) =>
                  c.$1 == 'metaStartTrial')
              .$2,
          <String, Object?>{
        'plan_id': 'yearly',
        'amount': 1499.0,
        'currency': 'INR',
      });
    });

    test('a real trial goes to Firebase as start_trial, never purchase', () {
      final Recorder recorder = Recorder();
      Analytics(recorder).subscriptionSucceeded(
        planId: 'monthly',
        amount: 3,
        currency: 'INR',
        simulated: false,
        planPeriod: 'month',
      );

      expect(recorder.firebaseEvents, <String>[
        'subscription_succeeded',
        'start_trial',
      ]);
      expect(recorder.firebaseParameters('start_trial'), <String, Object?>{
        'currency': 'INR',
        'value': 3.0,
        'plan_id': 'monthly',
        'plan_period': 'month',
      });
      expect(recorder.firebaseEvents, isNot(contains('purchase')));
    });

    test('a simulated trial is no start_trial in Firebase', () {
      final Recorder recorder = Recorder();
      Analytics(recorder).subscriptionSucceeded(
        planId: 'monthly',
        amount: 3,
        currency: 'INR',
        simulated: true,
        planPeriod: 'month',
      );
      expect(recorder.firebaseEvents, <String>['subscription_succeeded']);
      expect(
        recorder.firebaseParameters('subscription_succeeded')['simulated'],
        'true',
      );
    });

    test('checkout is begin_checkout in Firebase, with the price', () {
      final Recorder recorder = Recorder();
      Analytics(recorder).checkoutStarted(
        planId: 'monthly',
        amount: 3,
        currency: 'INR',
        upiApp: 'PhonePe',
        planPeriod: 'week',
        language: 'hi',
      );
      expect(recorder.firebaseEvents, <String>[
        'checkout_started',
        'begin_checkout',
      ]);
      expect(recorder.firebaseParameters('begin_checkout'), <String, Object?>{
        'currency': 'INR',
        'value': 3.0,
        'plan_id': 'monthly',
        'plan_period': 'week',
      });
      expect(recorder.properties('Checkout Started'), <String, Object?>{
        'plan_id': 'monthly',
        'upi_app': 'PhonePe',
        'plan_period': 'week',
        'language': 'hi',
      });
    });

    test('a language choice says which language and from where', () {
      final Recorder recorder = Recorder();
      Analytics(recorder).languageSelected('mr', from: 'onboarding');
      expect(recorder.events, <String>['Language Selected']);
      expect(recorder.properties('Language Selected'), <String, Object?>{
        'language': 'mr',
        'from': 'onboarding',
      });
    });

    test('the paywall view carries the language', () {
      final Recorder recorder = Recorder();
      Analytics(recorder).paywallViewed(language: 'ta');
      expect(recorder.properties('Paywall Viewed'), <String, Object?>{
        'language': 'ta',
      });
    });

    test('a verified code sets the Firebase user id, and is sign_up for a new '
        'account, login otherwise', () {
      final Recorder first = Recorder();
      Analytics(first).otpVerified(userId: 'user-2', newUser: true);
      expect(first.firebaseUserIds, <String?>['user-2']);
      expect(first.firebaseEvents, <String>['otp_verified', 'sign_up']);
      expect(first.firebaseParameters('sign_up'), <String, Object?>{
        'method': 'phone',
      });

      final Recorder returning = Recorder();
      Analytics(returning).otpVerified(userId: 'user-1', newUser: false);
      expect(returning.firebaseEvents, <String>['otp_verified', 'login']);
    });

    test('every Mixpanel event has its Firebase copy', () {
      final Recorder recorder = Recorder();
      final Analytics analytics = Analytics(recorder)
        ..paywallViewed(language: 'en')
        ..houseMade('naksha', <String, Object>{'rooms': 6, 'ai': true})
        ..appUpdateAnswered('forced', false);
      expect(analytics, isNotNull);
      expect(recorder.firebaseEvents, <String>[
        'paywall_viewed',
        'house_plan_made',
        'app_update_answered',
      ]);
      expect(recorder.firebaseParameters('house_plan_made'), <String, Object?>{
        'kind': 'naksha',
        'rooms': 6,
        'ai': 'true',
      });
    });

    test('the review account is neither identified nor a registration', () {
      final Recorder recorder = Recorder();
      Analytics(recorder).reviewAccountSignedIn();
      expect(recorder.events, <String>['Review Account Signed In']);
      expect(recorder.otherMethods, isEmpty);
    });

    test('a verified code identifies by account id, and only a new account '
        'is a registration for Meta', () {
      final Recorder returning = Recorder();
      Analytics(returning).otpVerified(userId: 'user-1', newUser: false);
      expect(returning.otherMethods, <String>['identify']);
      expect(returning.calls.first.$2, <String, Object?>{'id': 'user-1'});

      final Recorder first = Recorder();
      Analytics(first).otpVerified(userId: 'user-2', newUser: true);
      expect(first.otherMethods, <String>[
        'identify',
        'metaCompleteRegistration',
      ]);
    });

    test('sign-out is tracked before the reset', () {
      final Recorder recorder = Recorder();
      Analytics(recorder).signedOut();
      expect(
        recorder.calls.map(((String, Map<String, Object?>) c) => c.$1),
        <String>['track', kFirebaseEvent, 'reset', kFirebaseUser],
      );
      expect(recorder.firebaseUserIds, <String?>[null]);
    });

    test('an install is reported with its attribution', () {
      final Recorder recorder = Recorder();
      Analytics(recorder).installAttributed(
        Attribution.fromReferrer('utm_source=mail'),
        referrer: 'utm_source=mail',
        clickRecorded: true,
        attempt: 1,
      );
      final Map<String, Object?> properties =
          recorder.properties('Install Attributed');
      expect(properties['install_source'], 'other');
      expect(properties['utm_source'], 'mail');
      expect(properties['has_gclid'], false);
      expect(properties['install_referrer_raw'], 'utm_source=mail');
      expect(properties['referrer_click_recorded'], true);
      expect(properties['referrer_attempt'], 1);
    });

    test('the raw referrer is cut to 100 characters', () {
      final Recorder recorder = Recorder();
      final String long = 'utm_source=${'x' * 300}';
      Analytics(recorder).installAttributed(
        Attribution.fromReferrer(long),
        referrer: long,
        clickRecorded: false,
        attempt: 2,
      );
      expect(
        (recorder.properties('Install Attributed')['install_referrer_raw']!
                as String)
            .length,
        100,
      );
    });
  });

  group('events sent by the app', () {
    setUp(() => SharedPreferences.setMockInitialValues(<String, Object>{}));

    testWidgets('an ordinary launch reports the mobile-number screen only',
        (tester) async {
      final Harness h = await launch(tester);
      expect(h.recorder.events, <String>['Phone Entry Viewed']);
    });

    testWidgets('the whole onboarding funnel, in order', (tester) async {
      final Harness h = await launch(
        tester,
        coldStartLink: onboardingLink,
        setup: (FakeBackend b) => b.newUser = true,
      );
      await signIn(tester);
      await tapTryNow(tester);

      expect(h.recorder.events, <String>[
        'Deep Link Opened',
        'Phone Entry Viewed',
        'OTP Requested',
        'OTP Verified',
        'Paywall Viewed',
        'Checkout Started',
        'Subscription Succeeded',
        'House Home Viewed',
      ]);
      expect(h.recorder.properties('Deep Link Opened'), <String, Object?>{
        'target': 'onboarding',
        'after_install': false,
      });
      expect(h.recorder.properties('OTP Requested'), <String, Object?>{
        'resend': false,
        'country': 'IN',
      });
      expect(h.recorder.properties('Checkout Started'), <String, Object?>{
        'plan_id': 'monthly',
        'upi_app': 'PhonePe',
        'plan_period': 'month',
        'language': 'en',
      });
      expect(h.recorder.properties('Paywall Viewed'), <String, Object?>{
        'language': 'en',
      });
      // What was authorised today: the trial price, not the monthly one.
      expect(h.recorder.properties('Subscription Succeeded'), <String, Object?>{
        'plan_id': 'monthly',
        'amount': 3.0,
        'currency': 'INR',
        'simulated': false,
        'plan_period': 'month',
      });
      expect(h.recorder.otherMethods, <String>[
        'identify',
        'metaCompleteRegistration',
        'metaInitiateCheckout',
        'metaStartTrial',
      ]);
    });

    testWidgets('a simulated payment reaches Mixpanel but never Meta',
        (tester) async {
      final Harness h = await launch(
        tester,
        coldStartLink: onboardingLink,
        gateway: FakeGateway(isSimulated: true),
      );
      await signIn(tester);
      await tapTryNow(tester);

      expect(
        h.recorder.properties('Subscription Succeeded')['simulated'],
        true,
      );
      expect(h.recorder.otherMethods, isNot(contains('metaStartTrial')));
    });

    testWidgets('the backend plan id and price are what is reported',
        (tester) async {
      final Harness h = await launch(
        tester,
        coldStartLink: onboardingLink,
        setup: (FakeBackend b) => b.config = <String, String>{
          'cashfree_plan_id': 'evos_monthly',
          'cashfree_trial_amount': '5',
        },
      );
      await signIn(tester);
      await tapTryNow(tester);

      expect(h.recorder.properties('Subscription Succeeded'), <String, Object?>{
        'plan_id': 'evos_monthly',
        'amount': 5.0,
        'currency': 'INR',
        'simulated': false,
        'plan_period': 'month',
      });
    });

    testWidgets('neither the mobile number nor the code is sent',
        (tester) async {
      final Harness h = await launch(tester, coldStartLink: onboardingLink);
      await sendCode(tester);
      await enterCode(tester, '000000');
      await enterCode(tester);
      await tapTryNow(tester);

      final String everything = h.recorder.calls.toString();
      for (final String typed in <String>[phone, '98765', '000000', rightCode]) {
        expect(everything, isNot(contains(typed)));
      }
    });

    testWidgets('a failed send is reported with a reason, not a message',
        (tester) async {
      final Harness h = await launch(
        tester,
        coldStartLink: onboardingLink,
        setup: (FakeBackend b) => b.sendError = BackendError.tooManyRequests,
      );
      await sendCode(tester);

      expect(h.recorder.events.last, 'OTP Request Failed');
      expect(h.recorder.properties('OTP Request Failed'), <String, Object?>{
        'reason': 'tooManyRequests',
      });
    });

    testWidgets('a wrong code is reported, and a resend says it is one',
        (tester) async {
      final Harness h = await launch(tester, coldStartLink: onboardingLink);
      await sendCode(tester);
      await enterCode(tester, '000000');

      expect(h.recorder.properties('OTP Verify Failed'), <String, Object?>{
        'reason': 'wrongCode',
        'method': 'otp',
      });
      expect(h.recorder.events, isNot(contains('OTP Verified')));

      await tester.pump(const Duration(seconds: 31));
      await tester.tap(find.text('Resend code'));
      await tester.pumpAndSettle();

      expect(h.recorder.events.last, 'OTP Requested');
      expect(
          h.recorder.calls
              .lastWhere(((String, Map<String, Object?>) c) => c.$1 == 'track')
              .$2['properties'],
          <String, Object?>{
        'resend': true,
        'country': 'IN',
      });
    });

    testWidgets('choosing a UPI app is reported by its name', (tester) async {
      final Harness h = await launch(
        tester,
        coldStartLink: onboardingLink,
        gateway: FakeGateway(apps: const <UpiApp>[kPhonePe, kGooglePay]),
      );
      await signIn(tester);
      await openUpiSheet(tester);
      await tester.tap(find.text('Google Pay').last);
      await tester.pumpAndSettle();

      expect(h.recorder.properties('UPI App Selected'), <String, Object?>{
        'upi_app': 'Google Pay',
      });
      // Choosing is not paying.
      expect(h.gateway.paidWith, isEmpty);
    });

    testWidgets('a cancelled payment is reported as cancelled',
        (tester) async {
      final Harness h = await launch(
        tester,
        coldStartLink: onboardingLink,
        gateway: FakeGateway(failure: const PaymentCanceled()),
      );
      await signIn(tester);
      await tapTryNow(tester);

      expect(h.recorder.events.last, 'Checkout Cancelled');
      expect(h.recorder.events, isNot(contains('Subscription Succeeded')));
    });

    testWidgets("a declined payment is reported with Cashfree's code",
        (tester) async {
      final Harness h = await launch(
        tester,
        coldStartLink: onboardingLink,
        gateway: FakeGateway(
          failure: const PaymentFailure(
            PaymentError.declined,
            code: 'payment_failed',
          ),
        ),
      );
      await signIn(tester);
      await tapTryNow(tester);

      expect(h.recorder.properties('Checkout Failed'), <String, Object?>{
        'plan_id': 'monthly',
        'reason': 'payment_failed',
      });
    });

    testWidgets('being let in as already subscribed is not a purchase',
        (tester) async {
      final Harness h = await launch(
        tester,
        coldStartLink: onboardingLink,
        gateway: FakeGateway(
          failure: const BackendFailure(BackendError.alreadySubscribed),
        ),
      );
      await signIn(tester);
      await tapTryNow(tester);

      expect(h.recorder.events.last, 'House Home Viewed');
      expect(h.recorder.events, isNot(contains('Subscription Succeeded')));
      expect(h.recorder.otherMethods, isNot(contains('metaStartTrial')));
    });

    // Log out is on the Profile screen, behind the home's settings button.
    testWidgets('logging out is tracked, then the identity is reset',
        (tester) async {
      final Harness h = await launch(tester);
      await sendCode(tester, kReviewPhone);
      await enterCode(tester, rightCode);
      await tester.tap(find.bySemanticsIdentifier('house_settings_button'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(OutlinedButton, 'Log out'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Log out'));
      await tester.pumpAndSettle();

      expect(h.recorder.events, containsAllInOrder(<String>[
        'Signed Out',
        'Phone Entry Viewed',
      ]));
      expect(h.recorder.otherMethods.last, 'reset');
    });
  });
}
