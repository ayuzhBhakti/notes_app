# Overview

## What the app is

The app's name on the home screen is Ghar AI (since 2026-12-14, Buddhi AI before that; the code and package id still say Evos). It is a subscription app for house planning. A user signs in with a mobile number and an SMS code, pays for a UPI AutoPay trial, and then gets the house-plan home screen: a form that makes a first-sketch floor plan and a building-cost estimate for a plot. The home screen is the same for everyone who is signed in. The sign-in is the app's own (since 2026-12-14, the `phone-login` edge function), not Supabase Auth.

The app began as a notes app with Google sign-in. Google sign-in went on 2026-10-22; the notes screens and the web page went on 2026-12-14. The Firebase notes code is still in the repository but no screen uses it (see [07-known-issues.md](07-known-issues.md#firebase-notes-path-unused)).

- Dart package name: `evos`
- Android application ID and iOS bundle ID: `com.spacewire.evos`
- Firebase project: `notes-f36b3`
- Version: `1.0.8+9`

## Features

| Feature | Behaviour |
|---------|-----------|
| Sign in | Mobile number and SMS code. Since 2026-12-14 the app's own `phone-login` edge function sends and checks the code and issues the session (not Supabase Auth). The number 9931133385 with the code 123456 signs in through the server too (no SMS, no paywall). See [09-deep-link-onboarding.md](09-deep-link-onboarding.md). |
| Paywall | Cashfree UPI AutoPay: a small amount for 24 hours, then monthly. Every text, price and icon can come from the backend. Payment has never run for real. |
| Home screen (house plans) | Shown to everyone who is signed in: a subscriber, and the review number. A form (pincode, plot width and depth in feet, floors G to G+3, quality, scope, optional wishes) makes a plan, drawn as a plan of rooms (a "naksha"), and a building cost (a "kharcha"). A plot's plan can be changed by typing what to change. Plans and costs are shared as a picture or text. Hindi by default, English in Settings. Each day has a limit on plans (3 by default; costs are free). The AI is asked only when the user writes wishes or a change; a plain form is planned by the built-in rules. Every plan and cost says it is an estimate for an engineer or architect to check. See [03-app-flow.md](03-app-flow.md#home-screen-house-plans). |
| App name and icon | "Ghar AI" on the home screen, on Android and iOS (since 2026-12-14; it was "Buddhi AI", and "Evos" until 2026-11-27). The icon is the Ghar AI logo (a white house that is also a G, gold spark, on violet) on white. Every icon is made by `tool/app_icon/make_icons.sh` (macOS only, `sips`) from the artwork `tool/app_icon/ghar_ai/c_letter.svg`: Android 8+ adaptive foreground PNGs (`res/mipmap-*/ic_launcher_foreground.png`, white background `@color/ic_launcher_background` in `res/drawable/ic_launcher_background.xml`, no themed-icon layer), Android 7 and older `ic_launcher`/`ic_launcher_round`, the 15 iOS icons, the About sheet's `assets/brand/ghar_ai_logo.png`, a 512 px Play listing icon `tool/app_icon/ghar_ai_icon_512.png` and a 1024 px copy for the backend's `app_logo_url`, `tool/app_icon/ghar_ai_logo_1024.png`. The package id (`com.spacewire.evos`), the Dart package (`evos`) and class names such as `EvosBackend` keep the old name: a package id cannot change on Play. The name on the sign-in and paywall screens is the backend's `app_name`, not this. |
| Theme | Material 3 in the launcher icon's colours: violet `#7C3AED` (fidelity scheme) with the amber `#FBBF24` as an accent, and the Poppins font (the website's), bundled in `assets/fonts/` under the OFL. Follows the system light/dark setting. Defined in `lib/theme.dart`. The sign-in and paywall take their seed colour from the backend and keep the default font; the home screen uses this violet/Poppins theme. |
| Website | Plain HTML in `website/`, built like CashAlert's: home page, privacy policy, terms, refund policy, cancellation policy, shipping and delivery policy, delete-my-data, contact, 404. The home page and terms still describe the free notes app, which no longer matches what the app does ([07-known-issues.md](07-known-issues.md#sign-in-paywall-and-home-screen-changed-2026-12-14)); the three new payment policy pages (2026-11-02, for Cashfree's website review) describe the real subscription: ₹3/24h trial then ₹299/month by UPI AutoPay, unlocking "the notepad" in the app (the owner's chosen description for what a subscriber gets). The legal pages list every kind of data the app collects, including mobile number and payments. Not uploaded anywhere; no domain chosen yet, so none of the pages carry canonical/og:url tags or a sitemap. Support, privacy, refund and cancellation requests go to `contact@spacewiretech.com`. |
| Analytics | Mixpanel events for every step, and the Facebook SDK for installs and ad measurement. Android only, and off until keys are added. See [10-analytics.md](10-analytics.md). |

There is no account deletion in the app.

## Tech stack

| Area | Choice | Version |
|------|--------|---------|
| Framework | Flutter (stable) | 3.47.5, Dart 3.13.4 |
| State management | `flutter_riverpod` | 3.4.3 |
| Auth (notes, unreachable) | `firebase_auth` | 6.7.0 |
| Database | `cloud_firestore` | 6.10.0 |
| Firebase core | `firebase_core` | 4.15.0 |
| Device storage | `shared_preferences`, for the onboarding stage, the phone sign-in session, the last fetched settings and the house-plan language | 2.5.5 |
| Onboarding backend | Supabase (settings, the database, edge functions, including `phone-login`), through the pure-Dart `supabase` client | 2.16.2 |
| Payments | `com.cashfree.pg:api`, `core` and `ui`, called from Kotlin over a method channel | 2.4.0 |
| Paywall video | `video_player` (ExoPlayer on Android) | 2.11.1 |
| Sharing a plan or a cost | `share_plus`, the phone's share sheet (a plan goes as a PNG, a cost as text) | 13.3.1 |
| Links out of the About sheet's Call/Email/Terms/Privacy/Refund/Cancellation rows | `url_launcher` | 6.3.3 |
| App version shown in the About sheet, and the installed versionCode for update checks | `package_info_plus` | 10.2.2 |
| Google Play in-app updates (forced and optional, backend-switched) | `in_app_update` (wraps Play's `app-update` library) | 5.0.0 |
| Play install referrer | `com.android.installreferrer:installreferrer`, called from `MainActivity.kt` | 2.2 |
| Sign-in code from the SMS | `com.google.android.gms:play-services-auth-api-phone` (SMS User Consent), called from `smscode/SmsCodeChannel.kt` | 18.1.0 |
| Analytics | `com.mixpanel.android:mixpanel-android` and `com.facebook.android:facebook-core`, called from Kotlin over a method channel | 8.2.4 / 18.3.0 |
| Lints | `flutter_lints` | 6.0.0 |
| End-to-end tests | Maestro CLI (installed in `~/.maestro`, not a pub dependency) | 2.11.0 |
| Android build | Gradle 9.3.1, Android Gradle Plugin 9.1.0, Kotlin 2.4.0, Java 17 target | |
| iOS build | Swift Package Manager (no Podfile), deployment target iOS 15.0 | |

There is no routing package, no deep-link plugin, no analytics plugin, no payment plugin, no code generation, no `intl`, and no dependency-injection package other than Riverpod.

The three FlutterFire packages are pinned to exact versions and must be bumped together. The reason is in the comment in [pubspec.yaml](../pubspec.yaml) and in [05-setup-and-build.md](05-setup-and-build.md#dependency-rules).

## Platform support

| Platform | Status |
|----------|--------|
| Android | Configured. A test-mode debug APK builds (2026-12-14). Real SMS sign-in ran on 2026-10-13, on Supabase Auth; the app's own `phone-login`, the home screen and real Cashfree payment have never run on a phone or against a server. |
| iOS | Configured in code (Firebase options). Build not verified on this machine. The payment code is Android-only. |
| Web, macOS, Windows, Linux | Scaffold folders exist, but [firebase_options.dart](../lib/firebase_options.dart) throws `UnsupportedError`, so the app shows the "Ghar AI couldn't start" screen. |

## Project layout

```
notes_app/
├── lib/                 App source (see 02-architecture.md)
├── test/                Unit and widget tests
├── .maestro/            End-to-end flows (see 08-e2e-testing.md)
├── tool/maestro.sh      Runs the Maestro CLI with the right JDK and adb
├── android/ ios/        Configured platform projects
├── web/ macos/ linux/ windows/   Unconfigured scaffolds
├── website/             Public website (still describes notes) and legal pages, plain HTML, not uploaded
├── firestore.rules      Security rules, published by hand in the Firebase console
├── pubspec.yaml         Dependencies and version
├── docs/                This documentation
├── CLAUDE.md, AGENTS.md Entry points that load docs/ai/AGENT_CONTEXT.md for AI agents
```
