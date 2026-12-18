import 'dart:typed_data';

import 'package:evos/house/house_models.dart';
import 'package:evos/l10n/app_localizations.dart';
import 'package:evos/house/house_result_screen.dart';
import 'package:evos/models/onboarding.dart';
import 'package:evos/services/evos_backend.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/harness.dart';

// The house-plan home, from a signed-in start, against the fake backend (the
// sample plans a test-mode build uses). The words are Hindi by default.

/// The app's own words in Hindi, the language these tests run in.
final AppLocalizations _hindi = lookupAppLocalizations(const Locale('hi'));

const String _makePlan = 'घर का नक्शा बनाएं';
const String _getCost = 'बनाने का खर्चा जानें';

/// A device already signed in and on the home screen: the review
/// account, so no subscription is looked up. The language is Hindi unless
/// [language] is given; [legacyLanguage] is the key versions before
/// 2026-12-16 saved the house screens' language under.
void _signedIn({String language = 'hi', String? legacyLanguage}) {
  SharedPreferences.setMockInitialValues(<String, Object>{
    'onboarding_v1': const OnboardingState(
      stage: OnboardingStage.notes,
      reviewAccount: true,
    ).encode(),
    'evos_session_v1': 'fake-session',
    if (legacyLanguage == null) 'app_language_v1': language,
    'house_language_v1': ?legacyLanguage,
  });
}

Future<void> _fill(
  WidgetTester tester, {
  String pincode = '560058',
  String width = '30',
  String length = '40',
}) async {
  Future<void> type(String identifier, String text) =>
      tester.enterText(find.bySemanticsIdentifier(identifier), text);
  await type('house_pincode_field', pincode);
  await type('house_width_field', width);
  await type('house_length_field', length);
  await tester.pump();
}

/// From Auto, the stepper's + goes 1, 2, 3...
Future<void> _bedrooms(WidgetTester tester, int n) async {
  for (int i = 0; i < n; i++) {
    await _tap(tester, find.bySemanticsIdentifier('house_choice_bedrooms_more'));
  }
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// The app bar's back arrow. `pageBack` finds it by its English tooltip,
/// which the Hindi screens do not have.
Future<void> _back(WidgetTester tester) async {
  await tester.tap(find.byType(BackButton));
  await tester.pumpAndSettle();
}

final Finder _drawing = find.bySemanticsIdentifier('house_naksha_drawing');

void main() {
  setUp(_signedIn);

  group('the form', () {
    // Seen on a 360 dp phone (2026-12-16): Malayalam's "Standard" broke in
    // the middle of the word inside its segment.
    testWidgets('keeps each build-quality choice on one line in Malayalam',
        (tester) async {
      tester.view.physicalSize = const Size(720, 1600);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      _signedIn(language: 'ml');
      await launch(tester, language: 'ml');
      // Build quality is under "More options".
      await _tap(tester, find.bySemanticsIdentifier('house_more_options'));

      final AppLocalizations ml = lookupAppLocalizations(const Locale('ml'));
      for (final String choice in <String>[
        ml.houseQualityBasic,
        ml.houseQualityStandard,
        ml.houseQualityPremium,
      ]) {
        final RenderParagraph text = tester.renderObject<RenderParagraph>(
          find.descendant(
            of: find.byKey(const ValueKey<String>('house_quality')),
            matching: find.text(choice),
          ),
        );
        expect(text.maxLines, 1, reason: choice);
        expect(text.didExceedMaxLines, isFalse, reason: choice);
      }
    });

    testWidgets('is the home screen, with the day\'s plans shown',
        (tester) async {
      await launch(tester);

      expect(find.bySemanticsIdentifier('house_home'), findsOneWidget);
      expect(find.text('घर का नक्शा'), findsOneWidget);
      expect(find.text('आज 3 नक्शे बाकी'), findsOneWidget);
    });

    testWidgets('says what is wrong before anything is asked of the server',
        (tester) async {
      final Harness h = await launch(tester);

      await _fill(tester, pincode: '5600', width: '5', length: '40');
      await _tap(tester, find.text(_makePlan));

      expect(find.text('6 अंकों का सही पिनकोड लिखें'), findsOneWidget);
      expect(find.text('10 से 200 के बीच पूरा नंबर लिखें'), findsOneWidget);
      expect(h.backend.nakshaForms, isEmpty);
      expect(_drawing, findsNothing);
    });

    testWidgets('makes a plan: the drawing is shown and a plan is used up',
        (tester) async {
      final Harness h = await launch(tester);

      await _fill(tester);
      await _tap(tester, find.text('G+1'));
      // Build quality is under "More options".
      await _tap(tester, find.bySemanticsIdentifier('house_more_options'));
      await _tap(tester, find.text('प्रीमियम'));
      await _tap(tester, find.text(_makePlan));

      expect(_drawing, findsOneWidget);
      final HouseForm sent = h.backend.nakshaForms.single;
      expect(sent.pincode, '560058');
      expect(sent.widthFt, 30);
      expect(sent.lengthFt, 40);
      expect(sent.upperFloors, 1);
      expect(sent.quality, HouseQuality.premium);
      expect(sent.scope, HouseScope.full);
      // Two floors: each can be looked at.
      expect(find.text('ग्राउंड फ़्लोर'), findsOneWidget);
      expect(find.text('पहली मंज़िल'), findsOneWidget);
      // Never without saying what the drawing is.
      expect(find.textContaining('शुरुआती नक्शा'), findsOneWidget);

      await _back(tester);
      await tester.pumpAndSettle();
      expect(find.text('आज 2 नक्शे बाकी'), findsOneWidget);
    });

    // "1 plans left today" (owner, 2026-12-17): one plan left reads as one.
    testWidgets('says one plan, not one plans, when one is left',
        (tester) async {
      await launch(tester);
      for (int i = 0; i < 2; i++) {
        await _fill(tester);
        await _tap(tester, find.text(_makePlan));
        await _back(tester);
        await tester.pumpAndSettle();
      }
      expect(find.text('आज 1 नक्शा बाकी'), findsOneWidget);
      expect(_hindi.housePlansLeft(1), 'आज 1 नक्शा बाकी');
      final AppLocalizations en = lookupAppLocalizations(const Locale('en'));
      expect(en.housePlansLeft(1), '1 plan left today');
      expect(en.housePlansLeft(2), '2 plans left today');
    });

    testWidgets('shows the steps while the plan is being made',
        (tester) async {
      await launch(tester);
      await _fill(tester);
      await tester.ensureVisible(find.text(_makePlan));
      await tester.pumpAndSettle();
      await tester.tap(find.text(_makePlan));
      // The route is up, the server has not answered yet.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 20));

      expect(find.text('आपके घर का नक्शा बन रहा है…'), findsOneWidget);
      expect(find.text('कमरे चुने जा रहे हैं'), findsOneWidget);

      await tester.pumpAndSettle();
      expect(_drawing, findsOneWidget);
    });

    testWidgets('works out a cost alone, without using a plan',
        (tester) async {
      final Harness h = await launch(tester);

      await _fill(tester, width: '20', length: '60');
      await _tap(tester, find.text(_getCost));

      // 1200 sq ft at the sample standard rate.
      expect(find.text('₹22.8 लाख'), findsOneWidget);
      expect(find.text('1,200 वर्ग फ़ुट'), findsOneWidget);
      // Never without saying what the figure is.
      expect(find.textContaining('सिर्फ़ अंदाज़ा है'), findsOneWidget);
      expect(h.backend.kharchaCalls, 1);
      expect(h.backend.nakshaForms, isEmpty);

      await _back(tester);
      await tester.pumpAndSettle();
      expect(find.text('आज 3 नक्शे बाकी'), findsOneWidget);
    });

    testWidgets('at the day\'s limit it says so and stays where it was',
        (tester) async {
      final Harness h = await launch(tester);
      h.backend.houseFailure = const HouseFailure(
        HouseError.dailyLimit,
        quota: HouseQuota(limit: 3, used: 3, remaining: 0),
      );

      await _fill(tester);
      await _tap(tester, find.text(_makePlan));

      expect(find.text('आज की सीमा पूरी हो गई। कल फिर बनाएं।'), findsOneWidget);
      expect(_drawing, findsNothing);
      expect(find.text('आज की सीमा पूरी'), findsOneWidget);
      // What was typed is still there.
      expect(find.text('560058'), findsOneWidget);
    });

    testWidgets('with no connection it says so, and nothing is lost',
        (tester) async {
      final Harness h = await launch(tester);
      h.backend.houseFailure = const BackendFailure(BackendError.network);

      await _fill(tester);
      await _tap(tester, find.text(_makePlan));

      expect(find.textContaining('इंटरनेट नहीं मिल रहा'), findsOneWidget);
      expect(find.text('560058'), findsOneWidget);
    });

    testWidgets('a sign-in the server has ended goes back to the mobile number',
        (tester) async {
      final Harness h = await launch(tester);
      h.backend.houseFailure = const BackendFailure(BackendError.signedOut);

      await _fill(tester);
      await _tap(tester, find.text(_makePlan));

      expect(find.bySemanticsIdentifier('house_home'), findsNothing);
      expect(find.text(_hindi.phoneWelcome('Ghar AI')), findsOneWidget);
    });

    testWidgets('a subscription that ended while the app was open goes to the '
        'paywall', (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'onboarding_v1':
            const OnboardingState(stage: OnboardingStage.web).encode(),
        'evos_session_v1': 'fake-session',
        'app_language_v1': 'hi',
      });
      final Harness h =
          await launch(tester, setup: (FakeBackend b) => b.subscribed = true);
      h.backend
        ..subscribed = false
        ..houseFailure = const HouseFailure(HouseError.subscriptionRequired);

      await _fill(tester);
      await _tap(tester, find.text(_makePlan));

      expect(find.bySemanticsIdentifier('house_home'), findsNothing);
      expect(payNowButton, findsOneWidget);
    });

    testWidgets('the choices go with the plan', (tester) async {
      final Harness h = await launch(tester);

      await _fill(tester);
      await _bedrooms(tester, 3);
      await _tap(tester, find.bySemanticsIdentifier('house_choice_parking_car1'));
      await _tap(tester, find.text(_makePlan));

      final PlanChoices sent = h.backend.nakshaChoices.single;
      expect(sent.bedrooms, 3);
      expect(sent.parking, 'car1');
      expect(_drawing, findsOneWidget);
    });
  });

  group('a plot', () {
    Future<Harness> withPlan(
      WidgetTester tester, {
      List<Override> overrides = const <Override>[],
    }) async {
      final Harness h = await launch(tester, overrides: overrides);
      await _fill(tester);
      await _tap(tester, find.text(_makePlan));
      return h;
    }

    testWidgets('gets its cost added, and the cost is then one tap away',
        (tester) async {
      final Harness h = await withPlan(tester);

      await _tap(tester, find.text('इसे बनाने का खर्चा जानें'));

      expect(find.text('अंदाज़न खर्चा'), findsOneWidget);
      expect(h.backend.kharchaCalls, 1);

      await _tap(tester, find.text('नक्शा'));
      expect(_drawing, findsOneWidget);
      // Already worked out: looked at, not asked for again.
      await _tap(tester, find.text('खर्चा देखें'));
      expect(find.text('अंदाज़न खर्चा'), findsOneWidget);
      expect(h.backend.kharchaCalls, 1);
    });

    testWidgets('another design asks for the next design of the same choices',
        (tester) async {
      final Harness h = await withPlan(tester);

      await _tap(tester, find.bySemanticsIdentifier('house_change_button'));

      expect(h.backend.changesAsked, <PlanChoices?>[null]);
      expect(_drawing, findsOneWidget);
      expect(h.backend.houses.quota.used, 2);
      expect(find.text(_hindi.houseDesignOf('2', '3')), findsOneWidget);
    });

    testWidgets('its choices can be changed, and a new plan is made from them',
        (tester) async {
      final Harness h = await withPlan(tester);

      await _tap(tester, find.bySemanticsIdentifier('house_change_choices_button'));
      expect(find.text(_hindi.houseChoicesSheetTitle), findsOneWidget);
      await _bedrooms(tester, 2);
      await _tap(tester, find.bySemanticsIdentifier('house_change_confirm'));

      expect(h.backend.changesAsked.single?.bedrooms, 2);
      expect(_drawing, findsOneWidget);
      expect(h.backend.houses.quota.used, 2);
    });

    testWidgets('a change that could not be made says so and keeps the plan',
        (tester) async {
      final Harness h = await withPlan(tester);
      h.backend.houseFailure = const HouseFailure(HouseError.changesFailed);

      await _tap(tester, find.bySemanticsIdentifier('house_change_button'));

      expect(find.textContaining(_hindi.houseErrorChangesFailed), findsOneWidget);
      expect(_drawing, findsOneWidget);
    });

    testWidgets('shares the plan as a picture', (tester) async {
      String? sharedText;
      Uint8List? sharedPng;
      await withPlan(
        tester,
        overrides: <Override>[
          houseShareProvider.overrideWithValue(
            ({required String text, HouseShareFile? file}) async {
              sharedText = text;
              sharedPng = file?.bytes;
            },
          ),
        ],
      );

      await tester.runAsync(() async {
        await tester.tap(find.bySemanticsIdentifier('house_share_button'));
        // Drawing the picture is real work, off the test's fake clock.
        for (int i = 0; i < 50 && sharedPng == null; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 20));
        }
      });
      await tester.pumpAndSettle();

      expect(sharedPng, isNotNull);
      // A PNG, by its first bytes.
      expect(sharedPng!.sublist(1, 4), <int>[0x50, 0x4E, 0x47]);
      expect(sharedText, contains('30 × 40 ft'));
      expect(sharedText, contains('Ghar AI'));
    });

    testWidgets('is kept in History, and opens from there', (tester) async {
      await withPlan(tester);
      await _back(tester);
      await tester.pumpAndSettle();

      await _tap(tester, find.text('हिस्ट्री'));

      expect(find.text('आपके बनाए नक्शे और खर्चे'), findsOneWidget);
      expect(find.text('560058'), findsWidgets);
      expect(find.textContaining('30 × 40 ft · G · स्टैंडर्ड'), findsOneWidget);

      await _tap(tester, find.text('नक्शा देखें'));
      expect(_drawing, findsOneWidget);
    });
  });

  group('History', () {
    testWidgets('with nothing made yet says so', (tester) async {
      await launch(tester);

      await _tap(tester, find.text('हिस्ट्री'));

      expect(find.text('अभी यहां कुछ नहीं है'), findsOneWidget);
    });

    testWidgets('that cannot be read offers another try', (tester) async {
      final Harness h = await launch(
        tester,
        setup: (FakeBackend b) => b.houseListError = BackendError.network,
      );
      await _tap(tester, find.text('हिस्ट्री'));
      expect(find.text('हिस्ट्री अभी नहीं खुल पाई'), findsOneWidget);

      h.backend.houseListError = null;
      await _tap(tester, find.text('दोबारा कोशिश करें'));

      expect(find.text('अभी यहां कुछ नहीं है'), findsOneWidget);
    });
  });

  group('one person\'s plots are theirs', () {
    // The plots and the day's allowance are kept in memory while the app is
    // open. Someone else signing in on the same phone must start clean.
    testWidgets('after a log-out, the next person does not see them',
        (tester) async {
      final Harness h = await launch(tester);
      await _fill(tester);
      await _tap(tester, find.text(_makePlan));
      await _back(tester);
      await tester.pumpAndSettle();
      expect(find.text('आज 2 नक्शे बाकी'), findsOneWidget);

      // Log out; the server now answers for someone with nothing made.
      await _tap(tester, find.bySemanticsIdentifier('house_settings_button'));
      await _tap(tester, find.widgetWithText(OutlinedButton, _hindi.logOut));
      await _tap(tester, find.widgetWithText(FilledButton, _hindi.logOut));
      h.backend.houses.forget();
      await sendCode(tester, '9931133385');
      await enterCode(tester);

      expect(find.text('आज 3 नक्शे बाकी'), findsOneWidget);
      await _tap(tester, find.text('हिस्ट्री'));
      expect(find.text('अभी यहां कुछ नहीं है'), findsOneWidget);
      expect(find.text('560058'), findsNothing);
    });

    testWidgets('a plan made while History could not be read does not hide '
        'the older ones', (tester) async {
      final Harness h = await launch(
        tester,
        setup: (FakeBackend b) {
          // One plot from before, and a list that cannot be read at first.
          b.houses.makeKharcha(
            form: const HouseForm(
              pincode: '110001',
              widthFt: 20,
              lengthFt: 60,
              upperFloors: 0,
              quality: HouseQuality.basic,
              scope: HouseScope.full,
            ),
          );
          b.houseListError = BackendError.network;
        },
      );
      h.backend.houseListError = null;

      await _fill(tester);
      await _tap(tester, find.text(_makePlan));
      await _back(tester);
      await tester.pumpAndSettle();
      await _tap(tester, find.text('हिस्ट्री'));

      expect(find.text('560058'), findsOneWidget);
      expect(find.text('110001'), findsOneWidget);
    });

    testWidgets('two quick taps make one plan, not two', (tester) async {
      final Harness h = await launch(tester);
      await _fill(tester);
      await tester.ensureVisible(find.text(_makePlan));
      await tester.pumpAndSettle();

      await tester.tap(find.text(_makePlan));
      await tester.tap(find.text(_makePlan), warnIfMissed: false);
      await tester.pumpAndSettle();

      expect(h.backend.nakshaForms, hasLength(1));
      expect(h.backend.houses.quota.used, 1);
    });
  });

  group('language', () {
    testWidgets('is changed in Settings, and kept', (tester) async {
      final Harness h = await launch(tester);

      await _tap(tester, find.bySemanticsIdentifier('house_settings_button'));
      await _tap(tester, find.bySemanticsIdentifier('profile_language'));
      await _tap(tester, find.bySemanticsIdentifier('language_card_en'));
      await _tap(tester, find.bySemanticsIdentifier('language_continue'));
      // Back on Settings, already in English.
      expect(find.text('Log out'), findsOneWidget);
      await _back(tester);
      await tester.pumpAndSettle();

      expect(find.text('House plan'), findsOneWidget);
      expect(find.text('Make the house plan'), findsOneWidget);
      expect(find.text('3 plans left today'), findsOneWidget);
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('app_language_v1'), 'en');
      expect(h.recorder.properties('Language Selected'), <String, Object?>{
        'language': 'en',
        'from': 'settings',
      });
    });

    testWidgets('chosen before is the one the app opens in', (tester) async {
      _signedIn(language: 'ta');
      await launch(tester);

      expect(find.text('வீட்டு வரைபடம் உருவாக்கு'), findsOneWidget);
    });

    testWidgets('chosen in an older version is kept', (tester) async {
      _signedIn(legacyLanguage: 'en');
      await launch(tester, language: null);

      expect(find.text('Make the house plan'), findsOneWidget);
      expect(find.bySemanticsIdentifier('language_continue'), findsNothing);
    });

    testWidgets('a signed-in user who never chose one gets Hindi, unasked',
        (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'onboarding_v1': const OnboardingState(
          stage: OnboardingStage.notes,
          reviewAccount: true,
        ).encode(),
        'evos_session_v1': 'fake-session',
      });
      await launch(tester, language: null);

      expect(find.text(_makePlan), findsOneWidget);
      expect(find.bySemanticsIdentifier('language_continue'), findsNothing);
    });
  });

  group('who gets the home', () {
    testWidgets('a paying subscriber gets the same screen', (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'onboarding_v1':
            const OnboardingState(stage: OnboardingStage.web).encode(),
        'evos_session_v1': 'fake-session',
        'app_language_v1': 'hi',
      });
      await launch(tester, setup: (FakeBackend b) => b.subscribed = true);

      expect(find.text(_makePlan), findsOneWidget);
      expect(find.text(_getCost), findsOneWidget);
    });
  });
}
