import 'dart:async';

import 'package:flutter/foundation.dart' show debugPrint, kDebugMode;

import '../models/update_decision.dart';
import '../models/update_policy.dart';
import 'analytics.dart';
import 'app_update_gateway.dart';
import 'update_state_store.dart';

/// Runs Google Play's in-app updates, as the backend's policy decides. Only
/// Play's own screens are ever shown. Every failure lets the user in.
///
/// Used from two places by `UpdateLifecycle`: once when the app opens
/// ([checkOnLaunch], which may hold the app behind a forced update) and on
/// every return to the foreground ([checkOnResume]).
///
/// While Play installs an update, the app process is stopped for a few
/// seconds, so nothing time-critical may wait on this class.
class AppUpdateController {
  AppUpdateController({
    required this.gateway,
    required this.loadPolicy,
    required this.store,
    required this.installedVersionCode,
    required this.analytics,
    int Function()? nowMs,
    bool Function()? isForeground,
    this.idleInstallDelay = const Duration(seconds: 30),
    this.decisionCap = const Duration(milliseconds: 2500),
    this.playTimeout = const Duration(seconds: 3),
  })  : _nowMs = nowMs ?? (() => DateTime.now().millisecondsSinceEpoch),
        _isForeground = isForeground ?? (() => true);

  final AppUpdateGateway gateway;
  final Future<UpdatePolicy?> Function() loadPolicy;
  final UpdateStateStore store;
  final Future<int?> Function() installedVersionCode;
  final Analytics analytics;
  final int Function() _nowMs;
  final bool Function() _isForeground;

  /// How long the whole app stays in the background before a downloaded
  /// optional update is installed.
  final Duration idleInstallDelay;

  /// The most the launch waits for the policy and Play before routing on.
  final Duration decisionCap;

  /// The most a Play answer is waited for.
  final Duration playTimeout;

  bool get isSupported => gateway.isSupported;

  bool _busy = false;
  bool _disposed = false;
  bool _downloaded = false;
  Timer? _idleTimer;
  StreamSubscription<void>? _downloads;

  /// Run on every app open. Resolves when the app may route on: at once if
  /// nothing is needed, after Play's screen if an update was forced.
  Future<void> checkOnLaunch() => _check(atLaunch: true);

  /// Run each time the app returns to the foreground.
  Future<void> checkOnResume() => _check(atLaunch: false);

  /// The whole app went to the background: start the clock on installing a
  /// downloaded optional update.
  void appBackgrounded() {
    if (_downloaded) _idleTimer ??= Timer(idleInstallDelay, _installDownloaded);
  }

  void appForegrounded() {
    _idleTimer?.cancel();
    _idleTimer = null;
  }

  void dispose() {
    _disposed = true;
    _idleTimer?.cancel();
    unawaited(_downloads?.cancel());
  }

  Future<void> _check({required bool atLaunch}) async {
    if (!gateway.isSupported || _busy) return;
    _busy = true;
    try {
      _listenForDownloads();
      final _Answers? answers = await _gather(
        atLaunch ? decisionCap : playTimeout,
      );
      // Below "started" by the time the answers arrive: the next resume asks
      // again.
      if (answers == null || !_isForeground()) return;
      await _act(answers, atLaunch: atLaunch);
    } catch (error) {
      _log('Check failed: $error');
    } finally {
      _busy = false;
    }
  }

  /// The policy and Play's answer, fetched at the same time, each given at
  /// most [cap]. A policy that is too slow counts as no policy, so a slow
  /// backend cannot hide what Play alone says (a downloaded update).
  Future<_Answers?> _gather(Duration cap) async {
    final Future<UpdatePolicy?> policy = _orNull(loadPolicy().timeout(cap));
    final Future<PlayUpdateState?> play = _orNull(
      gateway.check().timeout(cap < playTimeout ? cap : playTimeout),
    );
    final Future<int?> installed = _orNull(installedVersionCode());
    final PlayUpdateState? state = await play;
    final int? installedCode = await installed;
    if (state == null || installedCode == null) return null;
    return _Answers(
      installedCode,
      await policy,
      state.withLastStartedFlow(await store.lastFlow()),
      await store.lastOfferMs(),
    );
  }

  Future<void> _act(_Answers answers, {required bool atLaunch}) async {
    final UpdateAction action = decide(
      installedVersionCode: answers.installed,
      policy: answers.policy,
      playState: answers.play,
      nowMs: _nowMs(),
      lastFlexibleOfferAtMs: answers.lastOfferMs,
    );
    final int version = answers.play.availableVersionCode;
    switch (action) {
      case UpdateAction.none:
        return;
      case UpdateAction.force:
        await _runForced(version);
      case UpdateAction.installNow:
        await _installDownloaded();
      case UpdateAction.installWhenIdle:
        if (atLaunch) {
          await _installDownloaded();
        } else {
          _downloaded = true;
        }
      case UpdateAction.offerFlexible:
        // The launch holds the app blank, and only forced updates and
        // installs may do that. The offer waits for the first resume.
        if (!atLaunch) await _offerFlexible(version);
    }
  }

  /// Opens Play's blocking screen again if the user backs out of it, unless it
  /// closed so fast that Play closed it itself.
  Future<void> _runForced(int version) async {
    analytics.appUpdatePrompted('forced', version);
    while (true) {
      if (_disposed) return;
      await store.saveLastFlow(UpdateFlow.immediate);
      final int startedAtMs = _nowMs();
      final UpdateOutcome outcome = await _run(gateway.performImmediate);
      final Duration shownFor = Duration(milliseconds: _nowMs() - startedAtMs);
      analytics.appUpdateAnswered('forced', outcome == UpdateOutcome.success);
      if (outcome == UpdateOutcome.denied && shouldReopenForced(shownFor)) {
        continue;
      }
      // Success without a restart, a failure or a fast close: let the user in.
      return;
    }
  }

  Future<void> _offerFlexible(int version) async {
    // Recorded before the dialog, so a crash or a quick return cannot offer
    // it again within the day.
    await store.saveLastOfferMs(_nowMs());
    await store.saveLastFlow(UpdateFlow.flexible);
    analytics.appUpdatePrompted('optional', version);
    final UpdateOutcome outcome = await _run(gateway.startFlexible);
    analytics.appUpdateAnswered('optional', outcome == UpdateOutcome.success);
  }

  Future<void> _installDownloaded() async {
    _idleTimer?.cancel();
    _idleTimer = null;
    try {
      await gateway.completeFlexible();
    } catch (error) {
      _log('Install failed: $error');
    }
  }

  void _listenForDownloads() {
    _downloads ??= gateway.downloads.listen(
      (void _) {
        _downloaded = true;
        analytics.appUpdateDownloaded();
        if (!_isForeground()) appBackgrounded();
      },
      onError: (Object error) => _log('Download events failed: $error'),
    );
  }

  Future<UpdateOutcome> _run(Future<UpdateOutcome> Function() flow) async {
    try {
      return await flow();
    } catch (error) {
      _log('Flow failed: $error');
      return UpdateOutcome.failed;
    }
  }

  /// A failure is "no answer", never an error for the user.
  Future<T?> _orNull<T>(Future<T?> future) async {
    try {
      return await future;
    } catch (error) {
      _log('No answer: $error');
      return null;
    }
  }

  void _log(String message) {
    if (kDebugMode) debugPrint('[update] $message');
  }
}

class _Answers {
  const _Answers(this.installed, this.policy, this.play, this.lastOfferMs);

  final int installed;
  final UpdatePolicy? policy;
  final PlayUpdateState play;
  final int? lastOfferMs;
}
