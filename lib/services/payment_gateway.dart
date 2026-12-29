import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../models/my_plan.dart';
import 'evos_backend.dart';
import 'onboarding_store.dart';

/// A UPI app installed on this phone that can approve an AutoPay mandate.
class UpiApp {
  const UpiApp({required this.packageName, required this.name, this.icon});

  final String packageName;

  /// Shown to the user, and sent to analytics. Never the package name.
  final String name;

  /// The app's launcher icon as PNG bytes, drawn by Android
  /// (`UpiAppIcons.kt`); null when it could not be drawn, and the paywall
  /// shows the name's first letter instead. Never sent anywhere.
  final Uint8List? icon;
}

/// The user backed out of the UPI app, or left the processing screen. Never
/// shown as an error.
class PaymentCanceled implements Exception {
  const PaymentCanceled();

  @override
  String toString() => 'PaymentCanceled';
}

enum PaymentError {
  /// The chosen UPI app is gone or cannot take a mandate.
  upiAppUnavailable,

  /// The UPI app or the bank refused.
  declined,

  /// The gateway has not confirmed the mandate in the time the screen waits.
  /// Money may have moved: the gateway keeps checking ([PaymentGateway.checkLastAttempt]).
  pending,

  /// The server did not answer in time while preparing the payment.
  slowNetwork,

  /// Payments are not available on this platform.
  unsupported,
}

class PaymentFailure implements Exception {
  const PaymentFailure(this.kind, {this.code});

  final PaymentError kind;

  /// The gateway's own short code for a refusal, for analytics.
  final String? code;

  @override
  String toString() => 'PaymentFailure(${code ?? kind.name})';
}

/// What the paywall's processing screen says while a payment is under way;
/// [idle] when it is closed.
enum CheckoutStage { idle, preparing, openingApp, confirming }

/// The seam between the paywall and whoever takes the money. The screens know
/// only this interface.
abstract class PaymentGateway {
  /// True when no real payment is taken. The paywall says so on screen.
  bool get isSimulated;

  /// In the order they should be offered; the first is preselected.
  Future<List<UpiApp>> upiApps();

  /// One tap on Pay Now. Completes once the server has confirmed the mandate;
  /// throws [PaymentCanceled] if the user backs out or calls [leave], and
  /// [PaymentFailure] or [BackendFailure] otherwise. [onStage] reports what
  /// the processing screen should say. Never waits more than a few seconds for
  /// the server, so the screen cannot stay stuck. [shown] is the on-demand
  /// plan the paywall showed, or null for today's plan (see [PlanShown]).
  Future<void> subscribe(
    UpiApp app, {
    void Function(CheckoutStage stage)? onStage,
    PlanShown? shown,
  });

  /// Back on the processing screen: [subscribe] stops waiting and throws
  /// [PaymentCanceled]. A payment already in the UPI app keeps going.
  void leave();

  /// Keeps asking about the last attempt for a minute, without blocking any
  /// screen; true once the gateway confirms it. Its answer on the phone is
  /// not final, and the bank may still approve. A new [subscribe] makes this
  /// return false.
  Future<bool> checkLastAttempt();

  /// The same, for an earlier attempt whose outcome this phone never heard:
  /// Android closed the app while the UPI app was in front. The plan period
  /// it paid for, or null with none, or none confirmed.
  ///
  /// Does nothing once this run has started an attempt, which has its own
  /// checks; [afterRefusal] asks anyway, when the server refused a new
  /// attempt because an earlier one is already paid.
  Future<PlanPeriod?> checkSavedAttempt({bool afterRefusal = false});

  /// Who took the last attempt (`cashfree` or `phonepe`), for analytics. Null
  /// until the server has answered it, and in test mode.
  String? get lastGateway;
}

/// Stands in when the build has no backend. Every purchase succeeds, nothing
/// is charged, and nothing is verified.
class SimulatedPaymentGateway implements PaymentGateway {
  const SimulatedPaymentGateway({
    this.delay = const Duration(milliseconds: 1200),
  });

  /// Long enough for the processing screen to be seen.
  final Duration delay;

  @override
  bool get isSimulated => true;

  @override
  Future<List<UpiApp>> upiApps() async => const <UpiApp>[
        UpiApp(packageName: 'simulated', name: 'Test UPI app'),
      ];

  @override
  Future<void> subscribe(
    UpiApp app, {
    void Function(CheckoutStage stage)? onStage,
    PlanShown? shown,
  }) async {
    onStage?.call(CheckoutStage.preparing);
    await Future<void>.delayed(delay ~/ 2);
    onStage?.call(CheckoutStage.confirming);
    await Future<void>.delayed(delay ~/ 2);
  }

  @override
  void leave() {}

  @override
  Future<bool> checkLastAttempt() async => false;

  @override
  Future<PlanPeriod?> checkSavedAttempt({bool afterRefusal = false}) async =>
      null;

  @override
  String? get lastGateway => null;
}

/// What the Cashfree SDK said when the UPI app handed back.
class CashfreeResult {
  const CashfreeResult({
    required this.subscriptionId,
    required this.ok,
    this.code,
  });

  final String? subscriptionId;

  /// True for Cashfree's "verify" callback: the UPI app reported back, and
  /// only the server can say whether the mandate really went through.
  final bool ok;

  /// Cashfree's code for a failure (`action_cancelled` when backed out).
  final String? code;
}

/// The parts of the phone the gateway needs, behind a seam tests replace.
abstract class PaymentsPlatform {
  Future<List<UpiApp>> upiApps();

  /// Opens [upiPackage] through the Cashfree SDK. Returns once it is opened;
  /// the outcome arrives on [results].
  Future<void> start({
    required String subscriptionId,
    required String sessionId,
    required String environment,
    required String upiPackage,
  });

  /// Opens a PhonePe mandate [link] (`upi://` only) in [upiPackage]. Returns
  /// once it is opened. There is no SDK and no callback: when the user comes
  /// back, the server is asked.
  Future<void> openMandateLink({
    required String link,
    required String upiPackage,
  });

  /// Cashfree's callbacks, as they arrive.
  Stream<CashfreeResult> get results;

  /// Completes the next time the app comes back to the front.
  Future<void> nextResume();
}

/// The method channel handled by `android/.../payments/PaymentsChannel.kt`.
class MethodChannelPaymentsPlatform implements PaymentsPlatform {
  MethodChannelPaymentsPlatform() {
    _channel.setMethodCallHandler((MethodCall call) async {
      if (call.method != 'cashfreeResult') return;
      final Map<Object?, Object?> args =
          call.arguments as Map<Object?, Object?>;
      _results.add(CashfreeResult(
        subscriptionId: args['subscriptionId'] as String?,
        ok: args['ok'] == true,
        code: args['code'] as String?,
      ));
    });
  }

  static const MethodChannel _channel = MethodChannel(
    'com.spacewire.evos/payments',
  );

  final StreamController<CashfreeResult> _results =
      StreamController<CashfreeResult>.broadcast();

  @override
  Stream<CashfreeResult> get results => _results.stream;

  @override
  Future<List<UpiApp>> upiApps() async {
    try {
      final List<Map<Object?, Object?>>? apps =
          await _channel.invokeListMethod<Map<Object?, Object?>>('upiApps');
      return <UpiApp>[
        for (final Map<Object?, Object?> app
            in apps ?? const <Map<Object?, Object?>>[])
          UpiApp(
            packageName: app['package']! as String,
            name: app['name']! as String,
            icon: _iconBytes(app['icon']),
          ),
      ];
    } on MissingPluginException {
      return const <UpiApp>[];
    } on PlatformException {
      // The phone could not be asked: the sheet then says what to install.
      return const <UpiApp>[];
    }
  }

  /// A byte array from Kotlin arrives as a Uint8List; anything else, or an
  /// empty one, is no icon.
  static Uint8List? _iconBytes(Object? value) {
    if (value is Uint8List && value.isNotEmpty) return value;
    return null;
  }

  @override
  Future<void> start({
    required String subscriptionId,
    required String sessionId,
    required String environment,
    required String upiPackage,
  }) =>
      _channel.invokeMethod<void>('startSubscription', <String, Object?>{
        'subscriptionId': subscriptionId,
        'sessionId': sessionId,
        'environment': environment,
        'upiPackage': upiPackage,
      });

  @override
  Future<void> openMandateLink({
    required String link,
    required String upiPackage,
  }) =>
      _channel.invokeMethod<void>('openMandateLink', <String, Object?>{
        'link': link,
        'upiPackage': upiPackage,
      });

  @override
  Future<void> nextResume() {
    final Completer<void> resumed = Completer<void>();
    late final AppLifecycleListener listener;
    listener = AppLifecycleListener(onResume: () {
      listener.dispose();
      if (!resumed.isCompleted) resumed.complete();
    });
    return resumed.future;
  }
}

/// UPI AutoPay through the server, the same flow as CashAlert's
/// PaywallActivity:
///
/// 1. the server creates the subscription (at most [holdLimit]),
/// 2. the Cashfree SDK opens the chosen UPI app,
/// 3. Cashfree calls back when the user returns; if it has not within
///    [callbackGrace] of the app coming back, the server is asked anyway,
/// 4. the server is asked every [holdInterval] for at most [holdLimit],
/// 5. an unconfirmed attempt is checked for [backgroundLimit] more, without
///    holding the screen ([checkLastAttempt]).
///
/// Before this (2026-10-22), the SDK call was held open until Cashfree called
/// back, and Cashfree does not always call back when the user returns without
/// paying — so coming back from the UPI app could leave the paywall loading
/// for a long time, with no way out. Now [startSubscription] returns as soon
/// as the UPI app opens, the callback arrives separately, and every wait is
/// capped; [leave] lets the user stop waiting.
///
/// While [gatewayChoice] says so (`gateway_checkout_enabled`), the server
/// picks the gateway of each new attempt. A PhonePe one opens the server's
/// `upi://` link instead of the Cashfree SDK in step 2, and is confirmed as
/// soon as the app comes back in step 3; the rest is the same. (The class
/// keeps its name from when Cashfree was the only one.)
class CashfreePaymentGateway implements PaymentGateway {
  CashfreePaymentGateway(
    this._backend, {
    String? installSource,
    PaymentsPlatform? platform,
    bool Function()? gatewayChoice,
    this._store,
    this._now = DateTime.now,
    this.holdLimit = const Duration(seconds: 6),
    this.choiceHoldLimit = const Duration(seconds: 10),
    this.holdInterval = const Duration(seconds: 1),
    this.backgroundLimit = const Duration(seconds: 60),
    this.backgroundInterval = const Duration(seconds: 3),
    this.callbackGrace = const Duration(milliseconds: 1500),
  })  : _installSource = installSource?.trim().toLowerCase(),
        _platform = platform ?? MethodChannelPaymentsPlatform(),
        _gatewayChoice = gatewayChoice ?? _noChoice;

  static bool _noChoice() => false;

  final EvosBackend _backend;
  final PaymentsPlatform _platform;

  /// The saved Play install source, passed to the server so a per-source plan
  /// and price can be used. Fixed per install.
  final String? _installSource;

  /// Read at each Pay Now, never kept: the switch may change while the app
  /// is open.
  final bool Function() _gatewayChoice;

  /// Where an open PhonePe attempt is written down ([checkSavedAttempt]).
  final OnboardingStore? _store;
  final DateTime Function() _now;

  /// The longest the processing screen holds the user, per wait.
  final Duration holdLimit;

  /// The same for creating a mandate while the server picks the gateway: it
  /// may first ask about an earlier attempt, so nobody pays twice.
  final Duration choiceHoldLimit;
  final Duration holdInterval;
  final Duration backgroundLimit;
  final Duration backgroundInterval;
  final Duration callbackGrace;

  /// Each Pay Now is a new attempt with its own subscription id; answers about
  /// any other id are ignored.
  String? _lastSubscriptionId;
  MandateGateway? _lastGateway;
  int _attempt = 0;
  Completer<void>? _left;

  @override
  String? get lastGateway => _lastGateway?.code;

  @override
  bool get isSimulated => false;

  @override
  Future<List<UpiApp>> upiApps() => _platform.upiApps();

  @override
  void leave() {
    final Completer<void>? left = _left;
    if (left != null && !left.isCompleted) left.complete();
  }

  @override
  Future<void> subscribe(
    UpiApp app, {
    void Function(CheckoutStage stage)? onStage,
    PlanShown? shown,
  }) async {
    final int attempt = ++_attempt;
    _lastSubscriptionId = null;
    _lastGateway = null;
    final Completer<void> left = Completer<void>();
    _left = left;

    /// [work], unless the user leaves the processing screen first. Both
    /// branches are consumed, so a late winner never becomes an unhandled
    /// async error.
    Future<T> unlessLeft<T>(Future<T> work) {
      final Completer<T> out = Completer<T>();
      work.then(
        (T value) {
          if (!out.isCompleted) out.complete(value);
        },
        onError: (Object error, StackTrace stack) {
          if (!out.isCompleted) out.completeError(error, stack);
        },
      );
      left.future.then((_) {
        if (!out.isCompleted) out.completeError(const PaymentCanceled());
      });
      return out.future;
    }

    onStage?.call(CheckoutStage.preparing);
    final bool choice = _gatewayChoice();
    final SubscriptionSession session;
    try {
      session = await unlessLeft(
        _backend
            .createSubscription(
              _installSource,
              shown: shown,
              gatewayChoiceFor: choice ? app.packageName : null,
            )
            .timeout(choice ? choiceHoldLimit : holdLimit),
      );
    } on TimeoutException {
      throw const PaymentFailure(PaymentError.slowNetwork);
    }
    if (attempt != _attempt) throw const PaymentCanceled();
    _lastSubscriptionId = session.subscriptionId;
    _lastGateway = session.gateway;

    onStage?.call(CheckoutStage.openingApp);
    final String? link = session.intentUrl;
    if (link != null) {
      // With nothing shown the server opens a month.
      final PlanPeriod period = shown?.period ?? PlanPeriod.month;
      // Not awaited: the in-memory copy is there at once, and the disk write
      // must not hold up the UPI app.
      unawaited(
        _store?.savePendingMandate(session.subscriptionId, period.code),
      );
      await _approveInApp(session.subscriptionId, link, app, unlessLeft);
    } else {
      await _approveWithCashfree(session, app, unlessLeft);
    }

    onStage?.call(CheckoutStage.confirming);
    final MandateState answer = await unlessLeft(
      _awaitAnswer(session.subscriptionId, holdLimit, holdInterval),
    );
    switch (answer) {
      case MandateState.confirmed:
        return;
      case MandateState.failed:
        throw const PaymentFailure(PaymentError.declined,
            code: _mandateFailedCode);
      case MandateState.pending:
        throw const PaymentFailure(PaymentError.pending);
    }
  }

  /// PhonePe: opens [link] and returns when the user is back. Cashfree's
  /// callbacks are not listened to: a late one, which names no mandate when
  /// it is a refusal, says nothing about this attempt.
  Future<void> _approveInApp(
    String subscriptionId,
    String link,
    UpiApp app,
    Future<T> Function<T>(Future<T> work) unlessLeft,
  ) async {
    final Future<void> resumed = _platform.nextResume();
    try {
      await _open(unlessLeft(
        _platform.openMandateLink(link: link, upiPackage: app.packageName),
      ));
    } on PaymentFailure {
      // Never reached a UPI app, so there is nothing to ask about later.
      _forget(subscriptionId);
      rethrow;
    }
    await unlessLeft(resumed);
  }

  /// Opens the UPI app; what Android says of a failure becomes a
  /// [PaymentFailure].
  Future<void> _open(Future<void> opening) async {
    try {
      await opening;
    } on PlatformException catch (error) {
      throw error.code == 'upi_app_unavailable'
          ? const PaymentFailure(PaymentError.upiAppUnavailable)
          : PaymentFailure(PaymentError.declined, code: error.details as String?);
    } on MissingPluginException {
      throw const PaymentFailure(PaymentError.unsupported);
    }
  }

  /// Cashfree: opens its SDK and returns when it calls back, or the user is
  /// back. Throws when the callback says it was refused.
  Future<void> _approveWithCashfree(
    SubscriptionSession session,
    UpiApp app,
    Future<T> Function<T>(Future<T> work) unlessLeft,
  ) async {
    // Listening before the UPI app opens, so no callback can be missed.
    final Future<CashfreeResult> callback = _platform.results
        .where((CashfreeResult r) =>
            r.subscriptionId == null ||
            r.subscriptionId == session.subscriptionId)
        .first;
    final Future<void> resumed = _platform.nextResume();

    await _open(unlessLeft(_platform.start(
      subscriptionId: session.subscriptionId,
      sessionId: session.sessionId ?? '',
      environment: session.environment,
      upiPackage: app.packageName,
    )));

    // Cashfree normally calls back when the user returns from the UPI app. If
    // it does not within the grace after the app comes back, confirm anyway,
    // so Pay Now can never stay stuck.
    final CashfreeResult? result =
        await unlessLeft(Future.any(<Future<CashfreeResult?>>[
      callback,
      resumed.then((_) =>
          Future<CashfreeResult?>.delayed(callbackGrace, () => null)),
    ]));
    if (result != null && !result.ok) {
      throw result.code == _cancelledCode
          ? const PaymentCanceled()
          : PaymentFailure(PaymentError.declined, code: result.code);
    }
  }

  @override
  Future<bool> checkLastAttempt() async {
    final String? id = _lastSubscriptionId;
    final int attempt = _attempt;
    if (id == null) return false;
    final MandateState answer = await _awaitAnswer(
      id,
      backgroundLimit,
      backgroundInterval,
      stillWanted: () => attempt == _attempt,
    );
    return answer == MandateState.confirmed && attempt == _attempt;
  }

  @override
  Future<PlanPeriod?> checkSavedAttempt({bool afterRefusal = false}) async {
    if (_attempt != 0 && !afterRefusal) return null;
    final String? id = _store?.pendingMandate;
    if (id == null) return null;
    if (!_isRecent(id)) {
      _forget(id);
      return null;
    }
    // Read before the answer, which clears both.
    final PlanPeriod period =
        PlanPeriod.fromCode(_store?.pendingMandatePeriod) ?? PlanPeriod.month;
    _lastSubscriptionId = id;
    _lastGateway = MandateGateway.of(id);
    return await checkLastAttempt() ? period : null;
  }

  /// The server's ids end with the epoch milliseconds they were made at. It
  /// stops asking about one after 48 hours too.
  bool _isRecent(String id) {
    final int? openedAt = int.tryParse(id.split('_').last);
    return openedAt != null &&
        _now().millisecondsSinceEpoch - openedAt <=
            _savedAttemptLife.inMilliseconds;
  }

  /// Drops the saved attempt if it is still [id], and not a newer one.
  void _forget(String id) {
    final OnboardingStore? store = _store;
    if (store != null && store.pendingMandate == id) {
      unawaited(store.clearPendingMandate());
    }
  }

  /// Asks the server until its answer about the mandate is final or [limit]
  /// passes. A failed or slow question counts as "not yet".
  Future<MandateState> _awaitAnswer(
    String id,
    Duration limit,
    Duration interval, {
    bool Function()? stillWanted,
  }) async {
    final Stopwatch clock = Stopwatch()..start();
    while (stillWanted?.call() ?? true) {
      final Duration left = limit - clock.elapsed;
      if (left <= Duration.zero) break;
      MandateState answer;
      try {
        answer = await _backend.verifySubscription(id).timeout(left);
      } catch (_) {
        answer = MandateState.pending;
      }
      if (answer != MandateState.pending) {
        _forget(id);
        return answer;
      }
      if (clock.elapsed + interval >= limit) break;
      await Future<void>.delayed(interval);
    }
    return MandateState.pending;
  }

  static const String _cancelledCode = 'action_cancelled';
  static const String _mandateFailedCode = 'mandate_failed';
  static const Duration _savedAttemptLife = Duration(hours: 48);
}
