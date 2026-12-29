import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:evos/models/my_plan.dart';
import 'package:evos/models/remote_config.dart';
import 'package:evos/services/evos_backend.dart';
import 'package:evos/services/onboarding_store.dart';
import 'package:evos/services/payment_gateway.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/harness.dart';

// The checkout while the server picks the gateway (docs/PHONEPE_PLAN.md):
// what is asked, what is opened, and what is believed afterwards.

const String _link = 'upi://mandate?pa=x@ybl&am=1.00&sign=abc%2B';
const UpiApp _gpay = kGooglePay;

String _phonepeId([DateTime? at]) =>
    'pp_0123456789ab_${(at ?? DateTime.now()).millisecondsSinceEpoch}';

SubscriptionSession _phonepe(String id) => SubscriptionSession.phonepe(
      subscriptionId: id,
      intentUrl: _link,
      environment: 'production',
      authorizationAmount: 1,
    );

const SubscriptionSession _cashfree = SubscriptionSession(
  subscriptionId: 'ev_1',
  sessionId: 'sess_1',
  environment: 'production',
  authorizationAmount: 1,
);

class _Backend implements EvosBackend {
  _Backend(this.session);

  SubscriptionSession session;
  Duration createDelay = Duration.zero;
  BackendFailure? refusal;

  /// One answer per question; the last one repeats.
  List<MandateState> answers = <MandateState>[MandateState.confirmed];
  final List<String?> choices = <String?>[];
  final List<String> verified = <String>[];

  @override
  Future<SubscriptionSession> createSubscription(
    String? installSource, {
    PlanShown? shown,
    String? gatewayChoiceFor,
  }) async {
    choices.add(gatewayChoiceFor);
    await Future<void>.delayed(createDelay);
    if (refusal != null) throw refusal!;
    return session;
  }

  @override
  Future<MandateState> verifySubscription(String subscriptionId) async {
    verified.add(subscriptionId);
    return answers.length > 1 ? answers.removeAt(0) : answers.first;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Platform implements PaymentsPlatform {
  final StreamController<CashfreeResult> callbacks =
      StreamController<CashfreeResult>.broadcast(sync: true);
  final Completer<void> resumed = Completer<void>();
  final List<String> opened = <String>[];
  PlatformException? openError;

  @override
  Future<List<UpiApp>> upiApps() async => const <UpiApp>[_gpay];

  @override
  Future<void> start({
    required String subscriptionId,
    required String sessionId,
    required String environment,
    required String upiPackage,
  }) async =>
      opened.add('cashfree:$sessionId:$upiPackage');

  @override
  Future<void> openMandateLink({
    required String link,
    required String upiPackage,
  }) async {
    if (openError != null) throw openError!;
    opened.add('link:$link:$upiPackage');
  }

  @override
  Stream<CashfreeResult> get results => callbacks.stream;

  @override
  Future<void> nextResume() => resumed.future;
}

Future<void> _settle() => Future<void>.delayed(const Duration(milliseconds: 5));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late OnboardingStore store;
  late _Platform platform;

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    store = await OnboardingStore.open();
    platform = _Platform();
  });

  CashfreePaymentGateway gatewayFor(_Backend backend, {bool choice = true}) =>
      CashfreePaymentGateway(
        backend,
        platform: platform,
        store: store,
        gatewayChoice: () => choice,
        holdLimit: const Duration(milliseconds: 60),
        choiceHoldLimit: const Duration(milliseconds: 200),
        holdInterval: const Duration(milliseconds: 5),
        backgroundLimit: const Duration(milliseconds: 60),
        backgroundInterval: const Duration(milliseconds: 5),
        // Long: a PhonePe attempt must not wait for it.
        callbackGrace: const Duration(seconds: 30),
      );

  group('the switch', () {
    test('off: the server is not asked to pick', () async {
      final _Backend backend = _Backend(_cashfree);
      final CashfreePaymentGateway gateway = gatewayFor(backend, choice: false);
      final Future<void> paying = gateway.subscribe(_gpay);
      await _settle();
      platform.callbacks
          .add(const CashfreeResult(subscriptionId: 'ev_1', ok: true));
      await paying;

      expect(backend.choices, <String?>[null]);
      expect(platform.opened, <String>['cashfree:sess_1:${_gpay.packageName}']);
      expect(gateway.lastGateway, 'cashfree');
      expect(store.pendingMandate, isNull);
    });

    test('on, and the server picks Cashfree: the Cashfree flow as it is',
        () async {
      final _Backend backend = _Backend(_cashfree);
      final CashfreePaymentGateway gateway = gatewayFor(backend);
      final Future<void> paying = gateway.subscribe(_gpay);
      await _settle();
      platform.callbacks.add(const CashfreeResult(
          subscriptionId: null, ok: false, code: 'action_cancelled'));

      await expectLater(paying, throwsA(isA<PaymentCanceled>()));
      expect(backend.choices, <String?>[_gpay.packageName]);
      expect(store.pendingMandate, isNull);
    });

    test('on: creating may take longer than the usual wait', () async {
      final _Backend backend = _Backend(_phonepe(_phonepeId()))
        ..createDelay = const Duration(milliseconds: 100);
      platform.resumed.complete();
      await gatewayFor(backend).subscribe(_gpay);

      final _Backend slow = _Backend(_cashfree)
        ..createDelay = const Duration(milliseconds: 100);
      await expectLater(
        gatewayFor(slow, choice: false).subscribe(_gpay),
        throwsA(isA<PaymentFailure>().having((PaymentFailure f) => f.kind,
            'kind', PaymentError.slowNetwork)),
      );
    });

    test('is the exact word true in the settings', () {
      bool of(String? value) => RemoteConfig.fromRows(<String, String>{
            'gateway_checkout_enabled': ?value,
          }).gatewayCheckout;
      expect(of('true'), isTrue);
      expect(of(' TRUE '), isTrue);
      for (final String? value in <String?>[null, '', 'false', '1', 'yes']) {
        expect(of(value), isFalse, reason: '$value');
      }
    });
  });

  group('a PhonePe attempt', () {
    test('opens the link and confirms as soon as the user is back', () async {
      final String id = _phonepeId();
      final _Backend backend = _Backend(_phonepe(id));
      final CashfreePaymentGateway gateway = gatewayFor(backend);
      final List<CheckoutStage> stages = <CheckoutStage>[];
      final Future<void> paying =
          gateway.subscribe(_gpay, onStage: stages.add);
      await _settle();
      expect(platform.opened, <String>['link:$_link:${_gpay.packageName}']);
      expect(store.pendingMandate, id);
      expect(backend.verified, isEmpty);

      platform.resumed.complete();
      await paying;

      expect(backend.verified, <String>[id]);
      expect(stages, <CheckoutStage>[
        CheckoutStage.preparing,
        CheckoutStage.openingApp,
        CheckoutStage.confirming,
      ]);
      expect(gateway.lastGateway, 'phonepe');
      expect(store.pendingMandate, isNull);
    });

    test('is not ended by a late Cashfree refusal', () async {
      final _Backend backend = _Backend(_phonepe(_phonepeId()));
      final Future<void> paying = gatewayFor(backend).subscribe(_gpay);
      await _settle();
      platform.callbacks.add(const CashfreeResult(
          subscriptionId: null, ok: false, code: 'action_cancelled'));
      await _settle();
      expect(backend.verified, isEmpty);

      platform.resumed.complete();
      await paying;
    });

    test('refused: told at once, and not asked about again', () async {
      final _Backend backend = _Backend(_phonepe(_phonepeId()))
        ..answers = <MandateState>[MandateState.pending, MandateState.failed];
      platform.resumed.complete();
      final CashfreePaymentGateway gateway = gatewayFor(backend);

      await expectLater(
        gateway.subscribe(_gpay),
        throwsA(isA<PaymentFailure>()
            .having((PaymentFailure f) => f.kind, 'kind', PaymentError.declined)
            .having((PaymentFailure f) => f.code, 'code', 'mandate_failed')),
      );
      expect(backend.verified, hasLength(2));
      expect(store.pendingMandate, isNull);
      expect(await gateway.checkLastAttempt(), isFalse);
      expect(backend.verified, hasLength(3));
    });

    test('unanswered: kept, and a late approval is caught', () async {
      final String id = _phonepeId();
      final _Backend backend = _Backend(_phonepe(id))
        ..answers = <MandateState>[MandateState.pending];
      platform.resumed.complete();
      final CashfreePaymentGateway gateway = gatewayFor(backend);

      await expectLater(
        gateway.subscribe(_gpay),
        throwsA(isA<PaymentFailure>().having(
            (PaymentFailure f) => f.kind, 'kind', PaymentError.pending)),
      );
      expect(store.pendingMandate, id);

      backend.answers = <MandateState>[
        MandateState.pending,
        MandateState.confirmed,
      ];
      expect(await gateway.checkLastAttempt(), isTrue);
      expect(store.pendingMandate, isNull);
    });

    test('Back while in the UPI app cancels, and it is still followed',
        () async {
      final String id = _phonepeId();
      final CashfreePaymentGateway gateway = gatewayFor(_Backend(_phonepe(id)));
      final Future<void> paying = gateway.subscribe(_gpay);
      await _settle();
      gateway.leave();
      await expectLater(paying, throwsA(isA<PaymentCanceled>()));
      expect(store.pendingMandate, id);
      expect(await gateway.checkLastAttempt(), isTrue);
    });

    test('a UPI app that is gone says so, and nothing is kept', () async {
      platform.openError = PlatformException(code: 'upi_app_unavailable');
      await expectLater(
        gatewayFor(_Backend(_phonepe(_phonepeId()))).subscribe(_gpay),
        throwsA(isA<PaymentFailure>().having((PaymentFailure f) => f.kind,
            'kind', PaymentError.upiAppUnavailable)),
      );
      expect(store.pendingMandate, isNull);
    });
  });

  group('after Android closed the app', () {
    test('the saved attempt is followed', () async {
      final String id = _phonepeId();
      await store.savePendingMandate(id, 'week');
      final _Backend backend = _Backend(_cashfree);
      final CashfreePaymentGateway gateway = gatewayFor(backend, choice: false);

      expect(await gateway.checkSavedAttempt(), PlanPeriod.week);
      expect(backend.verified, <String>[id]);
      expect(gateway.lastGateway, 'phonepe');
      expect(store.pendingMandate, isNull);
    });

    test('with none saved nothing is asked', () async {
      final _Backend backend = _Backend(_cashfree);
      expect(await gatewayFor(backend).checkSavedAttempt(), isNull);
      expect(backend.verified, isEmpty);
    });

    test('one from more than 48 hours ago, or unreadable, is dropped',
        () async {
      for (final String id in <String>[
        _phonepeId(DateTime.now().subtract(const Duration(hours: 49))),
        'pp_x',
      ]) {
        await store.savePendingMandate(id, 'week');
        final _Backend backend = _Backend(_cashfree);
        expect(await gatewayFor(backend).checkSavedAttempt(), isNull);
        expect(backend.verified, isEmpty);
        expect(store.pendingMandate, isNull);
      }
    });

    test('a new Pay Now wins over the saved one', () async {
      await store.savePendingMandate(_phonepeId(), 'week');
      final _Backend backend = _Backend(_cashfree)
        ..answers = <MandateState>[MandateState.pending];
      final CashfreePaymentGateway gateway = gatewayFor(backend);
      final Future<PlanPeriod?> saved = gateway.checkSavedAttempt();
      final Future<void> paying = gateway.subscribe(_gpay);
      backend.answers = <MandateState>[MandateState.confirmed];
      await _settle();
      platform.callbacks
          .add(const CashfreeResult(subscriptionId: 'ev_1', ok: true));
      await paying;
      expect(await saved, isNull);
    });

    test('a refusal of a new attempt finds the paid one, and its period',
        () async {
      final String id = _phonepeId();
      final _Backend backend = _Backend(_phonepe(id))
        ..answers = <MandateState>[MandateState.pending];
      platform.resumed.complete();
      final CashfreePaymentGateway gateway = gatewayFor(backend);
      await expectLater(
        gateway.subscribe(_gpay,
            shown: const PlanShown(
                period: PlanPeriod.week, amount: 499, language: 'en')),
        throwsA(isA<PaymentFailure>()),
      );
      backend.refusal = const BackendFailure(BackendError.alreadySubscribed);
      await expectLater(
          gateway.subscribe(_gpay), throwsA(isA<BackendFailure>()));

      backend.answers = <MandateState>[MandateState.confirmed];
      expect(await gateway.checkSavedAttempt(), isNull);
      expect(await gateway.checkSavedAttempt(afterRefusal: true),
          PlanPeriod.week);
      expect(gateway.lastGateway, 'phonepe');
      // Reported once: nothing is left to find.
      expect(await gateway.checkSavedAttempt(afterRefusal: true), isNull);
    });

    test('signing out forgets it', () async {
      await store.saveSession('s');
      await store.savePendingMandate(_phonepeId(), 'week');
      final Future<void> clearing = store.clearSession();
      expect(store.loadSession(), isNull);
      expect(store.pendingMandate, isNull);
      await clearing;
    });
  });

  group('the request', () {
    const PlanShown shown =
        PlanShown(period: PlanPeriod.week, amount: 499, language: 'hi');

    test('with the switch off is the one older versions send', () {
      final CheckoutRequest request = CheckoutRequest.of(
          installSource: 'facebook', shown: null, gatewayChoiceFor: null);
      expect(request.function, 'create-cashfree-subscription');
      expect(request.body, <String, Object?>{'install_source': 'facebook'});
    });

    test('with it on adds what the app can open and the UPI app', () {
      final CheckoutRequest request = CheckoutRequest.of(
        installSource: null,
        shown: shown,
        gatewayChoiceFor: 'com.phonepe.app',
      );
      expect(request.function, 'create-subscription');
      expect(request.body, <String, Object?>{
        'shown_period': 'week',
        'shown_amount': 499,
        'language': 'hi',
        'gateways': <String>['cashfree', 'phonepe'],
        'upi_app': 'com.phonepe.app',
      });
    });
  });

  group('the answer', () {
    final Map<String, Object?> phonepe = <String, Object?>{
      'gateway': 'phonepe',
      'subscription_id': 'pp_0123456789ab_1766990000000',
      'intent_url': _link,
      'environment': 'production',
      'authorization_amount': 1,
    };

    test('PhonePe: the link, untouched', () {
      final SubscriptionSession s = SupabaseEvosBackend.parseSession(phonepe);
      expect(s.gateway, MandateGateway.phonepe);
      expect(s.intentUrl, _link);
      expect(s.sessionId, isNull);
      expect(s.authorizationAmount, 1);
    });

    test('Cashfree, with or without the gateway named', () {
      for (final String? gateway in <String?>[null, 'cashfree']) {
        final SubscriptionSession s =
            SupabaseEvosBackend.parseSession(<String, Object?>{
          'gateway': ?gateway,
          'subscription_id': 'ev_1',
          'subscription_session_id': 'sess',
          'environment': 'production',
          'authorization_amount': 1,
        });
        expect(s.gateway, MandateGateway.cashfree);
        expect(s.sessionId, 'sess');
      }
    });

    test('anything that is not a UPI link is refused', () {
      for (final Object? link in <Object?>[
        null,
        '',
        'https://example.com',
        'intent://x#Intent;scheme=upi;end',
        5,
      ]) {
        expect(
          () => SupabaseEvosBackend.parseSession(
              <String, Object?>{...phonepe, 'intent_url': link}),
          throwsA(isA<BackendFailure>()),
          reason: '$link',
        );
      }
      expect(
        () => SupabaseEvosBackend.parseSession(
            <String, Object?>{...phonepe, 'subscription_id': 'ev_1'}),
        throwsA(isA<BackendFailure>()),
      );
      expect(() => SupabaseEvosBackend.parseSession('x'),
          throwsA(isA<BackendFailure>()));
    });

    test('a mandate: only a PhonePe one can be finally refused here', () {
      MandateState of(Map<String, Object?> data, MandateGateway gateway) =>
          SupabaseEvosBackend.parseMandateState(data, gateway);
      const Map<String, Object?> failed = <String, Object?>{
        'mandate_success': false,
        'is_active': false,
        'authorization_status': 'FAILED',
      };
      expect(of(failed, MandateGateway.phonepe), MandateState.failed);
      expect(of(failed, MandateGateway.cashfree), MandateState.pending);
      for (final MandateGateway gateway in MandateGateway.values) {
        expect(of(<String, Object?>{'mandate_success': true}, gateway),
            MandateState.confirmed);
        expect(of(<String, Object?>{...failed, 'is_active': true}, gateway),
            MandateState.confirmed);
        expect(of(<String, Object?>{'authorization_status': 'PENDING'}, gateway),
            MandateState.pending);
      }
      expect(MandateGateway.of('pp_1'), MandateGateway.phonepe);
      expect(MandateGateway.of('ev_pp_1'), MandateGateway.cashfree);
    });
  });

  test('the channel is asked to open the link in the chosen app', () async {
    final List<MethodCall> calls = <MethodCall>[];
    const MethodChannel channel = MethodChannel('com.spacewire.evos/payments');
    final TestDefaultBinaryMessenger messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (MethodCall call) async {
      calls.add(call);
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

    await MethodChannelPaymentsPlatform()
        .openMandateLink(link: _link, upiPackage: 'net.one97.paytm');

    expect(calls.single.method, 'openMandateLink');
    expect(calls.single.arguments, <String, Object?>{
      'link': _link,
      'upiPackage': 'net.one97.paytm',
    });
  });

  group('on the paywall', () {
    setUp(() => SharedPreferences.setMockInitialValues(<String, Object>{
          'onboarding_v1': '{"stage":"paywall"}',
          'evos_session_v1': 'fake-session',
        }));

    int successes(Harness h) => h.recorder.events
        .where((String event) => event == 'Subscription Succeeded')
        .length;

    testWidgets('a saved attempt that went through lets the user in',
        (WidgetTester tester) async {
      final Harness h = await launch(
        tester,
        gateway: FakeGateway()
          ..savedPeriod = PlanPeriod.week
          ..lastGateway = 'phonepe',
        setup: (FakeBackend backend) => backend.subscribed = true,
      );
      expect(h.gateway.savedChecks, <bool>[false]);
      expect(successes(h), 1);
      final Map<String, Object?> sent =
          h.recorder.properties('Subscription Succeeded');
      expect(sent['gateway'], 'phonepe');
      expect(sent['plan_period'], 'week');
      expect(h.recorder.events, contains('House Home Viewed'));
    });

    testWidgets('it is reported once even when the settings answer first',
        (WidgetTester tester) async {
      final Harness h = await launch(
        tester,
        gateway: FakeGateway()
          ..savedPeriod = PlanPeriod.month
          ..savedDelay = const Duration(seconds: 2),
        setup: (FakeBackend backend) => backend.subscribed = true,
      );
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
      expect(h.recorder.events, contains('House Home Viewed'));
      expect(successes(h), 1);
      expect(h.recorder.otherMethods, contains('metaStartTrial'));
    });

    testWidgets('paid, but its trial is over: reported, and not let in',
        (WidgetTester tester) async {
      final Harness h = await launch(
        tester,
        gateway: FakeGateway()..savedPeriod = PlanPeriod.month,
      );
      expect(successes(h), 1);
      expect(h.recorder.events, isNot(contains('House Home Viewed')));
      expect(find.textContaining('Pay Now'), findsWidgets);
    });

    testWidgets('Pay Now refused because the earlier attempt is paid',
        (WidgetTester tester) async {
      final FakeGateway gateway = FakeGateway(
          failure: const BackendFailure(BackendError.alreadySubscribed));
      final Harness h = await launch(tester, gateway: gateway);
      expect(successes(h), 0);
      gateway
        ..savedPeriod = PlanPeriod.month
        ..lastGateway = 'phonepe';
      h.backend.subscribed = true;

      await tester.tap(find.textContaining('Pay Now').last);
      await tester.pumpAndSettle();

      expect(gateway.savedChecks, <bool>[false, true]);
      expect(successes(h), 1);
      expect(h.recorder.events, contains('House Home Viewed'));
    });

    testWidgets('a refusal by PhonePe says who refused',
        (WidgetTester tester) async {
      final Harness h = await launch(
        tester,
        gateway: FakeGateway(
          failure: const PaymentFailure(PaymentError.declined,
              code: 'mandate_failed'),
        )..lastGateway = 'phonepe',
      );
      await tester.tap(find.textContaining('Pay Now').last);
      await tester.pumpAndSettle();
      final Map<String, Object?> sent = h.recorder.properties('Checkout Failed');
      expect(sent['reason'], 'mandate_failed');
      expect(sent['gateway'], 'phonepe');
      expect(successes(h), 0);
    });
  });
}
