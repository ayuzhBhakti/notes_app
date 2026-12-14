# App flow

## Screens and navigation

Every user signs in with a mobile number and an SMS code. There is no other way in: Google sign-in was removed on 2026-10-22.

```mermaid
flowchart TD
    Start([App start]) --> Init{Firebase initialised,<br/>device storage loaded?}
    Init -- no --> BootErr[Bootstrap error screen]
    Init -- yes --> Gate{AppGate:<br/>saved stage}
    Gate -- signIn --> Phone[PhoneScreen]
    Phone -- Send code --> Otp[OtpScreen]
    Otp -- Change number --> Phone
    Otp -- code verified, not subscribed --> Paywall[PaywallScreen]
    Otp -- code verified, subscribed --> Home[HouseHomeScreen]
    Otp -- review number 9931133385 + 123456 --> Home
    Otp -- ordinary number, direct Play install --> Home
    Paywall -- server confirms the mandate --> Home
    Home -- subscription ended --> Paywall
    Home -- Settings, then Log out --> Phone
```

`AppGate` is the single root route of the `MaterialApp`. It renders from `onboardingControllerProvider` and never navigates; nothing is pushed on top except sheets and dialogs. The details of each screen, the backend and the review account are in [09-deep-link-onboarding.md](09-deep-link-onboarding.md).

The home screen is the one place a signed-in user lands. It is reached by every signed-in stage: `web` (a subscriber) and `notes` (the review number, or an ordinary number on a direct, untracked Play Store install). The stage names are older than the home screen and are kept because signed-in phones have them saved. The web page screen and the notes screens were removed on 2026-12-14.

## Startup

In [main.dart](../lib/main.dart):

1. `WidgetsFlutterBinding.ensureInitialized()`.
2. `DeepLinkService.start()`, so it sees incoming links before the framework's own handler. Links no longer change the screen; they are reported to analytics.
3. The `App Opened` analytics event. Mixpanel and the Facebook SDK were already started by `MainActivity`, before any Dart ran.
4. `Firebase.initializeApp` with `DefaultFirebaseOptions.currentPlatform`. Nothing reachable uses Firebase now; it is kept while the Firestore notes code is.
5. `OnboardingStore.open()`, which loads the saved stage, phone session and settings.
6. Until Play has given a settled answer, `InstallReferrerService.fetch()` reads the Play Store install referrer, waiting at most 3 seconds, and the `Install Attributed` event is sent. For attribution only.
7. `runApp`, with the link service, the store and the referrer passed in as provider overrides.

`NotesApp` wraps `AppGate` in `UpdateLifecycle` ([update_lifecycle.dart](../lib/widgets/update_lifecycle.dart)). On Android it runs the update check before the first screen is routed, in parallel with reading the policy, and waits at most 2.5 seconds; a forced update holds the app behind Play's own screen. It then checks again each time the app returns to the foreground. Details and rules: [09-deep-link-onboarding.md](09-deep-link-onboarding.md#app-updates). Off Android, or on a build Play does not own, it does nothing and shows nothing.

If step 4 or 5 throws, the app runs `_BootstrapErrorApp` and shows "Ghar AI couldn't start" with the reason. This is what happens on web and desktop, which have no Firebase options.

Every screen and action after this reports an analytics event. They are listed in [10-analytics.md](10-analytics.md).

## Home screen (house plans)

[house_home_screen.dart](../lib/house/house_home_screen.dart) is the app's home for everyone who is signed in. It is a house-planning tool: a plan is a sketch of the rooms on a plot, and a cost is an estimate of the building. It has two tabs, the form and the History. Its screens and models are in [lib/house/](../lib/house/). It uses the app's own theme, not the backend's brand.

**The form.** The header shows how many plans are left today (`house_quota`) and has a settings button (`house_settings_button`). The fields are:

- Pincode (`house_pincode_field`), which is kept on the plan and never sent to the AI.
- Width along the road and length from the road to the back wall, in feet, whole numbers from 10 to 200 (`house_width_field`, `house_length_field`).
- Floors: G, then G+1 to G+3.
- Quality: basic, standard or premium.
- Scope: whole house, structure only, or finishing only.
- Wishes, in free text up to 500 characters (`house_notes_field`). Optional.

There are two buttons. **Make the plan** (`house_make_naksha_button`) uses one of the day's plans. **Get the building cost** (`house_get_kharcha_button`) is free.

**History.** The plots, newest first, up to 30. Each card shows the plot and whether it has a plan and a cost. Opening one shows its result.

**The result** ([house_result_screen.dart](../lib/house/house_result_screen.dart)):

- While the plan is being made, a "being made" screen is shown until the server answers. A plan still "being made" after 3 minutes is shown as failed, because the server was cut off before it finished.
- A plan has two tabs, **Plan** and **Cost**. The plan is drawn by [naksha_view.dart](../lib/house/naksha_view.dart) with a `CustomPainter`, with the road along the bottom (`house_naksha_drawing`). A plot that has only one of the two offers the other: `house_kharcha_for_this` on the plan, `house_make_naksha_for_this` or `house_get_kharcha_for_this` on the cost.
- **What should change?** (`house_change_button`) opens a sheet (`house_change_field`, `house_change_confirm`). The change makes a new plan for the same plot and uses one of the day's plans. It needs the AI: without a key the server refuses it.
- **Share** (`house_share_button`) sends a plan as a PNG picture and a cost as text, through the phone's share sheet. There is no PDF.
- Every plan carries a line saying it is a first sketch to be checked by an engineer or an architect. Every cost carries a line saying it is an estimate, not a quotation. Both lines stay.

The AI is asked only when the user has written wishes or asked for a change. A plain form is planned by the built-in rules and costs nothing. The server side is in [09-deep-link-onboarding.md](09-deep-link-onboarding.md#house-plans-backend).

**Test mode.** A debug build with no backend shows sample plans from [house_sample.dart](../lib/house/house_sample.dart); a release build refuses, like every other backend call.

## Settings and sign-out

Settings is the Profile screen ([profile_screen.dart](../lib/screens/profile_screen.dart)), opened from the home screen's settings button. It has a Language and About card and a Log out button:

- **Language**, Hindi or English (`profile_language`). Hindi is the default. The choice is saved on the device as `house_language_v1` and applies to the home screen.
- **About Ghar AI** (`profile_about_button`) opens [about_bottom_sheet.dart](../lib/widgets/about_bottom_sheet.dart): the Ghar AI logo (`assets/brand/ghar_ai_logo.png`), the name and the version (via `package_info_plus`), then tappable rows: Call us, Email us, Terms of Service, Privacy Policy, Refund Policy, Cancellation Policy. Each opens a `tel:`, `mailto:` or `https:` link through `url_launcher`. The policy links point at the live website (`https://subtle-sopapillas-a755d8.netlify.app`). An unhandled link (no app registered, for example offline with no mail client) leaves the sheet open.
- **Log out** is at the foot of the screen. The user confirms in a dialog. `OnboardingController.signOut` then asks the backend to end the session for every account, and `AppGate` shows the mobile-number screen.

## Startup routing for a signed-in phone

A saved stage past sign-in is shown only while the device holds a session. Without one, the app shows the mobile-number screen. The review number signs in through the server and keeps a session, so it opens the home screen at once. The rules are in [09-deep-link-onboarding.md](09-deep-link-onboarding.md#what-is-stored-on-the-device).
