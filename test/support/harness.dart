import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:evos/house/house_models.dart';
import 'package:evos/house/house_sample.dart';
import 'package:evos/main.dart';
import 'package:evos/models/attribution.dart';
import 'package:evos/models/my_plan.dart';
import 'package:evos/providers.dart';
import 'package:evos/services/analytics.dart';
import 'package:evos/services/deep_link_service.dart';
import 'package:evos/services/evos_backend.dart';
import 'package:evos/services/onboarding_store.dart';
import 'package:evos/services/sms_code_service.dart';
import 'package:evos/services/payment_gateway.dart';

// Shared by the widget tests that pump the real NotesApp. Firebase is never
// initialised: no screen AppGate shows reads it. authStateProvider is still
// overridden with a signed-out stream in case one ever does.

const String onboardingLink = 'https://$kDeepLinkHost/onboarding';

const String phone = '9876543210';
const String rightCode = '123456';

/// Records what would have gone to the native analytics SDKs.
class Recorder implements AnalyticsClient {
  final List<(String, Map<String, Object?>)> calls =
      <(String, Map<String, Object?>)>[];

  @override
  void send(
    String method, [
    Map<String, Object?> arguments = const <String, Object?>{},
  ]) =>
      calls.add((method, arguments));

  /// Mixpanel event names, in the order sent.
  List<String> get events => <String>[
        for (final (String method, Map<String, Object?> arguments) in calls)
          if (method == 'track') arguments['event']! as String,
      ];

  Map<String, Object?> properties(String event) {
    final (String, Map<String, Object?>) call = calls.firstWhere(
      ((String, Map<String, Object?>) c) =>
          c.$1 == 'track' && c.$2['event'] == event,
    );
    return call.$2['properties']! as Map<String, Object?>;
  }

  /// Every channel method other than a Mixpanel event or a Firebase call, in
  /// the order sent.
  List<String> get otherMethods => <String>[
        for (final (String method, Map<String, Object?> _) in calls)
          if (method != 'track' && !method.startsWith(kFirebaseMethodPrefix))
            method,
      ];

  /// Firebase event names, in the order sent.
  List<String> get firebaseEvents => <String>[
        for (final (String method, Map<String, Object?> arguments) in calls)
          if (method == kFirebaseEvent) arguments['name']! as String,
      ];

  /// The parameters of the first Firebase event called [name].
  Map<String, Object?> firebaseParameters(String name) {
    final (String, Map<String, Object?>) call = calls.firstWhere(
      ((String, Map<String, Object?>) c) =>
          c.$1 == kFirebaseEvent && c.$2['name'] == name,
    );
    return call.$2['parameters']! as Map<String, Object?>;
  }

  /// The user ids given to Firebase, in order (null: signed out).
  List<String?> get firebaseUserIds => <String?>[
        for (final (String method, Map<String, Object?> arguments) in calls)
          if (method == kFirebaseUser) arguments['id'] as String?,
      ];
}

/// Stands in for Supabase. Each `...Error` field makes that call fail.
class FakeBackend implements EvosBackend {
  FakeBackend(this._store);

  final OnboardingStore _store;

  Map<String, String> config = <String, String>{};
  // A webview_url per install source, overriding config['webview_url'] when
  // fetchConfig is called with a matching source. Mirrors webview_sources.
  Map<String, String> webUrlBySource = <String, String>{};
  // Full per-source overrides (name, colour, paywall fields, ...), overlaid on
  // [config] when fetchConfig is called with a matching source. Mirrors the
  // non-null columns of a webview_sources row.
  Map<String, Map<String, String>> overridesBySource =
      <String, Map<String, String>>{};
  // How long the settings take to answer, as on a slow first launch.
  Duration configDelay = Duration.zero;
  bool subscribed = false;
  bool newUser = false;

  /// The `my_plan` answer, a failure to throw instead, how long it takes,
  /// and the install sources it was asked with.
  MyPlan myPlan = const MyPlan.legacy();
  Object? myPlanError;
  Duration myPlanDelay = Duration.zero;

  /// Calls that fail before [myPlan] is answered, as a flaky network would.
  int myPlanFailures = 0;
  final List<String?> myPlanSources = <String?>[];

  BackendError? sendError;
  BackendError? verifyError;
  BackendError? configError;
  BackendError? subscriptionError;

  final List<String> codesSentTo = <String>[];

  /// The server's `login_otp_required` is off: [signInWithNumber] signs in.
  /// False answers `otp_required` (null), as the live switch does by default.
  bool numberSignIn = false;
  BackendError? numberError;
  final List<String> numberSignInsFor = <String>[];
  int signOuts = 0;
  int subscriptionChecks = 0;

  MetaDecodeResult metaResult =
      const MetaDecodeResult(MetaDecodeStatus.notMeta);
  BackendError? attributionError;
  final List<String> decodedReferrers = <String>[];
  final List<Attribution> savedAttributions = <Attribution>[];
  BackendError? metaAnonIdError;
  final List<String> savedMetaAnonIds = <String>[];

  // Long enough for a busy state to be seen, as a real call would be.
  static const Duration _delay = Duration(milliseconds: 50);

  @override
  bool get isSignedIn => _store.loadSession() != null;

  @override
  Future<void> sendOtp(String phoneE164) async {
    await Future<void>.delayed(_delay);
    if (sendError != null) throw BackendFailure(sendError!);
    codesSentTo.add(phoneE164);
  }

  @override
  Future<SignInResult> verifyOtp(String phoneE164, String code) async {
    await Future<void>.delayed(_delay);
    if (verifyError != null) throw BackendFailure(verifyError!);
    if (code != rightCode) throw const BackendFailure(BackendError.wrongCode);
    await _store.saveSession('fake-session');
    return SignInResult(userId: 'user-1', isNewUser: newUser);
  }

  @override
  Future<SignInResult?> signInWithNumber(String phoneE164) async {
    await Future<void>.delayed(_delay);
    numberSignInsFor.add(phoneE164);
    if (numberError != null) throw BackendFailure(numberError!);
    if (!numberSignIn) return null;
    await _store.saveSession('fake-session');
    return SignInResult(userId: 'user-1', isNewUser: newUser);
  }

  @override
  Future<void> signOut() async {
    signOuts += 1;
    await _store.clearSession();
  }

  @override
  Future<Map<String, String>> fetchConfig(String? installSource) async {
    if (configDelay > Duration.zero) await Future<void>.delayed(configDelay);
    if (configError != null) throw BackendFailure(configError!);
    final String? source = installSource?.trim().toLowerCase();
    if (source == null) return config;
    return <String, String>{
      ...config,
      if (overridesBySource.containsKey(source)) ...overridesBySource[source]!,
      if (webUrlBySource.containsKey(source))
        'webview_url': webUrlBySource[source]!,
    };
  }

  @override
  Future<Map<String, String>> fetchUpdateConfig() async =>
      const <String, String>{};

  @override
  Future<bool> hasActiveSubscription() async {
    subscriptionChecks += 1;
    if (subscriptionError != null) throw BackendFailure(subscriptionError!);
    return subscribed;
  }

  @override
  Future<MyPlan> fetchMyPlan(String? installSource) async {
    myPlanSources.add(installSource);
    if (myPlanDelay > Duration.zero) await Future<void>.delayed(myPlanDelay);
    if (myPlanError != null) throw myPlanError!;
    if (myPlanFailures > 0) {
      myPlanFailures -= 1;
      throw const BackendFailure(BackendError.network);
    }
    return myPlan;
  }

  @override
  Future<SubscriptionSession> createSubscription(
    String? installSource, {
    PlanShown? shown,
    String? gatewayChoiceFor,
  }) =>
      throw UnimplementedError('Payments go through FakeGateway.');

  @override
  Future<MandateState> verifySubscription(String subscriptionId) =>
      throw UnimplementedError('Payments go through FakeGateway.');

  @override
  Future<MetaDecodeResult> decodeMetaReferrer(String referrer) async {
    decodedReferrers.add(referrer);
    return metaResult;
  }

  @override
  Future<void> saveAttribution(Attribution attribution) async {
    if (attributionError != null) throw BackendFailure(attributionError!);
    savedAttributions.add(attribution);
  }

  @override
  Future<void> saveMetaAnonId(String anonId) async {
    if (metaAnonIdError != null) throw BackendFailure(metaAnonIdError!);
    savedMetaAnonIds.add(anonId);
  }

  // ---- House plans: the sample book a test-mode build uses, with switches
  // for what the server can refuse.

  final HouseSampleBook houses = HouseSampleBook();

  /// Thrown by the next call that makes or changes something, once.
  Object? houseFailure;

  /// Thrown by every read of the plots, while set.
  BackendError? houseListError;

  /// What `notes_applied` says for a plan made with wishes written.
  final List<HouseForm> nakshaForms = <HouseForm>[];
  /// The choices each plan was asked with.
  final List<PlanChoices> nakshaChoices = <PlanChoices>[];
  /// Each change asked for: new choices, or null for "another design".
  final List<PlanChoices?> changesAsked = <PlanChoices?>[];
  int kharchaCalls = 0;

  void _maybeFailHouse() {
    final Object? failure = houseFailure;
    houseFailure = null;
    if (failure != null) throw failure;
  }

  @override
  Future<HouseQuota> houseQuota() async {
    if (houseListError != null) throw BackendFailure(houseListError!);
    return houses.quota;
  }

  @override
  Future<List<HouseSession>> houseSessions() async {
    if (houseListError != null) throw BackendFailure(houseListError!);
    return houses.sessions;
  }

  @override
  Future<HouseResult> makeNaksha({
    String? sessionId,
    HouseForm? form,
    PlanChoices? choices,
  }) async {
    await Future<void>.delayed(_delay);
    _maybeFailHouse();
    final HouseResult made =
        houses.makeNaksha(sessionId: sessionId, form: form, choices: choices);
    nakshaForms.add(made.session.form);
    nakshaChoices.add(choices ?? form?.choices ?? const PlanChoices());
    return made;
  }

  @override
  Future<HouseResult> changeNaksha(String sessionId, {PlanChoices? choices}) async {
    await Future<void>.delayed(_delay);
    _maybeFailHouse();
    // Null: "another design".
    changesAsked.add(choices);
    return houses.changeNaksha(sessionId, choices: choices);
  }

  @override
  Future<HouseResult> makeKharcha({String? sessionId, HouseForm? form}) async {
    await Future<void>.delayed(_delay);
    _maybeFailHouse();
    kharchaCalls += 1;
    return houses.makeKharcha(sessionId: sessionId, form: form);
  }

}

const UpiApp kPhonePe = UpiApp(packageName: 'com.phonepe.app', name: 'PhonePe');

/// A 1x1 transparent PNG, standing in for the icon Android draws.
final Uint8List kFakeIconPng = Uint8List.fromList(<int>[
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D,
  0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00,
  0x0B, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0x60, 0x00, 0x02, 0x00,
  0x00, 0x05, 0x00, 0x01, 0x7A, 0x5E, 0xAB, 0x3F, 0x00, 0x00, 0x00, 0x00,
  0x49, 0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
]);

/// [kPhonePe] with its icon, as a phone whose launcher icon could be drawn.
final UpiApp kPhonePeWithIcon = UpiApp(
  packageName: kPhonePe.packageName,
  name: kPhonePe.name,
  icon: kFakeIconPng,
);
const UpiApp kGooglePay = UpiApp(
  packageName: 'com.google.android.apps.nbu.paisa.user',
  name: 'Google Pay',
);

/// Stands in for Cashfree. [failure] is thrown by `subscribe` when set. One
/// UPI app by default, with no icon. Pay Now pays at once with the app in the
/// "Paying with" row; the sheet opens from that row.
class FakeGateway implements PaymentGateway {
  FakeGateway({
    this.failure,
    this.isSimulated = false,
    this.apps = const <UpiApp>[kPhonePe],
  });

  Object? failure;
  final List<UpiApp> apps;
  final List<String> paidWith = <String>[];

  /// What each checkout said the paywall showed (null: a legacy display).
  final List<PlanShown?> shownPlans = <PlanShown?>[];

  /// The stages reported through `onStage`, in order, so a test can see the
  /// processing screen was driven.
  final List<CheckoutStage> stages = <CheckoutStage>[];

  /// What [checkLastAttempt] returns, and how many times it was asked.
  bool lateConfirm = false;
  int lateChecks = 0;

  /// What [checkSavedAttempt] returns, after how long, and each time it was
  /// asked (true: after a refusal).
  PlanPeriod? savedPeriod;
  Duration savedDelay = Duration.zero;
  final List<bool> savedChecks = <bool>[];

  bool _left = false;

  @override
  String? lastGateway;

  @override
  Future<PlanPeriod?> checkSavedAttempt({bool afterRefusal = false}) async {
    savedChecks.add(afterRefusal);
    if (savedDelay > Duration.zero) await Future<void>.delayed(savedDelay);
    return savedPeriod;
  }

  @override
  final bool isSimulated;

  @override
  Future<List<UpiApp>> upiApps() async => apps;

  @override
  Future<void> subscribe(
    UpiApp app, {
    void Function(CheckoutStage stage)? onStage,
    PlanShown? shown,
  }) async {
    _left = false;
    shownPlans.add(shown);
    void emit(CheckoutStage stage) {
      stages.add(stage);
      onStage?.call(stage);
    }

    emit(CheckoutStage.preparing);
    await Future<void>.delayed(const Duration(milliseconds: 50));
    if (_left) throw const PaymentCanceled();
    if (failure != null) throw failure!;
    emit(CheckoutStage.confirming);
    paidWith.add(app.name);
  }

  @override
  void leave() => _left = true;

  @override
  Future<bool> checkLastAttempt() async {
    lateChecks += 1;
    return lateConfirm;
  }
}

/// Stands in for Android's SMS consent sheet: [deliver] is the user tapping
/// Allow on an SMS.
class FakeSmsReader implements SmsCodeReader {
  void Function(String code)? _onCode;
  int starts = 0;
  int stops = 0;

  bool get listening => _onCode != null;

  @override
  Future<void> start(void Function(String code) onCode) async {
    starts += 1;
    _onCode = onCode;
  }

  @override
  Future<void> stop() async {
    stops += 1;
    _onCode = null;
  }

  void deliver(String code) => _onCode?.call(code);
}

class Harness {
  Harness(this.recorder, this.backend, this.gateway, this.sms);

  final Recorder recorder;
  final FakeBackend backend;
  final FakeGateway gateway;
  final FakeSmsReader sms;
}

/// Starts the app the way `main()` does, minus Firebase. [setup] runs before
/// the first frame, to arrange what the server will say.
Future<Harness> launch(
  WidgetTester tester, {
  String? coldStartLink,
  String? installReferrer,
  String? installSource,
  FakeGateway? gateway,
  void Function(FakeBackend backend)? setup,
  // More overrides, for a test that replaces something of its own.
  List<Override> overrides = const <Override>[],
  // False returns after the first frames, for what shows while loading.
  bool settle = true,
  // The language already chosen, as for every user before this one. Null
  // leaves a fresh install, which opens on the language screen. A language
  // already saved by the test (`app_language_v1` or `house_language_v1`)
  // wins.
  String? language = 'en',
}) async {
  if (coldStartLink != null) {
    tester.platformDispatcher.defaultRouteNameTestValue = coldStartLink;
    addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
  }

  final DeepLinkService deepLinks = DeepLinkService(tester.binding)..start();
  addTearDown(deepLinks.dispose);
  final OnboardingStore store = await OnboardingStore.open();
  if (installSource != null) await store.saveInstallSource(installSource);
  if (language != null && store.appLanguage == null) {
    await store.saveAppLanguage(language);
  }
  final Harness harness = Harness(
    Recorder(),
    FakeBackend(store),
    gateway ?? FakeGateway(),
    FakeSmsReader(),
  );
  setup?.call(harness.backend);

  await tester.pumpWidget(
    ProviderScope(
      overrides: <Override>[
        analyticsProvider.overrideWithValue(Analytics(harness.recorder)),
        deepLinkServiceProvider.overrideWithValue(deepLinks),
        onboardingStoreProvider.overrideWithValue(store),
        installReferrerProvider.overrideWithValue(installReferrer),
        evosBackendProvider.overrideWithValue(harness.backend),
        paymentGatewayProvider.overrideWithValue(harness.gateway),
        smsCodeReaderProvider.overrideWithValue(harness.sms),
        authStateProvider.overrideWith((Ref ref) => Stream<User?>.value(null)),
        ...overrides,
      ],
      child: const NotesApp(),
    ),
  );
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
  }
  return harness;
}

/// Delivers a link the way the engine does while the app is running.
Future<void> openLinkWhileRunning(WidgetTester tester, String link) async {
  await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
    'flutter/navigation',
    const JSONMethodCodec().encodeMethodCall(
      MethodCall('pushRouteInformation', <String, Object?>{
        'location': link,
        'state': null,
      }),
    ),
    (ByteData? _) {},
  );
  await tester.pumpAndSettle();
}

/// Both sign-in screens have exactly one text field.
Future<void> sendCode(WidgetTester tester, [String number = phone]) async {
  await tester.enterText(find.byType(TextField), number);
  await tester.pump();
  // By identifier, so the helper works in every language. Scrolled to first:
  // under the sign-in header it can be below a small screen's fold.
  await tester.ensureVisible(find.bySemanticsIdentifier('send_code_button'));
  await tester.pump();
  await tester.tap(find.bySemanticsIdentifier('send_code_button'));
  await tester.pumpAndSettle();
}

/// The sixth digit submits by itself.
Future<void> enterCode(WidgetTester tester, [String code = rightCode]) async {
  await tester.enterText(find.byType(TextField), code);
  await tester.pumpAndSettle();
}

Future<void> signIn(WidgetTester tester) async {
  await sendCode(tester);
  await enterCode(tester);
}

/// The paywall's one pay button ("Pay Now ₹3").
final Finder payNowButton = find.bySemanticsIdentifier('paywall_try_now_button');

/// The "Paying with" row over Pay Now; tapping it opens the UPI app sheet.
final Finder upiSelector = find.bySemanticsIdentifier('paywall_upi_selector');

Future<void> openUpiSheet(WidgetTester tester) async {
  await tester.tap(upiSelector);
  await tester.pumpAndSettle();
}

Future<void> tapTryNow(WidgetTester tester) async {
  await tester.tap(find.bySemanticsIdentifier('paywall_try_now_button'));
  await tester.pumpAndSettle();
}
