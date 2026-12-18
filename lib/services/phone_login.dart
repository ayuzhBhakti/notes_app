import 'dart:async';
import 'dart:convert';

import 'backend_failure.dart';
import 'onboarding_store.dart';

/// Our own phone sign-in, device side (owner's decision, 2026-12-14; the same
/// design as CashAlert's).
///
/// The code is sent and checked by the `phone-login` edge function, and the
/// session comes from it too: an access token good for an hour, which the
/// database accepts like any Supabase token, and a refresh token that only
/// that function can renew. Supabase Auth is never asked. This class keeps
/// the session in [OnboardingStore] and renews it; `SupabaseEvosBackend`
/// hands its token to the Supabase client.
///
/// No `supabase` import here: the transport is [PhoneLoginCall].

/// One POST to the `phone-login` function. Returns the decoded body of a 2xx
/// reply, throws [PhoneLoginRefusal] for an error reply, and anything else
/// for a call that never got an answer.
typedef PhoneLoginCall = Future<Map<String, Object?>> Function(
  Map<String, Object?> body,
);

/// The function answered, with an error.
class PhoneLoginRefusal implements Exception {
  const PhoneLoginRefusal(this.status, this.code);

  final int status;

  /// The function's short name for it, such as `wrong_code`; null when the
  /// reply was not one of its own.
  final String? code;

  @override
  String toString() => 'PhoneLoginRefusal($status, $code)';
}

class SignInResult {
  const SignInResult({required this.userId, required this.isNewUser});

  final String userId;

  /// The number had no account until this code was verified.
  final bool isNewUser;
}

/// The sign-in as it is saved on the device.
class LoginSession {
  const LoginSession({
    required this.accessToken,
    required this.refreshToken,
    required this.expiresAt,
    required this.userId,
  });

  final String accessToken;
  final String refreshToken;

  /// When [accessToken] stops working, in UTC.
  final DateTime expiresAt;
  final String userId;

  /// Tells a session of ours from the JSON Supabase's client saved under the
  /// same key in versions before 2026-12-14, which has no such field.
  static const int _version = 2;

  String encode() => jsonEncode(<String, Object?>{
        'v': _version,
        'access_token': accessToken,
        'refresh_token': refreshToken,
        'expires_at': expiresAt.millisecondsSinceEpoch ~/ 1000,
        'user_id': userId,
      });

  /// Null for anything that is not a session saved by [encode].
  static LoginSession? decode(String source) {
    final Map<String, Object?>? json = _object(source);
    if (json == null || json['v'] != _version) return null;
    return _build(
      access: json['access_token'],
      refresh: json['refresh_token'],
      expiresAt: json['expires_at'],
      userId: json['user_id'],
    );
  }

  /// The session in a reply of the function, which uses Supabase Auth's
  /// shape; null when a part is missing.
  static LoginSession? fromResponse(Map<String, Object?> body) {
    final Object? user = body['user'];
    return _build(
      access: body['access_token'],
      refresh: body['refresh_token'],
      expiresAt: body['expires_at'],
      userId: user is Map ? user['id'] : null,
    );
  }

  /// The refresh token in a session saved by Supabase's client, so it can be
  /// exchanged for one of ours; null for anything else.
  static String? supabaseRefreshToken(String source) {
    final Map<String, Object?>? json = _object(source);
    if (json == null || json.containsKey('v')) return null;
    final Object? token = json['refresh_token'];
    return token is String && token.isNotEmpty ? token : null;
  }

  static LoginSession? _build({
    required Object? access,
    required Object? refresh,
    required Object? expiresAt,
    required Object? userId,
  }) {
    if (access is! String || access.isEmpty) return null;
    if (refresh is! String || refresh.isEmpty) return null;
    if (expiresAt is! num || userId is! String || userId.isEmpty) return null;
    return LoginSession(
      accessToken: access,
      refreshToken: refresh,
      expiresAt: DateTime.fromMillisecondsSinceEpoch(
        expiresAt.toInt() * 1000,
        isUtc: true,
      ),
      userId: userId,
    );
  }

  static Map<String, Object?>? _object(String source) {
    try {
      final Object? json = jsonDecode(source);
      return json is Map<String, Object?> ? json : null;
    } on FormatException {
      return null;
    }
  }
}

class PhoneLogin {
  PhoneLogin({
    required this._call,
    required this._store,
    DateTime Function()? now,
    this._appVersion,
    this._timeout = const Duration(seconds: 15),
  }) : _now = now ?? DateTime.now;

  final PhoneLoginCall _call;
  final OnboardingStore _store;
  final DateTime Function() _now;

  /// Saved with the session on the server, to tell which versions are in use.
  final String? _appVersion;

  /// A token this close to running out is renewed first: a request sent with
  /// it could otherwise arrive after it has.
  static const Duration _renewBefore = Duration(minutes: 1);

  /// How long one call may take. A renewal that hangs must not hold up every
  /// call waiting on it.
  final Duration _timeout;

  /// Codes are only delivered to Indian numbers (the DLT SMS route).
  static const String _indiaPrefix = '+91';

  /// The challenge of the last code asked for, by number. Only the app that
  /// asked for a code can check it. Not saved: a code does not outlive a
  /// restart on the code screen either.
  final Map<String, String> _challenges = <String, String>{};

  /// The renewal in progress, shared by every caller that needs a token.
  Future<String>? _pendingToken;

  /// Goes up at every sign-out, so a renewal that was already on its way
  /// cannot save its session afterwards and sign the device back in.
  int _generation = 0;

  /// True when a sign-in is saved on this device. No proof the server still
  /// accepts it: the first call that needs it finds out.
  bool get isSignedIn => _store.loadSession() != null;

  Future<void> sendCode(String phoneE164) async {
    if (!phoneE164.startsWith(_indiaPrefix)) {
      throw const BackendFailure(BackendError.countryNotSupported);
    }
    try {
      final Map<String, Object?> body = await _ask(<String, Object?>{
        'action': 'send',
        'phone': phoneE164,
      });
      final Object? challenge = body['challenge_id'];
      if (challenge is! String || challenge.isEmpty) {
        throw const BackendFailure(BackendError.server);
      }
      _challenges[phoneE164] = challenge;
    } on PhoneLoginRefusal catch (refusal) {
      // The code sent moments ago is still good on the server, and this app
      // holds its challenge: the user can simply type it.
      if (refusal.code == 'too_soon' && _challenges.containsKey(phoneE164)) {
        return;
      }
      throw BackendFailure(_sendError(refusal), code: refusal.code);
    }
  }

  Future<SignInResult> verifyCode(String phoneE164, String code) async {
    final String? challenge = _challenges[phoneE164];
    // No code was asked for from this app since it started: there is nothing
    // the server would accept. To the user, a code that did not work.
    if (challenge == null) throw const BackendFailure(BackendError.wrongCode);
    final int generation = _generation;
    try {
      final Map<String, Object?> body = await _ask(<String, Object?>{
        'action': 'verify',
        'phone': phoneE164,
        'challenge_id': challenge,
        'code': code,
        if (_appVersion != null) 'app_version': _appVersion,
      });
      final SignInResult result = await _signedIn(body, generation);
      _challenges.remove(phoneE164);
      return result;
    } on PhoneLoginRefusal catch (refusal) {
      throw BackendFailure(_verifyError(refusal), code: refusal.code);
    }
  }

  /// Signs in with the number alone, no code (the server's switch
  /// `login_otp_required` is off; owner's decision 2026-12-17). Null when the
  /// server wants a code instead: `otp_required` (the switch is on, or the
  /// number is the review number or a test phone), or `invalid_request` (a
  /// server that does not know this action yet). The caller then sends one.
  Future<SignInResult?> signInWithNumber(String phoneE164) async {
    if (!phoneE164.startsWith(_indiaPrefix)) {
      throw const BackendFailure(BackendError.countryNotSupported);
    }
    final int generation = _generation;
    try {
      final Map<String, Object?> body = await _ask(<String, Object?>{
        'action': 'number',
        'phone': phoneE164,
        if (_appVersion != null) 'app_version': _appVersion,
      });
      return await _signedIn(body, generation);
    } on PhoneLoginRefusal catch (refusal) {
      if (_wantsCode(refusal)) return null;
      // invalid_phone, disabled, account_blocked: the same answers, and the
      // same messages, as asking for a code.
      throw BackendFailure(_sendError(refusal), code: refusal.code);
    }
  }

  /// Refusals that mean "sign in with a code instead": the switch is on (or
  /// the review number), the server is older than the action, or a limit of
  /// the number path was reached. Thousands of phones can share one carrier
  /// address, so a limit must not shut a real user out; the code path has
  /// limits of its own.
  static bool _wantsCode(PhoneLoginRefusal refusal) =>
      (refusal.status == 409 && refusal.code == 'otp_required') ||
      (refusal.status == 400 && refusal.code == 'invalid_request') ||
      (refusal.status == 429 &&
          (refusal.code == 'network_limit' || refusal.code == 'busy'));

  /// Saves the session in a sign-in reply ([verifyCode], [signInWithNumber]).
  Future<SignInResult> _signedIn(
    Map<String, Object?> body,
    int generation,
  ) async {
    final LoginSession? session = LoginSession.fromResponse(body);
    if (session == null) throw const BackendFailure(BackendError.server);
    // Signed out while the server was answering: that is newer, and
    // reporting a sign-in with no session saved would strand the caller.
    if (generation != _generation) {
      throw const BackendFailure(BackendError.signedOut);
    }
    await _store.saveSession(session.encode());
    return SignInResult(
      userId: session.userId,
      isNewUser: body['is_new_user'] == true,
    );
  }

  /// A token the server accepts now. Throws [BackendError.signedOut] when
  /// there is no sign-in or the server has ended it, [BackendError.network]
  /// or [BackendError.server] when it could not be renewed for now.
  Future<String> requireAccessToken() {
    final Future<String>? pending = _pendingToken;
    if (pending != null) return pending;
    late final Future<String> started;
    started = _currentToken().whenComplete(() {
      // Only its own slot: a sign-out may have emptied it, and a later call
      // filled it again, while this one was still out.
      if (identical(_pendingToken, started)) _pendingToken = null;
    });
    return _pendingToken = started;
  }

  /// As [requireAccessToken], but null when signed out: for calls that work
  /// without a user, such as reading the public settings.
  Future<String?> accessTokenOrNull() async {
    try {
      return await requireAccessToken();
    } on BackendFailure catch (failure) {
      if (failure.kind == BackendError.signedOut) return null;
      rethrow;
    }
  }

  /// Never throws: the device is signed out whatever the server says.
  Future<void> signOut() async {
    _generation += 1;
    _challenges.clear();
    // A renewal still out belongs to the session being ended: whoever signs
    // in next must not be handed its answer.
    _pendingToken = null;
    final String? saved = _store.loadSession();
    await _store.clearSession();
    final LoginSession? session = saved == null ? null : LoginSession.decode(saved);
    if (session == null) return;
    try {
      await _ask(<String, Object?>{
        'action': 'logout',
        'refresh_token': session.refreshToken,
      });
    } catch (_) {
      // Offline, or the session was already gone. It expires by itself.
    }
  }

  Future<String> _currentToken() async {
    final String? saved = _store.loadSession();
    if (saved == null) throw const BackendFailure(BackendError.signedOut);
    final LoginSession? session = LoginSession.decode(saved);
    if (session != null) {
      if (session.expiresAt.isAfter(_now().add(_renewBefore))) {
        return session.accessToken;
      }
      final LoginSession renewed = await _renew(
        <String, Object?>{
          'action': 'refresh',
          'refresh_token': session.refreshToken,
        },
        current: session,
      );
      return renewed.accessToken;
    }
    // Saved by a version that signed in through Supabase Auth: moved to a
    // session of ours once, without the user signing in again.
    final String? supabaseToken = LoginSession.supabaseRefreshToken(saved);
    if (supabaseToken == null) {
      await _store.clearSession();
      throw const BackendFailure(BackendError.signedOut);
    }
    final LoginSession moved = await _renew(
      <String, Object?>{
        'action': 'exchange',
        'supabase_refresh_token': supabaseToken,
        if (_appVersion != null) 'app_version': _appVersion,
      },
      current: null,
    );
    return moved.accessToken;
  }

  /// Asks the function for a new session and saves it. Only a 401 signs the
  /// device out: a lost connection or a server fault leaves the session as it
  /// was, and [current] is used for as long as it still works.
  Future<LoginSession> _renew(
    Map<String, Object?> request, {
    required LoginSession? current,
  }) async {
    final int generation = _generation;
    try {
      final Map<String, Object?> body = await _ask(request);
      final LoginSession? next = LoginSession.fromResponse(body);
      if (next == null) throw const BackendFailure(BackendError.server);
      // Signed out while the server was answering: that is newer.
      if (generation != _generation) {
        throw const BackendFailure(BackendError.signedOut);
      }
      // Saved before it is used: the server has already retired the old
      // refresh token (and forgives it for a while if this write is lost).
      await _store.saveSession(next.encode());
      return next;
    } on PhoneLoginRefusal catch (refusal) {
      if (refusal.status == 401) {
        if (generation == _generation) await _store.clearSession();
        throw BackendFailure(BackendError.signedOut, code: refusal.code);
      }
      if (_stillWorks(current)) return current!;
      throw BackendFailure(BackendError.server, code: refusal.code);
    } on BackendFailure catch (failure) {
      if (failure.kind == BackendError.network && _stillWorks(current)) {
        return current!;
      }
      rethrow;
    }
  }

  bool _stillWorks(LoginSession? session) =>
      session != null && session.expiresAt.isAfter(_now());

  /// One call, with everything but a refusal turned into a [BackendFailure]:
  /// what is left is the transport (no route, DNS, TLS) or a timeout.
  Future<Map<String, Object?>> _ask(Map<String, Object?> body) async {
    try {
      return await _call(body).timeout(_timeout);
    } on PhoneLoginRefusal {
      rethrow;
    } on BackendFailure {
      rethrow;
    } catch (_) {
      throw const BackendFailure(BackendError.network);
    }
  }

  static BackendError _sendError(PhoneLoginRefusal refusal) {
    if (refusal.code == 'invalid_phone') return BackendError.invalidPhone;
    // too_soon, phone_limit, network_limit, busy.
    if (refusal.status == 429) return BackendError.tooManyRequests;
    // Switched off, not set up, or the SMS could not be sent: the project's
    // fault, not something the user typed.
    return BackendError.server;
  }

  static BackendError _verifyError(PhoneLoginRefusal refusal) {
    switch (refusal.code) {
      case 'wrong_code':
      case 'code_expired':
        return BackendError.wrongCode;
      case 'invalid_phone':
        return BackendError.invalidPhone;
    }
    // code_locked: five wrong tries.
    if (refusal.status == 429) return BackendError.tooManyRequests;
    // A server fault or a blocked account is never the user's code being wrong.
    return BackendError.server;
  }
}
