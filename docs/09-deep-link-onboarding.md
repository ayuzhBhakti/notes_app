# Phone sign-in, paywall and home screen (Ghar AI)

Since 2026-10-22 everyone signs in with a mobile number and an SMS code. Since 2026-12-14 the sign-in is the app's own (the `phone-login` edge function, not Supabase Auth), and every signed-in user lands on the house-plan home screen. Who is asked to pay still goes through the paywall, a Cashfree UPI AutoPay trial. Only the review number 9931133385 skips the paywall (see [The review account](#the-review-account)). Before 2026-10-22 it was a second interface reached only through an onboarding link, with an "under maintenance" screen after the paywall, and everyone else got the notes app with Google sign-in. The web page that a subscriber saw until 2026-12-14 was removed. The links still exist and are reported to analytics, but no longer change anything on screen. The file keeps its old name so links to it keep working.

The app's name on the home screen is **Ghar AI** (since 2026-12-14; Buddhi AI before that, Evos until 2026-11-27). The package id, the Dart package and class names still say Evos. The name, logo, colour, paywall wording and prices on the sign-in and paywall come from the backend. The backend is Supabase, built the same way as the CashAlert app's.

**What has and has not run.** The screens, the state logic and the Android payment code are written and tested with fakes. Sign-in worked for real on 2026-10-13, on Supabase Auth: a code sent by SMS through the hook and Fast2SMS, verified, a new account, the paywall shown, on the test phone. The 2026-12-14 change (the app's own sign-in, the home screen, the house-plan backend) is written and tested with fakes and a test-mode debug build. Its backend was pushed and deployed on 2026-12-14; the app with it has not been released, and no sign-in or plan has gone through the new functions (the login secret is not set). **Payment has never run:** see [What is not verified](#what-is-not-verified).

## The review account

One number is let in without an SMS or a payment and lands on the home screen:

| Number | Code | Lands on |
|--------|------|----------|
| `9931133385` (India, +91) | `123456` | The home screen (`OnboardingStage.notes`), with no paywall |

- **Signed in by the server since 2026-12-14.** The `phone-login` function takes the fixed code for this number, from the private `app_config` rows `phone_login_test_phones` (`9931133385`) and `phone_login_test_otps` (`9931133385:123456`). No SMS is sent. The account gets a real session, like any other, and any other code is "That code isn't right". The same digits with another country code are an ordinary number. These rows are "test phones": they can sign in even while `phone_login_enabled` is not `'true'`, so the review number works before the switch is turned on.
- On the device, `PhoneAuthController.verify()` ([providers.dart](../lib/providers.dart)) checks `isReviewAccount` ([review_account.dart](../lib/models/review_account.dart)) once the server has accepted the code. It sends no `OTP Verified`, no attribution, and no subscription check, and moves to `OnboardingStage.notes` with `reviewAccount` set.
- The saved state carries `"review": true`, so start-up and every refresh skip the subscription check. Log out signs out of the server, as for every account. Unlike the old local store, the review account has a session.
- The home screen gives the review account the same daily plan limit as any user (`house_daily_limit`). Its plans are stored on the server, in `house_sessions`.
- On a test-mode build (no backend, `--dart-define=SUPABASE_URL=`) the code 123456 is accepted with no server and the home screen shows sample plans.
- Reported as `Review Account Signed In`, never identified ([10-analytics.md](10-analytics.md)).
- Declare it in Play Console under App content → App access.

**This is the owner's explicit decision (2026-10-22, and the home screen on 2026-12-14).** Note the risk: if this number is handed to Google Play reviewers, reviewers see the home screen with no paywall while real buyers see a paywall first, which is the kind of difference Play's Deceptive Behavior (cloaking) policy can flag. The owner accepted that after it was raised.

## Direct installs

**Removed on 2026-12-14 (owner's decision): only the review number 9931133385 skips the paywall.** From 2026-11-03 until then, an ordinary number on an install straight from the Play Store (`install_source_v1 == 'google-play'`) skipped it too. Such a phone has `{"stage":"notes","direct":true}` saved; `OnboardingState.decode` now reads that as `web`, so at the next start the server is asked and an unpaid user gets the paywall. Offline, they stay on the home screen until the server can be asked. The install source still picks the per-source identity and price, and still feeds analytics.

## Verifying locally

With a phone connected and a **test-mode** debug build installed (`flutter run --dart-define=SUPABASE_URL=`):

```sh
./tool/deeplink.sh --check    # runs the Maestro flow onboarding.yaml
./tool/deeplink.sh --reset    # clear the app's data: back to the mobile-number screen
```

**Test mode.** The app talks to the Evos Supabase project by default. A debug build made with `--dart-define=SUPABASE_URL=` (an empty value) has no backend, so it stands in for one: any valid number is accepted, no SMS is sent, the code is `123456`, and the payment is simulated. All three screens say so ("Test mode: no SMS is sent." on the number and code screens, "Test mode: no payment is taken." on the paywall). A release build made that way refuses at the first step instead. Test mode fetches no settings, so the sign-in and paywall show the app's own defaults. Its home screen shows sample plans (`lib/house/house_sample.dart`), since there is no server to make them.

`onboarding.yaml` is for a test-mode build only: on a normal build it would text a code to the number it types, which belongs to a stranger. It asserts the test-mode notice before tapping "Send code", so on a normal build it fails there, having sent nothing. `review_account.yaml` sends no SMS and takes no payment on any build. On a normal build it needs `phone-login` deployed, because the server signs the review number in.

## Decisions

Made with the product owner on 2026-10-01, 2026-10-13 and 2026-10-22.

| Question | Decision |
|----------|----------|
| Who sees this flow | Everyone, since 2026-10-22. Until then only users who arrived by the link |
| Google sign-in | Removed, 2026-10-22 |
| App name | Evos, from the backend |
| Sign-in | Mobile number and SMS code. One screen for the number, one for the code. A new number becomes an account when its code is verified, so there is no separate sign-up |
| Details form | Removed |
| Backend | Supabase, like CashAlert |
| Payment | Cashfree UPI AutoPay, auto-renewing, the same model as CashAlert: a small amount today for 24 hours, then a monthly debit |
| Paywall layout | The same as CashAlert's |
| After paying | The home screen (2026-12-14). Before that, a WebView of the backend's `webview_url` (2026-10-22 to 2026-12-14), and before that an "under maintenance" screen |
| Store-review / 9931133385 | Let in with the fixed code, with no paywall. Owner's decision 2026-10-22; it lands on the home screen since 2026-12-14 (the notes screen before) |
| A direct, untracked Play Store install | The home screen too, whatever the number, no paywall ever. Owner's decision 2026-11-03 (the notes screen before 2026-12-14) |
| Sign-in engine | The app's own `phone-login` function (2026-12-14), the same design as CashAlert's; Supabase Auth is left for app versions already installed |
| Home screen for everyone signed in | A house-plan tool: a plan and a building cost for a plot. Owner's decision 2026-12-14. See [03-app-flow.md](03-app-flow.md#home-screen-house-plans) |

Chosen by the implementer, not confirmed by the product owner:

- **A separate Supabase project from CashAlert,** which is what was then supplied (`sqvlgiqypqvjykczuhgz`). Sharing one would make a CashAlert subscriber an Evos subscriber, because both key the subscription on the phone account.
- **The paywall invents nothing.** CashAlert's shows a star rating, a subscriber count and rotating "… just started a trial" lines that are fixed text in the app. Here those parts appear only if the backend sends them, and are blank by default. The heading pill shows the trial price rather than the word FREE, because the trial is charged.
- **Default prices.** ₹3 for 24 hours, then ₹299 a month, until the backend says otherwise.

## Flow

```mermaid
flowchart TD
    Launch([App launch]) --> Stored{Stage saved<br/>on device}
    Stored -- none or signIn --> Phone[PhoneScreen]
    Stored -- paywall, web or notes --> Resume[Resume there,<br/>then ask the server]
    Phone -- code sent --> Otp[OtpScreen]
    Otp -- change number --> Phone
    Otp -- "verified, not subscribed" --> Paywall[PaywallScreen]
    Otp -- "verified, already subscribed" --> Home[HouseHomeScreen]
    Otp -- "review number + 123456" --> Home
    Otp -- "verified, direct Play install" --> Home
    Paywall -- mandate confirmed --> Home
    Paywall -- cancelled or failed --> Paywall
    Home -- "Settings, then Log out" --> Phone
    Home -- subscription ended --> Paywall
```

- **The server decides who has paid.** The stage saved on the device is only what to show first. At every start, and whenever the paywall comes back to the front (the return from a UPI app), the app asks the server and moves between the paywall and the home screen to match. A subscriber on a new phone goes from the code screen straight to the home screen. The review account is never asked about: it sits on the `notes` stage, which shows the home screen and which the refresh logic never touches.
- **Offline, nothing moves.** If the server cannot be reached the device stays where it last knew it was, so a subscriber is not sent back to the paywall for having no signal.
- **Log out** is in Settings (the Profile screen, opened from the home screen's settings button), for every signed-in account. It signs out of the server. The paywall has no Log out, by decision of 2026-10-14.
- **Links change nothing.** `notes://onboarding` (debug builds), `https://notes-f36b3.web.app/onboarding` and a Play Store referrer with `flow=onboarding` are each reported as `Deep Link Opened` and otherwise ignored.
- **An older build's saved stage** is mapped on the first launch of this one: `maintenance` becomes `web` (the home screen); `inactive` (the old notes app), `details` and `member` become the mobile-number screen.

## Screens

Designs: <https://claude.ai/artifact/R8sDE5Buj8BJo7E14StMTW> (the paywall there predates the CashAlert layout).

| Screen | File | Behaviour |
|--------|------|-----------|
| Language | [language_screen.dart](../lib/screens/onboarding/language_screen.dart) | Since 2026-12-16, Kisan Bhai's screen: the first screen of a fresh install, before the mobile number, and Settings' Language row. Eight cards in two columns (Hindi, Hinglish, English, Marathi, Telugu, Tamil, Kannada, Malayalam; each its own name and its English one), Hindi picked at first, "Continue" pinned at the foot (`language_card_<code>`, `language_continue`). The choice applies at once to every screen and is kept through log-outs. Not shown to a device already past sign-in when it updates (it keeps its house-screen language, Hindi unless English was chosen) or to one that has chosen before. |
| Mobile number | [phone_screen.dart](../lib/screens/onboarding/phone_screen.dart) | With slides from the backend: a small logo-and-name header; a carousel card that takes all spare height (the slide's title, the app screenshot shown whole with rounded corners and a shadow on a light tint of the brand colour, and dots; moves on every 2 seconds and can be swiped); then "Welcome to <name>", the number field and "Send code" right under it. The carousel hides while the keyboard is open and the field keeps its focus; the field does not autofocus, so the carousel shows first. On a first launch (no settings saved on the device) the screen shows a spinner until the settings have answered and the first slide image has loaded, at most 4 seconds, so the form never appears without the carousel and then rearranges when the slides arrive; the other slide images load during that wait too. After that, and on every later launch, the saved settings draw the screen at once. **The carousel-or-not choice is frozen the first time the form is shown** (`_useCarousel` in [phone_screen.dart](../lib/screens/onboarding/phone_screen.dart)): if the saved settings have no slides but the refresh then adds some, they do not restructure a screen already on display (that late jump was the 2026-10-22 fix); the carousel appears on the next launch instead. Without slides: logo, heading and form, top-aligned, field autofocused. The field starts with a country selector (flag and calling code, India by default); tapping it opens a searchable sheet of about 190 countries, by name, code or ISO code ([country.dart](../lib/models/country.dart)). For India, "Send code" is off until the number is a valid Indian mobile (ten digits, first digit 6 to 9), and a pasted `+91 98765 43210` or `098765…` is reduced to its ten digits. For other countries the only rule is the international one, 6 digits up to 15 in all, with a leading 0 and a pasted country code removed. **Only Indian numbers can receive a code today.** `phone-login` accepts only Indian mobile numbers, so another country's number gets the invalid-number message. The old `sms-hook`, used by app versions before 2026-12-14, refuses any other with `sms_country_not_supported`, which the app shows as "We can't send codes to this country yet." Delivering elsewhere needs a second SMS provider in `sms-hook`; paying needs more than UPI AutoPay, which is India-only. Pre-filled when coming back from the code screen. |
| Code | [otp_screen.dart](../lib/screens/onboarding/otp_screen.dart) | Six boxes over one hidden field, so paste and the keyboard's SMS suggestion work. The sixth digit verifies by itself; "Verify" is there too. A wrong code empties the boxes. "Resend code" appears after 30 seconds. Back, in the app bar or the system's, returns to the number. |
| Paywall | [paywall_screen.dart](../lib/screens/onboarding/paywall_screen.dart) | **Since 2026-12-17 kept as simple as a one-offer page** (owner's decision: the structure of the Makaan AI app's paywall, none of its words, pictures or colours). Scrolling part: logo and name; a large picture (or video) card; the title, "Unlock Ghar AI" by default; the trial price, large (the monthly price struck through beside it when switched on); then rating and a rotating line of social proof only if the backend sends them, and the test-mode notice in test mode. Pinned at the foot: why the last payment failed, then a compact, centred **"Paying with" row** (identifier `paywall_upi_selector`, added 2026-12-17, owner's choice, like AutoPay Alert: the UPI app's real icon at 36 dp, a small muted "Paying with" (ARB `payingWith`), the app's name in bold, a chevron; its words grow with the text size only up to 1.5x), **one full-width button, "Pay Now ₹3"** (identifier `paywall_try_now_button`), the short AutoPay line right under it ("then ₹299/month by UPI AutoPay · Cancel anytime") and the Terms of Service / Privacy Policy links. **No feature badges** (`paywall_features` and `paywall_feature_icons` are still read but not shown). **The UPI app:** the row shows the app Pay Now will use, the one picked last (while still installed), else the first installed in `UPI_APPS` order (PhonePe, Google Pay, Paytm, BHIM). Pay Now pays with it straight away, with any number of apps. Tapping the row opens the sheet of installed apps, each with its real icon (44 dp; a letter badge when Android could not draw one), the current one first and ticked; picking one changes the row and pays nothing (`UPI App Selected` is sent with the app's name when the pick differs from the last pick). With no UPI app the row shows a rupee mark and `paywall_upi_select_text` ("Select UPI App"), and Pay Now opens the sheet, which says what to install; nothing is paid. **The icons** are each app's launcher icon, drawn by Android into a 192 px PNG (`UpiAppIcons.kt`, ported from AutoPay Alert) and sent with the list as `icon` bytes (null when it cannot be drawn) by `PaymentsChannel.kt`'s `upiApps`, off the main thread; `UpiApp.icon` holds them and they never leave the phone. While the UPI app opens, the processing screen shows its icon in place of the logo. No "Log out". Each part with nothing to show is left out. Every text, icon, price and the accent colour can come from the `paywall_*` rows below; a blank text uses the app's own. While a payment runs, a full-screen **processing screen** covers the paywall (a spinner, the stage, and "keep the app open"); the system Back button leaves it and stops the wait. App versions already installed keep the layout they shipped with (2026-12-15: name, picture, title, price, sentence, four badges, a UPI app bar with "Try Now"). |
| Home screen (house plans) | [house_home_screen.dart](../lib/house/house_home_screen.dart) and the other screens in [lib/house/](../lib/house/) | Shown to every signed-in user (`web` and `notes` stages). The form, History, the plan and cost, the change sheet, sharing, and Settings (language, About, Log out). Described in [03-app-flow.md](03-app-flow.md#home-screen-house-plans) |

One line on the paywall is always shown with the price: the statement that money will be taken every month (or week), by UPI AutoPay. Since 2026-12-17 it stands right under the pay button. The backend words it in `paywall_autopay_text`, where `{trial}` and `{recurring}` become the two prices from the amount rows, so the words cannot drift from what is charged. Blank uses the app's own, short since 2026-12-17: "then ₹299/month by UPI AutoPay · Cancel anytime" (weekly: "then ₹99/week by UPI AutoPay · Cancel anytime"); the trial price stands large above it and on the button. Until 2026-12-17 the app's own was "₹3 today for the first 24 hours, then ₹299 every month by UPI AutoPay. Cancel any time in your UPI app." (owner's decision, 2026-10-19; before that it could not come from the backend). Whoever edits that row is responsible for it still saying that money is taken every month, by UPI AutoPay.

**The pay button** reads `paywall_cta_text`, where `{trial}` (and `{recurring}`) become the shown plan's prices; blank uses the app's own "Pay Now {trial}" ("Pay Now ₹3"). A text with no placeholder ("Start now") is shown as it is. While the plan is asked for, a text with a price placeholder is not drawn (the button is blank and off), so no price shows before the server has said which one.

**The title** is the app's own "Unlock <app name>" (`paywallUnlock`) when `paywall_title_prefix` and `paywall_title_suffix` are both blank or missing. As soon as either has text, the backend's prefix, badge and suffix are shown instead, as before (a blank part is then left out). `{app}` in them becomes the app's name. Until 2026-12-17 a blank prefix or suffix hid that part and the app's own title was "1-Day Trial".

### Languages (2026-12-16)

Every screen's own words are in `lib/l10n/app_<lang>.arb` (gen-l10n, [06-conventions.md](06-conventions.md#languages)): sign-in, code, paywall, house screens, Settings, About, legal links, error messages. Hinglish is the locale `hi_Latn`; Flutter's own words (date pickers, the Back tooltip) are English for it. A device's language is the `AppLanguage` code in `app_language_v1`. House requests (`house-generate`) carry it as `language`; the server does not use it yet, so the AI's words and room names in a plan's `name` stay as the server writes them, while room kinds are named by the app.

**Backend words per language.** Every `paywall_*` row and `login_slide_titles` may have a copy per language, named `<key>_<code>` with the codes `hi`, `hinglish`, `en`, `mr`, `te`, `ta`, `kn`, `ml` (`paywall_title_prefix_hi`, `paywall_features_ta`, `paywall_autopay_text_week_mr`, `login_slide_titles_kn`). For a phone in that language, a non-blank `<key>_<code>` row wins; blank or missing falls through to the plain `<key>` row, and a blank plain row to the app's own words in that language. Other keys (name, logo, colour, prices, URLs) are not per language. The same overlay is in the admin preview (`localizeRows` in [resolve.js](../admin/preview/resolve.js)). A per-language row is a new `app_config` row, public like its plain one; per-source (`webview_sources`) rows have no per-language columns.

### One plan on the paywall: `my_plan` (2026-12-16)

The paywall shows one plan, monthly or weekly, decided by the server ([ON_DEMAND_AND_WEEKLY_PLAN.md](ON_DEMAND_AND_WEEKLY_PLAN.md)). On the paywall stage the app calls the RPC `my_plan(p_install_source)` (`EvosBackend.fetchMyPlan`, [my_plan.dart](../lib/models/my_plan.dart)): `{"scheme":"legacy"|"on_demand","period":"month"|"week","trial_amount":n,"recurring_amount":n}`.

- **`on_demand`** (a new user, after `new_plan_users_since` and inside `new_plan_percent`): the paywall shows that period's trial and recurring price and that period's AutoPay sentence: `paywall_autopay_text_week[_<lang>]` for a week (never the monthly wording, else the app's own weekly sentence); `paywall_autopay_text_month[_<lang>]` for a month, else `paywall_autopay_text[_<lang>]`, else the app's own. The checkout then sends `shown_period`, `shown_amount` (the recurring rupees) and `language` to `create-cashfree-subscription`.
- **`legacy`, any answer the app cannot read, or a failure or no answer within 6 s (`kMyPlanTimeout`) twice** (one retry after `kMyPlanRetryDelay`, 1 s): today's display from the amount rows and `paywall_autopay_text`, and the checkout sends no `shown_*` fields, so the server takes today's path. Test mode is always legacy.
- **While the answer is awaited** the price and the AutoPay line are not drawn (a small spinner stands there) and the pay button is off and shows no price, so a weekly user never reads the monthly price first.
- **`409 {"error":"plan_changed"}`** from the checkout (the server's plan moved since the paywall asked): the app asks `my_plan` again (price hidden and the pay button off until it answers: `paywallPlanProvider` is null while `myPlanProvider` reloads), shows the new price with "The price has changed. Please check it and try again." (`errPlanChanged`), and never retries the payment by itself. `Checkout Failed` `reason` is `plan_changed`. Any other 409 is still "already subscribed".

**Icons** (`paywall_feature_icons`, `paywall_social_proof_icon`) are an https link to a small PNG or WebP, or a name from `kPaywallIcons` in [paywall_screen.dart](../lib/screens/onboarding/paywall_screen.dart): `check`, `check_circle`, `verified`, `lock`, `shield`, `security`, `star`, `sparkle`, `bolt`, `rocket`, `bell`, `rupee`, `wallet`, `card`, `gift`, `offer`, `crown`, `diamond`, `heart`, `thumb_up`, `people`, `support`, `clock`, `calendar`, `cancel`, `phone`, `cloud`, `ad_free`, `home`, `floor_plan`, `calculator`, `share` (the last four since 2026-12-15; older app versions draw a tick for them). A fixed list because release builds keep only the icons the code names; an icon chosen by number would draw as an empty box. A blank, an unknown name or a broken link shows the default (a tick, a sparkle).

**The preview video** comes from `paywall_video_url`, and plays as on CashAlert: it starts by itself with sound, loops, and a tap pauses or plays it. **The card has the shape set in `paywall_video_aspect_ratio` (default `1:1`) from the first frame and never changes size.** It used to start 16:9 and grow when the video reported its own shape, which pushed the price down (fixed 2026-10-19). 86% of the screen width at that shape, or narrower when taller than 40% of the screen height, so the title and price stay in sight (82% and 37% until 2026-12-17, when the feature badges and the UPI bar left). **The picture alone uses the same card and shape** (it was a cropped 180 dp strip until 2026-12-15). The video is fitted inside, never cropped: a video of another shape shows bands at the sides or top. While it loads, `paywall_preview_image_url` fills the card behind a spinner; if it cannot play, that picture stays, or with no picture there is no card. It pauses while a payment runs and while the app is in the background. The live video (2026-10-19) is 1080×1080 and 10.8 MB, which takes several seconds on mobile data; a 720 px copy of about 2–3 MB would start sooner. CashAlert picks a video per app language from a `subscription_videos` table; here `paywall_video_url_<code>` does the same through the per-language rows.

## Backend

Everything is in [supabase/](../supabase/), adapted from CashAlert's. The rows below say what is pushed or deployed. **The 2026-12-14 migrations and functions were pushed and deployed on 2026-12-14: both migrations, `phone-login` v1, `house-generate` v1, `create-cashfree-subscription` v4, `verify-cashfree-subscription` v3.** `phone-login` answers `not_configured` until `PHONE_LOGIN_JWT_SECRET` is set. `sms-hook` has delivered a real code; **the three Cashfree functions have not handled a real request yet**.

| Part | File | Role |
|------|------|------|
| Paywall rows | [migrations/20261019120000_paywall_controls.sql](../supabase/migrations/20261019120000_paywall_controls.sql) | Adds the ten `paywall_*` rows of 2026-10-19 with the app's defaults. Pushed 2026-10-19 |
| Carousel rows | [migrations/20261014130000_login_slides.sql](../supabase/migrations/20261014130000_login_slides.sql) | Adds `login_slide_images` and `login_slide_titles` |
| Video row | [migrations/20261014120000_paywall_video.sql](../supabase/migrations/20261014120000_paywall_video.sql) | Adds `paywall_video_url` |
| SMS settings rows | [migrations/20261013130000_sms_config_rows.sql](../supabase/migrations/20261013130000_sms_config_rows.sql) | Adds the four SMS rows where the first migration ran before it had them |
| Tables and policies | [migrations/20261013120000_evos_init.sql](../supabase/migrations/20261013120000_evos_init.sql) | `app_config`, `profiles`, `subscription_payments`, the `has_active_subscription()` function, and a trigger that makes a profile for each new sign-in |
| Phone sign-in tables | [migrations/20261214120000_phone_login.sql](../supabase/migrations/20261214120000_phone_login.sql) | `login_otps` and `login_sessions`, the `phone_login_*` functions (send, check, rotate, revoke, exchange), a daily cleanup job, and the private rows `phone_login_enabled` (`false` when pushed, `true` since later that day), `phone_login_test_phones`, `phone_login_test_otps` and `phone_login_hourly_cap`. Pushed 2026-12-14. |
| Sign-in by number alone | [migrations/20261217120000_login_by_number.sql](../supabase/migrations/20261217120000_login_by_number.sql) | `login_attempts` (one row per number sign-in: when, a keyed hash of the network, whether it made an account; no phone, no user), the service-role function `phone_login_number_attempt` (counts and records under one lock), `'number'` allowed in `login_sessions.method`, `phone_login_cleanup()` also clearing attempts after 2 days, and the rows `login_otp_required` (**public**, `true`), `phone_login_number_ip_per_hour` (`30`) and `phone_login_number_new_per_hour` (`5000`). Pushed alone 2026-12-17; `login_otp_required` set to `false` live on 2026-12-18. Run against a local Postgres 17 in a rolled-back transaction. See [Sign-in by number alone](#sign-in-by-number-alone) |
| House plans | [migrations/20261214130000_house_plans.sql](../supabase/migrations/20261214130000_house_plans.sql) | `house_sessions` (a signed-in user reads their own rows only; only the function writes), `house_usage` (plans per user per India-time day), `house_rates` (nine placeholder rates), the functions `house_take_quota`, `house_return_quota` and `house_quota_used`, and the private rows `house_daily_limit` (`3`), `anthropic_api_key` and `house_ai_model` (both blank, never used). Pushed 2026-12-14. [20261215120000_house_openrouter.sql](../supabase/migrations/20261215120000_house_openrouter.sql) replaces those two with `openrouter_api_key` (blank) and `openrouter_model`. Pushed 2026-12-15. |
| House realistic picture (removed) | [migrations/20261217130000_house_render.sql](../supabase/migrations/20261217130000_house_render.sql), then [20261217140000_remove_house_render.sql](../supabase/migrations/20261217140000_remove_house_render.sql) | The first (pushed 2026-12-17) added the AI picture's quota functions, `house_render_days`, three `house_sessions.render_*` columns, the private bucket `house-renders` and four rows, and gave `house_usage` a `kind` column with the key `(user_id, day, kind)`; `house_take_quota`/`house_return_quota`/`house_quota_used` have counted only `kind = 'plan'` rows since. The second (2026-12-17, **not pushed**) removes all of the picture again (functions, table, columns, `kind = 'render'` rows, the four rows) and allows only `plan` in `house_usage.kind`; it keeps `kind`, the key and the plan functions as they are. It deletes the bucket only once it is empty: empty it through the Storage API first (`supabase storage rm -r ss:///house-renders --linked --experimental`, or the dashboard); otherwise it warns and keeps the bucket. Rollback is in the file |
| Per-source web page | [migrations/20261022130000_webview_sources.sql](../supabase/migrations/20261022130000_webview_sources.sql) | `webview_sources` (`source`, `webview_url`, `is_active`), public-read like `app_config`. **Pushed 2026-10-22**. Until 2026-12-14 the app used its `webview_url` as the web page; no screen reads it now |
| App update policy | [migrations/20261104120000_app_update_config.sql](../supabase/migrations/20261104120000_app_update_config.sql) | Two public `app_config` rows, `update_min_version_code` (`0`) and `update_flexible_enabled` (`false`). **Pushed 2026-11-04** (verified live: both rows present, public, `0`/`false`, readable by anon; nothing is forced until a value is changed). See "App updates" below |
| Per-source identity (Phase A) | [migrations/20261024120000_webview_source_identity.sql](../supabase/migrations/20261024120000_webview_source_identity.sql) | Adds the visual-identity columns to `webview_sources` (name, logo, colour, every `paywall_*` field, login carousel; drops `NOT NULL` on `webview_url`) and the private `admin_panel_secret` row. **Pushed 2026-10-24** (27 columns live, `admin_panel_secret` blank). See "Per-source app identity" below |
| Per-source pricing (Phase B) | [migrations/20261024130000_source_pricing.sql](../supabase/migrations/20261024130000_source_pricing.sql) | Adds `plan_name`, `cashfree_plan_id`, `cashfree_trial_amount`, `cashfree_recurring_amount` (text, nullable) to `webview_sources`. **Pushed 2026-10-24** (31 columns live). Read server-side by `create-cashfree-subscription` |
| User attribution | [migrations/20261031120000_user_attribution.sql](../supabase/migrations/20261031120000_user_attribution.sql) | Adds the latest-ad columns to `profiles` (`install_source`, `utm_*`, `campaign_id`, `adset_id`, `ad_id`, `gclid`, `attributed_at`), the `SECURITY DEFINER` RPC `save_user_attribution` (signed-in user, own row only; organic/unknown never replaces a known ad), and the private rows `meta_install_referrer_key` and `mixpanel_token`. **Pushed 2026-10-31**; both rows filled. See "Ad attribution" below |
| Meta anon id + CAPI config | [migrations/20261102120000_meta_anon_id_and_capi.sql](../supabase/migrations/20261102120000_meta_anon_id_and_capi.sql) | Adds `profiles.meta_anon_id`, the `SECURITY DEFINER` RPC `save_meta_anon_id` (signed-in user, own row only), and the private rows `meta_capi_access_token`/`meta_capi_dataset_id`. **Pushed 2026-11-02 and verified live**; both rows blank until the owner fills them in Meta Events Manager. Backs the server-side Meta `Subscribe` event in `cashfree-webhook`; see "Ad attribution" below and [10-analytics.md](10-analytics.md#facebook-meta-events) |
| `meta-install-referrer` | [functions/meta-install-referrer/](../supabase/functions/meta-install-referrer/index.ts) | Decrypts the Meta ad in a Play install referrer (AES-256-GCM, [_shared/meta_referrer.ts](../supabase/functions/_shared/meta_referrer.ts)). Called before sign-in, so `verify_jwt = false`. Stores nothing. **Deployed 2026-10-31 and checked live** with a sample encrypted with the configured key (row `meta_install_referrer_key`); not yet with a real Meta referrer |
| `admin-source-config` | [functions/admin-source-config/](../supabase/functions/admin-source-config/index.ts) | Service-role writer for `webview_sources`, behind the `x-admin-secret` header; backs the `admin/` panel. `verify_jwt = false` in `config.toml`. **DEPLOYED 2026-10-24 and E2E-tested.** `admin_panel_secret` is blank, so the panel is locked until the owner sets it in the Table Editor |
| `create-cashfree-subscription` (source-aware since Phase B) | [functions/create-cashfree-subscription/](../supabase/functions/create-cashfree-subscription/index.ts) | Reads `install_source` from the request body and overlays the source's plan/price before charging (`applySourcePricing`). **Phase B edit DEPLOYED 2026-10-24.** Since 2026-12-14 (not deployed): identifies the caller with `authenticatedUser`, and refuses the review number with `test_account` (403) |
| `phone-login` | [functions/phone-login/](../supabase/functions/phone-login/index.ts), rules in [_shared/phone_login.ts](../supabase/functions/_shared/phone_login.ts), SMS in [_shared/otp_sms.ts](../supabase/functions/_shared/otp_sms.ts) | The app's own sign-in (2026-12-14): sends the code through Fast2SMS, checks it, and issues the session. `verify_jwt = false`; needs the function secret `PHONE_LOGIN_JWT_SECRET`. **Not deployed.** See [Sign-in](#sign-in) |
| `house-generate` | [functions/house-generate/](../supabase/functions/house-generate/index.ts), shared modules `_shared/house_*.ts` | Makes and changes plans and costs for the home screen. `verify_jwt = false`; checks the token itself. **Not deployed.** See [House plans backend](#house-plans-backend) |
| `sms-hook` | [functions/sms-hook/](../supabase/functions/sms-hook/index.ts) | Supabase Auth's send-SMS hook, used by app versions before 2026-12-14. The current sign-in does not call it. Reads the same `app_config` rows as `phone-login` |
| `create-cashfree-subscription` | [functions/create-cashfree-subscription/](../supabase/functions/create-cashfree-subscription/index.ts) | Creates the mandate with the Cashfree id and secret and returns a session id |
| `verify-cashfree-subscription` | [functions/verify-cashfree-subscription/](../supabase/functions/verify-cashfree-subscription/index.ts) | Asks Cashfree whether the mandate went through and records the payment. Since 2026-12-14 (not deployed) it identifies the caller with `authenticatedUser`, as `create-cashfree-subscription` does. Since 2026-10-31 (deployed, v2) also sends `Payment Succeeded` to Mixpanel for a payment it records first |
| `cashfree-webhook` | [functions/cashfree-webhook/](../supabase/functions/cashfree-webhook/index.ts) | Records each monthly debit, failure, cancellation and expiry. This is what keeps access going after the first day. A failed charge on a PERIODIC mandate expires the user only once the time already paid for has run out (live since 2026-12-30, v12). Since 2026-10-31 (deployed, v3) also sends `Payment Succeeded`, `Payment Failed`, `Subscription Cancelled` and `Subscription Expired` to Mixpanel, with the user's ad ([_shared/mixpanel.ts](../supabase/functions/_shared/mixpanel.ts)). Since 2026-11-02 (**not yet deployed**) also sends Meta a server-side event for the real monthly debit (since 2026-12-16: `Subscribe`, the user's first monthly debit only), with `profiles.meta_anon_id` ([_shared/meta_capi.ts](../supabase/functions/_shared/meta_capi.ts)) |
| PhonePe (**live 2026-12-29, switched off**; the changed `on-demand-debits` not deployed) | `create-subscription`, `verify-subscription`, `phonepe-webhook`, `phonepe-webhook-retry`, `sync-phonepe-mandates`, `_shared/gateway/`, migrations `20261229180000`–`20261229182000` | The server picks Cashfree or PhonePe for a new checkout. Everything is in [PHONEPE_PLAN.md](PHONEPE_PLAN.md) |

Left out of the CashAlert original: push notifications, server-side Mixpanel events, the failed-debit retry job, the status-event log and the daily report.

### Settings: the `app_config` table

Key and value rows, edited in the Supabase Table Editor. A third column, `is_public`, decides who can read a row. The app reads the public rows with the anon key; row-level security returns nothing else, however it is asked.

| Key | Public | Meaning | Default |
|-----|--------|---------|---------|
| `app_name` | yes | Name shown in the interface and in the recent-apps list. The live row is `Ghar AI` since 2026-12-14 | `Ghar AI` (the app's own default since 2026-11-27; the migration seeded `Evos`, and `app_config.ts` on the server still falls back to `Evos`) |
| `app_logo_url` | yes | HTTPS image. Blank shows the first letter of the name on a tile. The Ghar AI logo to host for it is `tool/app_icon/ghar_ai_logo_1024.png`; the live row still pointed at the old netlify `logo-96.png` on 2026-11-27 | blank |
| `theme_color` | yes | `#RRGGBB`. The whole colour scheme is generated from it | `#6D28D9` |
| `paywall_title_prefix`, `paywall_title_badge`, `paywall_title_suffix` | yes | The three parts of the heading. Prefix and suffix both blank: the app's own "Unlock <app name>" (since 2026-12-17); either with text: the backend's parts, a blank one left out. A blank badge shows no pill, because the price stands right under the title (until 2026-12-15 it showed the trial price). **The live rows are `1-Day` and `Trial`: blank both for the new title** | `1-Day`, blank, `Trial` |
| `paywall_rating_value`, `paywall_rating_caption` | yes | Stars and the text beside them. Blank hides the row | blank |
| `login_slide_images` | yes | App screenshots for the carousel on the mobile-number screen, https links separated by `\|`. Shown whole, never cropped, so any portrait screenshot fits. Keep each file small: around 720 px wide, JPG or WebP, under about 300 KB. The app decodes them at the size drawn, but still downloads the whole file. Blank hides the carousel. Added by migration `20261014130000` | blank |
| `login_slide_titles` | yes | One title per image, separated by `\|`, paired by position. A missing title is blank | blank |
| `paywall_video_url` | yes | HTTPS link to an MP4 (H.264) video for the preview card. Added by migration `20261014120000` | blank |
| `paywall_preview_image_url` | yes | HTTPS image, shown when there is no video or it cannot play. Both blank hides the card | blank |
| `paywall_video_aspect_ratio` | yes | Shape of the video card, `W:H` (`1:1`, `9:16`, `16:9`) or a number. Outside 1:4 to 4:1 falls back. Added by migration `20261019120000`, as are all the rows below marked so | `1:1` |
| `paywall_subtitle` | yes | A line under the heading. Blank hides it. `20261019120000` | blank |
| `paywall_features` | yes | **Not shown since 2026-12-17** (still read, and still shown by app versions already installed). Up to four badges, separated by `\|`. The app's own (no row): `House floor plan\|Cost estimate\|Save and share\|Cancel anytime`, with the icons `floor_plan\|calculator\|share\|cancel` | `Full access\|Cancel anytime\|Secure UPI AutoPay` |
| `paywall_feature_icons` | yes | Not shown since 2026-12-17, like the badges. One icon per badge, separated by `\|`, paired by position (see Icons above). `20261019120000` | ticks |
| `paywall_show_strike_price` | yes | `true` or `false`: the monthly price struck through beside the trial price. Off unless the row says `true` (app default `false` since 2026-10-31, owner's decision). **The live row is still `true`** until someone sets it to `false`. `20261019120000` | `false` |
| `paywall_accent_color` | yes | `#RRGGBB` for the pill, the large price and the icons; text on the pill turns black or white to stay readable. The button follows `theme_color`. `20261019120000` | blank (theme) |
| `paywall_autopay_text` | yes | The line under the pay button that money is taken every month, by UPI AutoPay, with `{trial}` and `{recurring}`. Blank uses the app's own short line (2026-12-17). `20261019120000` | blank |
| `paywall_autopay_text_month`, `paywall_autopay_text_week` | yes (rows may not exist yet) | Since 2026-12-16 (app side): the sentence for an on-demand monthly / weekly plan from `my_plan`, with `{trial}` and `{recurring}`. Month blank: `paywall_autopay_text`. Week blank: the app's own weekly sentence, never a monthly one. Not read for a legacy account | blank |
| `<any paywall_* key>_<code>`, `login_slide_titles_<code>` | yes (add as needed) | The same setting in one language (`hi`, `hinglish`, `en`, `mr`, `te`, `ta`, `kn`, `ml`). See [Languages](#languages-2026-12-16) | none |
| `paywall_social_proof_icon` | yes | Icon of the social-proof strip. `20261019120000` | blank (sparkle) |
| `paywall_cta_text`, `paywall_upi_select_text`, `paywall_upi_sheet_title` | yes | The pay button (`{trial}` filled with today's price; app's own `Pay Now {trial}` since 2026-12-17, `Try Now` before), the line over the list of apps in the UPI sheet and the "Paying with" row's text when no UPI app is installed, and the UPI sheet's title. Blank uses the app's own. `20261019120000` | `Try Now`, `Select UPI App`, `Pay with UPI AutoPay` |
| `paywall_social_proofs` | yes | Rotating lines, separated by `\|`. Blank hides the strip | blank |
| `webview_url` | yes | Not read by any screen since 2026-12-14. `RemoteConfig` still parses it, and the admin panel still edits the per-source column. Leave the row alone | blank |
| `update_min_version_code` | yes | Whole number. An install whose versionCode (the number after the `+` in `pubspec.yaml`) is below it must update through Play's blocking screen before it can be used, even on the sign-in screen. `0` forces nothing. A bad value counts as `0`. Needs no app release to change. Added by migration `20261104120000` (**pushed 2026-11-04**) | `0` |
| `update_flexible_enabled` | yes | `true` offers Play's background update when Play has a newer version (at most once a day). Anything else is off. A downloaded update is installed either way. Same migration | `false` |
| `maintenance_title`, `maintenance_message` | yes | No longer read by the app (2026-10-22). Left in the table | see the migration |
| `plan_name` | yes | Plan name given to Cashfree when no plan id is set | `Evos Premium Monthly` |
| `cashfree_plan_id` | yes | A plan made in the Cashfree dashboard. Blank: the plan is described inline from the amounts | blank |
| `cashfree_trial_amount` | yes | Rupees authorised today | `3` |
| `cashfree_recurring_amount` | yes | Rupees debited each month | `299` |
| `cashfree_app_id`, `cashfree_secret_key` | **no** | Cashfree credentials | blank |
| `cashfree_environment` | **no** | `production` takes real money; anything else is sandbox | `sandbox` |
| `customer_email_domain` | **no** | A domain the business owns. Cashfree needs an email per customer and a phone sign-in has none, so one is made as `user+<phone>@<domain>` | blank |
| `fast2sms`, `fast2sms_dlt_sender_id`, `fast2sms_dlt_te_id` | **no** | Fast2SMS API key, DLT sender id and template (message) id, read by `sms-hook`. The same three keys CashAlert's table has, to be filled with the same values | blank |
| `send_sms_hook_secret` | **no** | The secret the dashboard shows when the Send SMS hook is saved | blank |
| `meta_install_referrer_key` | **no** | Meta's Install Referrer Decryption Key (Meta App Dashboard → Settings → Basic → Android, 64 hex characters), read by `meta-install-referrer`. Function secret `META_INSTALL_REFERRER_KEY` is the fallback | blank |
| `marketing_tracker_url`, `marketing_tracker_secret` | **no** | The Apps Script `/exec` URL and secret that the daily marketing-tracker push (`push_marketing_tracker`, pg_cron `ghar-marketing-tracker`, 09:10 IST) posts to. The URL must be an https Apps Script `/exec` address. Either blank: nothing is sent. See [MARKETING_TRACKER.md](MARKETING_TRACKER.md) | blank (migration `20261221120000`, applied 2026-12-21) |
| `mixpanel_token` | **no** | Mixpanel project token for server events (the same project as `analytics_keys.xml`). Blank: no server events | blank |
| `meta_capi_access_token`, `meta_capi_dataset_id` | **no** | Meta Conversions API for App Events: the access token and the dataset id the app is linked to in Events Manager (link the app to a dataset, then generate a token for it). Read by `cashfree-webhook` to send the user's first real monthly debit to Meta as a server-side `Subscribe` event. Blank: no event sent. Added by migration `20261102120000` | blank |
| `phone_login_enabled` | **no** | `true` lets every number sign in through `phone-login`. Anything else refuses everyone except the test phones (the review number). Turned on last in the rollout | `true` since 2026-12-14 (the migration adds it as `false`) |
| `phone_login_test_phones`, `phone_login_test_otps` | **no** | Comma-separated lists: the test phones (the review number), and their fixed codes as `phone:code`. A test phone gets no SMS, and can sign in even while `phone_login_enabled` is not `true` | `9931133385` and `9931133385:123456` |
| `login_otp_required` | yes | `false` (the word, any case) lets a number sign in with no SMS code: the number screen says "Continue" and calls `phone-login`'s `number` action. Anything else, a missing row or settings that could not be read means the code is required. The server decides; the app only words the button. See [Sign-in by number alone](#sign-in-by-number-alone) | `true` (migration `20261217120000`); **live value `false` since 2026-12-18** |
| `gateway_checkout_enabled` | yes | Exactly `true` (any case): Pay Now calls `create-subscription`, which picks the gateway. Anything else: today's Cashfree checkout. The private `phonepe_*` rows are listed in [PHONEPE_PLAN.md](PHONEPE_PLAN.md#3-settings) | `false` |
| `phone_login_number_ip_per_hour` | **no** | Number sign-ins an hour from one network (keyed hash of the address, IPv6 by /64; no address is one shared bucket). A missing or bad value means 30 | `30` |
| `phone_login_number_new_per_hour` | **no** | NEW accounts a number sign-in may create in an hour, for the whole app. Never blocks an existing account. A missing or bad value means 5000 | `5000` |
| `phone_login_hourly_cap` | **no** | Most codes the whole app may send in an hour (a guard against SMS pumping). A missing or bad value means 5000, the default in the code | `500` |
| `house_daily_limit` | **no** | Plans a user may make a day, new or changed (costs are free). A missing or bad value means 3 | `3` |
| `openrouter_api_key` | **no** | Key for OpenRouter, the same row name as in CashAlert, used only for wishes and change requests. Blank: plans still come from the built-in rules, and change requests are refused with `changes_unavailable` | blank |
| `openrouter_model` | **no** | The model for wishes and changes: any OpenRouter model with structured outputs. Blank uses `DEFAULT_HOUSE_AI_MODEL` in [house_ai_openrouter.ts](../supabase/functions/_shared/house_ai_openrouter.ts), the same | `google/gemini-2.5-flash` |

- **The Cashfree id and secret never reach the app.** They are private rows, read only by edge functions with the service role. The app receives a single-use session id. Never mark either row public.
- The app keeps the last settings it fetched on the device, so the next start is already branded before the network answers, and still is with no network. A missing row, a blank value or a bad one (a colour that is not `#RRGGBB`, a negative price, an `http:` image) falls back to the default rather than breaking a screen. Parsing is in [remote_config.dart](../lib/models/remote_config.dart).
- **The launcher icon and the name under it do not change with the backend.** Android fixes them when the app is built. The home-screen name is "Ghar AI" and the icon is the Ghar AI logo (since 2026-11-27). The icon is made from [tool/app_icon/](../tool/app_icon/): see 01-overview.
- The two amounts are read twice: by the app to show them, and by the server to charge them. Both read the same rows.

### Sign-in

Since 2026-12-14 the app signs in through its own `phone-login` edge function ([phone_login.dart](../lib/services/phone_login.dart) on the device, [functions/phone-login/](../supabase/functions/phone-login/index.ts) on the server, with the rules in [_shared/phone_login.ts](../supabase/functions/_shared/phone_login.ts)). Supabase Auth is not asked. The function sends the code through Fast2SMS, using the `app_config` rows that `sms-hook` used, checks it, and issues:

- an access token good for one hour, in the JWT shape the database accepts, signed with the project's legacy JWT secret (function secret `PHONE_LOGIN_JWT_SECRET`);
- a refresh token good for 60 days, which is replaced at every renewal. The token just replaced still renews for 72 hours, so a reply lost on a phone's network does not sign the user out.

Limits, against SMS pumping and guessing: a code is sent at most once every 30 seconds per phone; 5 codes an hour and 10 a day per phone; 20 an hour per network; the whole app is capped per hour (`phone_login_hourly_cap`). A code lasts 5 minutes and locks after 5 wrong tries; 10 wrong codes a day per phone are refused.

The number is always sent as `+91` and ten digits. Only Indian mobile numbers are accepted; another number gets `invalid_phone`.

On the device, `SupabaseEvosBackend` builds its Supabase client with `accessToken:`, so every call carries the user's token and the client never touches `auth`. A session saved by a build that used Supabase Auth is exchanged once for one of ours (`exchange`). Only a 401 from the function signs the device out. A network failure keeps the session and tries again later.

The session is kept in `shared_preferences` under `evos_session_v1`, and renewed by `PhoneLogin`, one renewal at a time.

The SMS is not read automatically. The code field carries the one-time-code autofill hint, so a keyboard that offers the code from Messages can fill it. CashAlert uses the SMS User Consent API; this app does not.

### Sign-in by number alone

Built 2026-12-17 on the owner's instruction ("we are not collecting any confidential information, so the user can log in without OTP verification, just entering the mobile number"), ported from SpacePdf (PDF AI), its `auth-phone-login`. **ON since 2026-12-18:** the owner had the public row `login_otp_required` set to `false` once release 1.0.10+11 was live. The migration seeds it `true` (the code flow). Migration and `phone-login` v6 live since 2026-12-17.

- **Server:** `phone-login` action `{ action: "number", phone, app_version? }`, rules in [_shared/phone_login_number.ts](../supabase/functions/_shared/phone_login_number.ts). In order: a bad number gets `invalid_phone` (400) and a login switched off (`phone_login_enabled`) gets `disabled` (403), the same answers as `send`; `login_otp_required` not `false` gets `otp_required` (409); **the review number 9931133385 and every number on `phone_login_test_phones` always get `otp_required`**, so their fixed code stays the only way in; over a limit gets `network_limit` or `busy` (429, `retry_after`), as `send`, **and the app then asks for a code instead of showing an error** (thousands of phones share one carrier address, so the 30-an-hour network limit must not shut real users out; the SMS path has limits of its own; security review 2026-12-17); a banned or deleted account gets `account_blocked` (403). Otherwise the account for the number is found or made exactly as `verify` does ([_shared/phone_login_account.ts](../supabase/functions/_shared/phone_login_account.ts), shared by both), and the session is the same as `verify`'s (200, with `is_new_user`), saved with method `number`.
- **Limits**, counted together with the insert under one lock in `phone_login_number_attempt`: 30 an hour per network (`phone_login_number_ip_per_hour`), and 5000 new accounts an hour for the whole app (`phone_login_number_new_per_hour`), which never blocks a number that already has an account. No SMS is sent, so the send limits do not apply.
- **`send` and `verify` are unchanged.** Switching the code back on needs no release: the server answers `otp_required` and the app sends a code. App versions before this one only know `send`/`verify` and keep working whatever the switch says.
- **App:** `RemoteConfig.loginOtpRequired` reads the row (true unless it is the word `false`). When false, the number screen's button says "Continue" (`continueLabel`, all 8 languages) instead of "Send code", the "We'll send a 6-digit code by SMS." line is hidden, and the button calls `PhoneAuthController.continueWithNumber` → `EvosBackend.signInWithNumber` → `PhoneLogin.signInWithNumber`. A success does exactly what a verified code does (session saved, identify, attribution, subscription check, paywall or home). `otp_required` (or `invalid_request` from a `phone-login` that does not know the action yet) sends a code and opens the code screen, as before. The review number never asks: `isReviewAccount` sends it straight to the code. Test mode (`UnconfiguredEvosBackend`) always answers "send a code", so the test-mode code `123456` and the Maestro flows are unchanged.
- **The accepted risk** is in [07-known-issues.md](07-known-issues.md#sign-in-by-number-alone-accepted-risk).
- **To switch it on (owner):** push migration `20261217120000`, deploy `phone-login` (run `deno check` first), then set `login_otp_required` to `false`. To switch it off again, set it back to `true`; no release needed.

### Payment

```mermaid
sequenceDiagram
    participant App
    participant Fn as Edge functions
    participant CF as Cashfree
    participant UPI as UPI app
    App->>Fn: create-cashfree-subscription
    Fn->>CF: create subscription (id + secret)
    CF-->>Fn: subscription id, session id
    Fn-->>App: subscription id, session id, environment
    App->>UPI: Cashfree SDK opens the chosen app (startSubscription returns at once)
    UPI-->>App: cashfreeResult callback (verified, or cancelled/failed)
    loop up to ~6 s, 1 s apart
        App->>Fn: verify-cashfree-subscription
        Fn->>CF: status of the mandate
    end
    Fn-->>App: mandate authorised
    CF->>Fn: webhook, now and at every later debit
```

- `PaymentGateway` in [payment_gateway.dart](../lib/services/payment_gateway.dart) has `upiApps()`, `subscribe(app, {onStage})`, `leave()`, `checkLastAttempt()` and `isSimulated`. `CashfreePaymentGateway` is used when a Supabase project is configured; otherwise `SimulatedPaymentGateway`.
- The Cashfree SDK (2.4.0, the version CashAlert uses) is called from Kotlin in [PaymentsChannel.kt](../android/app/src/main/kotlin/com/spacewire/evos/payments/PaymentsChannel.kt) over the channel `com.spacewire.evos/payments`. It offers PhonePe, Google Pay, Paytm and BHIM, whichever are installed, and preselects the first.
- `subscribe` completes on success, throws `PaymentCanceled` when the user backs out of the UPI app or leaves the processing screen, and throws `PaymentFailure` or `BackendFailure` otherwise. `onStage` drives the paywall's processing screen (`preparing`, `openingApp`, `confirming`).
- **The processing screen cannot get stuck (fixed 2026-10-22).** `startSubscription` now returns as soon as the UPI app opens; Cashfree's answer arrives separately as a `cashfreeResult` call, so the device is never blocked on a callback that may never come. Every wait is capped: creating the subscription and confirming the mandate each wait at most `holdLimit` (6 s), and if Cashfree has not called back within `callbackGrace` (1.5 s) of the app returning, the server is asked anyway. **Back on the processing screen calls `leave()`**, which stops the wait at once. Before this, the SDK call was held open until Cashfree called back — and it does not always call back when the user returns without paying — so the paywall could load for a long time with no way out.
- **A late approval lets the user in by itself.** After a cancel, a pending result or a decline, `checkLastAttempt()` keeps asking the server for up to `backgroundLimit` (60 s) without holding any screen; if the bank approves and the user is still on the paywall, they are let in. A new Pay Now (a new attempt id) makes the background check give up.
- **A payment still being confirmed is not called a failure.** If Cashfree has not confirmed within the hold the paywall says so; the background check, the next return to the front, or the next app start then lets a completed payment in.
- **A failure says why.** `create-cashfree-subscription` returns a `code` with every failure: `cashfree_keys_missing`, `email_domain_missing`, `phone_not_indian`, `cashfree_auth_failed` (Cashfree answered 401 or 403: wrong id or secret, or keys from the other environment), `cashfree_rejected_<status>`, `cashfree_error_<status>`, `config_unreadable`, `server_error`. The app shows it as "Error code: …" under "Something went wrong on our side", and sends it as the `reason` of `Checkout Failed`. The full message is in the function's log, and in a debug build's log as `[evos] Backend call failed`.
- **Asking to pay when already subscribed** gets a 409 from the server, and the app simply lets the user in to the home screen. A 409 whose body is `{"error":"plan_changed"}` is not that: see [One plan on the paywall](#one-plan-on-the-paywall-my_plan-2026-12-16).
- `subscribe(app, {onStage, shown})`: `shown` (`PlanShown`) is what an on-demand paywall displayed; `CashfreePaymentGateway` passes it to `createSubscription(installSource, shown:)`, which adds `shown_period`, `shown_amount`, `language` to the body. Null for a legacy display.
- **PhonePe (since 2026-12-29, released in 1.0.11; `gateway_checkout_enabled` is `true` since 2026-12-30, PhonePe for 50 % of new accounts):** the same `CashfreePaymentGateway` then sends the UPI app's package (`gatewayChoiceFor`) and opens what the server answers: the Cashfree SDK, or PhonePe's `upi://` link through `openMandateLink`. During a PhonePe attempt Cashfree's callbacks are ignored, the server is asked as soon as the app is back, and a final refusal is `PaymentFailure(declined)` with the code `mandate_failed`. `checkSavedAttempt()` follows an attempt left open when Android closed the app, and one the server names as already paid (409); it is reported once, and access is asked of the server. `lastGateway` names the gateway for analytics.
- **Tapping "Pay Now" again starts a new attempt** with its own subscription id; answers about the previous id are ignored (`_attempt`/`_lastSubscriptionId`). The server still refuses a *new* subscription only once the first is confirmed (inherited from CashAlert), so two taps can still create two mandates server-side.
- Whether the subscription is active is the SQL function `has_active_subscription()`: trial or active and not past its end date, or cancelled but still inside the period already paid for.

## How it is built

```mermaid
flowchart LR
    Play[Play Store] -- install referrer --> InstallReferrerService
    InstallReferrerService --> OnboardingController
    Platform[Android / iOS] -- link URL --> DeepLinkService
    DeepLinkService --> OnboardingController
    OnboardingStore <--> OnboardingController
    OnboardingController -- stage --> AppGate
    AppGate --> BrandShell
    AppGate --> HouseHomeScreen
    BrandShell --> Phone[PhoneScreen] & Otp[OtpScreen] & Paywall[PaywallScreen]
    Phone & Otp --> PhoneAuthController --> PhoneLogin --> EvosBackend
    Paywall --> PurchaseController --> PaymentGateway --> EvosBackend
    HouseHomeScreen --> HouseActions --> EvosBackend
    RemoteConfigController --> EvosBackend
    RemoteConfigController -- name, colour, text --> BrandShell
    EvosBackend --> Supabase[(Supabase)]
    PhoneAuthController & PurchaseController --> OnboardingController
```

| Part | File | Role |
|------|------|------|
| `InstallReferrerService` | [install_referrer_service.dart](../lib/services/install_referrer_service.dart), [MainActivity.kt](../android/app/src/main/kotlin/com/spacewire/evos/MainActivity.kt) | Reads the Play Store install referrer through a method channel, for analytics |
| Review account | [review_account.dart](../lib/models/review_account.dart) | The store-review number and code |
| `DeepLinkService` | [deep_link_service.dart](../lib/services/deep_link_service.dart) | Receives links from the platform, for analytics |
| `EvosBackend` | [evos_backend.dart](../lib/services/evos_backend.dart), [supabase_options.dart](../lib/supabase_options.dart) | Sign-in (through `PhoneLogin`), settings, subscription status, the two payment functions and the house-plan functions. `SupabaseEvosBackend`, or `UnconfiguredEvosBackend` (test mode) with no project |
| `PaymentGateway` | [payment_gateway.dart](../lib/services/payment_gateway.dart), [PaymentsChannel.kt](../android/app/src/main/kotlin/com/spacewire/evos/payments/PaymentsChannel.kt) | Cashfree UPI AutoPay, or the simulated stand-in |
| `PhoneLogin` | [phone_login.dart](../lib/services/phone_login.dart), [backend_failure.dart](../lib/services/backend_failure.dart) | The app's own sign-in on the device: sends and checks the code, keeps and renews the session, exchanges an older Supabase Auth session once |
| `HouseHomeScreen`, `HouseActions` | [lib/house/](../lib/house/) | The home screen for everyone signed in, and the calls that make and change its plans and costs ([house_providers.dart](../lib/house/house_providers.dart)) |
| `OnboardingStore` | [onboarding_store.dart](../lib/services/onboarding_store.dart) | The stage, the session and the last settings, on the device |
| `RemoteConfig` | [remote_config.dart](../lib/models/remote_config.dart) | The settings, with defaults and parsing |
| `OnboardingState` | [onboarding.dart](../lib/models/onboarding.dart) | The stage, the review-account flag, and their JSON form |
| `OnboardingController`, `RemoteConfigController`, `PhoneAuthController`, `PurchaseController` | [providers.dart](../lib/providers.dart) | Stage and entitlement; settings; sending and checking the code; starting the subscription |
| `BrandShell`, `BrandLogo`, `BrandHeader` | [brand.dart](../lib/widgets/brand.dart) | Apply the backend's name and colour to every screen; draw the logo |
| `AppGate` | [app_gate.dart](../lib/screens/app_gate.dart) | Root widget; renders the screen for the current stage |

### Per-source app identity: the `webview_sources` table

The whole app face can depend on where the install came from. A Play link tagged `utm_source=filmyface` makes the app use the name, logo, theme colour, paywall fields, login carousel and prices saved for `filmyface`, instead of the global `app_config` values — one install source behaves like a separate white-label app.

**Phase A (2026-10-24): visual identity.** Name, logo, colour, every paywall field, the login carousel and (until 2026-12-14) `webview_url`.

**Phase B (2026-10-24): plan and prices.** `cashfree_trial_amount`, `cashfree_recurring_amount`, `cashfree_plan_id`, `plan_name` are now per-source columns too. The paywall *display* reads them through the same overlay as everything else; the amount a customer is *charged* is read **server-side** by `create-cashfree-subscription` (`loadAppConfig(installSource)` → `applySourcePricing`, best-effort, global price on any error). The device sends only its install source in the request body, never an amount, so display and charge both come from the same table row and cannot drift.

> **Gotcha (found 2026-10-26): `cashfree_plan_id` beats the inline recurring amount.** `buildPlanDetails()` uses `plan_id` when it is set and ignores `cashfree_recurring_amount`. The global `cashfree_plan_id` is currently set (`plan_1788962992020_…`), so a per-source `cashfree_recurring_amount` changes only the **paywall display**, not the **actual monthly charge** — the Cashfree plan's own amount is charged. To really charge a different recurring amount for a source, give that source its own `cashfree_plan_id` (a Cashfree plan with that amount) **or** blank the global `cashfree_plan_id` so inline amounts are used. The per-source **trial** (authorization) amount is always honoured.

| Column | Meaning |
|--------|---------|
| `source` | The install source, lowercased: the `utm_source` of the Play referrer. Primary key |
| `is_active` | `false` hides the row (the policy returns active rows only), without deleting it |
| one column per app_config key | Named exactly as its `app_config` key (`app_name`, `app_logo_url`, `theme_color`, every `paywall_*` field, `login_slide_images`, `login_slide_titles`, `webview_url`, …). `NULL` = inherit the global value; non-NULL (even empty) = override (empty hides that part) |

Added by migration `20261024120000_webview_source_identity.sql` (Phase A columns) on top of `20261022130000_webview_sources.sql` (the original `source`/`webview_url`/`is_active`). Since 2026-12-14 no screen reads the `webview_url` column; every other column still applies.

How it works:

- **The source is remembered on the device.** `main()` parses the install referrer once (see below), and saves the source (lowercased) in `install_source_v1` (`OnboardingStore.installSource`). It is read on every later launch through `installSourceProvider`, because the paywall/web step comes many launches after the referrer was read.
- **The lookup is one filtered read.** `SupabaseEvosBackend.fetchConfig(installSource)` fetches `app_config` as before, then, for a known active source, reads the one matching `webview_sources` row and overlays **every non-null column** onto the config map (`_applySourceOverrides` → the pure `mergeSourceRow`). The column names are the `app_config` keys, so a column added later needs no read-path change. The client never downloads the whole table.
- **Fallback chain:** the source's active-row column → the global `app_config` value → the field's built-in default. **Except the login slides** (`login_slide_images`, `login_slide_titles`, since 2026-10-31, owner's decision): a matched source shows only its own, and with none set it shows **no carousel**, never the global slides (`_sourceOnlyColumns` in `SupabaseEvosBackend.mergeSourceRow`, mirrored by `mergeRows` in `admin/preview/resolve.js`). Installs that match no row keep the global slides. An unattributed install (`unknown`, organic, or a phone with a work account that makes Play strip the referrer) always gets the global settings.
- **Best-effort.** The `webview_sources` read is wrapped so a missing table/row or any error just leaves the global settings; the rest of the config is never lost.
- **Cached like the rest of the settings.** The resolved, overlaid rows are saved in `evos_config_v1`, so the next launch is instant and offline-correct (the source does not change after install).

**Writing the table — the admin panel.** The table has no anon/authenticated write policy; it is written only through the `admin-source-config` edge function (service role), gated by the `x-admin-secret` header against the private `app_config.admin_panel_secret` row (blank = locked). The function only writes the allowlisted columns in `supabase/functions/_shared/source_config.ts` — secrets are not columns of this table and can never be injected. The standalone static panel lives in `admin/` (see its README). Since 2026-10-31 it shows a live 360×800 phone preview of all six onboarding screens (sign-in, code, paywall, UPI sheet, processing, web page) that follows the field being edited; it reads the settings with a JS port of `RemoteConfig.fromRows` (`admin/preview/resolve.js`), so a change to `fromRows` or to an onboarding screen must be mirrored there.

### The Play Store referrer

> **Testing:** use a phone with **no work or Google Workspace account** signed in. If any account on the device is enterprise-managed, Play resets the referrer to `utm_source=(not%20set)&utm_medium=(not%20set)`, even when a personal account is the active one in Play (found 2026-10-22). Mixpanel's `install_referrer_raw` and `referrer_click_recorded` show what Play sent.

A Play Store link can carry a `referrer` parameter. Play keeps it through the install and hands it to the app afterwards. Since 2026-10-22 it decides nothing: when it contains `flow=onboarding` the app sends `Deep Link Opened` with `after_install: true`, and that is all. Campaign parameters can sit alongside it: `referrer=utm_source%3Dmail%26flow%3Donboarding`.

- **No plugin.** [MainActivity.kt](../android/app/src/main/kotlin/com/spacewire/evos/MainActivity.kt) exposes Google's Install Referrer library on the channel `com.spacewire.evos/install_referrer`.
- **Read in `main()`, before `runApp`,** with a 3-second limit.
- **Read until settled.** An answer with any content sets `install_referrer_checked` on the device. An empty answer (seen on every Play install on 2026-10-22) is counted in `install_referrer_attempts` and asked for again on the next launch, up to 5 launches. A failed read (no Play Store, timeout) is not counted and is tried again on the next launch.
- **Encoded or not.** `flow%3Donboarding`, a referrer handed over still encoded, is accepted too.
- **Reported.** `Install Attributed` (once, when the answer is final) carries Play's raw answer and whether Play recorded a link tap, so Mixpanel shows what Play actually sent ([10-analytics.md](10-analytics.md)).
- **Two readings of one string.** The raw `utm_source` is saved as `install_source_v1` and picks the `webview_sources` row (unchanged). The attribution model (`Attribution`, below) reads the same referrer for analytics. A Meta ad click arrives as `apps.facebook.com`, which matches no row today.
- **Android only.** On iOS the read returns nothing, and there is no equivalent App Store mechanism.

An install that did not come from a link returns Play's default, `utm_source=google-play&utm_medium=organic`.

### Ad attribution

Which ad brought each user, on every Mixpanel event and on their `profiles` row. Team guide: [DEEPLINK_GUIDE.md](DEEPLINK_GUIDE.md). Built 2026-10-31. **Backend deployed 2026-10-31; the app side is not released.**

- **One model:** [attribution.dart](../lib/models/attribution.dart). `install_source` is `meta`, `google_ads`, `organic`, `other` or `unknown`; `utm_campaign`/`utm_term`/`utm_content` are campaign, ad set and ad; `campaign_id`/`adset_id`/`ad_id` are text. Read from the Play referrer, from a link's query (`utm_*`, `gclid`, `gbraid`, `wbraid`, `gad_campaignid`), or from a decoded Meta ad.
- **First launch:** `main()` records the install (`recordInstallAttribution`) when Play's answer is final. A Meta ad click is only `meta` at that point.
- **After the first frame:** [AttributionService](../lib/services/attribution_service.dart) `start()` sends the **whole** referrer of a Meta ad click to `meta-install-referrer` (a cut copy loses the nonce). No answer (offline, 5xx, or 401/403/404/408/429, which describe the deployment) is retried on later launches, up to 5; any other 4xx or a decoded ad settles it. An install made by an older version reads its referrer once after the update. Non-Meta referrers never reach the backend.
- **Latest and first.** The latest ad (last touch) is the super properties and the profile's `utm_*`; a link with `utm_*` replaces it, an organic one never does, and a Meta ad decoded late fills in only the nameless `meta` entry it left. The first touch is set once (`first_*`, `people.setOnce`).
- **Saved on the server** through `save_user_attribution` after sign-in (`syncToServer(newSignIn: true)`) and whenever the latest ad changes for a signed-in user. Skipped for the review account. Only a change since the last save is sent; a failure is retried next launch.
- **Server events** read the ad from `profiles` (see [10-analytics.md](10-analytics.md#server-events)).
- **Meta anon id (built 2026-11-02, migration pushed):** on the same `newSignIn` sync, the app also reads the Facebook SDK's per-app-install GUID (`AppEventsLogger.getAnonymousAppDeviceGUID`, method channel call `metaAnonId`) and saves it to `profiles.meta_anon_id` through the RPC `save_meta_anon_id`. This is not an ad field; it exists so `cashfree-webhook` can send Meta a server-side `Subscribe` event for the user's first real monthly debit (the app is closed when it happens, so it cannot log the event itself) and have Meta match it back to the install. See [10-analytics.md](10-analytics.md#facebook-meta-events).

### Receiving the direct link

Links change nothing on screen since 2026-10-22, but are still received and reported. No plugin is used. Flutter already delivers links, and `DeepLinkService` reads them:

- **Cold start:** the link is the platform's initial route name.
- **While running:** the link arrives through `WidgetsBindingObserver.didPushRouteInformation`.

Two framework behaviours shape the code, and both are easy to break:

- **`DeepLinkService.start()` must run before `runApp`.** Flutter asks observers in registration order and stops at the first that handles the link. `WidgetsApp` registers its own, which pushes the link as a named route. Registering first keeps links out of the Navigator.
- **`MaterialApp` has no `home`.** With `home`, a cold-start link makes the Navigator try to push the URL as a route and report an error. [main.dart](../lib/main.dart) uses `onGenerateInitialRoutes` and `onGenerateRoute` to always start on the single `AppGate` route. Flutter does not allow `home` and `onGenerateInitialRoutes` together.

### What is stored on the device

These keys in `shared_preferences` (and the referrer and attribution keys listed after the table):

| Key | Holds |
|-----|-------|
| `onboarding_v1` | `{"stage": "paywall"}`. One of `signIn`, `paywall`, `web`, `notes`; `"review": true` for the review account (always with `notes`). Older builds also saved `"direct": true` |
| `app_language_v1` | The app's language (since 2026-12-16): an `AppLanguage` code, `hi`, `hinglish`, `en`, `mr`, `te`, `ta`, `kn` or `ml`. Missing on a fresh install, which then opens on the language screen. Kept through log-outs |
| `house_language_v1` | Read only, by builds since 2026-12-16: the house screens' `hi` or `en` from before, used when `app_language_v1` is missing (same codes), so an updated phone keeps its language and is not asked |
| `evos_session_v1` | The session as JSON: the access and refresh tokens from `phone-login` (2026-12-14), or a Supabase Auth session saved by an older build |
| `evos_config_v1` | The public settings as last fetched |
| `pending_phonepe_mandate_v1`, `pending_phonepe_period_v1` | The PhonePe mandate last opened and not settled yet, and its plan period. Checked when the paywall opens, for 48 hours. Removed when its answer is final, when access starts and on sign-out |

- The stage is loaded before `runApp`, so the first frame is already the right interface.
- A missing, corrupt or unrecognised stage decodes to `signIn`: signing in again is always safe.
- The `notes` stage belongs to the review account only. Stages saved by older builds: `notes` without `review` decodes to `web`; `maintenance` decodes to `web`; `inactive` (the old notes app), `details` and `member` to `signIn`.
- A stage past sign-in with no session on the device is shown as sign-in. The review account has a session too, so this check applies to it normally: if the session dies, it signs in again and lands back on the home screen.
- The mobile number and the code are never stored. Clearing the app's data removes all of these, and `install_referrer_checked`, `install_referrer_attempts`, `install_source_v1` and the attribution keys: `attribution_latest_v1`, `attribution_first_v1` (JSON of `Attribution`), `attribution_synced_v1` (the last one saved on the server), `attribution_install_here_v1`, `meta_referrer_settled_v1`, `meta_referrer_attempts_v1`. Native code keeps its own copy of the latest and first ad (`analytics_install_source` preferences) so a Mixpanel reset does not lose them.
- Each step is reported to analytics, without the number or the code. The events are in [10-analytics.md](10-analytics.md#onboarding).

## Setting up the backend

The project is `sqvlgiqypqvjykczuhgz` (`https://sqvlgiqypqvjykczuhgz.supabase.co`), created 2026-10-13, and its URL and publishable key are the defaults in [supabase_options.dart](../lib/supabase_options.dart). **Done on 2026-10-13: steps 1 to 5** (linked, both migrations applied, four functions deployed, Send SMS hook set, Phone enabled, SMS rows filled with CashAlert's values). **Not done: the Cashfree part of step 6, and step 7.** All of them change a live project and need the owner's go-ahead. The Supabase CLI is at `~/.local/bin/supabase` and is logged in to the account that owns the project.

**Half done (2026-12-14): the rollout of the app's own sign-in and the home screen.** Steps 2 and 3 were done on 2026-12-14, on the owner's instruction ("deploy the database and backend changes"); step 1 was done later the same day (the secret was first checked against the project's legacy `anon` key), and the review number was then signed in and used against the Data API, the gateway and `house-generate` as a live check. Steps 4 and 5 were done that evening. Step 6 remains:

1. Set the function secret `PHONE_LOGIN_JWT_SECRET` to the project's legacy JWT secret. Without it, `phone-login` signs nothing.
2. Push `supabase/migrations/20261214120000_phone_login.sql` and `supabase/migrations/20261214130000_house_plans.sql`.
3. Type-check, then deploy `phone-login`, `house-generate`, `create-cashfree-subscription` and `verify-cashfree-subscription`. Run `deno check` on each first; `supabase functions deploy` does not type-check.
4. Test with the review number 9931133385 on a normal build: no SMS, the code `123456`, then the home screen.
5. Set `phone_login_enabled` to `'true'`. Until then only the test phones can sign in.
6. Replace the nine placeholder rates in `house_rates` with the owner's rates. Set `openrouter_api_key` (and `openrouter_model`, if not the default) only when wishes and change requests should go to the AI.

`sms-hook` and Supabase Auth stay as they are: app versions installed before 2026-12-14 still sign in through them.

[tool/setup_backend.sh](../tool/setup_backend.sh) does steps 1, 2 and 5: `deploy` links, pushes the schema and deploys the four functions; `check` reports, read-only, what the project has. The SMS settings are four `app_config` rows, not function secrets, so there is nothing to push for them. (`secrets` pushes an optional `supabase/functions/.env`; a secret is used only when its row is empty.)

1. **Link the project:** `supabase link --project-ref sqvlgiqypqvjykczuhgz`.
2. **Apply the schema:** `supabase db push`.
3. **Deploy the functions** (step 5 below, done by the script) so the hook has a URL to point at.
4. **SMS** (for app versions before 2026-12-14, which sign in through Supabase Auth). (The Phone provider form will not save with empty Twilio fields; any placeholder text works, and the hook makes them unused.) Authentication → Hooks → Send SMS hook → HTTPS, `https://sqvlgiqypqvjykczuhgz.supabase.co/functions/v1/sms-hook`; save and copy the secret. Authentication → Sign In / Providers → Phone → enable. Then fill four `app_config` rows: `fast2sms`, `fast2sms_dlt_sender_id` and `fast2sms_dlt_te_id` with the values from CashAlert's `app_config`, and `send_sms_hook_secret` with the secret just copied. With CashAlert's template the SMS wording is CashAlert's until Evos has its own DLT template.
5. **Deploy the functions:** `supabase functions deploy` for each of `sms-hook`, `create-cashfree-subscription`, `verify-cashfree-subscription`, `cashfree-webhook`. Type-check first with `deno check <fn>/index.ts` (Deno is installed at `/opt/homebrew/bin/deno`; `supabase functions deploy` bundles via esbuild and does not type-check).
6. **Fill in `app_config`:** `cashfree_app_id`, `cashfree_secret_key`, `customer_email_domain`, and the brand and paywall rows. Leave `cashfree_environment` as `sandbox` until tested.
7. **Cashfree dashboard:** enable Subscriptions, add the webhook URL `https://<ref>.supabase.co/functions/v1/cashfree-webhook`, and ask Cashfree to whitelist the package `com.spacewire.evos` for production.
8. **Build the app.** Nothing to pass: a plain `flutter run` or `flutter build` uses this project. The publishable key is safe to ship; row-level security is what protects the data. To point a build at another project:

   ```sh
   flutter run \
     --dart-define=SUPABASE_URL=https://<ref>.supabase.co \
     --dart-define=SUPABASE_ANON_KEY=<publishable key>
   ```
9. **Nothing to set for the home screen.** `webview_url` is no longer read (2026-12-14).

The Play Store reviewer needs nothing here beyond the rollout above: the review number is signed in by `phone-login` (see [The review account](#the-review-account)).

## House plans backend

The home screen's plans and costs are made by the `house-generate` edge function ([functions/house-generate/](../supabase/functions/house-generate/index.ts)) with the shared modules in [_shared/](../supabase/functions/_shared/) (`house_*.ts`). **Nothing is pushed or deployed yet (2026-12-14).** The app calls it through `EvosBackend` (`houseQuota`, `houseSessions`, `makeNaksha`, `changeNaksha`, `makeKharcha`); a refusal comes back as a `HouseFailure`.

- **Actions** (a POST with a JSON body, and the user's token checked by `authenticatedUser`): `quota`; `naksha` with `inputs` (a new plot) or `session_id` (a plot that has only a cost); `regenerate` with `session_id` and `changes`; `kharcha` with `session_id` or `inputs`.
- **Who may use it:** `naksha`, `regenerate` and `kharcha` need a live subscription (the same rule as `has_active_subscription`, read from `profiles`) or a login test phone (the review number). Anyone else gets `subscription_required` (403), and nothing is spent; the app then asks the server again and shows the paywall. `quota` needs only a sign-in.
- **Refusals** are `{ error }` replies, some with a `field` or the `quota`: `subscription_required`, `invalid_input`, `daily_limit`, `too_many` (a cost sheet for a new plot beyond the day's cap of 40), `changes_unavailable` (no AI key), `changes_failed` (the AI gave no answer; the plan is given back), `changes_not_applied` (the AI answered but nothing could be drawn; the plan is **not** given back, so the wording of a request cannot be used to make free paid AI calls), `has_plan`, `no_plan`, `not_found`, `rates_unavailable`, `generate_failed`.
- **Quota.** A new plan and a change each take one of the user's `house_daily_limit` plans for the India-time day (`house_take_quota`), and a failed one gives it back (`house_return_quota`). A cost takes no plan.
- **Layout is our code, not the AI.** [house_program.ts](../supabase/functions/_shared/house_program.ts) decides the rooms a plot gets by rule. [house_layout.ts](../supabase/functions/_shared/house_layout.ts) packs them in bands from the road to the back: small rooms in a column or boxed into a back corner of a main room, the stairs in the same front corner on every floor, one door into every room. The AI never places walls.
- **The AI is asked only for wishes or a change.** A plain form is planned by the rules and costs nothing. [house_ai.ts](../supabase/functions/_shared/house_ai.ts) builds the prompt (the pincode is left out), checks and tidies the answer, and falls back to the rules on any failure. [house_ai_openrouter.ts](../supabase/functions/_shared/house_ai_openrouter.ts) is the only file that calls OpenRouter, with the model from `openrouter_model`. An answer that came but is no use (not JSON, cut off, filtered) counts as a paid call; an HTTP error, a provider error or a timeout (45 s) counts as no answer.
- **Cost.** [house_cost.ts](../supabase/functions/_shared/house_cost.ts): plot width times depth times floors, times the rate from `house_rates` for the quality and scope, split by fixed percentage shares. The total is rounded to 1,000 rupees with a ±10% range.
- **Storage.** `house_sessions` holds each plot's form, its status, its plan and its cost, and whether the plan came from the AI or the rules (`naksha_source`). A signed-in user can read their own rows and nothing else; only the function writes. The app reads the 30 most recent.
- **Settings** are the private `app_config` rows in [the table above](#settings-the-app_config-table): `house_daily_limit`, `openrouter_api_key`, `openrouter_model`. The rates are the table `house_rates`.

### The realistic picture (removed)

An AI picture of the house, made from the plan through OpenRouter's image model, was built, deployed (`house-generate` v7), tried once (1 picture) and removed on 2026-12-17 at the owner's request; the house pack (a PDF made on the phone, no server call) is offered instead. `house-generate` again answers only `quota`, `naksha`, `regenerate` and `kharcha`; `render` and `render_quota` are refused like any unknown action (400 `invalid_request`). The database side goes with migration `20261217140000` (see the migrations table). The story is in [HOUSE_3D_PLAN.md](HOUSE_3D_PLAN.md#as-built-step-2).

## Platform setup

### Android

**Play Store link.** Nothing to configure in the app. The install referrer only exists for installs that go through Play, so it can be tested only with a build on a Play testing track (internal testing or internal app sharing), opened through a link with the `referrer` parameter. A build installed with `adb` or `flutter run` always reports an organic install.

**UPI apps.** [AndroidManifest.xml](../android/app/src/main/AndroidManifest.xml) lists the four UPI packages under `<queries>`. Android 11 and later hides any app not listed there, so the list must match `UPI_APPS` in `PaymentsChannel.kt`.

**Direct link: the one to share with the team** while the app is not on Play: `https://notes-f36b3.web.app/onboarding`. The manifest declares an `autoVerify` intent filter for it; the host must equal `kDeepLinkHost` in [deep_link_service.dart](../lib/services/deep_link_service.dart).

The domain is Firebase Hosting of the `notes-f36b3` project. The site to deploy there is in the repository, **not yet deployed** (as of 2026-10-14 the domain answers "Site Not Found"):

| File | Purpose |
|------|---------|
| [firebase.json](../firebase.json), [.firebaserc](../.firebaserc) | Hosting config. `appAssociation` is `NONE` so Hosting serves our own `assetlinks.json` instead of generating one |
| [web_links/.well-known/assetlinks.json](../web_links/.well-known/assetlinks.json) | Tells Android the link belongs to `com.spacewire.evos` signed with Google Play's app signing key (`4A:2D:5C:…`, what installs from Play carry), the upload key (`C3:40:52:…`, release builds installed by hand) and this machine's debug key (`D3:D7:62:…`). With it, the link opens the app with no question asked |
| [web_links/onboarding/index.html](../web_links/onboarding/index.html) | What a browser shows when the app is not installed (or the domain is not verified): one "Get Evos" button, a Chrome `intent://` URL naming the package. Installed, it opens the app on `/onboarding`; not installed, Chrome opens Play's page for the app and passes `S.market_referrer` as the install referrer. The page asks the user to come back and tap again after installing, because Play withheld the referrer on every test install (2026-10-22). Tested on the test phone against the live Play build on 2026-10-22, served from this Mac: both branches worked and the second tap opened onboarding |

Deploy, once, from the repository root: `brew install firebase-cli`, `firebase login`, `firebase deploy --only hosting`. Android verifies the domain when the app is installed, so a phone that installed the APK before the deploy needs to reinstall it (or `adb shell pm verify-app-links --re-verify com.spacewire.evos`).

Until then, a tester on Android 12 or later can approve the domain by hand, once: Settings → Apps → Ghar AI → Set as default (Open by default) → Add link → tick `notes-f36b3.web.app`.

The file it serves, at `https://notes-f36b3.web.app/.well-known/assetlinks.json`:

```json
[{
  "relation": ["delegate_permission/common.handle_all_urls"],
  "target": {
    "namespace": "android_app",
    "package_name": "com.spacewire.evos",
    "sha256_cert_fingerprints": [
      "4A:2D:5C:C1:47:55:AF:2E:E5:09:76:5B:27:72:98:AA:CD:37:C6:FE:FA:35:9F:DC:30:5A:DD:68:D7:73:9E:55",
      "C3:40:52:4B:EB:71:07:05:F5:4C:D7:BA:CD:0E:E9:B2:2A:6E:B5:4A:B0:4C:2B:61:4A:AF:69:10:89:83:87:10",
      "D3:D7:62:74:68:BB:CE:E9:E8:FF:92:7D:FA:05:7B:50:1B:7B:BD:6A:14:E0:5C:BA:7B:8E:03:CE:E0:B9:30:96"
    ]
  }
}]
```

In order: Google Play's app signing key (read with `adb shell pm get-app-links com.spacewire.evos` from a Play install; also in Play Console → Test and release → App integrity), the upload key (read from the signed `.aab` with `keytool -printcert -jarfile`), and this machine's debug key. Without Play's key, links never open an app installed from Play. Add each developer's debug key if they need verified links.

It is not needed for the Play Store route. With adb, the domain can also be approved on a device directly:

```sh
adb shell pm set-app-links-user-selection --user cur --package com.spacewire.evos true notes-f36b3.web.app
```

Then open the link:

```sh
adb shell am start -a android.intent.action.VIEW -d "https://notes-f36b3.web.app/onboarding"
```

### iOS

Not configured. The payment code is Android-only: on iOS the paywall would find no UPI apps. The phone sign-in and the home screen have no iOS-specific code but have never been built for iOS. The Google sign-in URL scheme was removed from `Info.plist` on 2026-10-22.

## Tests

- [onboarding_logic_test.dart](../test/onboarding_logic_test.dart): link and referrer matching, stage encoding including older builds' values and the review flag, the mobile-number rules, and `RemoteConfig` parsing and fallbacks.
- [phone_login_test.dart](../test/phone_login_test.dart): the device side of the sign-in, with a fake `phone-login` function.
- [upi_apps_channel_test.dart](../test/upi_apps_channel_test.dart): how `PaymentsChannel.kt`'s `upiApps` answer is read (package, name, icon bytes; no icon; a failure lists no app).
- [onboarding_flow_test.dart](../test/onboarding_flow_test.dart): widget tests that pump the real `NotesApp`: a plain launch and links (reported, nothing else), the number and code screens (validation, failure, retry, wrong code, resend, change number), the review number (no SMS, the fixed code, onto the home screen with no paywall and no subscription check), a direct Play install (an ordinary number onto the home screen with a real session; a tracked-source or never-resolved install still sees the paywall; log out really signs out; persistence across a restart), the paywall (backend text, icons, prices and colour, the video card's size, the "Paying with" row (icon or letter, change in the sheet, Pay Now pays with it), success, decline, cancel, pending, already subscribed), and restarts (lapsed subscription, missed payment, offline, refused session, older builds' stages).
- [house_flow_test.dart](../test/house_flow_test.dart) and [house_models_test.dart](../test/house_models_test.dart): the home screen (the form, the plan and the cost, changes, History, Settings and the language) and the models it reads from the server.
- [analytics_test.dart](../test/analytics_test.dart): the events the flow sends, in order, and that neither the number nor the code is among them.
- [support/harness.dart](../test/support/harness.dart): the fake backend, fake gateway and launch helper the widget-test files share.
- Edge functions: `/opt/homebrew/bin/deno test --allow-net --allow-env supabase/functions/_shared/` (165 tests on 2026-12-15), including the house and phone-login rules.
- [onboarding.yaml](../.maestro/flows/onboarding.yaml) and [review_account.yaml](../.maestro/flows/review_account.yaml): the whole journey in test mode, and the review account, on a device. Rewritten 2026-12-14 for the home screen; not run on a device since.

The flutter test total is 307 (2026-12-14).

## What is not verified

- **The 2026-12-14 change, against a server.** The migrations are pushed and the functions deployed (2026-12-14). Seen on the live project: the tables, policies, grants and private rows as written; `house_take_quota` giving 1, 2, then -1 for a limit of 2 and 1 after a refund (in a block that was rolled back); each function refusing a call with no token or a forged one. Not seen: `phone-login` answering a real request (the code, the limits, the refresh rotation, the 72-hour grace), the review number signing in through the server on a normal build, the home screen's plans made by the server, an AI call (no key set), and the rates (placeholders). The tests cover the rules with fakes.
- **Sign-in on the live project, the old way (2026-10-13, Supabase Auth).** Working on the test phone: the settings fetch, a code sent and verified for a new number, the session saved, the paywall reached. Not seen then: a returning number, a wrong or expired code from the real server, resend, a session restored after a restart or refreshed after it expires, log out, and the status check answering "subscribed". The new path has not been run at all.
- **The three Cashfree functions.** Deployed, which means they bundled, but none has handled a real request. `sms-hook` has.
- **A real payment.** `CashfreePaymentGateway` and `PaymentsChannel.kt` compile and the app builds with the SDK, but the Cashfree sheet has never been opened from this app, in sandbox or production. That `action_cancelled` is the SDK's code for a user cancel was read from the SDK's classes, not observed.
- **A backend-supplied logo, preview picture, preview video or carousel image.** Only the letter tile has been seen on a device. The carousel is covered by widget tests (slides, auto-advance, swipe, keyboard, slow first launch), and was seen on the test phone from a fresh install on 2026-10-21 with the backend's placeholder images. The video's failure path is covered by a widget test; playback is not.
- **The home screen on a phone.** The form, the drawing, the change sheet, History, Settings, the language and the share sheet have not run on a device. Test mode shows sample plans only.
- **A Play Store referrer reaching the app.** Tried on 2026-10-22 on the live build: Play withheld it every time; see [07-known-issues.md](07-known-issues.md#deep-link-onboarding). It matters for attribution and the per-source identity and price.

## Open items

Listed in [07-known-issues.md](07-known-issues.md#deep-link-onboarding).

## App updates

The app runs Google Play's own in-app update screens, switched from `app_config` with no app release. The app adds no dialog, banner or text of its own.

- **Forced** (Play's immediate update): `update_min_version_code` above the installed versionCode. The user cannot use the app until they update, including on the sign-in screen. If they back out of Play's screen it opens again, unless it closed in under a second (Play closed it itself), so it cannot loop.
- **Optional** (Play's flexible update): `update_flexible_enabled` = `true` and Play has a newer version. Offered when the app returns to the foreground (never at launch), at most once per 24 hours (a clock set back counts as a day gone), downloads in the background. A downloaded update is installed at the next app open, or once the whole app has been in the background for 30 seconds, never while it is in use. This holds even if the switch was turned off since.
- **Never forces what Play cannot deliver:** a staged rollout that has not reached the phone, a Play version below the minimum, or immediate updates not allowed all let the user in (falling back to the optional offer if it is on).
- **Fails open everywhere:** no Play Store, a debug or sideloaded install (`ERROR_APP_NOT_OWNED`), a 3-second timeout, a network error, a backend outage or a bad value all leave the app working normally. The policy is read without sign-in, timed out at 3 s and cached in memory for 1 hour.
- **While Play installs an update, the app process is stopped for a few seconds.** Nothing time-critical (for example a payment waiting on the UPI app's return) should be started right before a forced check; a forced update does not wait for one.
- **Roll out:** upload version N and N+1 to the internal testing track (or use internal app sharing), install N from Play, then set `update_min_version_code` to N+1's versionCode (forced) or `update_flexible_enabled` to `true` (optional). To roll back, set them to `0` and `false`.

Code: [update_decision.dart](../lib/models/update_decision.dart) (the rules, a pure function), [app_update_controller.dart](../lib/services/app_update_controller.dart), [update_lifecycle.dart](../lib/widgets/update_lifecycle.dart) (the launch check before the first screen, capped at 2.5 s, and a check on each return to the foreground). Events: [10-analytics.md](10-analytics.md#app-updates).
