import 'dart:convert';
import 'dart:io';

import 'package:evos/house/house_strings.dart';
import 'package:evos/l10n/app_localizations.dart';
import 'package:evos/models/app_language.dart';
import 'package:evos/models/my_plan.dart';
import 'package:evos/models/remote_config.dart';
import 'package:evos/services/evos_backend.dart';
import 'package:evos/services/onboarding_store.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase/supabase.dart' show FunctionException;

// The app's language (2026-12-16) and the one plan the paywall shows: the
// pure parts, without a screen.

/// Every ARB file, by file name, as key -> value (metadata left out).
Map<String, Map<String, Object?>> _arbs() {
  final Map<String, Map<String, Object?>> out = <String, Map<String, Object?>>{};
  for (final FileSystemEntity file in Directory('lib/l10n').listSync()) {
    if (!file.path.endsWith('.arb')) continue;
    final Map<String, Object?> json =
        (jsonDecode(File(file.path).readAsStringSync()) as Map<String, Object?>)
          ..removeWhere((String key, Object? _) => key.startsWith('@'));
    out[file.uri.pathSegments.last] = json;
  }
  return out;
}

Set<String> _placeholders(String text) => RegExp(r'\{(\w+)\}')
    .allMatches(text)
    .map((RegExpMatch m) => m.group(1)!)
    .toSet();

void main() {
  group('AppLanguage', () {
    test('has the eight codes the backend rows are named after', () {
      expect(
        AppLanguage.values.map((AppLanguage l) => l.code),
        <String>['hi', 'hinglish', 'en', 'mr', 'te', 'ta', 'kn', 'ml'],
      );
    });

    test('Hinglish is Hindi in Latin letters; the rest are their own code', () {
      expect(AppLanguage.hinglish.locale.languageCode, 'hi');
      expect(AppLanguage.hinglish.locale.scriptCode, 'Latn');
      expect(AppLanguage.marathi.locale, const Locale('mr'));
    });

    test('every language has its words and its card picture', () {
      for (final AppLanguage language in AppLanguage.values) {
        expect(lookupAppLocalizations(language.locale), isNotNull);
        expect(File(language.cardImage).existsSync(), isTrue,
            reason: language.cardImage);
      }
    });

    test('an unknown or missing code is no language', () {
      expect(AppLanguage.fromCode('fr'), isNull);
      expect(AppLanguage.fromCode(null), isNull);
      expect(AppLanguage.fromCode('ta'), AppLanguage.tamil);
    });
  });

  group('the language a device starts in', () {
    test('a fresh install is asked, and shows Hindi until it answers', () {
      final LanguageSetting s =
          startingLanguage(saved: null, signedInBefore: false);
      expect(s.chosen, isFalse);
      expect(s.language, AppLanguage.hindi);
    });

    test('a saved choice is kept and not asked again', () {
      final LanguageSetting s =
          startingLanguage(saved: 'kn', signedInBefore: false);
      expect(s.chosen, isTrue);
      expect(s.language, AppLanguage.kannada);
    });

    test('someone signed in by an older version is not asked', () {
      final LanguageSetting s =
          startingLanguage(saved: null, signedInBefore: true);
      expect(s.chosen, isTrue);
      expect(s.language, AppLanguage.hindi);
    });

    test('a code this version does not know is asked again', () {
      expect(
        startingLanguage(saved: 'xx', signedInBefore: false).chosen,
        isFalse,
      );
    });
  });

  group('the translations', () {
    final Map<String, Map<String, Object?>> arbs = _arbs();
    final Map<String, Object?> english = arbs['app_en.arb']!;

    test('there are eight files', () {
      expect(arbs.keys, hasLength(8));
    });

    test('every file has every key, with the same placeholders', () {
      for (final MapEntry<String, Map<String, Object?>> arb in arbs.entries) {
        expect(arb.value.keys.toSet(), english.keys.toSet(), reason: arb.key);
        for (final String key in english.keys) {
          expect(
            _placeholders(arb.value[key]! as String),
            _placeholders(english[key]! as String),
            reason: '${arb.key} $key',
          );
        }
      }
    });

    test('the AutoPay lines keep the price and UPI AutoPay in every '
        'language, and the pay button the trial price', () {
      for (final MapEntry<String, Map<String, Object?>> arb in arbs.entries) {
        for (final String key in <String>['autoPayMonth', 'autoPayWeek']) {
          final String text = arb.value[key]! as String;
          expect(text, contains('{recurring}'), reason: '${arb.key} $key');
          expect(text, contains('UPI AutoPay'), reason: '${arb.key} $key');
        }
        expect(arb.value['paywallPayNow'], contains('{trial}'),
            reason: arb.key);
        expect(arb.value['paywallUnlock'], contains('{app}'), reason: arb.key);
      }
    });

    test('the month and week lines differ in every language', () {
      for (final MapEntry<String, Map<String, Object?>> arb in arbs.entries) {
        expect(arb.value['autoPayMonth'], isNot(arb.value['autoPayWeek']),
            reason: arb.key);
      }
    });

    test('English matches the app\'s own fallback sentences', () {
      final AppLocalizations l = lookupAppLocalizations(const Locale('en'));
      expect(l.autoPayMonth('{recurring}'), RemoteConfig.defaultAutoPayText);
      expect(l.autoPayWeek('{recurring}'),
          RemoteConfig.defaultAutoPayTextWeekly);
      expect(l.paywallPayNow('{trial}'), const RemoteConfig().ctaText);
      expect(l.paywallUnlock('{app}'), const RemoteConfig().paywallTitlePrefix);
    });

    test('the concept and estimate notes are in every language', () {
      for (final AppLanguage language in AppLanguage.values) {
        final HouseStrings s =
            HouseStrings.of(lookupAppLocalizations(language.locale));
        expect(s.conceptNote, isNotEmpty, reason: language.code);
        expect(s.estimateNote, isNotEmpty, reason: language.code);
        expect(s.rooms['kitchen'], isNotEmpty, reason: language.code);
      }
    });
  });

  group('per-language backend rows', () {
    test('a row for the language replaces the plain one', () {
      final RemoteConfig c = RemoteConfig.fromRows(<String, String>{
        'paywall_cta_text': 'Try Now',
        'paywall_cta_text_mr': 'आता वापरा',
      }, language: 'mr');
      expect(c.ctaText, 'आता वापरा');
    });

    test('a blank row for the language falls through to the plain one', () {
      final RemoteConfig c = RemoteConfig.fromRows(<String, String>{
        'paywall_cta_text': 'Try Now',
        'paywall_cta_text_mr': '  ',
      }, language: 'mr');
      expect(c.ctaText, 'Try Now');
    });

    test('with neither, the app\'s own words in that language', () {
      final AppLocalizations l = lookupAppLocalizations(const Locale('te'));
      final RemoteConfig c = RemoteConfig.fromRows(
        const <String, String>{},
        language: 'te',
        defaults: RemoteConfig.localized(l),
      );
      expect(c.ctaText, l.paywallPayNow('{trial}'));
      expect(c.paywallTitlePrefix, l.paywallUnlock('Ghar AI'));
    });

    test('another language\'s row is never used', () {
      final RemoteConfig c = RemoteConfig.fromRows(<String, String>{
        'paywall_cta_text': 'Try Now',
        'paywall_cta_text_ta': 'முயற்சி',
      }, language: 'hi');
      expect(c.ctaText, 'Try Now');
    });

    test('only paywall rows and the slide titles are per language', () {
      final Map<String, String> rows = RemoteConfig.localizeRows(
        <String, String>{
          'app_name': 'Ghar AI',
          'app_name_hi': 'घर AI',
          'login_slide_titles_hi': 'एक|दो',
        },
        'hi',
      );
      expect(rows['app_name'], 'Ghar AI');
      expect(rows['login_slide_titles'], 'एक|दो');
    });
  });

  group('the AutoPay sentence for the plan shown', () {
    const PaywallPlan weekly = PaywallPlan(
      period: PlanPeriod.week,
      trialAmount: 3,
      recurringAmount: 99,
      onDemand: true,
    );
    const PaywallPlan monthly = PaywallPlan(
      period: PlanPeriod.month,
      trialAmount: 3,
      recurringAmount: 299,
      onDemand: true,
    );

    test('weekly says every week, with the server\'s price', () {
      final RemoteConfig c = RemoteConfig.fromRows(const <String, String>{});
      expect(
        c.autoPayStatementFor(weekly),
        'then ₹99/week by UPI AutoPay · Cancel anytime',
      );
    });

    test('weekly never borrows the monthly wording', () {
      final RemoteConfig c = RemoteConfig.fromRows(<String, String>{
        'paywall_autopay_text': '{trial} now, {recurring} monthly.',
      });
      expect(c.autoPayStatementFor(weekly), contains('/week'));
    });

    test('weekly uses its own row, in the language', () {
      final RemoteConfig c = RemoteConfig.fromRows(<String, String>{
        'paywall_autopay_text_week': '{trial}, then {recurring} a week.',
        'paywall_autopay_text_week_hi': '{trial}, फिर {recurring} हर हफ़्ते।',
      }, language: 'hi');
      expect(c.autoPayStatementFor(weekly), '₹3, फिर ₹99 हर हफ़्ते।');
    });

    test('monthly uses its own row, else the plain one', () {
      final RemoteConfig plain = RemoteConfig.fromRows(<String, String>{
        'paywall_autopay_text': '{trial} now, {recurring} monthly.',
      });
      expect(plain.autoPayStatementFor(monthly), '₹3 now, ₹299 monthly.');
      final RemoteConfig own = RemoteConfig.fromRows(<String, String>{
        'paywall_autopay_text': '{trial} now, {recurring} monthly.',
        'paywall_autopay_text_month': '{recurring} a month after {trial}.',
      });
      expect(own.autoPayStatementFor(monthly), '₹299 a month after ₹3.');
    });

    test('a legacy plan reads exactly as before', () {
      final RemoteConfig c = RemoteConfig.fromRows(<String, String>{
        'cashfree_trial_amount': '3',
        'cashfree_recurring_amount': '299',
        'paywall_autopay_text_month': 'never used for legacy',
      });
      final PaywallPlan legacy = PaywallPlan.of(c, const MyPlan.legacy());
      expect(c.autoPayStatementFor(legacy), c.autoPayStatement);
    });
  });

  group('MyPlan.fromJson', () {
    test('a complete on-demand answer', () {
      final MyPlan p = MyPlan.fromJson(<String, Object?>{
        'scheme': 'on_demand',
        'period': 'week',
        'trial_amount': 3,
        'recurring_amount': '99',
      });
      expect(p.isOnDemand, isTrue);
      expect(p.period, PlanPeriod.week);
      expect(p.trialAmount, 3);
      expect(p.recurringAmount, 99);
    });

    test('legacy, and anything incomplete or odd, is legacy', () {
      for (final Object? json in <Object?>[
        null,
        'on_demand',
        <String, Object?>{'scheme': 'legacy', 'period': 'week'},
        <String, Object?>{'scheme': 'on_demand', 'period': 'day',
            'trial_amount': 3, 'recurring_amount': 99},
        <String, Object?>{'scheme': 'on_demand', 'period': 'week',
            'trial_amount': 0, 'recurring_amount': 99},
        <String, Object?>{'scheme': 'on_demand', 'period': 'month',
            'trial_amount': 3},
        <String, Object?>{'scheme': 'on_demand', 'period': 'month',
            'trial_amount': 3, 'recurring_amount': 'lots'},
      ]) {
        expect(MyPlan.fromJson(json).isOnDemand, isFalse, reason: '$json');
      }
    });
  });

  group('what the checkout says was shown', () {
    test('a legacy display says nothing', () {
      final RemoteConfig c = RemoteConfig.fromRows(const <String, String>{});
      expect(PaywallPlan.of(c, const MyPlan.legacy()).shown('hi'), isNull);
    });

    test('an on-demand display says the period, the amount and the language',
        () {
      final RemoteConfig c = RemoteConfig.fromRows(const <String, String>{});
      final PaywallPlan plan = PaywallPlan.of(
        c,
        const MyPlan.onDemand(
          period: PlanPeriod.week,
          trialAmount: 3,
          recurringAmount: 99,
        ),
      );
      expect(plan.shown('kn')!.toJson(), <String, Object>{
        'shown_period': 'week',
        'shown_amount': 99,
        'language': 'kn',
      });
    });

    test('a price in paise is sent as it is', () {
      const PlanShown shown =
          PlanShown(period: PlanPeriod.month, amount: 49.5, language: 'en');
      expect(shown.toJson()['shown_amount'], 49.5);
    });
  });

  test('test mode always shows today\'s monthly plan', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final OnboardingStore store = await OnboardingStore.open();
    final MyPlan plan =
        await UnconfiguredEvosBackend(store).fetchMyPlan('meta');
    expect(plan.isOnDemand, isFalse);
  });

  group('a 409 from the checkout', () {
    test('is plan_changed only when the server says so', () {
      final BackendFailure changed = SupabaseEvosBackend.failureFor(
        const FunctionException(
          status: 409,
          details: <String, Object>{'error': 'plan_changed'},
        ),
      );
      expect(changed.kind, BackendError.planChanged);
      expect(changed.code, 'plan_changed');
    });

    test('is otherwise an existing subscription, as before', () {
      expect(
        SupabaseEvosBackend.failureFor(
          const FunctionException(
            status: 409,
            details: <String, Object>{'error': 'already_subscribed'},
          ),
        ).kind,
        BackendError.alreadySubscribed,
      );
    });
  });
}
