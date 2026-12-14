import 'dart:convert';

/// Where a user is in the app: sign in, pay if asked to, then the house-plan
/// home.
///
/// [signIn] covers both the mobile-number screen and the code screen; which of
/// the two is showing is not saved, because a code does not outlive a restart.
///
/// [web] and [notes] both show the home screen since 2026-12-14. They differ
/// in who is there: [web] is a subscriber, whose subscription is looked up
/// again at every start; [notes] is the review account
/// ([OnboardingState.reviewAccount]), the only one never asked to pay (owner's
/// decision, 2026-12-14). The two names are from when they led to a web page and a notes screen. **Do not rename
/// them:** signed-in phones have the name saved, and a name [decode] does not
/// know sends its owner back to sign-in.
enum OnboardingStage { signIn, paywall, web, notes }

class OnboardingState {
  const OnboardingState({
    this.stage = OnboardingStage.signIn,
    this.reviewAccount = false,
  });

  final OnboardingStage stage;

  /// Signed in with the store-review number (see `review_account.dart`). It
  /// has a real session since 2026-12-14, and is never asked about a
  /// subscription, so nothing on the server can send it to the paywall.
  final bool reviewAccount;

  String encode() => jsonEncode(<String, Object?>{
        'stage': stage.name,
        if (reviewAccount) 'review': true,
      });

  /// Anything unreadable decodes to the mobile-number screen: signing in again
  /// is always safe, and the server then says where the user belongs.
  static OnboardingState decode(String? source) {
    if (source == null) return const OnboardingState();
    try {
      final Map<String, dynamic> json =
          jsonDecode(source) as Map<String, dynamic>;
      final String name = json['stage'] as String;
      final bool review = json['review'] == true;
      return switch (name) {
        // Saved by builds that had a maintenance screen where the web page
        // now is.
        'maintenance' => OnboardingState(
            stage: OnboardingStage.web,
            reviewAccount: review,
          ),
        // An ordinary number that skipped the paywall because its install came
        // straight from the Play Store, which was the rule until 2026-12-14.
        // As `web`, the server is asked at this start whether it has paid.
        'notes' when !review =>
          const OnboardingState(stage: OnboardingStage.web),
        // `inactive` was the notes app, `details` and `member` a build with a
        // details form. None of them has a phone sign-in.
        'inactive' || 'details' || 'member' => const OnboardingState(),
        _ => OnboardingState(
            stage: OnboardingStage.values.byName(name),
            reviewAccount: review,
          ),
      };
    } catch (_) {
      return const OnboardingState();
    }
  }
}
