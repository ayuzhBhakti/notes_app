/// Turns the app's analytics events into ones Google Analytics for Firebase
/// accepts. Pure, so the limits are unit-tested (test/firebase_events_test.dart).
///
/// Firebase's rules: an event or parameter name is letters, digits and
/// underscores, starts with a letter, at most 40 characters, and does not start
/// with `firebase_`, `google_` or `ga_`; a string value is at most 100
/// characters; an event carries at most 25 parameters; a value is a string or a
/// number. An event over a limit is dropped or cut by Firebase without a word,
/// so it is made valid here instead.
library;

const int kFirebaseNameMax = 40;
const int kFirebaseValueMax = 100;
const int kFirebaseParamsMax = 25;

/// Names Firebase logs by itself. One of ours with the same name would be
/// mixed into Firebase's own, so it gets a suffix.
const Set<String> kFirebaseReservedEvents = <String>{
  'ad_activeview',
  'ad_click',
  'ad_exposure',
  'ad_impression',
  'ad_query',
  'ad_reward',
  'adunit_exposure',
  'app_background',
  'app_clear_data',
  'app_exception',
  'app_remove',
  'app_store_refund',
  'app_store_subscription_cancel',
  'app_store_subscription_convert',
  'app_store_subscription_renew',
  'app_update',
  'app_upgrade',
  'dynamic_link_app_open',
  'dynamic_link_app_update',
  'dynamic_link_first_open',
  'error',
  'first_open',
  'first_visit',
  'in_app_purchase',
  'notification_dismiss',
  'notification_foreground',
  'notification_open',
  'notification_receive',
  'os_update',
  'screen_view',
  'session_start',
  'session_start_with_rollout',
  'user_engagement',
};

const List<String> _reservedPrefixes = <String>['firebase_', 'google_', 'ga_'];

/// `House Plan Made` → `house_plan_made`. Every run of characters that are not
/// letters or digits becomes one underscore.
String firebaseName(String name) {
  String out = name
      .trim()
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
      .replaceAll(RegExp(r'^_+|_+$'), '');
  if (!RegExp(r'^[a-z]').hasMatch(out)) out = 'x_$out';
  for (final String prefix in _reservedPrefixes) {
    if (out.startsWith(prefix)) out = 'x_$out';
  }
  return _cutName(out);
}

/// [firebaseName] for an event, kept clear of the names Firebase logs itself.
String firebaseEventName(String event) {
  final String name = firebaseName(event);
  return kFirebaseReservedEvents.contains(name) ? _cutName('${name}_x') : name;
}

/// Our properties as Firebase parameters: names made valid, a bool as
/// `"true"`/`"false"`, a string cut to 100 characters, anything else as its
/// text, nulls left out, and at most 25 of them, in the order given.
Map<String, Object> firebaseParams(Map<String, Object?> properties) {
  final Map<String, Object> out = <String, Object>{};
  for (final MapEntry<String, Object?> entry in properties.entries) {
    if (out.length == kFirebaseParamsMax) break;
    final Object? value = entry.value;
    if (value == null) continue;
    out[firebaseName(entry.key)] = switch (value) {
      final num number => number,
      final bool flag => flag ? 'true' : 'false',
      _ => _cutValue(value.toString()),
    };
  }
  return Map<String, Object>.unmodifiable(out);
}

String _cutName(String name) => name.length > kFirebaseNameMax
    ? name.substring(0, kFirebaseNameMax).replaceAll(RegExp(r'_+$'), '')
    : name;

String _cutValue(String value) => value.length > kFirebaseValueMax
    ? value.substring(0, kFirebaseValueMax)
    : value;
