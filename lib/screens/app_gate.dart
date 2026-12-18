import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../house/house_home_screen.dart';
import '../models/app_language.dart';
import '../models/onboarding.dart';
import '../providers.dart';
import '../widgets/brand.dart';
import 'onboarding/language_screen.dart';
import 'onboarding/otp_screen.dart';
import 'onboarding/paywall_screen.dart';
import 'onboarding/phone_screen.dart';

/// The root of the app: language (a fresh install only), mobile number,
/// code, paywall for those who are asked to pay, then the house-plan home,
/// which everyone who is signed in gets (owner's decision, 2026-12-14).
///
/// The stages are swapped here rather than pushed as routes, so the stage and
/// the screen can never disagree.
class AppGate extends ConsumerWidget {
  const AppGate({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen<OnboardingStage>(
      onboardingControllerProvider.select((OnboardingState s) => s.stage),
      (OnboardingStage? previous, OnboardingStage next) {
        // A stage can change under an open sheet. Swapping the root does not
        // remove routes pushed above it, so they have to be popped or they
        // would keep covering the new screen.
        if (previous != next) {
          Navigator.of(context).popUntil((Route<dynamic> r) => r.isFirst);
        }
      },
    );

    final OnboardingStage stage = ref.watch(
      onboardingControllerProvider.select((OnboardingState s) => s.stage),
    );

    // Two stages, one screen. `web` is a subscriber and `notes` someone never
    // asked to pay (the review number, a direct Play Store install): the names
    // are from when they led to a web page and a notes screen, and are kept
    // because signed-in phones have them saved. The home keeps the app's own
    // theme from the root MaterialApp; it is not a backend-branded screen.
    if (stage == OnboardingStage.web || stage == OnboardingStage.notes) {
      return const HouseHomeScreen();
    }

    // Asked once, before the mobile number. Not a stage: it is the device's,
    // kept through sign-outs, and a phone signed in by an older version
    // counts as having chosen (see startingLanguage).
    final bool languageChosen = ref.watch(
      languageSettingProvider.select((LanguageSetting s) => s.chosen),
    );

    // The backend's name and colour apply to the sign-in and the paywall.
    return BrandShell(
      child: switch (stage) {
        OnboardingStage.signIn when !languageChosen => const LanguageScreen(),
        OnboardingStage.signIn => const _SignIn(),
        OnboardingStage.paywall => const PaywallScreen(),
        OnboardingStage.web || OnboardingStage.notes => const HouseHomeScreen(),
      },
    );
  }
}

/// The mobile-number screen until a code has been sent, then the code screen.
class _SignIn extends ConsumerWidget {
  const _SignIn();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bool codeSent = ref.watch(
      phoneAuthControllerProvider.select((PhoneAuthState s) => s.phone != null),
    );
    return codeSent ? const OtpScreen() : const PhoneScreen();
  }
}
