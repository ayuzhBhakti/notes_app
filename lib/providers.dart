import 'dart:async';
import 'dart:io' show Platform;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/widgets.dart' show WidgetsBinding, AppLifecycleState;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';

import 'l10n/app_localizations.dart';
import 'models/app_language.dart';
import 'models/country.dart';
import 'models/note.dart';
import 'models/onboarding.dart';
import 'models/review_account.dart';
import 'models/signed_in_phone.dart';
import 'models/my_plan.dart';
import 'models/remote_config.dart';
import 'services/analytics.dart';
import 'services/attribution_service.dart';
import 'services/auth_service.dart';
import 'services/deep_link_service.dart';
import 'services/install_referrer_service.dart';
import 'services/evos_backend.dart';
import 'services/app_update_controller.dart';
import 'services/app_update_gateway.dart';
import 'services/notes_repository.dart';
import 'services/onboarding_store.dart';
import 'services/payment_gateway.dart';
import 'services/sms_code_service.dart';
import 'services/update_policy_service.dart';
import 'services/update_state_store.dart';
import 'supabase_options.dart';
import 'utils/errors.dart';

// ---------------------------------------------------------------------------
// Analytics
// ---------------------------------------------------------------------------

/// Mixpanel and the Facebook SDK. Controllers and screens call this and never
/// wait for it. Override point for tests.
final Provider<Analytics> analyticsProvider = Provider<Analytics>(
  (Ref ref) => const Analytics(MethodChannelAnalyticsClient()),
);

// ---------------------------------------------------------------------------
// Auth
// ---------------------------------------------------------------------------

final Provider<FirebaseAuth> firebaseAuthProvider =
    Provider<FirebaseAuth>((Ref ref) => FirebaseAuth.instance);

final Provider<AuthService> authServiceProvider = Provider<AuthService>(
  (Ref ref) => AuthService(ref.watch(firebaseAuthProvider)),
);

final StreamProvider<User?> authStateProvider = StreamProvider<User?>(
  (Ref ref) => ref.watch(authServiceProvider).authStateChanges(),
);

/// Riverpod 3 removed `.valueOrNull`, and `.value` now returns null during both
/// loading and error. Reading `.value` here — never `.requireValue`, never a
/// rethrow — keeps every FirebaseException out of the downstream graph, so
/// nothing below ever has to unwrap a ProviderException.
final Provider<User?> currentUserProvider =
    Provider<User?>((Ref ref) => ref.watch(authStateProvider).value);

final Provider<String?> currentUidProvider =
    Provider<String?>((Ref ref) => ref.watch(currentUserProvider)?.uid);

/// Signs the notes interface out of Firebase. Nothing in the app signs in to
/// Firebase any more (Google sign-in was removed on 2026-10-22), so this only
/// matters to a device that kept an older session.
class SignInController extends AsyncNotifier<void> {
  @override
  void build() {}

  Future<void> signOut() async {
    state = const AsyncValue<void>.loading();
    final AsyncValue<void> result = await AsyncValue.guard<void>(
      () => ref.read(authServiceProvider).signOut(),
    );
    if (!result.hasError) ref.read(analyticsProvider).signedOut();
    state = result;
  }
}

final AsyncNotifierProvider<SignInController, void> signInControllerProvider =
    AsyncNotifierProvider<SignInController, void>(SignInController.new);

// ---------------------------------------------------------------------------
// Notes
// ---------------------------------------------------------------------------

final Provider<FirebaseFirestore> firestoreProvider =
    Provider<FirebaseFirestore>((Ref ref) => FirebaseFirestore.instance);

final Provider<NotesRepository> notesRepositoryProvider =
    Provider<NotesRepository>(
  (Ref ref) => NotesRepository(ref.watch(firestoreProvider)),
);

final StreamProvider<List<Note>> notesStreamProvider =
    StreamProvider<List<Note>>(
  (Ref ref) {
    final String? uid = ref.watch(currentUidProvider);
    if (uid == null) return Stream<List<Note>>.value(const <Note>[]);
    return ref.watch(notesRepositoryProvider).watchNotes(uid);
  },
  // Riverpod 3 turned automatic retry on by default, and defaultRetry only
  // declines to retry ProviderException and Error. A
  // FirebaseException('permission-denied') is neither, so without this override
  // sign-out would spin through 10 attempts with exponential backoff — about
  // 30 seconds of dead spinner. Fail fast on auth errors, still retry transient ones.
  retry: (int retryCount, Object error) {
    if (error is FirebaseException &&
        (error.code == 'permission-denied' || error.code == 'unauthenticated')) {
      return null;
    }
    return ProviderContainer.defaultRetry(retryCount, error);
  },
);

/// Save / delete / restore. `AsyncValue<void>` drives button spinners and error
/// text; note *data* always comes from [notesStreamProvider], never from here.
class NoteActions extends AsyncNotifier<void> {
  @override
  void build() {}

  Future<bool> _run(
    String name,
    void Function(Analytics analytics) track,
    Future<void> Function(String uid) action,
  ) async {
    final String? uid = ref.read(currentUidProvider);
    if (uid == null) {
      state = AsyncValue<void>.error(
        StateError('You are signed out.'),
        StackTrace.current,
      );
      return false;
    }
    // Reported when the write is issued, not when it completes: the future
    // waits for the server, which offline means until reconnect, while the
    // change is already in the list.
    final Analytics analytics = ref.read(analyticsProvider);
    track(analytics);
    state = const AsyncValue<void>.loading();
    final AsyncValue<void> result =
        await AsyncValue.guard<void>(() => action(uid));
    state = result;
    if (result.hasError) {
      analytics.noteActionFailed(name, errorCode(result.error!));
    }
    return !result.hasError;
  }

  Future<bool> save({
    String? id,
    required String title,
    required String body,
  }) {
    final NotesRepository repo = ref.read(notesRepositoryProvider);
    if (id == null) {
      return _run(
        'create',
        (Analytics analytics) => analytics.noteCreated(),
        (String uid) => repo.create(uid, title: title, body: body),
      );
    }
    return _run(
      'update',
      (Analytics analytics) => analytics.noteUpdated(),
      (String uid) => repo.update(uid, id, title: title, body: body),
    );
  }

  Future<bool> delete(String id) {
    final NotesRepository repo = ref.read(notesRepositoryProvider);
    return _run(
      'delete',
      (Analytics analytics) => analytics.noteDeleted(),
      (String uid) => repo.delete(uid, id),
    );
  }

  Future<bool> restore(Note note) {
    final NotesRepository repo = ref.read(notesRepositoryProvider);
    return _run(
      'restore',
      (Analytics analytics) => analytics.noteRestored(),
      (String uid) => repo.restore(uid, note),
    );
  }
}

final AsyncNotifierProvider<NoteActions, void> noteActionsProvider =
    AsyncNotifierProvider<NoteActions, void>(NoteActions.new);

// ---------------------------------------------------------------------------
// Onboarding (mobile number -> code -> paywall -> the house-plan home)
// ---------------------------------------------------------------------------

/// Both are created in `main()` and supplied through ProviderScope overrides:
/// the store needs an awaited load, and the link service has to be observing
/// before `runApp`.
final Provider<OnboardingStore> onboardingStoreProvider =
    Provider<OnboardingStore>(
  (Ref ref) => throw UnimplementedError('Overridden in main().'),
);

final Provider<DeepLinkService> deepLinkServiceProvider =
    Provider<DeepLinkService>(
  (Ref ref) => throw UnimplementedError('Overridden in main().'),
);

/// The referrer of the Play Store link that led to this install, on the
/// launch that read it; null on every other launch. For analytics only.
final Provider<String?> installReferrerProvider =
    Provider<String?>((Ref ref) => null);

// ---------------------------------------------------------------------------
// Language
// ---------------------------------------------------------------------------

/// The app's language, saved on the device. A fresh install has not chosen
/// one, and AppGate shows the language screen before the mobile number.
class AppLanguageController extends Notifier<LanguageSetting> {
  @override
  LanguageSetting build() {
    final OnboardingStore store = ref.watch(onboardingStoreProvider);
    return startingLanguage(
      saved: store.appLanguage,
      signedInBefore: store.load().stage != OnboardingStage.signIn,
    );
  }

  /// [from] is `onboarding` (the first screen) or `settings`.
  void choose(AppLanguage language, {required String from}) {
    state = LanguageSetting(language: language, chosen: true);
    // Not awaited: SharedPreferences updates its in-memory copy at once.
    unawaited(
      ref.read(onboardingStoreProvider).saveAppLanguage(language.code),
    );
    ref.read(analyticsProvider).languageSelected(language.code, from: from);
  }
}

final NotifierProvider<AppLanguageController, LanguageSetting>
    languageSettingProvider =
    NotifierProvider<AppLanguageController, LanguageSetting>(
  AppLanguageController.new,
);

final Provider<AppLanguage> appLanguageProvider = Provider<AppLanguage>(
  (Ref ref) => ref.watch(
    languageSettingProvider.select((LanguageSetting s) => s.language),
  ),
);

/// The app's own words in the chosen language, for code that has no
/// BuildContext (providers, controllers). Widgets may use
/// `AppLocalizations.of(context)`, which is the same object's language.
final Provider<AppLocalizations> appStringsProvider =
    Provider<AppLocalizations>(
  (Ref ref) => lookupAppLocalizations(ref.watch(appLanguageProvider).locale),
);

/// Sign-in, settings and the subscription, all on Supabase.
final Provider<EvosBackend> evosBackendProvider = Provider<EvosBackend>((
  Ref ref,
) {
  final OnboardingStore store = ref.watch(onboardingStoreProvider);
  if (!isSupabaseConfigured) return UnconfiguredEvosBackend(store);
  final SupabaseEvosBackend backend =
      SupabaseEvosBackend(kSupabaseUrl, kSupabaseAnonKey, store);
  ref.onDispose(backend.dispose);
  return backend;
});

/// Which ad the install came from; see AttributionService.
final Provider<AttributionService> attributionServiceProvider =
    Provider<AttributionService>(
  (Ref ref) => AttributionService(
    store: ref.watch(onboardingStoreProvider),
    backend: ref.watch(evosBackendProvider),
    analytics: ref.watch(analyticsProvider),
    readReferrer: const InstallReferrerService().fetch,
  ),
);

/// Real money whenever there is a backend to create the mandate. Without one
/// there is nothing to pay through, and a debug build simulates.
final Provider<PaymentGateway> paymentGatewayProvider =
    Provider<PaymentGateway>(
  (Ref ref) => isSupabaseConfigured
      ? CashfreePaymentGateway(
          ref.watch(evosBackendProvider),
          installSource: ref.watch(onboardingStoreProvider).installSource,
          store: ref.watch(onboardingStoreProvider),
          // Read, not watched: a rebuilt gateway would lose its attempt.
          gatewayChoice: () => ref.read(remoteConfigProvider).gatewayCheckout,
        )
      : const SimulatedPaymentGateway(),
);

/// The number this device is signed in with, from the saved session (shown
/// in Settings). Rebuilt on every stage change, so a new sign-in shows its
/// own number.
final Provider<String?> signedInPhoneProvider = Provider<String?>((Ref ref) {
  ref.watch(onboardingControllerProvider);
  return phoneFromSession(ref.watch(onboardingStoreProvider).loadSession());
});

/// Reads the sign-in code from the SMS once the user allows it (Android).
final Provider<SmsCodeReader> smsCodeReaderProvider =
    Provider<SmsCodeReader>((Ref ref) => const PlatformSmsCodeReader());

final FutureProvider<List<UpiApp>> upiAppsProvider =
    FutureProvider<List<UpiApp>>(
  (Ref ref) => ref.watch(paymentGatewayProvider).upiApps(),
);

/// The backend's settings for the interface: name, logo, colour, paywall,
/// web page. Starts from what the last launch saved, so the first
/// frame is already branded, and is replaced when the server answers.
///
/// Rebuilt when the language changes: every paywall row may have a version
/// per language (`paywall_title_hi`), and the app's own words are the
/// fallback.
class RemoteConfigController extends Notifier<RemoteConfig> {
  @override
  RemoteConfig build() {
    final Map<String, String>? rows =
        decodeConfigRows(ref.watch(onboardingStoreProvider).loadConfig());
    // Watched here: a language change rebuilds this from the rows saved on
    // the device, which refresh keeps current.
    ref.watch(appLanguageProvider);
    return _resolve(rows ?? const <String, String>{});
  }

  RemoteConfig _resolve(Map<String, String> rows) {
    final AppLanguage language = ref.read(appLanguageProvider);
    return RemoteConfig.fromRows(
      rows,
      language: language.code,
      defaults: RemoteConfig.localized(ref.read(appStringsProvider)),
    );
  }

  /// Never throws. A failed fetch keeps what is on screen.
  Future<void> refresh() async {
    final Map<String, String> rows;
    try {
      // Read straight from the store, not a cached provider: the source is
      // written in main() before runApp, so this is always the current value.
      rows = await ref
          .read(evosBackendProvider)
          .fetchConfig(ref.read(onboardingStoreProvider).installSource);
    } on BackendFailure {
      _settle();
      return;
    }
    if (!ref.mounted) return;
    // An empty answer is a table that was never filled in, not a request to
    // drop the saved settings.
    if (rows.isNotEmpty) {
      unawaited(
        ref.read(onboardingStoreProvider).saveConfig(encodeConfigRows(rows)),
      );
      state = _resolve(rows);
    }
    // After the new settings, so a screen waiting on this sees them.
    _settle();
  }

  void _settle() {
    if (ref.mounted) ref.read(remoteConfigSettledProvider.notifier).settle();
  }
}

final NotifierProvider<RemoteConfigController, RemoteConfig>
    remoteConfigProvider =
    NotifierProvider<RemoteConfigController, RemoteConfig>(
  RemoteConfigController.new,
);

/// Whether [remoteConfigProvider] holds what the backend decided: saved by an
/// earlier launch, or answered (or failed) on this one. Until then a fresh
/// install shows the defaults, which have no login carousel, and the
/// mobile-number screen waits rather than draw a layout the answer would
/// rearrange.
class RemoteConfigSettledController extends Notifier<bool> {
  @override
  bool build() => ref.watch(onboardingStoreProvider).loadConfig() != null;

  void settle() => state = true;
}

final NotifierProvider<RemoteConfigSettledController, bool>
    remoteConfigSettledProvider =
    NotifierProvider<RemoteConfigSettledController, bool>(
  RemoteConfigSettledController.new,
);

/// The longest the paywall waits for the server's plan before showing
/// today's.
const Duration kMyPlanTimeout = Duration(seconds: 6);

/// The pause before the one retry of a failed or slow `my_plan`.
const Duration kMyPlanRetryDelay = Duration(seconds: 1);

/// Which plan the server gives this user (`my_plan`), asked for while the
/// paywall shows. A failure or a slow answer is asked once more; a second is
/// today's plan (money-safe: the server then charges today's plan too), so
/// the paywall is never left without a price.
final FutureProvider<MyPlan> myPlanProvider = FutureProvider<MyPlan>(
  (Ref ref) async {
    final OnboardingStage stage = ref.watch(
      onboardingControllerProvider.select((OnboardingState s) => s.stage),
    );
    if (stage != OnboardingStage.paywall) return const MyPlan.legacy();
    final EvosBackend backend = ref.read(evosBackendProvider);
    final String? source = ref.read(onboardingStoreProvider).installSource;
    Future<MyPlan> ask() =>
        backend.fetchMyPlan(source).timeout(kMyPlanTimeout);
    try {
      return await ask();
    } catch (_) {
      await Future<void>.delayed(kMyPlanRetryDelay);
    }
    try {
      return await ask();
    } catch (_) {
      return const MyPlan.legacy();
    }
  },
  // Retried once above, then today's plan; Riverpod's retries would only
  // ask again behind it.
  retry: (int retryCount, Object error) => null,
);

/// The one plan the paywall shows, and the checkout says it showed. Null
/// while the server is being asked, including when it is asked again after
/// a `plan_changed`: Riverpod 3 keeps the old value while reloading, and
/// that refused price must not stay payable.
final Provider<PaywallPlan?> paywallPlanProvider = Provider<PaywallPlan?>(
  (Ref ref) {
    final AsyncValue<MyPlan> answer = ref.watch(myPlanProvider);
    if (answer.isLoading) return null;
    final MyPlan? plan = answer.value;
    if (plan == null) return null;
    return PaywallPlan.of(ref.watch(remoteConfigProvider), plan);
  },
);

/// Decides which screen the app shows. `AppGate` renders from this state, so
/// nothing here ever navigates.
class OnboardingController extends Notifier<OnboardingState> {
  @override
  OnboardingState build() {
    // Links and the install referrer no longer decide anything: every user
    // signs in by phone. They are still reported, for attribution.
    final DeepLinkService deepLinks = ref.watch(deepLinkServiceProvider);
    final StreamSubscription<Uri> subscription =
        deepLinks.links.listen(_onLink);
    ref.onDispose(subscription.cancel);
    final Uri? initial = deepLinks.initialLink;
    final String? referrer = ref.watch(installReferrerProvider);
    final bool byReferrer = isOnboardingReferrer(referrer);
    if (byReferrer || (initial != null && isOnboardingLink(initial))) {
      ref.read(analyticsProvider).deepLinkOpened(afterInstall: byReferrer);
    }
    // After build, like refresh below. Decodes a Meta ad click, attributes an
    // install made by an older version, and saves the ad for a signed-in
    // user; a link with utm_* then becomes the latest ad.
    final AttributionService attribution = ref.read(attributionServiceProvider);
    Future<void>.microtask(() async {
      await attribution.start(referrerThisLaunch: referrer);
      if (initial != null) await attribution.recordLink(initial);
    });

    final OnboardingStore store = ref.watch(onboardingStoreProvider);
    final OnboardingState stored = store.load();
    OnboardingState start = stored;
    if (stored.stage != OnboardingStage.signIn &&
        !ref.watch(evosBackendProvider).isSignedIn) {
      // A stage past sign-in with no sign-in on the device: the session was
      // cleared, or the stage was saved by an older build (among them the
      // review number before 2026-12-14, which then had no session at all).
      start = const OnboardingState();
    }
    if (start.encode() != stored.encode()) unawaited(store.save(start));
    // After build: refresh changes state, which build is not allowed to do.
    Future<void>.microtask(refresh);
    return start;
  }

  void _onLink(Uri uri) {
    unawaited(ref.read(attributionServiceProvider).recordLink(uri));
    if (!isOnboardingLink(uri)) return;
    ref.read(analyticsProvider).deepLinkOpened(afterInstall: false);
  }

  void _set(OnboardingState next) {
    if (next.encode() == state.encode()) return;
    state = next;
    // Not awaited: SharedPreferences updates its in-memory copy synchronously,
    // and the disk write must not hold up the screen change.
    unawaited(ref.read(onboardingStoreProvider).save(next));
    // Paid, whoever said so: an attempt saved on the way here is settled, and
    // must not open the app again after this access has ended.
    if (next.stage == OnboardingStage.web) {
      unawaited(ref.read(onboardingStoreProvider).clearPendingMandate());
    }
  }

  /// Brings the settings and the stage up to date with the server. Run at
  /// start, when the app comes back to the front, and by "Check again".
  ///
  /// Never throws. Offline, the device stays where it last knew it was: a
  /// subscriber is not sent back to the paywall for having no signal.
  Future<void> refresh() async {
    await ref.read(remoteConfigProvider.notifier).refresh();
    if (!ref.mounted) return;

    final OnboardingState before = state;
    // Nobody charges the review account, so there is nothing to ask.
    if (before.reviewAccount) return;
    if (before.stage != OnboardingStage.paywall &&
        before.stage != OnboardingStage.web) {
      return;
    }
    try {
      final bool active =
          await ref.read(evosBackendProvider).hasActiveSubscription();
      // The stage moved while the server was answering, by a purchase or a
      // sign-out. That is newer than this answer.
      if (!ref.mounted || state.encode() != before.encode()) return;
      _set(OnboardingState(
        stage: active ? OnboardingStage.web : OnboardingStage.paywall,
      ));
    } on BackendFailure catch (failure) {
      if (!ref.mounted || state.encode() != before.encode()) return;
      if (failure.kind == BackendError.signedOut) {
        _set(const OnboardingState());
      }
    }
  }

  /// Called by [PhoneAuthController] once the code is verified.
  void signedIn({required bool subscribed}) => _set(OnboardingState(
        stage: subscribed ? OnboardingStage.web : OnboardingStage.paywall,
      ));

  /// Called by [PhoneAuthController] for the store-review number: the only
  /// one that skips the paywall.
  void reviewSignedIn() => _set(
        const OnboardingState(
          stage: OnboardingStage.notes,
          reviewAccount: true,
        ),
      );

  /// Called by [PurchaseController] once the server has confirmed the mandate.
  void subscribed() =>
      _set(const OnboardingState(stage: OnboardingStage.web));

  /// The server no longer accepts the sign-in. Not a choice the user made, so
  /// it is not reported as a sign-out.
  void sessionExpired() {
    ref.invalidate(phoneAuthControllerProvider);
    _set(const OnboardingState());
  }

  /// Back to the mobile-number screen.
  Future<void> signOut() async {
    ref.read(analyticsProvider).signedOut();
    await ref.read(evosBackendProvider).signOut();
    if (!ref.mounted) return;
    ref.invalidate(phoneAuthControllerProvider);
    _set(const OnboardingState());
  }
}

final NotifierProvider<OnboardingController, OnboardingState>
    onboardingControllerProvider =
    NotifierProvider<OnboardingController, OnboardingState>(
  OnboardingController.new,
);

/// Where the user is between typing a number and being signed in.
class PhoneAuthState {
  const PhoneAuthState({
    this.phone,
    this.lastPhone,
    this.country = kIndia,
    this.sends = 0,
    this.busy = false,
    this.error,
  });

  /// The national digits a code was sent to, without the country code. Null
  /// shows the mobile-number screen; anything else shows the code screen.
  final String? phone;

  /// What to put back in the field after "Change number".
  final String? lastPhone;

  /// The country of [phone], or the one last chosen on the number screen.
  final Country country;

  /// Codes sent to [phone] so far. The code screen restarts its resend timer
  /// when this goes up.
  final int sends;

  final bool busy;
  final Object? error;

  /// [phone] as the server takes it, such as `+919876543210`.
  String? get phoneE164 => phone == null ? null : '+${country.dialCode}$phone';
}

/// Sends and checks the sign-in code, or signs in with the number alone
/// while the backend's `login_otp_required` is off.
class PhoneAuthController extends Notifier<PhoneAuthState> {
  @override
  PhoneAuthState build() => const PhoneAuthState();

  /// The number screen's button. While the backend's `login_otp_required` is
  /// off, signs in with the number alone (owner's decision, 2026-12-17);
  /// otherwise, for the review number (its fixed code stays the only way in),
  /// or when the server asks for a code after all, sends one as
  /// [requestCode] does. [phone] is the national number, already validated.
  Future<void> continueWithNumber(Country country, String phone) async {
    if (ref.read(remoteConfigProvider).loginOtpRequired ||
        isReviewAccount(country, phone)) {
      return _send(country, phone, resend: false);
    }
    final Analytics analytics = ref.read(analyticsProvider);
    final EvosBackend backend = ref.read(evosBackendProvider);
    state = PhoneAuthState(lastPhone: phone, country: country, busy: true);
    try {
      final SignInResult? result =
          await backend.signInWithNumber('+${country.dialCode}$phone');
      if (!ref.mounted) return;
      // The server wants a code: the switch is on there, or this number
      // needs its own. The code screen, as before.
      if (result == null) {
        await _send(country, phone, resend: false);
        return;
      }
      await _signedIn(result, method: SignInMethod.number);
    } catch (error) {
      analytics.otpVerifyFailed(
        errorCode(error),
        method: SignInMethod.number,
      );
      if (!ref.mounted) return;
      state = PhoneAuthState(lastPhone: phone, country: country, error: error);
    }
  }

  /// [phone] is the national number, already validated for [country]. Used
  /// by the number screen.
  Future<void> requestCode(Country country, String phone) =>
      _send(country, phone, resend: false);

  /// Used by the code screen.
  Future<void> resend() async {
    final String? phone = state.phone;
    if (phone != null) await _send(state.country, phone, resend: true);
  }

  Future<void> _send(
    Country country,
    String phone, {
    required bool resend,
  }) async {
    final PhoneAuthState before = state;
    final Analytics analytics = ref.read(analyticsProvider);
    analytics.otpRequested(resend: resend, country: country.isoCode);
    state = PhoneAuthState(
      phone: before.phone,
      lastPhone: phone,
      country: country,
      sends: before.sends,
      busy: true,
    );
    try {
      // The review number too: the server knows it, sends it no SMS and
      // takes its fixed code.
      await ref.read(evosBackendProvider).sendOtp('+${country.dialCode}$phone');
    } catch (error) {
      analytics.otpRequestFailed(errorCode(error));
      if (!ref.mounted) return;
      state = PhoneAuthState(
        phone: before.phone,
        lastPhone: phone,
        country: country,
        sends: before.sends,
        error: error,
      );
      return;
    }
    if (!ref.mounted) return;
    state = PhoneAuthState(
      phone: phone,
      lastPhone: phone,
      country: country,
      sends: before.sends + 1,
    );
  }

  Future<void> verify(String code) async {
    final String? phone = state.phone;
    final String? e164 = state.phoneE164;
    if (phone == null || e164 == null || state.busy) return;
    final Analytics analytics = ref.read(analyticsProvider);
    final EvosBackend backend = ref.read(evosBackendProvider);
    final Country country = state.country;
    state = PhoneAuthState(
      phone: phone,
      lastPhone: phone,
      country: country,
      sends: state.sends,
      busy: true,
    );
    try {
      final SignInResult result = await backend.verifyOtp(e164, code);
      // The store-review number: a real session since our own login, but
      // still not an account to identify, attribute or ask to pay.
      if (isReviewAccount(country, phone)) {
        analytics.reviewAccountSignedIn();
        if (!ref.mounted) return;
        state = const PhoneAuthState();
        ref.read(onboardingControllerProvider.notifier).reviewSignedIn();
        return;
      }
      await _signedIn(result, method: SignInMethod.otp);
    } catch (error) {
      analytics.otpVerifyFailed(errorCode(error));
      if (!ref.mounted) return;
      state = PhoneAuthState(
        phone: phone,
        lastPhone: phone,
        country: country,
        sends: state.sends,
        error: error,
      );
    }
  }

  /// What every sign-in but the review account's does next, by code or by
  /// number alike: identify, attribute, then the paywall or the home.
  Future<void> _signedIn(
    SignInResult result, {
    required SignInMethod method,
  }) async {
    ref.read(analyticsProvider).otpVerified(
          userId: result.userId,
          newUser: result.isNewUser,
          method: method,
        );
    // The profile row exists now: put the install's ad on it.
    unawaited(
      ref.read(attributionServiceProvider).syncToServer(newSignIn: true),
    );
    if (!ref.mounted) return;
    // Someone who already pays, on a new phone or after signing out, goes
    // straight in. If the server cannot be asked they see the paywall,
    // which sends them on as soon as it can.
    bool subscribed = false;
    try {
      subscribed = await ref.read(evosBackendProvider).hasActiveSubscription();
    } on BackendFailure {
      // Left false.
    }
    if (!ref.mounted) return;
    state = const PhoneAuthState();
    ref
        .read(onboardingControllerProvider.notifier)
        .signedIn(subscribed: subscribed);
  }

  /// Back from the code screen to the mobile-number screen.
  void changeNumber() => state = PhoneAuthState(
        lastPhone: state.lastPhone,
        country: state.country,
      );
}

final NotifierProvider<PhoneAuthController, PhoneAuthState>
    phoneAuthControllerProvider =
    NotifierProvider<PhoneAuthController, PhoneAuthState>(
  PhoneAuthController.new,
);

/// Starts the subscription. `AsyncValue<void>` drives the paywall's spinner
/// and error text; the outcome itself is recorded by [OnboardingController].
class PurchaseController extends AsyncNotifier<void> {
  @override
  void build() {}

  Future<void> subscribe(UpiApp app) async {
    if (state.isLoading) return;
    // The paywall offers Pay Now only once the plan is known.
    final PaywallPlan? plan = ref.read(paywallPlanProvider);
    if (plan == null) return;
    final Analytics analytics = ref.read(analyticsProvider);
    final PaymentGateway gateway = ref.read(paymentGatewayProvider);
    final RemoteConfig config = ref.read(remoteConfigProvider);
    final OnboardingController onboarding =
        ref.read(onboardingControllerProvider.notifier);
    final String planId = config.analyticsPlanId;
    final String language = ref.read(appLanguageProvider).code;

    analytics.checkoutStarted(
      planId: planId,
      amount: plan.trialAmount,
      currency: RemoteConfig.currencyCode,
      upiApp: app.name,
      planPeriod: plan.period.code,
      language: language,
    );
    final CheckoutStageController stage =
        ref.read(checkoutStageProvider.notifier);
    state = const AsyncValue<void>.loading();
    try {
      await gateway.subscribe(
        app,
        onStage: stage.set,
        shown: plan.shown(language),
      );
    } on PaymentCanceled {
      // A cancel is not an error, the same as a cancelled sign-in. The bank
      // may still approve what the UPI app showed, so keep checking.
      analytics.checkoutCancelled(planId, gateway: gateway.lastGateway);
      _finish(const AsyncValue<void>.data(null));
      _checkLater(gateway, planId, plan);
      return;
    } on BackendFailure catch (failure, stackTrace) {
      if (failure.kind == BackendError.alreadySubscribed) {
        // Paid earlier, and the device had not heard. Nothing was bought
        // just now, so no purchase is reported, unless it was a PhonePe
        // attempt from this phone that nobody has reported yet. Asked before
        // the stage moves, which forgets that attempt.
        _finish(const AsyncValue<void>.data(null));
        _reportSavedAttempt(gateway.checkSavedAttempt(afterRefusal: true));
        onboarding.subscribed();
        return;
      }
      analytics.checkoutFailed(
        planId,
        errorCode(failure),
        gateway: gateway.lastGateway,
      );
      if (failure.kind == BackendError.signedOut) {
        _finish(const AsyncValue<void>.data(null));
        onboarding.sessionExpired();
        return;
      }
      if (failure.kind == BackendError.planChanged) {
        // The server's plan moved since the paywall asked: show the new one
        // and let the user decide. Never paid for them by a retry.
        ref.invalidate(myPlanProvider);
      }
      _finish(AsyncValue<void>.error(failure, stackTrace));
      return;
    } catch (error, stackTrace) {
      analytics.checkoutFailed(
        planId,
        errorCode(error),
        gateway: gateway.lastGateway,
      );
      _finish(AsyncValue<void>.error(error, stackTrace));
      // A pending or declined attempt may still be approved by the bank.
      if (error is PaymentFailure &&
          (error.kind == PaymentError.pending ||
              error.kind == PaymentError.declined)) {
        _checkLater(gateway, planId, plan);
      }
      return;
    }
    _finish(const AsyncValue<void>.data(null));
    _succeeded(gateway, planId, plan);
  }

  /// Back on the processing screen: stop waiting. A payment already in the UPI
  /// app is still checked on ([_checkLater]).
  void leave() => ref.read(paymentGatewayProvider).leave();

  /// Follows an attempt an earlier run of the app left open: Android closed
  /// the app while the UPI app was in front. Called when the paywall opens.
  void checkSavedAttempt() {
    _reportSavedAttempt(ref.read(paymentGatewayProvider).checkSavedAttempt());
  }

  /// Reports the purchase of an earlier attempt once [check] confirms it,
  /// also when [OnboardingController.refresh] let the user in first. Access
  /// is asked of the server and not assumed: the attempt may have been paid
  /// long enough ago for its trial to be over.
  void _reportSavedAttempt(Future<PlanPeriod?> check) {
    unawaited(check.then((PlanPeriod? period) async {
      if (period == null || !ref.mounted || state.isLoading) return;
      final OnboardingStage stage =
          ref.read(onboardingControllerProvider).stage;
      if (stage != OnboardingStage.paywall && stage != OnboardingStage.web) {
        return;
      }
      final RemoteConfig config = ref.read(remoteConfigProvider);
      _reportSuccess(ref.read(paymentGatewayProvider), config.analyticsPlanId,
          config.trialAmount, period);
      if (stage == OnboardingStage.web) return;
      state = const AsyncValue<void>.data(null);
      await ref.read(onboardingControllerProvider.notifier).refresh();
    }));
  }

  /// Clears the loading state and closes the processing screen together.
  void _finish(AsyncValue<void> next) {
    state = next;
    ref.read(checkoutStageProvider.notifier).set(CheckoutStage.idle);
  }

  void _succeeded(PaymentGateway gateway, String planId, PaywallPlan plan) {
    _reportSuccess(gateway, planId, plan.trialAmount, plan.period);
    ref.read(onboardingControllerProvider.notifier).subscribed();
  }

  void _reportSuccess(
    PaymentGateway gateway,
    String planId,
    double amount,
    PlanPeriod period,
  ) =>
      ref.read(analyticsProvider).subscriptionSucceeded(
            planId: planId,
            amount: amount,
            currency: RemoteConfig.currencyCode,
            simulated: gateway.isSimulated,
            planPeriod: period.code,
            gateway: gateway.lastGateway,
          );

  /// A late approval lets the user in by itself, as long as they are still on
  /// the paywall and have not started another attempt.
  void _checkLater(PaymentGateway gateway, String planId, PaywallPlan plan) {
    unawaited(gateway.checkLastAttempt().then((bool confirmed) {
      if (!confirmed || !ref.mounted || state.isLoading) return;
      if (ref.read(onboardingControllerProvider).stage !=
          OnboardingStage.paywall) {
        return;
      }
      state = const AsyncValue<void>.data(null);
      _succeeded(gateway, planId, plan);
    }));
  }
}

/// What the paywall's processing screen shows; idle when it is closed.
class CheckoutStageController extends Notifier<CheckoutStage> {
  @override
  CheckoutStage build() => CheckoutStage.idle;

  void set(CheckoutStage stage) => state = stage;
}

final NotifierProvider<CheckoutStageController, CheckoutStage>
    checkoutStageProvider =
    NotifierProvider<CheckoutStageController, CheckoutStage>(
  CheckoutStageController.new,
);

final AsyncNotifierProvider<PurchaseController, void>
    purchaseControllerProvider =
    AsyncNotifierProvider<PurchaseController, void>(PurchaseController.new);

// ---------------------------------------------------------------------------
// App updates
// ---------------------------------------------------------------------------

/// Google Play's in-app updates, run as the backend's policy says. Inert off
/// Android, so tests and iOS never reach Play.
final Provider<AppUpdateController> appUpdateControllerProvider =
    Provider<AppUpdateController>((Ref ref) {
  final UpdatePolicyService policy = UpdatePolicyService(
    () => ref.read(evosBackendProvider).fetchUpdateConfig(),
  );
  final AppUpdateController controller = AppUpdateController(
    gateway: !kIsWeb && Platform.isAndroid
        ? const PlayAppUpdateGateway()
        : const UnsupportedAppUpdateGateway(),
    loadPolicy: policy.load,
    store: UpdateStateStore(),
    installedVersionCode: () async =>
        int.tryParse((await PackageInfo.fromPlatform()).buildNumber),
    analytics: ref.read(analyticsProvider),
    isForeground: () {
      final AppLifecycleState? state =
          WidgetsBinding.instance.lifecycleState;
      // Cold start can report inactive or detached before the first resume.
      return state != AppLifecycleState.paused &&
          state != AppLifecycleState.hidden;
    },
  );
  ref.onDispose(controller.dispose);
  return controller;
});
