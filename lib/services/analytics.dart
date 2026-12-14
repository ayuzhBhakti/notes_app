import 'dart:async';

import 'package:flutter/foundation.dart'
    show TargetPlatform, debugPrint, defaultTargetPlatform, kDebugMode, kIsWeb;
import 'package:flutter/services.dart';

import '../models/attribution.dart';

/// Carries analytics calls to the native SDKs. The seam tests replace to see
/// what would have been sent.
abstract class AnalyticsClient {
  /// Fire and forget: nothing in the app waits for analytics.
  void send(String method, [Map<String, Object?> arguments]);
}

/// Mixpanel and the Facebook (Meta) SDK, reached over a method channel handled
/// in `android/.../analytics/AnalyticsChannel.kt`, rather than through two
/// plugins. Android only: on iOS every call is dropped.
///
/// The keys are in `android/app/src/main/res/values/analytics_keys.xml`.
/// While a key is still its placeholder, that SDK is never started and its
/// calls are answered "not sent".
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
    unawaited(_send(method, arguments));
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
/// Mixpanel event names are Title Case and property names snake_case. No
/// event carries note content, a phone number or a sign-in code.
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

  /// Ties this device's events to the account, by its server id. The phone
  /// number itself is never sent.
  void otpVerified({required String userId, required bool newUser}) {
    _client.send('identify', <String, Object?>{'id': userId});
    _track('OTP Verified', <String, Object>{'new_user': newUser});
    // Meta counts registrations, not logins.
    if (newUser) _metaCompleteRegistration('phone');
  }

  void otpVerifyFailed(String reason) =>
      _track('OTP Verify Failed', <String, Object>{'reason': reason});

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

  void paywallViewed() => _track('Paywall Viewed');

  /// [upiApp] is the app's public name, such as "PhonePe".
  void upiAppSelected(String upiApp) =>
      _track('UPI App Selected', <String, Object>{'upi_app': upiApp});

  void checkoutStarted({
    required String planId,
    required double amount,
    required String currency,
    required String upiApp,
  }) {
    _track('Checkout Started', <String, Object>{
      'plan_id': planId,
      'upi_app': upiApp,
    });
    _client.send('metaInitiateCheckout', <String, Object?>{
      'plan_id': planId,
      'amount': amount,
      'currency': currency,
    });
  }

  /// [amount] is what was authorised today, the trial price. [simulated] is
  /// on the Mixpanel event so test-mode purchases can be filtered out. Meta
  /// is told about a real trial only, as its `StartTrial` event, which
  /// carries revenue that ad delivery is optimised on: a simulated payment is
  /// not revenue. The later real monthly debit is a separate Meta Purchase
  /// event, sent by the backend while the app is closed (see
  /// `supabase/functions/_shared/meta_capi.ts`), so it is never sent from here.
  void subscriptionSucceeded({
    required String planId,
    required double amount,
    required String currency,
    required bool simulated,
  }) {
    _track('Subscription Succeeded', <String, Object>{
      'plan_id': planId,
      'amount': amount,
      'currency': currency,
      'simulated': simulated,
    });
    if (simulated) return;
    _client.send('metaStartTrial', <String, Object?>{
      'plan_id': planId,
      'amount': amount,
      'currency': currency,
    });
  }

  void checkoutCancelled(String planId) =>
      _track('Checkout Cancelled', <String, Object>{'plan_id': planId});

  void checkoutFailed(String planId, String reason) => _track(
    'Checkout Failed',
    <String, Object>{'plan_id': planId, 'reason': reason},
  );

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

  /// [kind] is `naksha` or `kharcha`.
  void houseShared(String kind) =>
      _track('House Plan Shared', <String, Object>{'kind': kind});

  void houseLanguageChanged(String language) => _track(
        'House Language Changed',
        <String, Object>{'language': language},
      );

  // ----

  void _track(
    String event, [
    Map<String, Object> properties = const <String, Object>{},
  ]) => _client.send('track', <String, Object?>{
    'event': event,
    'properties': properties,
  });

  void _metaCompleteRegistration(String method) => _client.send(
    'metaCompleteRegistration',
    <String, Object?>{'method': method},
  );
}

/// Reads the Facebook SDK's per-app-install GUID, Meta's `anon_id`, so the
/// backend can match a later server-side Purchase event (the real monthly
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
