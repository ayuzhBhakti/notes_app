# Analytics

The app reports to three services: **Mixpanel** (every product event), the **Facebook (Meta) SDK** (installs, app opens and the few events ads are measured on) and, since 2026-12-16, **Google Analytics for Firebase** (every Mixpanel event under a Firebase name, Firebase's own automatic events, and a few of Google's recommended events; see [Firebase events](#firebase-google-analytics-events)). Since 2026-10-31 the **backend also sends Mixpanel events** for what only the server sees (monthly debits, failed debits, cancellations). This document lists every event, what triggers it and what it carries. Written from the code as of 2026-10-31. If you add, rename or remove an event, update this file in the same change. How to follow a user from an ad to a payment is in [DEEPLINK_GUIDE.md](DEEPLINK_GUIDE.md).

**Both services are configured** (keys added 2026-10-21): Mixpanel project token and the Facebook app "evos" (`2015134735846694`). Debug and release builds report to the same project and app. See [Configuration](#configuration).

## How it is built

```mermaid
flowchart LR
    Screens["Controllers and screens"] --> Analytics["Analytics<br/>lib/services/analytics.dart"]
    Analytics --> Channel["method channel<br/>com.spacewire.evos/analytics"]
    Channel --> Kotlin["AnalyticsChannel.kt"]
    Kotlin --> Mixpanel["mixpanel-android 8.2.4"]
    Kotlin --> Meta["facebook-core 18.3.0"]
```

- [analytics.dart](../lib/services/analytics.dart) has one method per event, so the whole list is in one file. Nothing else builds an event name.
- The native SDKs are used directly from Kotlin over a method channel, the same way the install referrer is read, instead of through two Flutter plugins. The Kotlin is in [android/app/src/main/kotlin/com/spacewire/evos/analytics/](../android/app/src/main/kotlin/com/spacewire/evos/analytics/).
- Calls are fire-and-forget. Nothing waits for analytics, and a failure in it is swallowed: it can never stop a screen from working.
- **Android only.** On iOS every call is dropped before it leaves Dart.
- Event names are Title Case. Property names are snake_case.

## Configuration

All three keys are in [analytics_keys.xml](../android/app/src/main/res/values/analytics_keys.xml). They are public by design (they ship inside every APK), so the file is committed.

| Key | Where to get it |
|-----|-----------------|
| `mixpanel_token` | Mixpanel: Project settings, Project token |
| `facebook_app_id` | developers.facebook.com: the app, App settings, Basic |
| `facebook_client_token` | developers.facebook.com: the app, App settings, Advanced |

While a key is still its placeholder (`YOUR_MIXPANEL_TOKEN`, `YOUR_FACEBOOK_APP_ID`, `YOUR_FACEBOOK_CLIENT_TOKEN`), that SDK is never started. The Facebook SDK needs both of its keys. `AndroidManifest.xml` also sets `AutoInitEnabled` and `AutoLogAppEventsEnabled` to `false`, so an unconfigured build does not contact Facebook at all; [MetaSdk.kt](../android/app/src/main/kotlin/com/spacewire/evos/analytics/MetaSdk.kt) switches both back on once the keys are real.

Use a Mixpanel project and a Facebook app made for this app. Do not paste in another app's keys: its events would be mixed with this app's.

To register the Android app in that Facebook app (App settings, Basic, Add platform, Android), give it:

| Field | Value |
|-------|-------|
| Package name | `com.spacewire.evos` |
| Class name | `com.spacewire.evos.MainActivity` |
| Key hash, release (upload key, `CN=Spacewire`) | `QkzkxxTG+N0r4LO1EhaGeMzA12A=` |
| Key hash, debug (this machine's debug keystore) | `ZxzUG7wUg2IIqMRyqMrtOtw72dM=` |

Both hashes were computed on 2026-10-21 from the signed APKs with `apksigner verify --print-certs` (SHA-1 in hex, converted to Base64). Once Play App Signing re-signs the app, also add the hash of Play's app signing key: take its SHA-1 from Play Console (Test and release, App integrity) and run `echo <SHA-1 without colons> | xxd -r -p | openssl base64`.

A debug build prints every call to the Flutter console, tagged `[analytics]`, followed by `(NOT sent: the SDK has no key)` when the SDK is off.

The Facebook SDK adds the advertising-ID permission (`com.google.android.gms.permission.AD_ID`) and four `ACCESS_ADSERVICES_*` permissions to the app. Google Play asks about advertising-ID use when a build is uploaded, and the answer is now yes.

## Who an event belongs to

- **Before sign-in**, events sit under an anonymous id that Mixpanel makes for the device.
- **When a phone sign-in code is verified**, the app identifies the person by their Supabase user ID. The phone number is never sent. This is not repeated on later app starts. mixpanel-android 8.2.4's `identify` links the device's anonymous events to that id, but **whether they join into one person depends on the project's ID management setting** (Simplified ID Merge, or the original API with ID Merge on). That has not been checked in the Mixpanel project; see [DEEPLINK_GUIDE.md](DEEPLINK_GUIDE.md#check-that-pre-login-and-post-login-events-join).
- **Server events** use the same Supabase user ID as `distinct_id`, so they land on the same person.
- **The review account (9931133385) is never identified.** It has a server session since 2026-12-14, but every reviewer shares it, so its events stay under the device's anonymous id.
- **At log out**, Mixpanel is reset, so the next person to sign in on that phone starts clean.

## Properties on every event

Set once as super properties.

| Property | Value |
|----------|-------|
| `platform` | `android` |
| `app_version` | The version name, for example `1.0.0` |
| `install_source` | `meta` (a Meta ad, or a link with `utm_source` `meta`/`facebook`/`fb`/`instagram`/`ig`), `google_ads` (a `gclid`, `gbraid` or `wbraid` click id), `organic` (found in the store), `other` (any other `utm_source`) or `unknown` (Play gave nothing usable) |
| `utm_source` | `meta` for Meta, `google` for a Google Ads click without one, otherwise the link's own |
| `utm_medium` | `paid` for Meta and Google Ads, otherwise the link's own |
| `utm_campaign`, `utm_term`, `utm_content` | Campaign, ad set and ad (creative). For a Meta ad click, decoded by the backend from Meta's encrypted referrer |
| `campaign_id`, `adset_id`, `ad_id` | Meta's ids as text (18 digits). For Google Ads, `campaign_id` is `gad_campaignid` when Play passed it |

These are the **latest ad** (last touch): the install's, until a link that carries `utm_*` replaces it. An organic or unknown source never replaces a known ad. They are set during the first launch, and again when the Meta ad is decoded a moment later. Absent fields are left out, not sent empty. They are kept on the phone too ([MixpanelSdk.kt](../android/app/src/main/kotlin/com/spacewire/evos/analytics/MixpanelSdk.kt)), so a sign-out's reset does not lose them. Mixpanel's own automatic events (first open, app updated, session) are switched off.

Until 2026-10-31 these were `install_source` (the raw `utm_source`), `install_medium`, `install_organic`, `install_campaign`, `install_content` and `install_term`. No released build sent them (live Play was still 1.0.1).

## Mixpanel events

30 from the app, and 4 from the backend ([Server events](#server-events)). The five notes events are listed below but no reachable code sends them.

### Install and links

| Event | When it fires | Properties |
|-------|---------------|------------|
| `Install Attributed` | **Once per install**, on the launch where Google Play's answer is final (an empty answer is asked for again on up to 5 launches; the event waits for the last). Not sent again for an install made by an older version and then updated | The attribution properties above. `install_referrer_raw`: Play's referrer as received, cut to 100 characters (Meta's encrypted ad is cut here; the backend gets all of it). `referrer_click_recorded`: `false` when Play recorded no tap on a link. `referrer_attempt`: launches that asked, from 1. `has_gclid` |
| `Meta Ad Attributed` | **Once per Meta ad click install**, when the backend has decoded the ad (normally seconds after the first launch; retried on up to 5 launches while offline). Also sent once for an install made by an older version, on the first launch after the update, while Play still keeps the referrer (90 days) | `utm_campaign`, `utm_term`, `utm_content`, `campaign_id`, `adset_id`, `ad_id` (and `install_source`, `utm_source` `meta`, `utm_medium` `paid`). `publisher_platform`, `platform_position`, `is_instagram` when Meta sent them. `is_new_install`: `false` for the install made by an older version |
| `Deep Link Opened` | An onboarding link reached the app: at launch, while running, or as the Play Store link the app was installed from. Since 2026-10-22 a link changes nothing on screen; this is for attribution | `target`: `onboarding`. `after_install`: `true` for the Play Store link |
| `App Opened` | Every launch, before the first screen | none |

### App updates

Google Play's own update screens, run by `AppUpdateController` as the backend's `update_*` settings say. Android only; never sent on a build Play does not own (debug, sideloaded), where the check fails open.

| Event | When it fires | Properties |
|-------|---------------|------------|
| `App Update Prompted` | Play's update screen was opened | `mode`: `forced` or `optional`. `available_version_code`: the versionCode Play offers. A forced screen reopened after a back-out is not reported again |
| `App Update Answered` | The user left Play's update screen | `mode`, `accepted`: `true` when they went through with it, `false` when they declined, backed out, or it failed |
| `App Update Downloaded` | An optional update finished downloading in the background | none |

### Sign-out

| Event | When it fires | Properties |
|-------|---------------|------------|
| `Signed Out` | "Log out" was confirmed in Settings (the Profile screen, opened from the home screen). Every signed-in account can send it. Mixpanel is reset right after | none |

### House plans

Sent by the home screen ([house_home_screen.dart](../lib/house/house_home_screen.dart), [house_providers.dart](../lib/house/house_providers.dart)). Never the pincode, what the user wrote, or anything from the plan itself: only which step, and how it went.

| Event | When it fires | Properties |
|-------|---------------|------------|
| `House Home Viewed` | The home screen opens. Every launch of a signed-in phone | none |
| `House History Viewed` | The History tab is opened | `plots`: how many plots are listed |
| `House Plot Opened` | A plot is opened from History | `has_plan`, `has_cost` |
| `House Plan Requested` | A plan, a change or a cost is sent to the server | `kind`: `naksha` (a plan), `change` (new choices), `another` (another design of the same choices) or `kharcha` (a cost). `new_plot`. For a new plan, also `choices_set` (how many choices were set rather than left on Auto; since 2026-12-17, replacing `has_notes`), `upper_floors`, `quality` (`basic`, `standard`, `premium`) and `scope` (`full`, `structure`, `finishing`). A change sends only `kind` |
| `House Plan Made` | The server made the plan, change or cost | `kind`, `plans_left` (plans left today), and for a plan `design` (which design of the choices, from 0) and `plan_notes` (how many things the plan could not give). Since 2026-12-17 plans are made by code with no AI, so `by_ai` and `notes_applied` are no longer sent |
| `House Plan Failed` | The request was refused or failed | `kind`, `reason`: the house error's name (`dailyLimit`, `invalidInput`, `changesUnavailable`, `changesFailed`, `changesNotApplied`, `failed`) or the backend's own error code (such as `network` or `signedOut`). Never the message |
| `House Plan Shared` | A plan (as a picture), a cost (as text) or the 3D view (as a picture, since 2026-12-17) went to the share sheet. (`render`, the AI picture's kind, was sent for one day only and is gone with it.) | `kind`: `naksha`, `kharcha` or `model_3d` |
| `House 3D Viewed` | The 3D tab of a plot with a plan was opened (2026-12-17). Once per opening of the tab, from the tap, never from `build`; going back to the tab sends it again. The model is made on the phone: no AI or server call follows | `floors`: how many floors the plan has. `mode`: the view the tab opens in, `dollhouse` (Inside) or `outside`. Firebase: `house_3d_viewed` |
| `House Pack Shared` | The house pack (one PDF of the plot, made on the phone, 2026-12-17) was made and handed to the share sheet, from `house_pack_button` on the Plan or 3D tab. Sent once the PDF is made, before the sheet opens; never from `build`, never awaited. No server or AI call | `floors`: the plan's floors. `pages`: the PDF's pages (2 + floors, + 1 with a cost). `ms`: how long making it took, from the tap. `with_cost`: whether it has the cost page. Firebase: `house_pack_shared` |
| `Profile Viewed` | The Settings screen (the Profile screen) opens | none |

### Notes (no longer sent)

The notes screens were removed on 2026-12-14. The five events below remain as methods on `Analytics`, but nothing reachable calls them. None carried a note's title, body or ID.

| Event | When it would fire | Properties |
|-------|--------------------|------------|
| `Note Created` | A new note is saved | none |
| `Note Updated` | An existing note is saved | none |
| `Note Deleted` | A note is deleted | none |
| `Note Restored` | Undo is tapped after a delete | none |
| `Note Action Failed` | One of the four writes above was rejected | `action`: `create`, `update`, `delete`, `restore`. `reason` |

### Onboarding

None of these carry the mobile number or the sign-in code.

| Event | When it fires | Properties |
|-------|---------------|------------|
| `Phone Entry Viewed` | The mobile-number screen opens, including on return from the code screen and after log out | none |
| `OTP Requested` | "Send code" or "Resend code" is tapped, or "Continue" when the server asks for a code after all. Not sent for a sign-in by number alone | `resend`: `true` from the code screen. `country`: ISO code of the number's country, such as `IN` |
| `OTP Request Failed` | The code could not be sent | `reason` |
| `OTP Verified` | Signed in: the server accepted the code, or (since 2026-12-17, while `login_otp_required` is `false`) the number alone. One event for both, so funnels starting here count everyone. The person is identified just before | `new_user`: `true` when this number had no account. `method`: `otp` (a code) or `number` (the number alone) |
| `OTP Verify Failed` | The code was refused, or the check could not be made; or a sign-in by number alone was refused or failed | `reason`. `method`: `otp` or `number` |
| `Review Account Signed In` | The review number 9931133385 was signed in with its fixed code, and goes to the home screen with no paywall. Not identified, not a Meta registration | none |
| `Language Selected` | A language is confirmed on the language screen: a fresh install's first screen, or Settings' Language row (since 2026-12-16; replaces `House Language Changed`) | `language`: the `AppLanguage` code (`hi`, `hinglish`, `en`, `mr`, `te`, `ta`, `kn`, `ml`). `from`: `onboarding` or `settings` |
| `Paywall Viewed` | The paywall opens | `language`: the app's language code |
| `UPI App Selected` | A UPI app is chosen in the sheet that is not the one chosen last time. Since 2026-12-17 (later the same day) the sheet opens from the paywall's "Paying with" row; Pay Now pays with the app in the row without opening it. The first choice is reported even when it is the app the row already showed (the first installed); only a repeat of the last pick is not. Choosing never pays by itself | `upi_app`: the app's public name, such as `PhonePe` |
| `Checkout Started` | "Pay Now" ("Try Now" before 2026-12-17) is tapped and a UPI app is used | `plan_id`, `upi_app`, `plan_period` (`month` or `week`: the plan the paywall showed), `language` |
| `Subscription Succeeded` | The server confirmed the AutoPay mandate | `plan_id`, `amount`, `currency`, `simulated`, `plan_period`, `gateway` (since 1.0.11: `cashfree` or `phonepe`; absent in test mode) |
| `Checkout Cancelled` | The person backed out of the UPI app | `plan_id`, `gateway` (since 1.0.11; absent when the server had not answered yet) |
| `Checkout Failed` | The payment failed, was still unconfirmed when the app stopped waiting, or could not be started | `plan_id`, `reason` (`mandate_failed`: PhonePe's final refusal), `gateway` (as above) |

- `plan_id` is the backend's `cashfree_plan_id`, or `monthly` when that row is blank.
- `amount` is what was authorised today, the trial price (₹3 by default), not the monthly price. Later monthly debits happen on the server and are sent by the backend as `Payment Succeeded` ([Server events](#server-events)).
- `plan_period` is the plan on screen: `week` only when the server's `my_plan` gave a new user the weekly plan; `month` for everyone else, legacy accounts included. A checkout the server refused because its plan moved since the paywall asked fails with `reason` `plan_changed`.
- `simulated` is `true` only in test mode, a debug build with no backend. Filter on `simulated` = `false` to count revenue.
- A person who taps "Pay Now" but already has a subscription is let in with no `Subscription Succeeded`: nothing was bought.

### `reason` values

A `reason` is a short code, never the error's message, which is free text and can contain an email address. It comes from `errorCode` in [errors.dart](../lib/utils/errors.dart): the Firebase error code (`permission-denied`, `network-request-failed`), the backend's own failure code when it sends one (`cashfree_auth_failed`, `email_domain_missing` and the others listed in [09-deep-link-onboarding.md](09-deep-link-onboarding.md#payment)), otherwise the backend error kind (`network`, `wrongCode`, `tooManyRequests`, `countryNotSupported`, `signedOut`, `server`, `notConfigured`; `plan_changed` for a checkout refused because the plan moved), the payment error kind (`declined`, `pending`, `upiAppUnavailable`, `unsupported`) or, for a decline, Cashfree's own code, or otherwise the name of the error's class (`StateError`).

## Server events

Sent by the edge functions in [supabase/functions/](../supabase/functions/) through [_shared/mixpanel.ts](../supabase/functions/_shared/mixpanel.ts), with the token in the private `app_config` row `mixpanel_token` (blank: nothing is sent). `distinct_id` is the Supabase user ID. **Every server event carries the user's ad**, read from their `profiles` row: `install_source`, `utm_source`, `utm_medium`, `utm_campaign`, `utm_term`, `utm_content`, `campaign_id`, `adset_id`, `ad_id` (whatever is set). They also carry `event_source`: `server`. A failed or slow Mixpanel call is logged and dropped, never failing the payment work.

| Event | When it fires | Properties |
|-------|---------------|------------|
| `Payment Succeeded` | A payment is recorded for the first time in `subscription_payments`: by `cashfree-webhook`, or by `verify-cashfree-subscription` when the app asked first. A repeated webhook sends nothing (and `$insert_id` is the payment id, so Mixpanel drops a duplicate too). When it is the user's first real monthly debit (`plan_type` `monthly`), `cashfree-webhook` also sends Meta a server-side Subscribe event (see "Facebook (Meta) events" below) | `payment_type`: `trial` (the ₹3 authorisation), `auto_renewal` (a monthly debit), `retry` (a debit after a failed one on the same mandate). There is no `manual` in Evos. `plan_type`: `trial` or `monthly`. `amount`, `currency` (`INR`), `via`: `webhook` or `verify` |
| `Payment Failed` | `cashfree-webhook` records a failed debit | `payment_type` (`auto_renewal` or `retry`), `plan_type`, `amount`, `currency`, `via` |
| `Subscription Cancelled` | Cashfree reports the mandate cancelled or paused (the mandate on the profile only) | `cashfree_status` |
| `Subscription Expired` | Cashfree reports the mandate expired or completed | `cashfree_status` |
| `Debit Retry Scheduled` | `on-demand-debits` puts a declined on-demand debit on the retry ladder (only when `debit_retry_enabled` and the period's ladder rows are set) | `source` (`on_demand_debits`), `retry_count`, `amount` (this try), `full_amount`, `discounted`, `max_retries`, `plan_period` (`month`/`week`), `currency`, `failure_type`, `scheduled_for` |
| `Debit Retry Succeeded` | A ladder try is paid | as above, without `scheduled_for` |
| `Debit Retry Failed` | A ladder try is declined | as above, plus `will_retry` |
| `Debit Retry Ended` | The ladder stops for this period | as above, plus `reason`: `after_cycle_end` (past the week's 7 days, or past a month ladder's own span: steps × gap + 2 days), `stale_decline` (a decline settled more than 24 h before the ladder looked at it, so switching the ladder on never reaches back), and the ladder's other stop reasons |

PhonePe (backend live but switched off since 2026-12-29; the `gateway` label on `on-demand-debits` events waits for its deploy; see [PHONEPE_PLAN.md](PHONEPE_PLAN.md)): `Payment Succeeded` and `Payment Failed` from `on-demand-debits` and the PhonePe functions carry `gateway` (`cashfree` or `phonepe`).

On-demand mandates (since 2026-12-16; see [ON_DEMAND_AND_WEEKLY_PLAN.md](ON_DEMAND_AND_WEEKLY_PLAN.md)): `Payment Succeeded` and `Payment Failed` are also sent by `on-demand-debits` (`via`: `on_demand_debits`) and carry `plan_period` (`month`/`week`) and `cadence` (`regular`, or `test_daily` for a test phone), plus `retry_count` on a ladder try. A paid week is `plan_type` `monthly` ("a paid period"); split weeks from months by `plan_period`. Meta `Subscribe` goes on a user's first paid period, once, never for a test cadence.

The trial appears twice for a user: `Subscription Succeeded` from the app (the moment the mandate is approved) and `Payment Succeeded` with `payment_type` `trial` from the server. Count one or the other.

## Profile properties

Set on the person, not on events.

| Property | When |
|----------|------|
| `utm_source`, `utm_medium`, `utm_campaign`, `utm_term`, `utm_content`, `campaign_id`, `adset_id`, `ad_id` | The latest ad, set (`people.set`) whenever it changes and at sign-in |
| `first_utm_source`, `first_utm_medium`, `first_utm_campaign`, `first_utm_term`, `first_utm_content`, `first_campaign_id`, `first_adset_id`, `first_ad_id` | The first ad, set once (`people.setOnce`). A decoded Meta ad fills in the names its own install could not give at first |
| `install_source` | Where the first install came from, set once |

A person identified by phone sign-in has a profile with these properties only: no name, email or phone number is set. The old `install_*` profile properties (set before 2026-10-31) are cleared the next time the latest ad is applied.

## Facebook (Meta) events

The trial and the first monthly debit are two separate Meta events, sent from two different places, so a trial is never counted twice: the app logs the trial client-side the moment it is authorised, and the backend logs the user's first real monthly debit server-side, since the app is closed when it happens. Renewals send nothing to Meta (owner's decision, 2026-12-16, live in `cashfree-webhook` v9; before that every monthly debit was a `Purchase`).

| Event | Sent by | When it fires | Parameters |
|-------|---------|----------------|------------|
| App install, app open (automatic) | The SDK itself | Once it is configured | The SDK's own |
| `fb_mobile_complete_registration` | App (`AnalyticsChannel.kt`) | A sign-in (code or number alone) that created the account | `fb_registration_method`: `phone` |
| `fb_mobile_initiated_checkout` | App | "Pay Now" is tapped and a UPI app is used | `fb_content_id` (the plan), `fb_currency`, and the price as the value |
| `StartTrial` | App, method channel call `metaStartTrial` | A **real** ₹3 trial authorisation succeeds | `fb_content_id`, `fb_currency`, the trial price as `_valueToSum` |
| `Subscribe` | Backend, `cashfree-webhook` via `_shared/meta_capi.ts` (Conversions API for App Events, dataset endpoint) | The user's **first** successful monthly debit (`plan_type` `monthly`) is recorded: once per user, on any mandate (`isFirstMonthlyPayment`); a renewal or a failed read sends nothing. **Only when that first debit charged at least `app_config.meta_subscribe_min_amount` (`499` since 2026-12-29, the same rule as CashAlert's D-78):** a smaller first debit sends nothing, and that user's later debits are renewals, so they never become a Subscribe. Blank or unreadable: no minimum. Lower the row whenever a plan is priced below it | `currency` (`INR`), `value` (the amount Cashfree charged, so whatever price the backend set; the configured recurring amount if Cashfree sent none), `user_data.anon_id` (see below), `event_id` the Cashfree payment id (de-dupes a repeated webhook) |

**A simulated payment sends nothing to Facebook.** Both events carry revenue that ad delivery is optimised on, and a simulated payment is not revenue: `subscriptionSucceeded(simulated: true)` skips `metaStartTrial`, and the webhook only ever sees a real Cashfree payment.

**Matching the server-side Subscribe event to the install.** Meta needs an identifier to attribute the first debit back to the ad, since the request comes from the backend, not the device. The app sends the Facebook SDK's own per-app-install GUID (`AppEventsLogger.getAnonymousAppDeviceGUID`, method channel call `metaAnonId`) to `profiles.meta_anon_id` once per sign-in (`AttributionService.syncToServer(newSignIn: true)`, RPC `save_meta_anon_id`); `cashfree-webhook` reads it back as `user_data.anon_id`. No device advertising id is collected, so there is no new permission or consent prompt. Needs two private `app_config` rows to actually send: `meta_capi_access_token` and `meta_capi_dataset_id` (see [09-deep-link-onboarding.md](09-deep-link-onboarding.md#settings-the-app_config-table)); blank (the default after migration `20261102120000`) means `trackMetaSubscribe` is a no-op.

## Firebase (Google Analytics) events

Added 2026-12-16 (owner's decision), in project `notes-f36b3`, Android app `com.spacewire.evos` (`1:686456708333:android:d9dbcdaaba8921efe700e4`). Seen on the test phone the same day: automatic events and `paywall_viewed` uploaded (HTTP 204). To watch a phone live in DebugView: `adb shell setprop debug.firebase.analytics.app com.spacewire.evos` (`.none.` to stop). Through the FlutterFire plugin `firebase_analytics` 12.6.0 (pinned with the other FlutterFire packages), called from `MethodChannelAnalyticsClient` for the channel methods `firebaseEvent` and `firebaseUser`; `Analytics` builds them, so tests see them through `Recorder` (`firebaseEvents`, `firebaseParameters`, `firebaseUserIds`). Android only, like the rest.

- **Automatic (the SDK's own):** `first_open`, `session_start`, `user_engagement`, `screen_view`, `app_remove`, `app_update`, `os_update`, `app_clear_data`. They need `google_app_id` in the Android resources at process start ([firebase_config.xml](../android/app/src/main/res/values/firebase_config.xml), same values as `DefaultFirebaseOptions.android`; `test/firebase_config_test.dart` keeps the two equal).
- **Every Mixpanel event**, renamed by `firebaseEventName` ([firebase_events.dart](../lib/services/firebase_events.dart)): Title Case to snake_case (`House Plan Made` → `house_plan_made`), a name Firebase logs itself gets `_x`, reserved prefixes get `x_`, at most 40 characters. Properties through `firebaseParams`: bools as `"true"`/`"false"`, text cut to 100 characters, nulls dropped, at most 25. `App Opened` fires before `Firebase.initializeApp`, so it is not in Firebase (`session_start` covers it).
- **Added events:**

| Event | When | Parameters |
|-------|------|------------|
| `sign_up` / `login` | A sign-in: a new account / an existing one | `method`: `phone` (a code) or `phone_number` (the number alone, since 2026-12-17) |
| `begin_checkout` | Pay Now tapped and a UPI app used | `currency`, `value` (the trial price), `plan_id`, `plan_period` |
| `start_trial` | A **real** trial authorisation (never a simulated one) | `currency`, `value` (the trial price), `plan_id`, `plan_period` |

- **The trial is never `purchase`** (owner's decision, 2026-12-16, same as Meta's `StartTrial`), so Firebase's revenue holds no trial. Nothing server-side is sent to Firebase yet: the monthly debit is not in Firebase.
- **User id:** the server's account id (`setUserId`) on a verified code, cleared on sign-out. Never the phone number. The review account is not identified.

## The funnels

Every new user:

`App Opened` → `Install Attributed` → `Meta Ad Attributed` (Meta ad clicks only) → `Language Selected` (fresh installs) → `Phone Entry Viewed` → `OTP Requested` → `OTP Verified` → `Paywall Viewed` → `Checkout Started` → `Subscription Succeeded` → `House Home Viewed`, then from the server `Payment Succeeded` (`trial`, then `auto_renewal` monthly)

`Deep Link Opened` comes after `App Opened` when the install came from an onboarding link. Filter out `Review Account Signed In` sessions to keep store reviewers, who never reach the paywall, (and `Direct Install Signed In`, sent only by versions before 2026-12-14) out of the subscription funnel.

## What has been checked

- **With the real keys (2026-10-21, test phone, test-mode debug build), both services accepted every event sent.** Checked in logcat, not inside Mixpanel or Events Manager:
  - Facebook confirmed the App ID and client token belong together (a Graph API read answered with the app name "evos").
  - Mixpanel: `App Opened`, `Install Attributed`, `Deep Link Opened`, `Phone Entry Viewed`, `OTP Requested`, `OTP Verified`, `Paywall Viewed`, `Checkout Started`, `Subscription Succeeded` (`simulated: true`), `Maintenance Viewed` (since replaced by `Web Page Viewed`, itself removed on 2026-12-14), `Signed Out`, and the `identify` profile update. `/track` and `/engage` both answered `status: 1`.
  - Facebook: `fb_sdk_initialize`, `MOBILE_APP_INSTALL` (first launch after clearing data), `fb_mobile_activate_app` and `fb_mobile_initiated_checkout`, each answered `success: true`. `metaStartTrial` (named `metaSubscribe` before 2026-11-02) was correctly skipped for the simulated payment. `metaCompleteRegistration` did not fire, because test mode's `debug-user` is never a new user.
  - On the first launch after install the SDK logs `GraphRequest can't be used when Facebook SDK isn't fully initialized` about five times (see [05-setup-and-build.md](05-setup-and-build.md#logcat-errors-that-are-expected)). Harmless: the same launch then fetched the SDK settings and sent the install.
- Debug builds log every Facebook request and App Events flush (tags `FacebookSDK.Request`, `FacebookSDK.Response`, `FacebookSDK.AppEvents`), as they already did for Mixpanel (`MixpanelAPI.*`). Logcat cuts long lines at about 4 KB, so a Mixpanel batch's event list looks truncated; the `raw size` line shows the whole batch went.
- Events still queued when the app is killed are kept on the device and sent on the next launch. Maestro's `clearState` deletes them, so a flow that ends with it loses its last minute of events.
- With throwaway dummy keys (2026-10-13, test phone), the earlier onboarding flow reached both SDKs. **The events were then changed** (the details-form events were replaced by the phone and code events) and that check has not been repeated: the current onboarding events are covered by widget tests in [analytics_test.dart](../test/analytics_test.dart) only.
- A real (not simulated) `Subscription Succeeded` and `StartTrial` have never been checked against Facebook directly (only in logcat with dummy keys, 2026-10-13), and have not shipped: the app side is uncommitted.
- **The server-side Meta `Purchase` event was hand-verified live on 2026-11-02** with a manual POST carrying a Meta test event code, after `meta_capi_access_token`/`meta_capi_dataset_id` were filled in by the owner: it caught a real bug (Meta refused the first attempt, HTTP 400 `error_subcode 2804043`, because `app_data.extinfo`'s OS-version slot was blank, which Meta's validator requires non-empty) and, once fixed (a placeholder OS version added) and `cashfree-webhook` redeployed (v5), returned `200` with `events_received: 1`. The test event code did not attach to an active Test Events session, so this one verification call landed as ordinary (non-test) data in the dataset — a single synthetic ₹299 event with a fake `anon_id` that matches no real install. Still not checked: a real Cashfree monthly debit actually reaching this code path end to end, and whether Meta's anon-id-only matching attributes the event to an ad at all.
- **The `House` events, and `Review Account Signed In` (2026-10-22) have not run on a phone.** They are covered by widget tests.
- **The notes events are no longer sent** (see [Notes (no longer sent)](#notes-no-longer-sent)).

## Known gaps

- iOS sends nothing.
- Debug builds will report to the same Mixpanel project and Facebook app as released builds, so test runs will be mixed in with real users. In test mode (a debug build with no Supabase project) `OTP Verified` fires for the stand-in account `debug-user`, which every such phone then shares in Mixpanel.
- If Google Play cannot answer on the first launch, the app asks again on each later launch with no limit, and `Install Attributed` is sent when the answer is final. If Play answers with an empty referrer, the app asks again on up to 5 launches in all. A phone with no Play Store never sends it and never gets the attribution properties.
- An install that happened before the Mixpanel token was set keeps its attribution properties (they are stored on the phone), but its `Install Attributed` event is lost.
- A Meta ad seen but not clicked (a view-through install) has no referrer: it counts as `organic`, with no ad.
- Google Ads installs carry no campaign or ad names, only the click id (kept on the profile row as `gclid`) and, for some, `gad_campaignid` as `campaign_id`. Per-campaign Google numbers are in the Google Ads console.
- Screen-view events fire when the screen is created. `House Home Viewed` therefore fires on every launch of a signed-in phone, and `Phone Entry Viewed` on every launch of a signed-out one. Count unique users, not totals.
- There is no event for a mobile number that fails validation, and none when a subscription lapses and the person is returned to the paywall.
- Server events are sent only once the `mixpanel_token` row is filled. Not yet run against the live project.
- No consent screen. The Facebook SDK collects the advertising ID as soon as it is configured. Check what the markets the app ships to require before adding real keys.
- The server-side Meta Purchase event matches on `profiles.meta_anon_id` alone (no device advertising id is sent for it); match quality depends on how well Meta's anon_id-only matching performs, which has not been assessed. `app_data.extinfo` (the Android device descriptor Meta's docs ask for) is sent with only the package name and a placeholder OS version filled in, since the backend has no other device details for an app that is closed; this may reduce match quality further.
- `meta_anon_id` is only sent on sign-in going forward (migration `20261102120000`); nobody already signed in before that date has it until they sign in again (log out and back in, or a fresh install).
