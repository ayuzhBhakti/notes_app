import 'dart:async';
import 'dart:convert';

import 'package:evos/services/backend_failure.dart';
import 'package:evos/services/onboarding_store.dart';
import 'package:evos/services/phone_login.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Our own phone login, device side: the code is asked for and checked by the
// phone-login function, and the session it hands back is kept and renewed
// here. No network: the function is a scripted fake.

const String phone = '+919876543210';

/// A reply of the phone-login function carrying a session.
Map<String, Object?> sessionBody({
  String access = 'access-1',
  String refresh = 'refresh-1',
  required DateTime expiresAt,
  bool? isNewUser,
}) =>
    <String, Object?>{
      'access_token': access,
      'refresh_token': refresh,
      'expires_at': expiresAt.millisecondsSinceEpoch ~/ 1000,
      'user': <String, Object?>{'id': 'user-1'},
      'is_new_user': ?isNewUser,
    };

/// Answers each call with the next scripted reply and records what was asked.
class FakeFunction {
  final List<Map<String, Object?>> requests = <Map<String, Object?>>[];
  final List<Object> _replies = <Object>[];
  Completer<void>? hold;

  /// A `Map` is returned, anything else is thrown.
  void reply(Object reply) => _replies.add(reply);

  Future<Map<String, Object?>> call(Map<String, Object?> body) async {
    requests.add(body);
    if (_replies.isEmpty) throw StateError('no reply scripted for $body');
    // Chosen when the request is made, as a server would: a held call keeps
    // its own answer whatever is asked while it waits.
    final Object reply = _replies.removeAt(0);
    final Completer<void>? held = hold;
    if (held != null) await held.future;
    if (reply is Map<String, Object?>) return reply;
    throw reply;
  }
}

void main() {
  late OnboardingStore store;
  late FakeFunction function;
  late DateTime now;

  PhoneLogin login() => PhoneLogin(
        call: function.call,
        store: store,
        now: () => now,
        appVersion: '1.0.8',
      );

  Future<void> saveOwnSession({
    String access = 'access-1',
    String refresh = 'refresh-1',
    required DateTime expiresAt,
  }) =>
      store.saveSession(
        LoginSession(
          accessToken: access,
          refreshToken: refresh,
          expiresAt: expiresAt,
          userId: 'user-1',
        ).encode(),
      );

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    store = await OnboardingStore.open();
    function = FakeFunction();
    now = DateTime.utc(2026, 12, 14, 10);
  });

  group('asking for a code', () {
    test('sends the number and keeps the challenge for the check', () async {
      function
        ..reply(<String, Object?>{'ok': true, 'challenge_id': 'challenge-1'})
        ..reply(sessionBody(expiresAt: now.add(const Duration(hours: 1))));
      final PhoneLogin phoneLogin = login();

      await phoneLogin.sendCode(phone);
      await phoneLogin.verifyCode(phone, '123456');

      expect(function.requests.first,
          <String, Object?>{'action': 'send', 'phone': phone});
      expect(function.requests.last, <String, Object?>{
        'action': 'verify',
        'phone': phone,
        'challenge_id': 'challenge-1',
        'code': '123456',
        'app_version': '1.0.8',
      });
    });

    test('a number outside India is refused without asking the server',
        () async {
      await expectLater(
        login().sendCode('+14155550123'),
        throwsA(isA<BackendFailure>().having((BackendFailure f) => f.kind,
            'kind', BackendError.countryNotSupported)),
      );
      expect(function.requests, isEmpty);
    });

    test('the limits are told apart from a number the server rejects',
        () async {
      function
        ..reply(const PhoneLoginRefusal(429, 'phone_limit'))
        ..reply(const PhoneLoginRefusal(400, 'invalid_phone'))
        ..reply(const PhoneLoginRefusal(502, 'sms_failed'));
      final PhoneLogin phoneLogin = login();

      Future<BackendFailure> failure() async {
        try {
          await phoneLogin.sendCode(phone);
        } on BackendFailure catch (failure) {
          return failure;
        }
        fail('expected a failure');
      }

      final BackendFailure limit = await failure();
      expect(limit.kind, BackendError.tooManyRequests);
      expect(limit.code, 'phone_limit');
      expect((await failure()).kind, BackendError.invalidPhone);
      final BackendFailure sms = await failure();
      expect(sms.kind, BackendError.server);
      expect(sms.code, 'sms_failed');
    });

    test('asking again too soon keeps the code already sent', () async {
      function
        ..reply(<String, Object?>{'ok': true, 'challenge_id': 'challenge-1'})
        ..reply(const PhoneLoginRefusal(429, 'too_soon'))
        ..reply(sessionBody(expiresAt: now.add(const Duration(hours: 1))));
      final PhoneLogin phoneLogin = login();

      await phoneLogin.sendCode(phone);
      // The earlier code is still good on the server: not an error.
      await phoneLogin.sendCode(phone);
      await phoneLogin.verifyCode(phone, '123456');

      expect(function.requests.last['challenge_id'], 'challenge-1');
    });

    test('too soon with no code of our own is a limit', () async {
      function.reply(const PhoneLoginRefusal(429, 'too_soon'));
      await expectLater(
        login().sendCode(phone),
        throwsA(isA<BackendFailure>().having((BackendFailure f) => f.kind,
            'kind', BackendError.tooManyRequests)),
      );
    });

    test('no connection is the network, not the server', () async {
      function.reply(const SocketLikeError());
      await expectLater(
        login().sendCode(phone),
        throwsA(isA<BackendFailure>()
            .having((BackendFailure f) => f.kind, 'kind', BackendError.network)),
      );
    });
  });

  group('checking a code', () {
    test('saves the session and says who signed in', () async {
      function
        ..reply(<String, Object?>{'ok': true, 'challenge_id': 'challenge-1'})
        ..reply(sessionBody(
          expiresAt: now.add(const Duration(hours: 1)),
          isNewUser: true,
        ));
      final PhoneLogin phoneLogin = login();
      await phoneLogin.sendCode(phone);

      final SignInResult result = await phoneLogin.verifyCode(phone, '123456');

      expect(result.userId, 'user-1');
      expect(result.isNewUser, isTrue);
      expect(phoneLogin.isSignedIn, isTrue);
      expect(await phoneLogin.requireAccessToken(), 'access-1');
    });

    test('without a code asked for from this app it is a wrong code',
        () async {
      await expectLater(
        login().verifyCode(phone, '123456'),
        throwsA(isA<BackendFailure>().having(
            (BackendFailure f) => f.kind, 'kind', BackendError.wrongCode)),
      );
      expect(function.requests, isEmpty);
    });

    test('wrong and expired codes are one answer, a locked code is a limit',
        () async {
      function
        ..reply(<String, Object?>{'ok': true, 'challenge_id': 'challenge-1'})
        ..reply(const PhoneLoginRefusal(400, 'wrong_code'))
        ..reply(const PhoneLoginRefusal(400, 'code_expired'))
        ..reply(const PhoneLoginRefusal(429, 'code_locked'))
        ..reply(const PhoneLoginRefusal(403, 'account_blocked'));
      final PhoneLogin phoneLogin = login();
      await phoneLogin.sendCode(phone);

      Future<BackendFailure> failure() async {
        try {
          await phoneLogin.verifyCode(phone, '000000');
        } on BackendFailure catch (failure) {
          return failure;
        }
        fail('expected a failure');
      }

      expect((await failure()).kind, BackendError.wrongCode);
      expect((await failure()).kind, BackendError.wrongCode);
      expect((await failure()).kind, BackendError.tooManyRequests);
      final BackendFailure blocked = await failure();
      expect(blocked.kind, BackendError.server);
      expect(blocked.code, 'account_blocked');
      expect(phoneLogin.isSignedIn, isFalse);
    });

    test('a sign-out while the code is being checked wins: no session, and '
        'the check does not report a sign-in', () async {
      function
        ..reply(<String, Object?>{'ok': true, 'challenge_id': 'challenge-1'})
        ..reply(sessionBody(expiresAt: now.add(const Duration(hours: 1))));
      final PhoneLogin phoneLogin = login();
      await phoneLogin.sendCode(phone);
      function.hold = Completer<void>();

      final Future<SignInResult> check = phoneLogin.verifyCode(phone, '123456');
      await pumpEventQueue();
      expect(function.requests.last['action'], 'verify');
      await phoneLogin.signOut();
      function.hold!.complete();

      await expectLater(
        check,
        throwsA(isA<BackendFailure>().having(
            (BackendFailure f) => f.kind, 'kind', BackendError.signedOut)),
      );
      expect(store.loadSession(), isNull);
    });
  });

  group('signing in with the number alone', () {
    test('asks once, with no code, and saves the session it gets', () async {
      function.reply(sessionBody(
        expiresAt: now.add(const Duration(hours: 1)),
        isNewUser: true,
      ));
      final PhoneLogin phoneLogin = login();

      final SignInResult? result = await phoneLogin.signInWithNumber(phone);

      expect(function.requests.single, <String, Object?>{
        'action': 'number',
        'phone': phone,
        'app_version': '1.0.8',
      });
      expect(result?.userId, 'user-1');
      expect(result?.isNewUser, isTrue);
      expect(phoneLogin.isSignedIn, isTrue);
      expect(await phoneLogin.requireAccessToken(), 'access-1');
    });

    test('otp_required, or a server that does not know the action, is null: '
        'a code is asked for instead, and nothing is saved', () async {
      function
        ..reply(const PhoneLoginRefusal(409, 'otp_required'))
        ..reply(const PhoneLoginRefusal(400, 'invalid_request'))
        // A network address over its hour (thousands of phones share one
        // carrier address) or the new-account cap: the code path, which has
        // limits of its own, rather than shutting the user out.
        ..reply(const PhoneLoginRefusal(429, 'network_limit'))
        ..reply(const PhoneLoginRefusal(429, 'busy'));
      final PhoneLogin phoneLogin = login();

      expect(await phoneLogin.signInWithNumber(phone), isNull);
      expect(await phoneLogin.signInWithNumber(phone), isNull);
      expect(await phoneLogin.signInWithNumber(phone), isNull);
      expect(await phoneLogin.signInWithNumber(phone), isNull);
      expect(phoneLogin.isSignedIn, isFalse);
    });

    test('other refusals are the same failures as asking for a code',
        () async {
      function
        ..reply(const PhoneLoginRefusal(400, 'invalid_phone'))
        ..reply(const PhoneLoginRefusal(403, 'disabled'))
        ..reply(const PhoneLoginRefusal(403, 'account_blocked'))
        ..reply(const PhoneLoginRefusal(409, 'something_else'));
      final PhoneLogin phoneLogin = login();

      Future<BackendFailure> failure() async {
        try {
          await phoneLogin.signInWithNumber(phone);
        } on BackendFailure catch (failure) {
          return failure;
        }
        fail('expected a failure');
      }

      expect((await failure()).kind, BackendError.invalidPhone);
      expect((await failure()).kind, BackendError.server);
      expect((await failure()).code, 'account_blocked');
      expect((await failure()).kind, BackendError.server);
      expect(phoneLogin.isSignedIn, isFalse);
    });

    test('a number outside India is not sent', () async {
      await expectLater(
        login().signInWithNumber('+14155550100'),
        throwsA(isA<BackendFailure>().having((BackendFailure f) => f.kind,
            'kind', BackendError.countryNotSupported)),
      );
      expect(function.requests, isEmpty);
    });

    test('a sign-out while the server answers wins: nothing is saved',
        () async {
      function.reply(sessionBody(expiresAt: now.add(const Duration(hours: 1))));
      final PhoneLogin phoneLogin = login();
      function.hold = Completer<void>();

      final Future<SignInResult?> signIn = phoneLogin.signInWithNumber(phone);
      await pumpEventQueue();
      await phoneLogin.signOut();
      function.hold!.complete();

      await expectLater(
        signIn,
        throwsA(isA<BackendFailure>().having(
            (BackendFailure f) => f.kind, 'kind', BackendError.signedOut)),
      );
      expect(store.loadSession(), isNull);
    });
  });

  group('the access token', () {
    test('a fresh one is handed out without asking the server', () async {
      await saveOwnSession(expiresAt: now.add(const Duration(minutes: 30)));

      expect(await login().requireAccessToken(), 'access-1');
      expect(function.requests, isEmpty);
    });

    test('one about to run out is renewed and both tokens replaced',
        () async {
      await saveOwnSession(expiresAt: now.add(const Duration(seconds: 30)));
      function.reply(sessionBody(
        access: 'access-2',
        refresh: 'refresh-2',
        expiresAt: now.add(const Duration(hours: 1)),
      ));
      final PhoneLogin phoneLogin = login();

      expect(await phoneLogin.requireAccessToken(), 'access-2');
      expect(function.requests.single, <String, Object?>{
        'action': 'refresh',
        'refresh_token': 'refresh-1',
      });
      // The next renewal uses the new refresh token.
      now = now.add(const Duration(hours: 2));
      function.reply(sessionBody(
        access: 'access-3',
        refresh: 'refresh-3',
        expiresAt: now.add(const Duration(hours: 1)),
      ));
      expect(await phoneLogin.requireAccessToken(), 'access-3');
      expect(function.requests.last['refresh_token'], 'refresh-2');
    });

    test('two callers at once share one renewal', () async {
      await saveOwnSession(expiresAt: now.subtract(const Duration(minutes: 1)));
      function
        ..hold = Completer<void>()
        ..reply(sessionBody(
          access: 'access-2',
          refresh: 'refresh-2',
          expiresAt: now.add(const Duration(hours: 1)),
        ));
      final PhoneLogin phoneLogin = login();

      final Future<String> first = phoneLogin.requireAccessToken();
      final Future<String> second = phoneLogin.requireAccessToken();
      function.hold!.complete();

      expect(await first, 'access-2');
      expect(await second, 'access-2');
      expect(function.requests, hasLength(1));
    });

    test('a refused renewal signs the device out', () async {
      await saveOwnSession(expiresAt: now.subtract(const Duration(minutes: 1)));
      function.reply(const PhoneLoginRefusal(401, 'session_revoked'));
      final PhoneLogin phoneLogin = login();

      await expectLater(
        phoneLogin.requireAccessToken(),
        throwsA(isA<BackendFailure>().having(
            (BackendFailure f) => f.kind, 'kind', BackendError.signedOut)),
      );
      expect(phoneLogin.isSignedIn, isFalse);
      // Signed out is not an error for a call that needs no user.
      expect(await phoneLogin.accessTokenOrNull(), isNull);
    });

    test('offline, a token that still works is used', () async {
      await saveOwnSession(expiresAt: now.add(const Duration(seconds: 30)));
      function.reply(const SocketLikeError());

      expect(await login().requireAccessToken(), 'access-1');
    });

    test('offline with a token that has run out is the network, and the '
        'session is kept', () async {
      await saveOwnSession(expiresAt: now.subtract(const Duration(minutes: 1)));
      function.reply(const SocketLikeError());
      final PhoneLogin phoneLogin = login();

      await expectLater(
        phoneLogin.requireAccessToken(),
        throwsA(isA<BackendFailure>()
            .having((BackendFailure f) => f.kind, 'kind', BackendError.network)),
      );
      expect(phoneLogin.isSignedIn, isTrue);
    });

    test('a server fault during renewal never signs the device out',
        () async {
      await saveOwnSession(expiresAt: now.subtract(const Duration(minutes: 1)));
      function.reply(const PhoneLoginRefusal(500, 'server_error'));
      final PhoneLogin phoneLogin = login();

      await expectLater(
        phoneLogin.requireAccessToken(),
        throwsA(isA<BackendFailure>()
            .having((BackendFailure f) => f.kind, 'kind', BackendError.server)),
      );
      expect(phoneLogin.isSignedIn, isTrue);
    });

    test('a renewal that failed is tried again by the next caller', () async {
      await saveOwnSession(expiresAt: now.subtract(const Duration(minutes: 1)));
      function
        ..reply(const SocketLikeError())
        ..reply(sessionBody(
          access: 'access-2',
          refresh: 'refresh-2',
          expiresAt: now.add(const Duration(hours: 1)),
        ));
      final PhoneLogin phoneLogin = login();

      await expectLater(
          phoneLogin.requireAccessToken(), throwsA(isA<BackendFailure>()));
      expect(await phoneLogin.requireAccessToken(), 'access-2');
      expect(function.requests, hasLength(2));
    });

    test('a call that never answers is the network, after a while', () async {
      await saveOwnSession(expiresAt: now.subtract(const Duration(minutes: 1)));
      final PhoneLogin phoneLogin = PhoneLogin(
        call: (Map<String, Object?> _) =>
            Completer<Map<String, Object?>>().future,
        store: store,
        now: () => now,
        timeout: const Duration(milliseconds: 20),
      );

      await expectLater(
        phoneLogin.requireAccessToken(),
        throwsA(isA<BackendFailure>()
            .having((BackendFailure f) => f.kind, 'kind', BackendError.network)),
      );
      expect(phoneLogin.isSignedIn, isTrue);
    });

    test('with nothing saved there is no token', () async {
      final PhoneLogin phoneLogin = login();
      expect(await phoneLogin.accessTokenOrNull(), isNull);
      await expectLater(
        phoneLogin.requireAccessToken(),
        throwsA(isA<BackendFailure>().having(
            (BackendFailure f) => f.kind, 'kind', BackendError.signedOut)),
      );
    });
  });

  group('a session saved by a version that used Supabase sign-in', () {
    // What Supabase's client saved: no version marker, its own refresh token.
    String supabaseSession() => jsonEncode(<String, Object?>{
          'access_token': 'supabase-access',
          'refresh_token': 'supabase-refresh',
          'expires_at': now.millisecondsSinceEpoch ~/ 1000,
          'user': <String, Object?>{'id': 'user-1'},
        });

    test('is moved to our own once, without signing in again', () async {
      await store.saveSession(supabaseSession());
      function.reply(sessionBody(
        access: 'access-own',
        refresh: 'refresh-own',
        expiresAt: now.add(const Duration(hours: 1)),
      ));
      final PhoneLogin phoneLogin = login();

      expect(await phoneLogin.requireAccessToken(), 'access-own');
      expect(function.requests.single, <String, Object?>{
        'action': 'exchange',
        'supabase_refresh_token': 'supabase-refresh',
        'app_version': '1.0.8',
      });
      // Moved: the next call does not exchange again.
      expect(await phoneLogin.requireAccessToken(), 'access-own');
      expect(function.requests, hasLength(1));
    });

    test('that the server no longer accepts is signed out', () async {
      await store.saveSession(supabaseSession());
      function.reply(const PhoneLoginRefusal(401, 'invalid_session'));
      final PhoneLogin phoneLogin = login();

      await expectLater(
        phoneLogin.requireAccessToken(),
        throwsA(isA<BackendFailure>().having(
            (BackendFailure f) => f.kind, 'kind', BackendError.signedOut)),
      );
      expect(phoneLogin.isSignedIn, isFalse);
    });

    test('is kept while the move cannot be made', () async {
      await store.saveSession(supabaseSession());
      function.reply(const SocketLikeError());
      final PhoneLogin phoneLogin = login();

      await expectLater(
        phoneLogin.requireAccessToken(),
        throwsA(isA<BackendFailure>()
            .having((BackendFailure f) => f.kind, 'kind', BackendError.network)),
      );
      expect(phoneLogin.isSignedIn, isTrue);
    });

    test('is kept when the server has a fault during the move', () async {
      await store.saveSession(supabaseSession());
      function.reply(const PhoneLoginRefusal(500, 'server_error'));
      final PhoneLogin phoneLogin = login();

      await expectLater(
        phoneLogin.requireAccessToken(),
        throwsA(isA<BackendFailure>()
            .having((BackendFailure f) => f.kind, 'kind', BackendError.server)),
      );
      expect(store.loadSession(), supabaseSession());
    });

    test('something that is no session at all is cleared', () async {
      await store.saveSession('debug');
      final PhoneLogin phoneLogin = login();

      expect(await phoneLogin.accessTokenOrNull(), isNull);
      expect(phoneLogin.isSignedIn, isFalse);
      expect(function.requests, isEmpty);
    });
  });

  group('signing out', () {
    test('tells the server and clears the device', () async {
      await saveOwnSession(expiresAt: now.add(const Duration(minutes: 30)));
      function.reply(<String, Object?>{'ok': true});
      final PhoneLogin phoneLogin = login();

      await phoneLogin.signOut();

      expect(function.requests.single, <String, Object?>{
        'action': 'logout',
        'refresh_token': 'refresh-1',
      });
      expect(phoneLogin.isSignedIn, isFalse);
    });

    test('clears the device even when the server cannot be told', () async {
      await saveOwnSession(expiresAt: now.add(const Duration(minutes: 30)));
      function.reply(const SocketLikeError());
      final PhoneLogin phoneLogin = login();

      await phoneLogin.signOut();

      expect(phoneLogin.isSignedIn, isFalse);
    });

    test('a renewal still on its way does not sign the device back in',
        () async {
      await saveOwnSession(expiresAt: now.subtract(const Duration(minutes: 1)));
      function
        ..hold = Completer<void>()
        ..reply(sessionBody(
          access: 'access-2',
          refresh: 'refresh-2',
          expiresAt: now.add(const Duration(hours: 1)),
        ))
        ..reply(<String, Object?>{'ok': true});
      final PhoneLogin phoneLogin = login();

      final Future<String?> renewal = phoneLogin.accessTokenOrNull();
      // Let the renewal reach the server before the user signs out.
      await pumpEventQueue();
      expect(function.requests.single['action'], 'refresh');
      final Future<void> signOut = phoneLogin.signOut();
      function.hold!.complete();

      // Signed out is "no token", not the renewed one.
      expect(await renewal, isNull);
      await signOut;
      expect(store.loadSession(), isNull);
      expect(function.requests.map((Map<String, Object?> r) => r['action']),
          <String>['refresh', 'logout']);
    });

    test('a sign-in after it does not wait on a renewal from before',
        () async {
      await saveOwnSession(expiresAt: now.subtract(const Duration(minutes: 1)));
      final Completer<void> oldRenewal = Completer<void>();
      function
        ..hold = oldRenewal
        ..reply(sessionBody(
          access: 'stale',
          refresh: 'stale',
          expiresAt: now.add(const Duration(hours: 1)),
        ));
      final PhoneLogin phoneLogin = login();

      final Future<String?> stale = phoneLogin.accessTokenOrNull();
      await pumpEventQueue();
      function.hold = null;
      function.reply(<String, Object?>{'ok': true});
      await phoneLogin.signOut();
      // Signed in again, by a code, while the old renewal is still out.
      await saveOwnSession(
        access: 'access-new',
        expiresAt: now.add(const Duration(minutes: 30)),
      );

      expect(await phoneLogin.requireAccessToken(), 'access-new');
      oldRenewal.complete();
      expect(await stale, isNull);
      // The old renewal finishing neither replaced the new session nor
      // dropped it.
      expect(await phoneLogin.requireAccessToken(), 'access-new');
    });
  });

  group('the saved session', () {
    test('survives being written and read back', () {
      final LoginSession session = LoginSession(
        accessToken: 'a',
        refreshToken: 'r',
        expiresAt: DateTime.utc(2026, 12, 14, 11),
        userId: 'user-1',
      );
      final LoginSession? read = LoginSession.decode(session.encode());

      expect(read?.accessToken, 'a');
      expect(read?.refreshToken, 'r');
      expect(read?.expiresAt, DateTime.utc(2026, 12, 14, 11));
      expect(read?.userId, 'user-1');
    });

    test('an expiry sent as a decimal number is read', () {
      final LoginSession? session = LoginSession.fromResponse(<String, Object?>{
        'access_token': 'a',
        'refresh_token': 'r',
        'expires_at': 1797242400.0,
        'user': <dynamic, dynamic>{'id': 'user-1'},
      });
      expect(session?.expiresAt.millisecondsSinceEpoch, 1797242400000);
    });

    test('a reply missing a token is not a session', () {
      expect(
        LoginSession.fromResponse(<String, Object?>{
          'access_token': 'a',
          'expires_at': 1,
          'user': <String, Object?>{'id': 'user-1'},
        }),
        isNull,
      );
    });
  });
}

/// Stands in for whatever the transport throws with no connection.
class SocketLikeError implements Exception {
  const SocketLikeError();
}
