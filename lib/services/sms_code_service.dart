import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';

/// Fills in the sign-in code from the SMS.
///
/// On Android this is Google's SMS User Consent API
/// (`android/.../smscode/SmsCodeChannel.kt`): when the SMS arrives, Android
/// asks the user in its own sheet whether the app may read that one message,
/// and only after "Allow" is the code handed over. Elsewhere, and whenever
/// anything fails, nothing happens and the user types the code.
abstract class SmsCodeReader {
  /// Waits for the next SMS (up to five minutes) and calls [onCode] with its
  /// six-digit code if the user allows it. A second call replaces the first.
  Future<void> start(void Function(String code) onCode);

  /// Stops waiting. Safe to call when not started.
  Future<void> stop();
}

class PlatformSmsCodeReader implements SmsCodeReader {
  const PlatformSmsCodeReader();

  // Must equal NAME in SmsCodeChannel.kt.
  static const MethodChannel _channel =
      MethodChannel('com.spacewire.evos/sms_code');

  static bool get _supported => !kIsWeb && Platform.isAndroid;

  @override
  Future<void> start(void Function(String code) onCode) async {
    if (!_supported) return;
    _channel.setMethodCallHandler((MethodCall call) async {
      final Object? code = call.arguments;
      if (call.method == 'code' && code is String && isSmsCode(code)) {
        onCode(code);
      }
    });
    try {
      await _channel.invokeMethod<bool>('start');
    } on Exception {
      // No Play services, or an older build without the channel: the user
      // types the code, as before.
    }
  }

  @override
  Future<void> stop() async {
    if (!_supported) return;
    _channel.setMethodCallHandler(null);
    try {
      await _channel.invokeMethod<bool>('stop');
    } on Exception {
      // Nothing was listening.
    }
  }
}

/// Exactly six digits: what the code boxes accept.
bool isSmsCode(String value) => RegExp(r'^\d{6}$').hasMatch(value);
