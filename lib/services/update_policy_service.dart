import 'dart:async';

import 'package:flutter/foundation.dart' show debugPrint, kDebugMode;

import '../models/update_policy.dart';

/// Reads the backend's update policy. Any failure answers null, which means
/// nothing is forced: a backend outage must never lock users out.
class UpdatePolicyService {
  UpdatePolicyService(
    this._fetch, {
    int Function()? nowMs,
    this.timeout = const Duration(seconds: 3),
    this.cacheFor = const Duration(hours: 1),
  }) : _nowMs = nowMs ?? (() => DateTime.now().millisecondsSinceEpoch);

  final Future<Map<String, String>> Function() _fetch;
  final int Function() _nowMs;
  final Duration timeout;
  final Duration cacheFor;

  UpdatePolicy? _cached;
  int _cachedAtMs = 0;

  Future<UpdatePolicy?> load() async {
    final UpdatePolicy? cached = _cached;
    if (cached != null && _nowMs() - _cachedAtMs < cacheFor.inMilliseconds) {
      return cached;
    }
    try {
      final UpdatePolicy policy =
          UpdatePolicy.fromConfig(await _fetch().timeout(timeout));
      _cached = policy;
      _cachedAtMs = _nowMs();
      return policy;
    } catch (error) {
      if (kDebugMode) debugPrint('[update] Policy not read: $error');
      return null;
    }
  }
}
