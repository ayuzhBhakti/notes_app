import 'dart:async';

import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart'
    show TargetPlatform, debugPrint, defaultTargetPlatform, kDebugMode, kIsWeb;
import 'package:flutter/services.dart';

import '../models/attribution.dart';
import 'firebase_events.dart';

/// Carries analytics calls to the native SDKs. The seam tests replace to see
/// what would have been sent.
abstract class AnalyticsClient {
  /// Fire and forget: nothing in the app waits for analytics.
  void send(String method, [Map<String, Object?> arguments]);
}

/// Mixpanel and the Facebook (Meta) SDK, reached over a method channel handled
/// in `android/.../analytics/AnalyticsChannel.kt`, rather than through two
/// plugins; and Google Analytics for Firebase, through its FlutterFire plugin
/// (the `firebase*` methods). Android only: on iOS every call is dropped.
///
/// The Mixpanel and Meta keys are in
/// `android/app/src/main/res/values/analytics_keys.xml`. While a key is still
/// its placeholder, that SDK is never started and its calls are answered "not
/// sent". Firebase's settings are `lib/firebase_options.dart` and
/// `res/values/firebase_config.xml`; an event before `Firebase.initializeApp`
/// (only `App Opened`) is not sent to Firebase.
class MethodChannelAnalyticsClient implements AnalyticsClient {
  const MethodChannelAnalyticsClient();

  static const MethodChannel _channel = MethodChannel(
    'com.spacewire.evos/analytics',
  );

  @override
  void send(
    String method, [
    Map<String, Object?> arguments = const <String, Object?>{},
  ]) {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    unawaited(
      method.startsWith(kFirebaseMethodPrefix)
          ? _sendFirebase(method, arguments)
          : _send(method, arguments),
    );
  }

  Future<void> _sendFirebase(
    String method,
    Map<String, Object?> arguments,
  ) async {
    try {
      if (Firebase.apps.isEmpty) return;
      final FirebaseAnalytics firebase = FirebaseAnalytics.instance;
      switch (method) {
        case kFirebaseEvent:
          await firebase.logEvent(
            name: arguments['name']! as String,
            parameters: arguments['parameters'] as Map<String, Object>?,
          );
        case kFirebaseUser:
          await firebase.setUserId(id: arguments['id'] as String?);
      }
      if (kDebugMode) debugPrint('[analytics] $method $arguments');
    } catch (_) {
      // Analytics must never break the app.
    }
  }

  Future<void> _send(String method, Map<String, Object?> arguments) async {
    try {
      final bool? sent = await _channel.invokeMethod<bool>(method, arguments);
      if (kDebugMode) {
        debugPrint(
          '[analytics] $method $arguments'
          '${sent ?? false ? '' : ' (NOT sent: the SDK has no key)'}',
        );
      }
    } catch (_) {
      // Analytics must never break the app. This is also the path every
      // widget test takes, where nothing answers the channel.
    }
  }
}

/// Every analytics event the app sends, one method each, so the full list is
/// in one file. Described for people in docs/10-analytics.md; change both
/// together.
///
/// Mixpanel event names are Title Case and property names snake_case. Every
/// Mixpanel event also goes to Firebase, renamed by [firebaseEventName]
/// (`House Plan Made` → `house_plan_made`), and a few add one of Google's
/// recommended events (`sign_up`, `login`, `begin_checkout`) or `start_trial`.
/// No event carries note content, a phone number or a sign-in code.
/// Channel methods that go to Firebase, not to the native channel.
const String kFirebaseMethodPrefix = 'firebase';
const String kFirebaseEvent = 'firebaseEvent';
const String kFirebaseUser = 'firebaseUser';

class Analytics {
  const Analytics(this._client);

  final AnalyticsClient _client;

  // ---- Install and links ----

  /// Puts [latest] on every later event (super properties) and on the
  /// person (`people.set`), and [first] on the person once (`first_*` and
  /// `install_source`, `people.setOnce`). Native code keeps both, so they
  /// survive a sign-out's reset.
  void registerAttribution({
    required Attribution latest,
    required Attribution first,
  }) =>
      _client.send('setAttribution', <String, Object?>{
        'latest': latest.toProperties(),
        'first': <String, Object>{
          ...first.toFirstTouchProperties(),
          'install_source': first.installSource,
        },
      });

  /// Once per install, when Google Play's answer is final.
  ///
  /// [referrer] is Play's answer exactly as received, cut to 100 characters:
  /// the one way to see what Play really sent. (Meta's encrypted ad is far
  /// longer; the backend is sent all of it, never this copy.)
  /// [clickRecorded] is false when Play recorded no tap on a link. [attempt]
  /// counts the launches that asked before the answer was final, from 1.
  void installAttributed(
    Attribution attribution, {
    required String referrer,
    required bool clickRecorded,
    required int attempt,
  }) =>
      _track('Install Attributed', <String, Object>{
        ...attribution.toProperties(),
        'install_referrer_raw': referrer.length > 100
            ? referrer.substring(0, 100)
            : referrer,
        'referrer_click_recorded': clickRecorded,
        'referrer_attempt': attempt,
        'has_gclid': attribution.gclid != null,
      });

  /// Once per Meta ad click, when the backend has decoded the ad.
  /// [newInstall] is false for an install made by an older version, decoded
  /// after the update.
  void metaAdAttributed(MetaAd ad, {required bool newInstall}) =>
      _track('Meta Ad Attributed', <String, Object>{
        ...Attribution.fromMetaAd(ad).toProperties(),
        'publisher_platform': ?ad.publisherPlatform,
        'platform_position': ?ad.platformPosition,
        'is_instagram': ?ad.isInstagram,
        'is_new_install': newInstall,
      });

  /// An onboarding link reached the app. [afterInstall]: it was a Play Store
  /// link followed before the app was installed. For attribution only: since
  /// 2026-10-22 every user signs in by phone, link or not.
  void deepLinkOpened({required bool afterInstall}) =>
      _track('Deep Link Opened', <String, Object>{
        'target': 'onboarding',
        'after_install': afterInstall,
      });

  void appOpened() => _track('App Opened');

  // ---- Sign-out ----

  /// Tracked before the reset, so the event still belongs to the person who
  /// signed out; the next person on this phone then starts clean.
  void signedOut() {
    _track('Signed Out');
    _client.send('reset');
    _client.send(kFirebaseUser, <String, Object?>{'id': null});
  }

  // ---- Notes ----

  void noteCreated() => _track('Note Created');

  void noteUpdated() => _track('Note Updated');

  void noteDeleted() => _track('Note Deleted');

  void noteRestored() => _track('Note Restored');

  /// [action] is `create`, `update`, `delete` or `restore`.
  void noteActionFailed(String action, String reason) => _track(
    'Note Action Failed',
    <String, Object>{'action': action, 'reason': reason},
  );

  void profileViewed() => _track('Profile Viewed');

  // ---- Onboarding ----

  void phoneEntryViewed() => _track('Phone Entry Viewed');

  /// A sign-in code was asked for. [resend]: from the code screen.
  /// [country]: ISO code of the number's country, such as `IN`; never the
  /// number itself.
  void otpRequested({required bool resend, required String country}) =>
      _track('OTP Requested', <String, Object>{
        'resend': resend,
        'country': country,
      });

  void otpRequestFailed(String reason) =>
      _track('OTP Request Failed', <String, Object>{'reason': reason});

  /// Signed in. Ties this device's events to the account, by its server id.
  /// The phone number itself is never sent. One event for both ways in, so
  /// every funnel that starts at `OTP Verified` still counts everyone:
  /// [method] says which (`otp`: a code; `number`: the number alone, while
  /// the backend's `login_otp_required` is off).
  void otpVerified({
    required String userId,
    required bool newUser,
    SignInMethod method = SignInMethod.otp,
  }) {
    _client.send('identify', <String, Object?>{'id': userId});
    _client.send(kFirebaseUser, <String, Object?>{'id': userId});
    _track('OTP Verified', <String, Object>{
      'new_user': newUser,
      'method': method.name,
    });
    // Meta counts registrations, not logins.
    if (newUser) _metaCompleteRegistration('phone');
    _firebase(newUser ? 'sign_up' : 'login', <String, Object>{
      'method': method.firebaseMethod,
    });
  }

  /// The sign-in was refused or could not be made. [method] as for
  /// [otpVerified].
  void otpVerifyFailed(
    String reason, {
    SignInMethod method = SignInMethod.otp,
  }) =>
      _track('OTP Verify Failed', <String, Object>{
        'reason': reason,
        'method': method.name,
      });

  /// The store-review number signed in. No `identify`: it has no server
  /// account, and every reviewer shares it.
  void reviewAccountSignedIn() => _track('Review Account Signed In');

  /// Play's own update screen was opened. [mode] is `forced` or `optional`.
  void appUpdatePrompted(String mode, int availableVersionCode) =>
      _track('App Update Prompted', <String, Object>{
        'mode': mode,
        'available_version_code': availableVersionCode,
      });

  /// The user's answer to Play's update screen: [accepted] is false when they
  /// declined or backed out.
  void appUpdateAnswered(String mode, bool accepted) =>
      _track('App Update Answered', <String, Object>{
        'mode': mode,
        'accepted': accepted,
      });

  /// An optional update finished downloading in the background.
  void appUpdateDownloaded() => _track('App Update Downloaded');

  /// [language] is `AppLanguage.code`.
  void paywallViewed({required String language}) =>
      _track('Paywall Viewed', <String, Object>{'language': language});

  /// [upiApp] is the app's public name, such as "PhonePe".
  void upiAppSelected(String upiApp) =>
      _track('UPI App Selected', <String, Object>{'upi_app': upiApp});

  /// [planPeriod] is `month` or `week`, the plan the paywall showed.
  void checkoutStarted({
    required String planId,
    required double amount,
    required String currency,
    required String upiApp,
    required String planPeriod,
    required String language,
  }) {
    _track('Checkout Started', <String, Object>{
      'plan_id': planId,
      'upi_app': upiApp,
      'plan_period': planPeriod,
      'language': language,
    });
    _client.send('metaInitiateCheckout', <String, Object?>{
      'plan_id': planId,
      'amount': amount,
      'currency': currency,
    });
    _firebase('begin_checkout', <String, Object>{
      'currency': currency,
      'value': amount,
      'plan_id': planId,
      'plan_period': planPeriod,
    });
  }

  /// [amount] is what was authorised today, the trial price. [simulated] is
  /// on the Mixpanel event so test-mode purchases can be filtered out. Meta
  /// is told about a real trial only, as its `StartTrial` event, which
  /// carries revenue that ad delivery is optimised on: a simulated payment is
  /// not revenue. Firebase is told the same way, as `start_trial` (owner's
  /// decision, 2026-12-16: never `purchase`, so Firebase's revenue holds no
  /// trial). The later real monthly debit is a separate Meta Subscribe
  /// event, sent by the backend while the app is closed (see
  /// `supabase/functions/_shared/meta_capi.ts`), so it is never sent from here.
  void subscriptionSucceeded({
    required String planId,
    required double amount,
    required String currency,
    required bool simulated,
    required String planPeriod,
    String? gateway,
  }) {
    _track('Subscription Succeeded', <String, Object>{
      'plan_id': planId,
      'amount': amount,
      'currency': currency,
      'simulated': simulated,
      'plan_period': planPeriod,
      'gateway': ?gateway,
    });
    if (simulated) return;
    _client.send('metaStartTrial', <String, Object?>{
      'plan_id': planId,
      'amount': amount,
      'currency': currency,
    });
    _firebase('start_trial', <String, Object>{
      'currency': currency,
      'value': amount,
      'plan_id': planId,
      'plan_period': planPeriod,
    });
  }

  /// [gateway] here and above is `cashfree` or `phonepe`; absent when the
  /// checkout ended before the server had picked one, and in test mode.
  void checkoutCancelled(String planId, {String? gateway}) =>
      _track('Checkout Cancelled', <String, Object>{
        'plan_id': planId,
        'gateway': ?gateway,
      });

  void checkoutFailed(String planId, String reason, {String? gateway}) =>
      _track('Checkout Failed', <String, Object>{
        'plan_id': planId,
        'reason': reason,
        'gateway': ?gateway,
      });

  // ---- House plans (the home screen) ----
  //
  // Never the pincode, what the user wrote, or anything from the plan itself:
  // only which step, and how it went.

  void houseHomeViewed() => _track('House Home Viewed');

  void houseHistoryViewed({required int plots}) =>
      _track('House History Viewed', <String, Object>{'plots': plots});

  void housePlotOpened({required bool hasPlan, required bool hasCost}) =>
      _track('House Plot Opened', <String, Object>{
        'has_plan': hasPlan,
        'has_cost': hasCost,
      });

  /// [kind] is `naksha` (a plan), `change` (a plan changed) or `kharcha`
  /// (a cost).
  void houseRequested(String kind, Map<String, Object> details) =>
      _track('House Plan Requested', <String, Object>{'kind': kind, ...details});

  void houseMade(String kind, Map<String, Object> details) =>
      _track('House Plan Made', <String, Object>{'kind': kind, ...details});

  void houseFailed(String kind, String reason) => _track(
        'House Plan Failed',
        <String, Object>{'kind': kind, 'reason': reason},
      );

  /// [kind] is `naksha`, `kharcha` or `model_3d` (the 3D view as a
  /// picture).
  void houseShared(String kind) =>
      _track('House Plan Shared', <String, Object>{'kind': kind});

  /// The 3D tab was opened on a plan of [floors] floors; [mode] is the view
  /// it opened in, `dollhouse` or `outside`. Made on the phone: no AI, no
  /// server call.
  void house3dViewed({required int floors, required String mode}) => _track(
        'House 3D Viewed',
        <String, Object>{'floors': floors, 'mode': mode},
      );

  /// The house pack, one PDF of the plot (covers, 3D views, each floor's
  /// plan and rooms, the cost), was made on the phone and handed to the share
  /// sheet. [pages] is its page count, [ms] how long making it took, and
  /// [withCost] whether it has the cost page. No server call, no AI.
  void housePackShared({
    required int floors,
    required int pages,
    required int ms,
    required bool withCost,
  }) =>
      _track('House Pack Shared', <String, Object>{
        'floors': floors,
        'pages': pages,
        'ms': ms,
        'with_cost': withCost,
      });

  // ---- Language ----

  /// [language] is `AppLanguage.code`; [from] is `onboarding` (the first
  /// screen of a fresh install) or `settings`. Sent on every Continue, also
  /// when the language did not change.
  void languageSelected(String language, {required String from}) => _track(
        'Language Selected',
        <String, Object>{'language': language, 'from': from},
      );

  // ----

  void _track(
    String event, [
    Map<String, Object> properties = const <String, Object>{},
  ]) {
    _client.send('track', <String, Object?>{
      'event': event,
      'properties': properties,
    });
    _firebase(firebaseEventName(event), properties);
  }

  void _firebase(String name, Map<String, Object> parameters) =>
      _client.send(kFirebaseEvent, <String, Object?>{
        'name': name,
        'parameters': firebaseParams(parameters),
      });

  void _metaCompleteRegistration(String method) => _client.send(
    'metaCompleteRegistration',
    <String, Object?>{'method': method},
  );
}

/// Reads the Facebook SDK's per-app-install GUID, Meta's `anon_id`, so the
/// backend can match a later server-side Subscribe event (the real monthly
/// debit, sent while the app is closed) to the ad that drove the install.
/// Null off Android, before the Facebook SDK has a key, or when nothing
/// answers the channel (every widget test).
Future<String?> fetchMetaAnonId() async {
  if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return null;
  try {
    return await const MethodChannel(
      'com.spacewire.evos/analytics',
    ).invokeMethod<String>('metaAnonId');
  } catch (_) {
    return null;
  }
}

/// How a user signed in, as analytics names it.
enum SignInMethod {
  /// With the SMS code.
  otp('phone'),

  /// With the number alone (the backend's `login_otp_required` is off).
  number('phone_number');

  const SignInMethod(this.firebaseMethod);

  /// Firebase's `method` on `sign_up` and `login`.
  final String firebaseMethod;
}
