# Architecture

The app has three layers. Widgets read state from Riverpod providers, providers call services, and services are the only code that talks to Supabase, the payment SDK or the device's storage.

```mermaid
flowchart TD
    subgraph UI["UI — lib/screens, lib/widgets, lib/house"]
        AppGate
        PhoneScreen
        OtpScreen
        PaywallScreen
        HouseHomeScreen
    end
    subgraph State["State — lib/providers.dart, lib/house/house_providers.dart"]
        onboardingControllerProvider
        phoneAuthControllerProvider
        purchaseControllerProvider
        remoteConfigProvider
        houseActionsProvider
    end
    subgraph Data["Services — lib/services"]
        EvosBackend
        PhoneLogin
        PaymentGateway
        OnboardingStore
    end

    UI --> State
    State --> Data
    EvosBackend --> PhoneLogin
    EvosBackend --> Supabase[(Supabase)]
    PaymentGateway --> Cashfree[Cashfree SDK, Kotlin]
    OnboardingStore --> Prefs[(shared_preferences)]
```

Analytics sits beside this: controllers and screens call `Analytics`, which sends to Mixpanel and the Facebook SDK over a method channel. It is described in [10-analytics.md](10-analytics.md).

`AppGate` is the root widget. It shows the mobile-number or code screen, the paywall, or the house-plan home (`HouseHomeScreen`) for the stage in `onboardingControllerProvider`. The two signed-in stages, `web` (a subscriber) and `notes` (the review number or a direct install, who are never asked to pay), both show the home screen. The details are in [09-deep-link-onboarding.md](09-deep-link-onboarding.md). The Firestore-backed notes path, `AuthService` and `NotesRepository` are still in the code but unused since 2026-10-22; the notes screens and their on-device store were removed on 2026-12-14.

## Folder layout

| Path | Contents |
|------|----------|
| [lib/main.dart](../lib/main.dart) | Entry point: deep-link observer, the `App Opened` and `Install Attributed` events, Firebase initialisation (kept for the unreachable notes code), onboarding store load, `NotesApp`, the bootstrap error screen |
| [lib/firebase_options.dart](../lib/firebase_options.dart) | Hand-written Firebase options for Android and iOS |
| [lib/providers.dart](../lib/providers.dart) | Every Riverpod provider and all six controllers |
| [lib/models/note.dart](../lib/models/note.dart) | The `Note` model and its Firestore mapping |
| [lib/services/auth_service.dart](../lib/services/auth_service.dart) | Firebase auth state and sign-out; unused since 2026-10-22 |
| [lib/services/notes_repository.dart](../lib/services/notes_repository.dart) | Firestore reads and writes for notes; unused since the review account went local |
| [lib/models/onboarding.dart](../lib/models/onboarding.dart) | `OnboardingState` (stage and review-account flag), `OnboardingStage` |
| [lib/models/review_account.dart](../lib/models/review_account.dart) | The store-review number and its fixed code |
| [lib/models/country.dart](../lib/models/country.dart) | `Country` and the list for the sign-in country selector |
| [lib/models/remote_config.dart](../lib/models/remote_config.dart) | `RemoteConfig`: the backend's name, logo, colour, paywall text, prices and `webview_url`, with defaults and parsing. Nothing reads `webview_url` since 2026-12-14 |
| [lib/models/install_source.dart](../lib/models/install_source.dart) | `InstallSource`: the campaign fields of the Play install referrer, for analytics |
| [lib/services/analytics.dart](../lib/services/analytics.dart) | `Analytics`, one method per event, and the method-channel client behind it |
| [lib/supabase_options.dart](../lib/supabase_options.dart) | Supabase URL and anon key, from `--dart-define` |
| [lib/services/install_referrer_service.dart](../lib/services/install_referrer_service.dart) | Reads the Play Store install referrer, for analytics; referrer marker constants |
| [lib/services/evos_backend.dart](../lib/services/evos_backend.dart) | `EvosBackend`: phone sign-in (through `PhoneLogin`), settings, subscription status, the payment functions and the house-plan functions on Supabase, plus the test-mode stand-in |
| [lib/services/deep_link_service.dart](../lib/services/deep_link_service.dart) | Receives deep links, for analytics; link host and path constants |
| [lib/services/onboarding_store.dart](../lib/services/onboarding_store.dart) | The onboarding stage, phone session and last settings, on the device |
| [lib/services/payment_gateway.dart](../lib/services/payment_gateway.dart) | `PaymentGateway` interface, the Cashfree UPI AutoPay implementation and the simulated one |
| [lib/screens/](../lib/screens/) | `AppGate`; `profile_screen.dart`, the Settings screen reached from the home screen (language, About, Log out) |
| [lib/screens/onboarding/](../lib/screens/onboarding/) | Mobile number, code, paywall |
| [lib/house/](../lib/house/) | The house-plan home screen and its screens (form and History, the plan and cost result, the drawing), the models, providers, Hindi and English strings, and sample plans for test mode. Shown to every signed-in user |
| [lib/services/phone_login.dart](../lib/services/phone_login.dart) | `PhoneLogin`: the app's own sign-in on the device. Asks for and checks a code, keeps and renews the session through the `phone-login` function |
| [lib/services/backend_failure.dart](../lib/services/backend_failure.dart) | `BackendError` and `BackendFailure`, the failures every backend call throws (re-exported by `evos_backend.dart`) |
| [lib/widgets/brand.dart](../lib/widgets/brand.dart) | `BrandShell`, `BrandLogo`, `BrandHeader`: the backend's name, colour and logo, applied to every reachable screen |
| [lib/theme.dart](../lib/theme.dart) | `buildNotesTheme`, the app's Material theme set at the root (the home screen uses it), and the brand colours and gradient |
| [lib/widgets/user_avatar.dart](../lib/widgets/user_avatar.dart) | `UserAvatar`: the account photo or initials. Unused since the notes list was removed (2026-12-14) |
| [lib/widgets/track_view.dart](../lib/widgets/track_view.dart) | `TrackView`: reports a screen view once, for screens that are stateless |
| [lib/utils/errors.dart](../lib/utils/errors.dart) | `describeError`: maps any thrown object to a user-facing `AppFailure`. `errorCode`: a short name for the same error, for analytics |
| [android/.../evos/analytics/](../android/app/src/main/kotlin/com/spacewire/evos/analytics/) | Kotlin: `AnalyticsChannel`, `MixpanelSdk`, `MetaSdk` |
| [android/.../evos/payments/](../android/app/src/main/kotlin/com/spacewire/evos/payments/) | Kotlin: `PaymentsChannel`, the Cashfree SDK and the list of installed UPI apps |
| [supabase/](../supabase/) | The backend: fourteen migrations, eight edge functions and `_shared/`. The 2026-12-14 migrations were pushed and the four functions deployed on 2026-12-14; the login secret is not set yet |
| [lib/utils/validators.dart](../lib/utils/validators.dart) | The Indian mobile-number rule for the sign-in screen |

## Providers

All providers are declared by hand in [providers.dart](../lib/providers.dart). There is no code generation.

```mermaid
flowchart LR
    firebaseAuthProvider --> authServiceProvider --> authStateProvider --> currentUserProvider --> currentUidProvider
    firestoreProvider --> notesRepositoryProvider
    currentUidProvider --> notesStreamProvider
    notesRepositoryProvider --> notesStreamProvider
    authServiceProvider -.read.-> signInControllerProvider
    currentUidProvider -.read.-> noteActionsProvider
    notesRepositoryProvider -.read.-> noteActionsProvider
```

| Provider | Type | Role |
|----------|------|------|
| `analyticsProvider` | `Provider<Analytics>` | Mixpanel and the Facebook SDK. Read by the controllers and by screens for view events. Override point for tests. |
| `firebaseAuthProvider` | `Provider<FirebaseAuth>` | The `FirebaseAuth` instance. Override point for tests. |
| `authServiceProvider` | `Provider<AuthService>` | Auth operations |
| `authStateProvider` | `StreamProvider<User?>` | Firebase's auth state stream. Read by nothing since the notes screens were removed (2026-12-14) |
| `currentUserProvider` | `Provider<User?>` | The signed-in user, or null while loading, on error, or signed out |
| `currentUidProvider` | `Provider<String?>` | The user's ID, or null |
| `signInControllerProvider` | `AsyncNotifierProvider<SignInController, void>` | Firebase sign-out; unused since 2026-10-22 |
| `firestoreProvider` | `Provider<FirebaseFirestore>` | The Firestore instance. Override point for tests. |
| `notesRepositoryProvider` | `Provider<NotesRepository>` | Notes data access |
| `notesStreamProvider` | `StreamProvider<List<Note>>` | The live Firestore notes list for the current user; an empty list when signed out. Unused since 2026-12-14 |
| `noteActionsProvider` | `AsyncNotifierProvider<NoteActions, void>` | Firestore save/delete/restore; unused since 2026-12-14 |
| `deepLinkServiceProvider` | `Provider<DeepLinkService>` | Overridden in `main()` with the instance already observing |
| `onboardingStoreProvider` | `Provider<OnboardingStore>` | Overridden in `main()` with the store loaded before `runApp` |
| `installReferrerProvider` | `Provider<String?>` | The Play install referrer on the launch that read it, otherwise null. For analytics only. |
| `evosBackendProvider` | `Provider<EvosBackend>` | Supabase when configured; otherwise a stand-in that only works in debug builds (test mode). Override point for tests. |
| `remoteConfigProvider` | `NotifierProvider<RemoteConfigController, RemoteConfig>` | The backend's settings. Starts from the copy saved on the device; `refresh()` replaces it. |
| `phoneAuthControllerProvider` | `NotifierProvider<PhoneAuthController, PhoneAuthState>` | Sends and checks the sign-in code; the review number is handled here without the server. Its `phone` being set is what shows the code screen. |
| `paymentGatewayProvider` | `Provider<PaymentGateway>` | Cashfree when Supabase is configured; otherwise simulated |
| `upiAppsProvider` | `FutureProvider<List<UpiApp>>` | The UPI apps installed on the phone |
| `signedInPhoneProvider` | `Provider<String?>` | The number signed in with, from the saved access token's `phone` claim (display only), for Settings |
| `smsCodeReaderProvider` | `Provider<SmsCodeReader>` | Fills in the sign-in code from the SMS once the user allows it (Android SMS User Consent; [sms_code_service.dart](../lib/services/sms_code_service.dart), channel `com.spacewire.evos/sms_code` in [SmsCodeChannel.kt](../android/app/src/main/kotlin/com/spacewire/evos/smscode/SmsCodeChannel.kt)). Tests override it with `FakeSmsReader` |
| `onboardingControllerProvider` | `NotifierProvider<OnboardingController, OnboardingState>` | Which stage to show, and whether this is the review account; persists every change; `refresh()` asks the server who has paid (never for the review account). Drives `AppGate`. |
| `purchaseControllerProvider` | `AsyncNotifierProvider<PurchaseController, void>` | Starts the subscription; holds only loading/error status; `leave()` stops a wait |
| `appUpdateControllerProvider` | `Provider<AppUpdateController>` | Google Play in-app updates as the backend's policy says; inert off Android, so tests never reach Play. Driven by the `UpdateLifecycle` widget above `AppGate` |
| `checkoutStageProvider` | `NotifierProvider<CheckoutStageController, CheckoutStage>` | What the paywall's processing screen shows; `idle` when closed |
| `houseLanguageProvider` | `NotifierProvider<HouseLanguageController, HouseLanguage>` | Hindi or English for the home screen, saved on the device as `house_language_v1`; the choice is in Settings |
| `houseStringsProvider` | `Provider<HouseStrings>` | Every word of the home screen in the chosen language |
| `houseSessionsProvider` | `AsyncNotifierProvider<HouseSessionsController, List<HouseSession>>` | The user's plots, newest first, read from `house_sessions` (row-level security returns only their own) |
| `houseQuotaProvider` | `AsyncNotifierProvider<HouseQuotaController, HouseQuota>` | How many plans are left today; kept up to date from every answer of the server |
| `houseActionsProvider` | `Provider<HouseActions>` | Asks the server for a plan, a change or a cost, and puts the answer into the two providers above |
| `houseShareProvider` | `Provider<HouseShare>` | Hands a plan or the 3D view (PNG), a cost (text) or the house pack (PDF, `application/pdf`) to the share sheet as a `HouseShareFile`; replaced in tests. The house pack itself ([house_pack.dart](../lib/house/house_pack.dart)) is made on the phone, with no provider and no server call |

The two providers overridden in `main()` throw `UnimplementedError` if read without the override. Tests must override them.

### Design decisions worth knowing

The first group of bullets describes the Firestore notes code, which no screen uses since 2026-12-14.

- **Reads and writes are separate.** Note data always comes from `notesStreamProvider`. `noteActionsProvider` never holds notes; it only reports whether the last write is running or failed.
- **The user ID is passed per call.** `NotesRepository` methods take `uid` as an argument and the repository holds no user state, so it can never be alive in a signed-out state.
- **Navigation follows state.** Controllers never navigate. `AppGate` watches the stage and swaps the screen at the root, not by pushing routes, so the stage and the screen cannot disagree.
- **`MaterialApp` has no `home`.** It uses `onGenerateInitialRoutes` so that a cold-start deep link is not pushed as a named route. Links still arrive (and are reported) even though they no longer change the screen. See [09-deep-link-onboarding.md](09-deep-link-onboarding.md#receiving-the-direct-link).
- **`notesStreamProvider` overrides Riverpod's retry.** Riverpod 3 retries failed providers by default. The override stops retrying on `permission-denied` and `unauthenticated`, which would otherwise show a spinner for about 30 seconds after sign-out.
- **`currentUserProvider` reads `.value`.** This returns null during loading and error, so no exception from the auth stream reaches the providers below it.
- **Firestore writes are optimistic and not awaited by the UI.** A Firestore write future completes only when the server acknowledges it, which offline means on reconnect. Screens pop first and report failure later through a snackbar. See [03-app-flow.md](03-app-flow.md#saving-a-note).
- **Analytics is never awaited and cannot fail.** `Analytics` methods return nothing, and the channel client swallows every error. Note writes are reported when issued, not when the server confirms them.
- **Identity is set at code verification; the reset at log out.** `Analytics.otpVerified` identifies by the Supabase user id; the review account is never identified.
- **The server decides who has paid.** The stage on the device is only what to show first. `OnboardingController.refresh()` asks the server at start and when the paywall comes back to the front (the return from a UPI app), and never throws: offline, the stage stays as it was. The review account carries a flag that skips it.
- **The backend's theme is scoped.** `BrandShell` wraps the sign-in and the paywall in a `Theme` and a `Title`; the home screen is shown outside `BrandShell`, so it keeps the app's own violet theme from `main.dart`.
- **Supabase calls are awaited.** There is no offline cache, so a screen shows a busy state until the server answers.
- **The payment never blocks indefinitely.** The Cashfree SDK call returns as soon as the UPI app opens; the result arrives separately. Every wait in `CashfreePaymentGateway` is capped (a few seconds), `leave()` stops the wait when the user presses Back on the processing screen, and `checkLastAttempt()` catches a late approval in the background. See [09-deep-link-onboarding.md](09-deep-link-onboarding.md#payment).

## Import rules

The intent, stated in the service files, is that SDK packages stay behind the service layer.

| Package | Intended to be imported only by | Also imported today by |
|---------|--------------------------------|------------------------|
| `cloud_firestore` | [notes_repository.dart](../lib/services/notes_repository.dart) (unused now) | [note.dart](../lib/models/note.dart) for `Timestamp` and `DocumentSnapshot`; [providers.dart](../lib/providers.dart) for the instance and `FirebaseException` |
| `firebase_auth` | services and providers | [user_avatar.dart](../lib/widgets/user_avatar.dart) (unused), [errors.dart](../lib/utils/errors.dart), for the `User` and exception types |
| `shared_preferences` | [onboarding_store.dart](../lib/services/onboarding_store.dart), [update_state_store.dart](../lib/services/update_state_store.dart) | Nothing else |
| `supabase` | [evos_backend.dart](../lib/services/evos_backend.dart) | Nothing else |
| `in_app_update` | [app_update_gateway.dart](../lib/services/app_update_gateway.dart) | Nothing else. Everything else sees the gateway's own types (`PlayUpdateState`, `UpdateOutcome`) |
| `url_launcher` | [legal_links.dart](../lib/widgets/legal_links.dart) (`openLegalPage`, also used by Settings) | Nothing else. Opens the `tel:`, `mailto:`, WhatsApp and `https:` links of Settings and the sign-in screen |
| `share_plus` | [house_result_screen.dart](../lib/house/house_result_screen.dart) | Nothing else. Behind `houseShareProvider`, so tests can see what would be shared |

For new code: screens and widgets must not call `FirebaseAuth`, `FirebaseFirestore` or Supabase directly. They go through providers.

## Error handling

Every error shown to a user passes through `describeError` in [errors.dart](../lib/utils/errors.dart). It unwraps Riverpod's `ProviderException`, then maps `BackendFailure`, `PaymentFailure`, `FirebaseAuthException`, `FirebaseException` and `StateError` to an `AppFailure` with a message and an optional hint. Anything else becomes "Something went wrong."

The home screen's failures are worded by `houseErrorText` in [house_providers.dart](../lib/house/house_providers.dart) instead, because the house function has its own codes (`HouseFailure`).

A failure during startup is shown by `_BootstrapErrorApp` in [main.dart](../lib/main.dart) instead of a blank screen.

## Testing

There are two kinds of test.

- **Unit tests.** [widget_test.dart](../test/widget_test.dart) has 5 tests on `Note.displayTitle` and `Note.sortKey`. [onboarding_logic_test.dart](../test/onboarding_logic_test.dart) covers link and referrer matching, stage encoding, the mobile-number rule and `RemoteConfig` parsing. [phone_login_test.dart](../test/phone_login_test.dart) covers the device side of the sign-in, [house_models_test.dart](../test/house_models_test.dart) the home screen's models. [analytics_test.dart](../test/analytics_test.dart) covers `InstallSource.parse` and which calls `Analytics` makes.
- **Widget tests.** [onboarding_flow_test.dart](../test/onboarding_flow_test.dart) pumps the real `NotesApp`: sign-in, the review account, who is asked to pay, the paywall, and restarts. [house_flow_test.dart](../test/house_flow_test.dart) covers the home screen: the form, the plan and cost, changes, History and Settings. Firebase is never initialised: no reachable screen reads it. Supabase and Cashfree are replaced by the fakes in [support/harness.dart](../test/support/harness.dart). The flutter test total is 307 (2026-12-14).
- **End-to-end flows.** Two Maestro flows in `.maestro/flows/` drive the installed app. See [08-e2e-testing.md](08-e2e-testing.md).

Controls with no visible text carry a `Semantics(identifier: ...)` so the flows can select them. The identifiers are listed in [08-e2e-testing.md](08-e2e-testing.md#how-the-flows-are-written).
