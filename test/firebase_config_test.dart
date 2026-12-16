import 'dart:io';

import 'package:evos/firebase_options.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_test/flutter_test.dart';

/// The Android Firebase settings live twice: in Dart (for Firebase.initializeApp)
/// and as Android resources (read by Analytics when the process starts). If
/// they differ, firebase_core refuses to start, so they must match.
void main() {
  test('res/values/firebase_config.xml matches DefaultFirebaseOptions.android',
      () {
    final String xml = File(
      'android/app/src/main/res/values/firebase_config.xml',
    ).readAsStringSync();
    String value(String name) => RegExp(
          '<string name="$name"[^>]*>([^<]*)</string>',
        ).firstMatch(xml)!.group(1)!;

    const FirebaseOptions options = DefaultFirebaseOptions.android;
    expect(value('google_app_id'), options.appId);
    expect(value('google_api_key'), options.apiKey);
    expect(value('gcm_defaultSenderId'), options.messagingSenderId);
    expect(value('project_id'), options.projectId);
    expect(value('google_storage_bucket'), options.storageBucket);
  });
}
