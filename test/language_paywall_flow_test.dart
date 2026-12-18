import 'package:evos/l10n/app_localizations.dart';
import 'package:evos/models/my_plan.dart';
import 'package:evos/services/backend_failure.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/harness.dart';

// The language screen a fresh install opens on, and the paywall showing the
// one plan the server gives (2026-12-16).

const MyPlan _weekly = MyPlan.onDemand(
  period: PlanPeriod.week,
  trialAmount: 3,
  recurringAmount: 99,
);

Finder _tryNowButton() => find.descendant(
      of: find.bySemanticsIdentifier('paywall_try_now_button'),
      matching: find.byType(FilledButton),
    );

void main() {
  // Owner, 2026-12-17: "3 rupee can be more bigger and centerlized". The
  // offer (title and price) sits in the middle of the room between the top
  // of the screen and the pay button, and the price is the largest text.
  group('the offer on a phone-sized screen', () {
    setUp(() => SharedPreferences.setMockInitialValues(<String, Object>{}));

    testWidgets('is centred between the top and the pay button, with a '
        'large price', (tester) async {
      tester.view.physicalSize = const Size(720, 1600);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      await launch(tester);
      await signIn(tester);

      final Rect offer = tester.getRect(find.byKey(const ValueKey<String>('paywall_offer')));
      // No picture in the test backend and no brand header (6D): the offer
      // is centred in the whole page above the "Paying with" row.
      final Rect pay = tester.getRect(find.bySemanticsIdentifier('paywall_upi_selector'));
      final double above = offer.top - tester.getRect(find.byType(SafeArea).first).top;
      final double below = pay.top - offer.bottom;
      expect((above - below).abs(), lessThan(48), reason: 'above $above, below $below');
      expect(offer.center.dx, closeTo(180, 1));

      final Rect amount = tester.getRect(find.byKey(const ValueKey<String>('paywall_price_amount')));
      expect(amount.height, greaterThanOrEqualTo(80));
      expect(amount.center.dx, closeTo(180, 24));
    });
  });

  setUp(() => SharedPreferences.setMockInitialValues(<String, Object>{}));

  group('a fresh install', () {
    testWidgets('opens on the language screen, with all eight', (tester) async {
      await launch(tester, language: null);

      for (final String code in <String>[
        'hi', 'hinglish', 'en', 'mr', 'te', 'ta', 'kn', 'ml',
      ]) {
        expect(find.bySemanticsIdentifier('language_card_$code'),
            findsOneWidget, reason: code);
      }
      expect(find.bySemanticsIdentifier('send_code_button'), findsNothing);
    });

    testWidgets('goes on to the mobile number in the language picked',
        (tester) async {
      final Harness h = await launch(tester, language: null);

      await tester.tap(find.bySemanticsIdentifier('language_card_mr'));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsIdentifier('language_continue'));
      await tester.pumpAndSettle();

      final AppLocalizations marathi =
          lookupAppLocalizations(const Locale('mr'));
      expect(find.text(marathi.sendCode), findsOneWidget);
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('app_language_v1'), 'mr');
      expect(h.recorder.properties('Language Selected'), <String, Object?>{
        'language': 'mr',
        'from': 'onboarding',
      });
    });

    testWidgets('is not asked again after a log-out', (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'app_language_v1': 'te',
      });
      await launch(tester, language: null);

      expect(find.bySemanticsIdentifier('language_continue'), findsNothing);
      expect(
        find.text(lookupAppLocalizations(const Locale('te')).sendCode),
        findsOneWidget,
      );
    });
  });

  group('the paywall', () {
    testWidgets('shows today\'s monthly plan for a legacy account, and says '
        'nothing of it at checkout', (tester) async {
      final Harness h = await launch(tester);
      await signIn(tester);

      expect(find.textContaining('/month by UPI AutoPay'), findsOneWidget);
      await tapTryNow(tester);

      expect(h.gateway.shownPlans, <PlanShown?>[null]);
      expect(h.recorder.properties('Checkout Started')['plan_period'], 'month');
    });

    testWidgets('shows the weekly plan the server gives, and says so at '
        'checkout', (tester) async {
      final Harness h = await launch(
        tester,
        installSource: 'meta',
        setup: (FakeBackend b) => b.myPlan = _weekly,
      );
      await signIn(tester);

      expect(
        find.text('then ₹99/week by UPI AutoPay · Cancel anytime'),
        findsOneWidget,
      );
      expect(find.text('Pay Now ₹3'), findsOneWidget);
      expect(find.textContaining('/month'), findsNothing);
      expect(find.bySemanticsLabel('₹3 today, then ₹99 a week'),
          findsOneWidget);
      expect(h.backend.myPlanSources, contains('meta'));

      await tapTryNow(tester);
      expect(h.gateway.shownPlans.single!.toJson(), <String, Object>{
        'shown_period': 'week',
        'shown_amount': 99,
        'language': 'en',
      });
      expect(h.recorder.properties('Checkout Started')['plan_period'], 'week');
    });

    testWidgets('falls back to today\'s display when the server cannot say',
        (tester) async {
      final Harness h = await launch(
        tester,
        setup: (FakeBackend b) => b.myPlanError = StateError('offline'),
      );
      await signIn(tester);

      expect(find.textContaining('/month by UPI AutoPay'), findsOneWidget);
      // Asked twice (one retry) before settling for today's display.
      expect(h.backend.myPlanSources, hasLength(2));
      await tapTryNow(tester);
      expect(h.gateway.shownPlans, <PlanShown?>[null]);
    });

    testWidgets('asks once more when the first answer fails', (tester) async {
      final Harness h = await launch(
        tester,
        setup: (FakeBackend b) => b
          ..myPlan = _weekly
          ..myPlanFailures = 1,
      );
      await signIn(tester);

      expect(h.backend.myPlanSources, hasLength(2));
      expect(find.textContaining('₹99/week'), findsOneWidget);
      await tapTryNow(tester);
      expect(h.gateway.shownPlans.single!.period, PlanPeriod.week);
    });

    testWidgets('shows no price and cannot be paid while the plan is asked',
        (tester) async {
      final Harness h = await launch(
        tester,
        setup: (FakeBackend b) => b
          ..myPlan = _weekly
          ..myPlanDelay = const Duration(seconds: 2),
      );
      await sendCode(tester);
      await tester.enterText(find.byType(TextField), rightCode);
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.bySemanticsIdentifier('paywall_try_now_button'),
          findsOneWidget);
      expect(tester.widget<FilledButton>(_tryNowButton()).onPressed, isNull);
      expect(find.textContaining('UPI AutoPay'), findsNothing);
      // No price on the button either, until the plan is known.
      expect(find.textContaining('Pay Now'), findsNothing);

      await tester.pumpAndSettle(const Duration(seconds: 3));
      expect(tester.widget<FilledButton>(_tryNowButton()).onPressed, isNotNull);
      expect(find.textContaining('/week'), findsOneWidget);
      expect(find.text('Pay Now ₹3'), findsOneWidget);
      expect(h.gateway.shownPlans, isEmpty);
    });

    testWidgets('a plan that changed since it was shown is asked for again '
        'and never paid by a retry', (tester) async {
      final Harness h = await launch(
        tester,
        setup: (FakeBackend b) => b.myPlan = _weekly,
        gateway: FakeGateway(
          // As SupabaseEvosBackend raises a 409 `plan_changed`.
          failure: const BackendFailure(
            BackendError.planChanged,
            code: 'plan_changed',
          ),
        ),
      );
      await signIn(tester);
      // The server's answer moves before the user pays.
      h.backend.myPlan = const MyPlan.onDemand(
        period: PlanPeriod.week,
        trialAmount: 3,
        recurringAmount: 149,
      );

      h.backend.myPlanDelay = const Duration(seconds: 2);

      await tester.tap(find.bySemanticsIdentifier('paywall_try_now_button'));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 300));

      // While the plan is asked again, the refused price is gone and
      // nothing can be paid.
      expect(
        find.text('The price has changed. Please check it and try again.'),
        findsOneWidget,
      );
      expect(find.textContaining('₹99'), findsNothing);
      expect(tester.widget<FilledButton>(_tryNowButton()).onPressed, isNull);

      await tester.pumpAndSettle(const Duration(seconds: 3));
      expect(
        find.text('The price has changed. Please check it and try again.'),
        findsOneWidget,
      );
      expect(tester.widget<FilledButton>(_tryNowButton()).onPressed, isNotNull);
      expect(h.backend.myPlanSources, hasLength(2));
      expect(find.textContaining('₹149/week'), findsOneWidget);
      expect(h.gateway.shownPlans, hasLength(1));
      expect(h.recorder.properties('Checkout Failed')['reason'],
          'plan_changed');
    });

    // Seen on a 360 dp phone (2026-12-16): Telugu, Tamil and Malayalam cut
    // the button's words with "…".
    for (final String code in <String>['te', 'ta', 'ml', 'kn']) {
      testWidgets('shows the whole Pay Now text on a narrow phone in $code',
          (tester) async {
        tester.view.physicalSize = const Size(720, 1600);
        tester.view.devicePixelRatio = 2;
        addTearDown(tester.view.reset);
        await launch(tester, language: code);
        await signIn(tester);

        final Finder words = find.descendant(
          of: _tryNowButton(),
          matching: find.byType(RichText),
        );
        final RenderParagraph label = tester.renderObject<RenderParagraph>(words);
        expect(label.didExceedMaxLines, isFalse);
        final Rect button = tester.getRect(_tryNowButton());
        final Rect text = tester.getRect(words);
        expect(text.left, greaterThanOrEqualTo(button.left));
        expect(text.right, lessThanOrEqualTo(button.right));
      });
    }

    testWidgets('uses the backend\'s words for the language', (tester) async {
      final Harness h = await launch(
        tester,
        language: 'hi',
        setup: (FakeBackend b) => b.config = <String, String>{
          'paywall_cta_text': 'Try Now',
          'paywall_cta_text_hi': 'आज ही शुरू करें',
        },
      );
      await signIn(tester);

      expect(find.text('आज ही शुरू करें'), findsOneWidget);
      expect(h.recorder.properties('Paywall Viewed'), <String, Object?>{
        'language': 'hi',
      });
    });
  });
}
