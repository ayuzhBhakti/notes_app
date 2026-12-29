import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:evos/models/attribution.dart';
import 'package:evos/models/my_plan.dart';
import 'package:evos/services/evos_backend.dart';
import 'package:evos/services/payment_gateway.dart';

/// Records the install source passed to [createSubscription] and otherwise
/// lets the subscribe flow run to a confirmed mandate.
class _RecordingBackend implements EvosBackend {
  String? passedSource;
  PlanShown? passedShown;
  bool createCalled = false;

  // Nothing here makes house plans: those calls are not part of a payment.
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);

  @override
  Future<SubscriptionSession> createSubscription(
    String? installSource, {
    PlanShown? shown,
    String? gatewayChoiceFor,
  }) async {
    createCalled = true;
    passedSource = installSource;
    passedShown = shown;
    return const SubscriptionSession(
      subscriptionId: 'sub_1',
      sessionId: 'sess_1',
      environment: 'sandbox',
      authorizationAmount: 3,
    );
  }

  @override
  Future<MandateState> verifySubscription(String subscriptionId) async =>
      MandateState.confirmed;

  @override
  Future<Map<String, String>> fetchUpdateConfig() async =>
      const <String, String>{};

  @override
  Future<bool> hasActiveSubscription() async => false;

  @override
  bool get isSignedIn => true;

  @override
  Future<Map<String, String>> fetchConfig(String? installSource) async =>
      <String, String>{};

  @override
  Future<void> sendOtp(String phoneE164) async {}

  @override
  Future<SignInResult> verifyOtp(String phoneE164, String code) async =>
      const SignInResult(userId: 'u', isNewUser: false);

  @override
  Future<SignInResult?> signInWithNumber(String phoneE164) async => null;

  @override
  Future<void> signOut() async {}

  @override
  Future<MetaDecodeResult> decodeMetaReferrer(String referrer) async =>
      const MetaDecodeResult(MetaDecodeStatus.notMeta);

  @override
  Future<void> saveAttribution(Attribution attribution) async {}

  @override
  Future<void> saveMetaAnonId(String anonId) async {}
}

/// A platform that opens instantly and never calls back, so the gateway
/// falls through to the server confirmation (verifySubscription).
class _FakePlatform implements PaymentsPlatform {
  final StreamController<CashfreeResult> _results =
      StreamController<CashfreeResult>.broadcast();

  @override
  Future<List<UpiApp>> upiApps() async => const <UpiApp>[];

  @override
  Future<void> start({
    required String subscriptionId,
    required String sessionId,
    required String environment,
    required String upiPackage,
  }) async {}

  @override
  Future<void> openMandateLink({
    required String link,
    required String upiPackage,
  }) async {}

  @override
  Stream<CashfreeResult> get results => _results.stream;

  @override
  Future<void> nextResume() async {}
}

void main() {
  test('CashfreePaymentGateway forwards the normalised install source', () async {
    final _RecordingBackend backend = _RecordingBackend();
    final CashfreePaymentGateway gateway = CashfreePaymentGateway(
      backend,
      installSource: 'FilmyFace', // mixed case on purpose
      platform: _FakePlatform(),
      callbackGrace: const Duration(milliseconds: 1),
      holdInterval: const Duration(milliseconds: 1),
    );

    await gateway.subscribe(
      const UpiApp(packageName: 'com.example.upi', name: 'UPI'),
    );

    expect(backend.createCalled, isTrue);
    expect(backend.passedSource, 'filmyface');
  });

  test('a null install source is forwarded as null', () async {
    final _RecordingBackend backend = _RecordingBackend();
    final CashfreePaymentGateway gateway = CashfreePaymentGateway(
      backend,
      platform: _FakePlatform(),
      callbackGrace: const Duration(milliseconds: 1),
      holdInterval: const Duration(milliseconds: 1),
    );

    await gateway.subscribe(
      const UpiApp(packageName: 'com.example.upi', name: 'UPI'),
    );

    expect(backend.passedSource, isNull);
    expect(backend.passedShown, isNull);
  });

  test('what the paywall showed reaches the backend unchanged', () async {
    final _RecordingBackend backend = _RecordingBackend();
    final CashfreePaymentGateway gateway = CashfreePaymentGateway(
      backend,
      platform: _FakePlatform(),
      callbackGrace: const Duration(milliseconds: 1),
      holdInterval: const Duration(milliseconds: 1),
    );
    const PlanShown shown = PlanShown(
      period: PlanPeriod.week,
      amount: 99,
      language: 'te',
    );

    await gateway.subscribe(
      const UpiApp(packageName: 'com.example.upi', name: 'UPI'),
      shown: shown,
    );

    expect(backend.passedShown, same(shown));
  });
}
