# App flow

## Screens and navigation

Every user signs in with a mobile number and an SMS code. There is no other way in: Google sign-in was removed on 2026-10-22.

```mermaid
flowchart TD
    Start([App start]) --> Init{Firebase initialised,<br/>device storage loaded?}
    Init -- no --> BootErr[Bootstrap error screen]
    Init -- yes --> Gate{AppGate:<br/>saved stage}
    Gate -- signIn, no language chosen --> Lang[LanguageScreen]
    Lang -- Continue --> Phone
    Gate -- signIn --> Phone[PhoneScreen]
    Phone -- Send code --> Otp[OtpScreen]
    Otp -- Change number --> Phone
    Otp -- code verified, not subscribed --> Paywall[PaywallScreen]
    Otp -- code verified, subscribed --> Home[HouseHomeScreen]
    Otp -- review number 9931133385 + 123456 --> Home
    Phone -- "Continue (login_otp_required off): number alone, not subscribed" --> Paywall
    Phone -- "Continue (login_otp_required off): number alone, subscribed" --> Home
    Paywall -- server confirms the mandate --> Home
    Home -- subscription ended --> Paywall
    Home -- Settings, then Log out --> Phone
```

**Language screen (since 2026-12-16, not released).** A fresh install opens on [language_screen.dart](../lib/screens/onboarding/language_screen.dart): eight picture cards, two a row (Hindi, Hinglish, English, Marathi, Telugu, Tamil, Kannada, Malayalam; same layout and pictures as Kisan Bhai), and a pinned Continue (`language_card_<code>`, `language_continue`). The choice is saved as `app_language_v1` and applies to every screen (ARB files in `lib/l10n/`, Hinglish uses English for Flutter's own words). A phone with an older `house_language_v1` keeps that language and is not asked; a phone already past sign-in with nothing saved gets Hindi. The choice survives log-out.

**The redesign (2026-12-17, not released).** Every screen uses one theme ([theme.dart](../lib/theme.dart): paper `#F7F5F1` background, white cards with a thin line, ink `#16131F`, violet `#4A2BC2`, marigold accents, 56 dp buttons). The sign-in and paywall screens take the same theme coloured with the backend's `theme_color` (exactly that colour, no longer tinted). The number screen, when the backend sends no login slides, has a violet header ("Your house plan, ready in a minute", three tiles Plan / 3D model / Cost) that shrinks to its logo row while the keyboard is open; with slides it keeps the carousel layout. The code screen has an SMS icon tile, "Sent by SMS to … · Change", white code boxes, "We fill it in for you when the SMS arrives" (Android), and "Didn't get it? Resend code in 0:24". The paywall follows the 6D board: white page, square picture with a violet shadow, "Unlock Ghar AI", a large ₹3 with a marigold underline, three perk tiles, a framed "Paying with PhonePe" row and an ink-black pill pay button, then the AutoPay line and the links. No brand header on the paywall.

**Code filled in from the SMS (Android, 2026-12-17).** When the code screen opens (and after each resend) the app asks Play services to wait for the next SMS for five minutes (SMS User Consent API, [SmsCodeChannel.kt](../android/app/src/main/kotlin/com/spacewire/evos/smscode/SmsCodeChannel.kt), [sms_code_service.dart](../lib/services/sms_code_service.dart)). When it arrives Android shows its own sheet asking whether Ghar AI may read that one message; on Allow, the six digits are put in the boxes and checked at once, as if typed. No SMS permission, no change to the SMS text, nothing read without the tap; any failure leaves typing as before.

**Sign-in by number alone (2026-12-17, off by default).** While the backend row `login_otp_required` is `false`, the number screen's button says "Continue" and the number alone signs in, with no code screen; the server can still answer `otp_required`, and the review number always gets the code screen. Details: [09-deep-link-onboarding.md](09-deep-link-onboarding.md#sign-in-by-number-alone).

`AppGate` is the single root route of the `MaterialApp`. It renders from `onboardingControllerProvider` and never navigates; nothing is pushed on top except sheets and dialogs. The details of each screen, the backend and the review account are in [09-deep-link-onboarding.md](09-deep-link-onboarding.md).

The home screen is the one place a signed-in user lands. It is reached by every signed-in stage: `web` (a subscriber) and `notes` (the review number; direct installs no longer skip the paywall since 2026-12-14). The stage names are older than the home screen and are kept because signed-in phones have them saved. The web page screen and the notes screens were removed on 2026-12-14.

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

**The form** (redesigned 2026-12-17 from the "Ghar AI redesign" artifact). The header shows the title, how many plans are left today as a marigold pill (`house_quota`) and a round settings button (`house_settings_button`). Below it, two white cards:

- **1 · Your plot**: pincode (`house_pincode_field`); width along the road and depth from the road to the back, in feet, whole numbers from 10 to 200 (`house_width_field`, `house_length_field`); floors G to G+3 on a grey segment track.
- **2 · Your home** ([house_choices_editor.dart](../lib/house/house_choices_editor.dart)): a bedroom stepper (Auto, 1–5), parking pills, "Which side is the road?" pills, tiles for pooja room / balcony (only with floors above) / study / shop, and a Follow Vastu switch. "Auto" leaves a choice to the server's default for the plot.
- **More options · toilets, quality** (`house_more_options`, closed at first): build quality (basic, standard, premium), the toilets pills, and what is being built (whole house, structure only, finishing only).

The two buttons are pinned at the bottom, always in sight: **Make the house plan** (`house_make_naksha_button`) uses one of the day's plans; **Get the building cost** (`house_get_kharcha_button`) is free.

**History.** The plots, newest first, up to 30. Each card shows the plot and whether it has a plan and a cost. Opening one shows its result.

**The result** ([house_result_screen.dart](../lib/house/house_result_screen.dart)):

- While the plan is being made, a "being made" screen is shown until the server answers. A plan still "being made" after 3 minutes is shown as failed, because the server was cut off before it finished.
- The title is the plot ("30 × 40 ft · G+1") over its pincode and quality, with a **Share** pill on the right. A plan has three tabs on a segment track, **Plan**, **3D** and **Cost** (`house_3d_tab`; 3D second since the 2026-12-17 redesign). Floors are ink-black pills; the drawing sits in a white card. The plan is drawn by [naksha_view.dart](../lib/house/naksha_view.dart) with a `CustomPainter`, with the road along the bottom (`house_naksha_drawing`). A plot that has only one of the two offers the other: `house_kharcha_for_this` on the plan, `house_make_naksha_for_this` or `house_get_kharcha_for_this` on the cost.
- **3D** is the plan as a model, made on the phone from the plan already downloaded: no AI, no server call, no plan used, works offline. [house_3d_model.dart](../lib/house/house_3d_model.dart) turns the plan into boxes (floors, 9-inch walls with door and window openings, stairs, roof and parapet) and [house_3d_view.dart](../lib/house/house_3d_view.dart) paints them back to front with a `CustomPainter` (`house_3d_view`). A finger drag turns it, a pinch zooms, a double tap puts the camera back; a drag that starts on the model turns it rather than scrolling the page. Two switches: **Inside / Outside** (`house_3d_mode_toggle`): inside is a "dollhouse" without a roof, with the room names on the floors; outside is the whole house with its roof and parapet. On a house of more than one floor, **G, G+1, …, All** (`house_3d_floor_<level>`, `house_3d_floor_all`) chooses the highest floor shown inside (outside shows every floor). A plot with no plan shows the plan tab's "make a plan" instead. The view chosen is kept while the plot is open. Rules in [HOUSE_3D_PLAN.md](HOUSE_3D_PLAN.md#as-built-step-1).
- **House pack (PDF)** (`house_pack_button`, 2026-12-17: "Share house pack (PDF)" under the plan, and the marigold "Send" on a dark "House pack for your builder" card under the 3D model) makes one PDF of the plot on the phone, in the app's language, and opens the share sheet with it (`application/pdf`, named `GharAI_<pincode>_<w>x<l>.pdf`), for WhatsApp, Drive or a printer. Pages: a cover (name and logo, pincode, plot size, floors, quality, date, the cost total or "not worked out yet", and a large 3D view from the road), the house from two more sides, one page per floor (its plan, the 3D view inside it with room names, and its rooms with sizes and areas), and the cost when the plot has one. Every page ends with the first-sketch line (the cost page also the estimate line), "Made with Ghar AI" and its number. While it is made (a second or two) the button shows a spinner and "Making your house pack…"; a failure says so in a snack bar. No server call, no AI, no plan used. Details in [HOUSE_3D_PLAN.md](HOUSE_3D_PLAN.md#house-pack-pdf). The AI realistic picture that was here on 2026-12-17 was removed the same day (owner's decision).
- **Another design** (`house_change_button`) and **Change choices** (`house_change_choices_button`, a sheet with the same choices and `house_change_confirm`) sit side by side under the plan. Each makes a new plan for the same plot and uses one of the day's plans. Under them, **Get the cost of building this** (`house_kharcha_for_this`).
- **Share** (`house_share_button`) sends a plan as a PNG picture and a cost as text, through the phone's share sheet; on the 3D tab it sends the 3D view as it is on the screen, as a PNG, with the first-sketch line in the text. The whole plot as one PDF is the house pack, above.
- Every plan, and the 3D model, carries a line saying it is a first sketch (every page of the house pack too) to be checked by an engineer or an architect. Every cost carries a line saying it is an estimate, not a quotation. Both lines stay.

Plans are made by code only, with no AI (owner's decision, 2026-12-17). The server side is in [09-deep-link-onboarding.md](09-deep-link-onboarding.md#house-plans-backend).

**Test mode.** A debug build with no backend shows sample plans from [house_sample.dart](../lib/house/house_sample.dart); a release build refuses, like every other backend call.

## Settings and sign-out

Settings ([profile_screen.dart](../lib/screens/profile_screen.dart), the "3b · Settings" board of the 2026-12-17 redesign) opens from the home screen's settings button. Top to bottom:

- **Account card**: the number signed in with, middle digits hidden ("+91 98765 •••10"; read from the `phone` claim of the saved access token by [signed_in_phone.dart](../lib/models/signed_in_phone.dart), `signedInPhoneProvider`; "Signed in" when there is none), "Signed in with your mobile number", and a marigold **Premium** pill for a subscriber (stage `web`; not the review number).
- **Two tiles**: plans left today (`profile_plans_left`, from `houseQuotaProvider`) and plots saved (`profile_plots_saved`, from `houseSessionsProvider`); a dash while unknown.
- **One card of rows**: **Language** (`profile_language`, the same language screen with the eight languages; saved as `app_language_v1`), **Help: call or WhatsApp** (`profile_help_row`, a sheet with Call us `help_call_row` and WhatsApp `help_whatsapp_row`, both the support number +91 74835 33385, in [app_info.dart](../lib/models/app_info.dart)), **Email us** (`profile_email_row`, `mailto:`), **Terms and policies** (`profile_policies_row`, a sheet with Terms, Privacy, Refund and Cancellation pages on the live website). Links open through `url_launcher`; an unhandled one does nothing.
- No subscription card and no way to cancel here (owner's decision: AutoPay is stopped in the UPI app). The old About sheet is gone.
- **Log out** (`profile_logout_button`) is at the foot, over "Ghar AI · Version …". The user confirms in a dialog. `OnboardingController.signOut` then asks the backend to end the session for every account, and `AppGate` shows the mobile-number screen.

## Startup routing for a signed-in phone

A saved stage past sign-in is shown only while the device holds a session. Without one, the app shows the mobile-number screen. The review number signs in through the server and keeps a session, so it opens the home screen at once. The rules are in [09-deep-link-onboarding.md](09-deep-link-onboarding.md#what-is-stored-on-the-device).
