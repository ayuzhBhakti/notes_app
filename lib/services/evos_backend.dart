import 'dart:async';

import 'package:flutter/foundation.dart'
    show debugPrint, kDebugMode, visibleForTesting;
import 'package:supabase/supabase.dart';

import '../house/house_models.dart';
import '../house/house_sample.dart';
import '../models/app_language.dart';
import '../models/attribution.dart';
import '../models/my_plan.dart';
import '../models/update_policy.dart';
import 'backend_failure.dart';
import 'onboarding_store.dart';
import 'phone_login.dart';

// Defined in their own files so the sign-in code needs no `supabase` import;
// exported here because this is where the rest of the app looks for them.
export 'backend_failure.dart';
export 'phone_login.dart' show SignInResult;

/// Who holds one mandate. [code] is the server's word for it, and what
/// analytics are told.
enum MandateGateway {
  cashfree('cashfree'),
  phonepe('phonepe');

  const MandateGateway(this.code);

  final String code;

  /// The server names PhonePe's mandates `pp_...` (the same as CashAlert).
  static MandateGateway of(String subscriptionId) =>
      subscriptionId.startsWith('pp_') ? phonepe : cashfree;
}

/// What the server says about a mandate the user was asked to approve.
enum MandateState {
  confirmed,

  /// Final: declined, refused by the bank, or the link is dead. Only said of
  /// a PhonePe mandate; Cashfree tells the app of a refusal by its callback.
  failed,

  /// Not answered yet, or the server could not be asked.
  pending,
}

/// What the server hands back for one new mandate: for Cashfree a single-use
/// session id, which is all its SDK needs; for PhonePe the `upi://` link to
/// open in the UPI app. The gateways' ids and secrets never leave the server.
class SubscriptionSession {
  const SubscriptionSession({
    required this.subscriptionId,
    required String this.sessionId,
    required this.environment,
    required this.authorizationAmount,
  }) : intentUrl = null;

  const SubscriptionSession.phonepe({
    required this.subscriptionId,
    required String this.intentUrl,
    required this.environment,
    required this.authorizationAmount,
  }) : sessionId = null;

  final String subscriptionId;

  /// Cashfree only.
  final String? sessionId;

  /// PhonePe only.
  final String? intentUrl;

  MandateGateway get gateway =>
      intentUrl == null ? MandateGateway.cashfree : MandateGateway.phonepe;

  /// `sandbox` or `production`. Decided by the server, so a build cannot be
  /// pointed at the wrong one.
  final String environment;
  final double authorizationAmount;
}

/// Which edge function a checkout calls, and with what.
class CheckoutRequest {
  const CheckoutRequest._(this.function, this.body);

  /// With no [gatewayChoiceFor] this is exactly the request every version
  /// before the gateway choice sent.
  factory CheckoutRequest.of({
    required String? installSource,
    required PlanShown? shown,
    required String? gatewayChoiceFor,
  }) {
    final Map<String, Object?> body = <String, Object?>{
      'install_source': ?installSource,
      ...?shown?.toJson(),
    };
    if (gatewayChoiceFor == null) {
      return CheckoutRequest._('create-cashfree-subscription', body);
    }
    return CheckoutRequest._('create-subscription', <String, Object?>{
      ...body,
      // What this app can open. The server never answers with another.
      'gateways': <String>[
        for (final MandateGateway gateway in MandateGateway.values)
          gateway.code,
      ],
      'upi_app': gatewayChoiceFor,
    });
  }

  final String function;
  final Map<String, Object?> body;
}

/// Everything the deep-link interface asks of the server.
abstract class EvosBackend {
  /// True when a phone sign-in is saved on this device. Synchronous, and no
  /// proof the server still accepts it: the first call that needs it finds out.
  bool get isSignedIn;

  Future<void> sendOtp(String phoneE164);

  Future<SignInResult> verifyOtp(String phoneE164, String code);

  /// Signs in with the number alone, while the backend's
  /// `login_otp_required` is off. Null when the server asks for a code
  /// instead: the caller then uses [sendOtp] and [verifyOtp], as always.
  Future<SignInResult?> signInWithNumber(String phoneE164);

  /// Never throws: the device is signed out whatever the server says.
  Future<void> signOut();

  /// The public rows of `app_config`, as `key -> value`. When [installSource]
  /// names a source with an active `webview_sources` row, every non-null column
  /// of that row overrides the matching global key (name, logo, colour, every
  /// paywall field, the login carousel and `webview_url`); a null column, no
  /// row, or an unattributed source returns the global settings unchanged.
  Future<Map<String, String>> fetchConfig(String? installSource);

  /// The two public `app_config` rows that say which app updates to run
  /// (`update_min_version_code`, `update_flexible_enabled`). A missing row is
  /// simply absent from the map. Needs no sign-in.
  Future<Map<String, String>> fetchUpdateConfig();

  Future<bool> hasActiveSubscription();

  /// Which plan the signed-in user gets: the `my_plan` RPC. [installSource]
  /// lets the server pick a per-source period. Throws a [BackendFailure];
  /// the caller shows today's plan on any failure.
  Future<MyPlan> fetchMyPlan(String? installSource);

  /// [installSource] (the saved Play `utm_source`, or null) lets the server
  /// pick a per-source plan and price. It is only a selector: the amount
  /// charged is read on the server. [shown] is sent only when the paywall
  /// showed an on-demand plan: the server then charges that period, or
  /// refuses with [BackendError.planChanged] when its own answer has moved.
  ///
  /// [gatewayChoiceFor] is the package of the chosen UPI app, given only
  /// while the backend's `gateway_checkout_enabled` is on: the server then
  /// picks the gateway. Null opens a Cashfree mandate, as always.
  Future<SubscriptionSession> createSubscription(
    String? installSource, {
    PlanShown? shown,
    String? gatewayChoiceFor,
  });

  /// Asks the server whether the mandate went through.
  Future<MandateState> verifySubscription(String subscriptionId);

  /// Asks the meta-install-referrer function which Meta ad [referrer] came
  /// from. [referrer] must be Play's whole answer: a cut copy loses the nonce
  /// and cannot be decrypted. Never throws; see [MetaDecodeStatus].
  Future<MetaDecodeResult> decodeMetaReferrer(String referrer);

  /// Saves [attribution] on the signed-in user's profile, through the
  /// `save_user_attribution` RPC (the app cannot write those columns itself).
  Future<void> saveAttribution(Attribution attribution);

  /// Saves the Facebook SDK's per-app-install GUID on the signed-in user's
  /// profile, through the `save_meta_anon_id` RPC, so a server-side Meta
  /// Purchase event for the real monthly debit can be matched to the ad that
  /// drove the install.
  Future<void> saveMetaAnonId(String anonId);

  // ---- House plans (the home screen). All of it is made by the
  // `house-generate` edge function. A refusal of its own (the day's limit, a
  // field it will not take) is thrown as a [HouseFailure]; a lost connection
  // or an ended sign-in as a [BackendFailure], as everywhere else.

  /// How many plans the signed-in user may still make today.
  Future<HouseQuota> houseQuota();

  /// The signed-in user's plots, newest first.
  Future<List<HouseSession>> houseSessions();

  /// The floor plan of a new plot ([form], with its choices), or of an
  /// existing one that so far only had its cost worked out ([sessionId],
  /// with [choices]). Uses one of the day's plans.
  Future<HouseResult> makeNaksha({
    String? sessionId,
    HouseForm? form,
    PlanChoices? choices,
  });

  /// The plan of a plot again: with new [choices], or, when [choices] is
  /// null, the next design of the same ones ("another design"). Uses one of
  /// the day's plans.
  Future<HouseResult> changeNaksha(String sessionId, {PlanChoices? choices});

  /// The building cost of an existing plot ([sessionId]) or of a new one
  /// ([form]). Free of the daily limit.
  Future<HouseResult> makeKharcha({String? sessionId, HouseForm? form});

}

/// The only file in the app that imports `supabase`.
///
/// The pure-Dart client is used rather than `supabase_flutter`, which would
/// add an auth deep-link plugin that competes with DeepLinkService for
/// incoming links.
///
/// Sign-in is our own since 2026-12-14 (see [PhoneLogin]): Supabase Auth is
/// never called, so `_client.auth` must not be touched (the client throws if
/// it is). The client asks [PhoneLogin] for the token of every request.
class SupabaseEvosBackend implements EvosBackend {
  SupabaseEvosBackend(String url, String anonKey, OnboardingStore store)
      : _store = store,
        _loginFunctions = FunctionsClient(
          '$url/functions/v1',
          // No user token: phone-login is what hands them out. A second,
          // plain client, because the main one would ask [PhoneLogin] for a
          // token in the middle of the very call that renews it.
          <String, String>{
            'apikey': anonKey,
            // Only an old-style key is a JWT. A publishable key is not, and
            // the gateway can refuse one sent as a bearer token (Supabase's
            // own client leaves it out for the same reason).
            if (!_isPublishableKey(anonKey)) 'Authorization': 'Bearer $anonKey',
          },
        ) {
    _login = PhoneLogin(call: _callPhoneLogin, store: store);
    _client = SupabaseClient(url, anonKey, accessToken: _tokenForClient);
  }

  static bool _isPublishableKey(String key) => key.startsWith('sb_publishable_');

  /// What the Supabase client sends with every request: the user's token, or
  /// null, which makes it send the public key. Null too when the token could
  /// not be renewed for now: reading the public settings must not fail for a
  /// signed-in user who is offline, and every call that needs the user checks
  /// first, in [_ensureSession], and fails there with the real reason.
  Future<String?> _tokenForClient() async {
    try {
      return await _login.accessTokenOrNull();
    } on BackendFailure {
      return null;
    }
  }

  final OnboardingStore _store;
  final FunctionsClient _loginFunctions;
  late final PhoneLogin _login;
  late final SupabaseClient _client;

  static const Duration _timeout = Duration(seconds: 20);

  /// A plan with the user's wishes waits for the AI: up to 45 seconds there,
  /// and the server tries once more before it gives up.
  static const Duration _houseTimeout = Duration(seconds: 100);

  /// How many plots the History tab holds. Each carries its whole plan.
  static const int _maxListedSessions = 30;

  /// What an edge function may put in a reply as its name for a failure.
  static final RegExp _shortName = RegExp(r'^[a-z0-9_]{1,40}$');

  @override
  bool get isSignedIn => _login.isSignedIn;

  @override
  Future<void> sendOtp(String phoneE164) =>
      _guard(() => _login.sendCode(phoneE164));

  @override
  Future<SignInResult> verifyOtp(String phoneE164, String code) =>
      _guard(() => _login.verifyCode(phoneE164, code));

  @override
  Future<SignInResult?> signInWithNumber(String phoneE164) =>
      _guard(() => _login.signInWithNumber(phoneE164));

  @override
  Future<void> signOut() => _login.signOut();

  /// The transport of [PhoneLogin]: one POST to the phone-login function.
  Future<Map<String, Object?>> _callPhoneLogin(Map<String, Object?> body) async {
    try {
      final FunctionResponse response =
          await _loginFunctions.invoke('phone-login', body: body);
      final Object? data = response.data;
      if (data is Map) return Map<String, Object?>.from(data);
      throw const PhoneLoginRefusal(500, null);
    } on FunctionException catch (error) {
      final Object? details = error.details;
      final Object? code = details is Map ? details['error'] : null;
      throw PhoneLoginRefusal(
        error.status,
        code is String && _shortName.hasMatch(code) ? code : null,
      );
    }
  }

  @override
  Future<Map<String, String>> fetchUpdateConfig() => _guard(() async {
        final List<Map<String, dynamic>> rows = await _client
            .from('app_config')
            .select('key, value')
            .inFilter('key', <String>[
          UpdatePolicy.minVersionCodeKey,
          UpdatePolicy.flexibleEnabledKey,
        ]);
        return <String, String>{
          for (final Map<String, dynamic> row in rows)
            if (row['key'] is String && row['value'] is String)
              row['key'] as String: row['value'] as String,
        };
      });

  @override
  Future<Map<String, String>> fetchConfig(String? installSource) =>
      _guard(() async {
        // Row-level security returns the public rows only, whatever is asked.
        final List<Map<String, dynamic>> rows =
            await _client.from('app_config').select('key, value');
        final Map<String, String> config = <String, String>{
          for (final Map<String, dynamic> row in rows)
            if (row['key'] is String && row['value'] is String)
              row['key'] as String: row['value'] as String,
        };
        final String? source = installSource?.trim().toLowerCase();
        // 'unknown' is the parser's word for an unattributed install.
        if (source != null && source.isNotEmpty && source != 'unknown') {
          await _applySourceOverrides(config, source);
        }
        return config;
      });

  /// Column names in `webview_sources` that are not settings to overlay: the
  /// primary key and the active flag. Everything else is a per-source override
  /// of the matching `app_config` key, so a column added later flows through
  /// here without a code change.
  static const Set<String> _sourceMetaColumns = <String>{'source', 'is_active'};

  /// Overlays the active `webview_sources` row for [source] onto [config]:
  /// every non-null column replaces the global `app_config` value of the same
  /// key (a NULL column inherits the global value; an empty string is a real
  /// override that hides that part of the screen).
  ///
  /// Best-effort: a missing table (migration not pushed yet), no row, or any
  /// error leaves the global settings in place. Per-source identity is an
  /// enhancement and must never cost the rest of the settings, so this is kept
  /// out of `_guard` and swallows its own errors.
  Future<void> _applySourceOverrides(
    Map<String, String> config,
    String source,
  ) async {
    try {
      final List<Map<String, dynamic>> matches = await _client
          .from('webview_sources')
          .select()
          .eq('source', source)
          // The RLS policy already hides inactive rows; this is a second guard
          // so a loosened policy could never serve a disabled partner's brand.
          .eq('is_active', true)
          .limit(1);
      if (matches.isEmpty) return;
      mergeSourceRow(config, matches.first);
    } catch (_) {
      // Keep the global settings.
    }
  }

  /// Overlays one `webview_sources` [row] onto [config] in place: every column
  /// that is not meta and not null replaces the global value of the same key.
  /// Pure (no I/O) so the merge rules can be tested without a client.
  ///
  /// RemoteConfig.fromRows parses everything from strings (bools as
  /// 'true'/'false', numbers as text), so a non-string column is stringified.
  /// A null column inherits the global value; an empty string is kept, because
  /// it is a deliberate override that hides that part of the screen.
  ///
  /// Except the login slides ([_sourceOnlyColumns]): a source shows only its
  /// own, and with none set it shows no carousel rather than the global one
  /// (owner's decision, 2026-10-31).
  static void mergeSourceRow(
    Map<String, String> config,
    Map<String, dynamic> row,
  ) {
    for (final String key in _sourceOnlyColumns) {
      config[key] = '';
    }
    for (final MapEntry<String, dynamic> entry in row.entries) {
      if (_sourceMetaColumns.contains(entry.key)) continue;
      final Object? value = entry.value;
      if (value == null) continue;
      config[entry.key] = value is String ? value : value.toString();
    }
  }

  /// Settings a matched source never inherits from `app_config`.
  static const Set<String> _sourceOnlyColumns = <String>{
    'login_slide_images',
    'login_slide_titles',
  };

  @override
  Future<bool> hasActiveSubscription() => _guard(() async {
        await _ensureSession();
        final Object? active = await _client.rpc<Object?>(
          'has_active_subscription',
        );
        return active == true;
      });

  @override
  Future<MyPlan> fetchMyPlan(String? installSource) => _guard(() async {
        await _ensureSession();
        final Object? answer = await _client.rpc<Object?>(
          'my_plan',
          params: <String, Object?>{'p_install_source': _source(installSource)},
        );
        return MyPlan.fromJson(answer);
      });

  /// The install source as the server keys it, or null for none.
  static String? _source(String? installSource) {
    final String? source = installSource?.trim().toLowerCase();
    // 'unknown' is the parser's word for an unattributed install.
    return source != null && source.isNotEmpty && source != 'unknown'
        ? source
        : null;
  }

  @override
  Future<SubscriptionSession> createSubscription(
    String? installSource, {
    PlanShown? shown,
    String? gatewayChoiceFor,
  }) =>
      _guard(() async {
        await _ensureSession();
        final CheckoutRequest request = CheckoutRequest.of(
          installSource: _source(installSource),
          shown: shown,
          gatewayChoiceFor: gatewayChoiceFor,
        );
        final FunctionResponse response = await _client.functions.invoke(
          request.function,
          body: request.body,
        );
        return parseSession(response.data);
      });

  /// The checkout's answer. Anything that could not be opened is a server
  /// failure here, before a UPI app is touched.
  @visibleForTesting
  static SubscriptionSession parseSession(Object? data) {
    if (data is! Map) throw const BackendFailure(BackendError.server);
    final Object? subscriptionId = data['subscription_id'];
    if (subscriptionId is! String || subscriptionId.isEmpty) {
      throw const BackendFailure(BackendError.server);
    }
    final Object? environment = data['environment'];
    final String environmentName =
        environment is String ? environment : 'sandbox';
    final Object? amount = data['authorization_amount'];
    final double authorizationAmount = amount is num ? amount.toDouble() : 0;

    // Older answers carry no gateway: those are Cashfree's.
    if (data['gateway'] == MandateGateway.phonepe.code) {
      final Object? link = data['intent_url'];
      // The id's prefix is what sends every later question to PhonePe.
      if (link is! String ||
          !link.trim().toLowerCase().startsWith('upi://') ||
          MandateGateway.of(subscriptionId) != MandateGateway.phonepe) {
        throw const BackendFailure(BackendError.server);
      }
      return SubscriptionSession.phonepe(
        subscriptionId: subscriptionId,
        intentUrl: link.trim(),
        environment: environmentName,
        authorizationAmount: authorizationAmount,
      );
    }
    final Object? sessionId = data['subscription_session_id'];
    if (sessionId is! String) throw const BackendFailure(BackendError.server);
    return SubscriptionSession(
      subscriptionId: subscriptionId,
      sessionId: sessionId,
      environment: environmentName,
      authorizationAmount: authorizationAmount,
    );
  }

  @override
  Future<MandateState> verifySubscription(String subscriptionId) =>
      _guard(() async {
        await _ensureSession();
        final MandateGateway gateway = MandateGateway.of(subscriptionId);
        final FunctionResponse response = await _client.functions.invoke(
          gateway == MandateGateway.phonepe
              ? 'verify-subscription'
              : 'verify-cashfree-subscription',
          body: <String, Object?>{'subscription_id': subscriptionId},
        );
        return parseMandateState(response.data, gateway);
      });

  @visibleForTesting
  static MandateState parseMandateState(Object? data, MandateGateway gateway) {
    if (data is! Map) return MandateState.pending;
    if (data['mandate_success'] == true || data['is_active'] == true) {
      return MandateState.confirmed;
    }
    return gateway == MandateGateway.phonepe &&
            data['authorization_status'] == 'FAILED'
        ? MandateState.failed
        : MandateState.pending;
  }

  @override
  Future<MetaDecodeResult> decodeMetaReferrer(String referrer) async {
    try {
      final FunctionResponse response = await _client.functions
          .invoke(
            'meta-install-referrer',
            body: <String, Object?>{'referrer': referrer},
          )
          .timeout(_timeout);
      final Object? data = response.data;
      if (data is! Map) {
        return const MetaDecodeResult(MetaDecodeStatus.retryLater);
      }
      final MetaAd? ad = MetaAd.fromJson(data['ad']);
      return ad == null
          ? const MetaDecodeResult(MetaDecodeStatus.notMeta)
          : MetaDecodeResult.decoded(ad);
    } on FunctionException catch (error) {
      return MetaDecodeResult(_metaStatusFor(error.status));
    } catch (error) {
      // Offline, DNS, TLS or a timeout: worth another try.
      if (kDebugMode) debugPrint('[evos] Meta referrer not decoded: $error');
      return const MetaDecodeResult(MetaDecodeStatus.retryLater);
    }
  }

  /// A 4xx is the function's final word on the referrer, except the ones that
  /// describe the deployment rather than the referrer: not deployed yet (404),
  /// the gateway refusing the key (401, 403), or a rate limit (408, 429).
  /// Giving up on those would lose installs made before the function is live.
  static MetaDecodeStatus _metaStatusFor(int status) {
    const Set<int> deployment = <int>{401, 403, 404, 408, 429};
    if (status >= 400 && status < 500 && !deployment.contains(status)) {
      return MetaDecodeStatus.rejected;
    }
    return MetaDecodeStatus.retryLater;
  }

  @override
  Future<void> saveAttribution(Attribution attribution) => _guard(() async {
        await _ensureSession();
        await _client.rpc<void>(
          'save_user_attribution',
          params: attribution.toRpcParams(),
        );
      });

  @override
  Future<void> saveMetaAnonId(String anonId) => _guard(() async {
        await _ensureSession();
        await _client.rpc<void>(
          'save_meta_anon_id',
          params: <String, Object?>{'p_anon_id': anonId},
        );
      });

  @override
  Future<HouseQuota> houseQuota() => _guard(() async {
        await _ensureSession();
        final FunctionResponse response = await _client.functions.invoke(
          'house-generate',
          body: <String, Object?>{'action': 'quota'},
        );
        final Object? data = response.data;
        final HouseQuota? quota =
            HouseQuota.fromJson(data is Map ? data['quota'] : null);
        if (quota == null) throw const BackendFailure(BackendError.server);
        return quota;
      });

  @override
  Future<List<HouseSession>> houseSessions() => _guard(() async {
        await _ensureSession();
        // Row-level security returns the user's own rows only.
        final List<Map<String, dynamic>> rows = await _client
            .from('house_sessions')
            .select(
              'id, inputs, naksha_status, naksha, naksha_source, kharcha, '
              'created_at, updated_at',
            )
            .order('created_at', ascending: false)
            .limit(_maxListedSessions);
        return rows
            .map(HouseSession.fromJson)
            .whereType<HouseSession>()
            .toList();
      });

  @override
  Future<HouseResult> makeNaksha({
    String? sessionId,
    HouseForm? form,
    PlanChoices? choices,
  }) =>
      _house(<String, Object?>{
        'action': 'naksha',
        'session_id': ?sessionId,
        if (sessionId == null) 'inputs': form?.toJson(),
        'choices': (choices ?? form?.choices ?? const PlanChoices()).toJson(),
      });

  @override
  Future<HouseResult> changeNaksha(String sessionId, {PlanChoices? choices}) =>
      _house(<String, Object?>{
        'action': 'regenerate',
        'session_id': sessionId,
        if (choices == null) 'another': true else 'choices': choices.toJson(),
      });

  @override
  Future<HouseResult> makeKharcha({String? sessionId, HouseForm? form}) =>
      _house(<String, Object?>{
        'action': 'kharcha',
        'session_id': ?sessionId,
        if (sessionId == null) 'inputs': form?.toJson(),
      });

  /// One request that makes or changes something. The function's own
  /// refusals come back as an error status with a body that says which.
  Future<HouseResult> _house(Map<String, Object?> body) => _guard(
        () async {
          await _ensureSession();
          try {
            final FunctionResponse response = await _client.functions.invoke(
              'house-generate',
              body: <String, Object?>{
                ...body,
                // For the AI, so what it writes back (a change it could not
                // make) is in the user's language. The server may ignore it.
                'language':
                    _store.appLanguage ?? AppLanguage.fallback.code,
              },
            );
            final HouseResult? result = HouseResult.fromJson(response.data);
            if (result == null) throw const BackendFailure(BackendError.server);
            return result;
          } on FunctionException catch (error) {
            final HouseFailure? refusal = HouseFailure.fromReply(error.details);
            if (refusal != null) throw refusal;
            rethrow;
          }
        },
        timeout: _houseTimeout,
      );

  Future<void> dispose() async {
    _loginFunctions.dispose();
    await _client.dispose();
  }

  /// For calls that only a signed-in user may make: fails before the request
  /// is sent when there is no sign-in, or the server has ended it, instead of
  /// sending it with the public key and reading the refusal.
  Future<void> _ensureSession() => _login.requireAccessToken();

  Future<T> _guard<T>(
    Future<T> Function() call, {
    Duration timeout = _timeout,
  }) async {
    try {
      return await call().timeout(timeout);
    } on BackendFailure {
      rethrow;
    } on HouseFailure {
      // The house function's own answer, already named.
      rethrow;
    } catch (error) {
      if (kDebugMode) debugPrint('[evos] Backend call failed: $error');
      throw failureFor(error);
    }
  }

  /// What a failed Supabase call means to the app. A 409 is `plan_changed`
  /// only when the server says so; any other 409 is "already subscribed".
  @visibleForTesting
  static BackendFailure failureFor(Object error) {
    final BackendError kind = _classify(error);
    return BackendFailure(
      kind,
      // The server names it under `error`, not `code`.
      code: kind == BackendError.planChanged
          ? 'plan_changed'
          : _serverCode(error),
    );
  }

  /// The `code` an edge function put in its error body, if it is a plain
  /// short name.
  static String? _serverCode(Object error) {
    if (error is! FunctionException) return null;
    final Object? details = error.details;
    final Object? code = details is Map ? details['code'] : null;
    return code is String && _shortName.hasMatch(code) ? code : null;
  }

  /// Sign-in failures never get here: [PhoneLogin] names its own.
  static BackendError _classify(Object error) {
    if (error is FunctionException) {
      if (error.status == 409) {
        final Object? details = error.details;
        return details is Map && details['error'] == 'plan_changed'
            ? BackendError.planChanged
            : BackendError.alreadySubscribed;
      }
      if (error.status == 401) return BackendError.signedOut;
      return BackendError.server;
    }
    if (error is PostgrestException) return BackendError.server;
    // What is left is the transport: no route, DNS, TLS, or a timeout.
    return BackendError.network;
  }
}

/// Used when the build was given no Supabase project.
///
/// A debug build carries on so the flow can be developed and tested without
/// credentials: any number is accepted and the code is [debugCode]. A release
/// build refuses, because a sign-in that checks nothing is worse than a
/// visible error.
class UnconfiguredEvosBackend implements EvosBackend {
  UnconfiguredEvosBackend(this._store);

  final OnboardingStore _store;

  /// Sample house plans for a debug build with no server. See the class.
  final HouseSampleBook _houses = HouseSampleBook();

  static const String debugCode = '123456';

  static const BackendFailure _failure =
      BackendFailure(BackendError.notConfigured);

  @override
  bool get isSignedIn => _store.loadSession() != null;

  @override
  Future<void> sendOtp(String phoneE164) async {
    if (!kDebugMode) throw _failure;
    debugPrint(
      '[evos] Supabase is switched off for this build, so NO SMS was sent.\n'
      '       The code is $debugCode.',
    );
  }

  @override
  Future<SignInResult> verifyOtp(String phoneE164, String code) async {
    if (!kDebugMode) throw _failure;
    if (code != debugCode) throw const BackendFailure(BackendError.wrongCode);
    await _store.saveSession('debug');
    return const SignInResult(userId: 'debug-user', isNewUser: false);
  }

  /// Always asks for the code: test mode keeps the code screen and
  /// [debugCode], so the end-to-end flows stay valid.
  @override
  Future<SignInResult?> signInWithNumber(String phoneE164) async => null;

  @override
  Future<void> signOut() => _store.clearSession();

  @override
  Future<Map<String, String>> fetchConfig(String? installSource) async =>
      throw _failure;

  @override
  Future<Map<String, String>> fetchUpdateConfig() async =>
      const <String, String>{};

  @override
  Future<bool> hasActiveSubscription() async => throw _failure;

  /// Test mode shows today's plan, which the simulated payment then takes.
  @override
  Future<MyPlan> fetchMyPlan(String? installSource) async =>
      const MyPlan.legacy();

  @override
  Future<SubscriptionSession> createSubscription(
    String? installSource, {
    PlanShown? shown,
    String? gatewayChoiceFor,
  }) async =>
      throw _failure;

  @override
  Future<MandateState> verifySubscription(String subscriptionId) async =>
      throw _failure;

  /// Test mode has no backend to decrypt with.
  @override
  Future<MetaDecodeResult> decodeMetaReferrer(String referrer) async =>
      const MetaDecodeResult(MetaDecodeStatus.rejected);

  @override
  Future<void> saveAttribution(Attribution attribution) async =>
      throw _failure;

  @override
  Future<void> saveMetaAnonId(String anonId) async => throw _failure;

  // A debug build shows sample plans so the screens can be opened and tested
  // with no server; a release build refuses, like everything else here.

  @override
  Future<HouseQuota> houseQuota() async =>
      kDebugMode ? _houses.quota : throw _failure;

  @override
  Future<List<HouseSession>> houseSessions() async =>
      kDebugMode ? _houses.sessions : throw _failure;

  @override
  Future<HouseResult> makeNaksha({
    String? sessionId,
    HouseForm? form,
    PlanChoices? choices,
  }) async =>
      kDebugMode
          ? _houses.makeNaksha(sessionId: sessionId, form: form, choices: choices)
          : throw _failure;

  @override
  Future<HouseResult> changeNaksha(String sessionId, {PlanChoices? choices}) async =>
      kDebugMode
          ? _houses.changeNaksha(sessionId, choices: choices)
          : throw _failure;

  @override
  Future<HouseResult> makeKharcha({String? sessionId, HouseForm? form}) async =>
      kDebugMode
          ? _houses.makeKharcha(sessionId: sessionId, form: form)
          : throw _failure;

}
