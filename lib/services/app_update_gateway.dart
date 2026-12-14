import 'dart:async';

import 'package:in_app_update/in_app_update.dart' as play;

import '../models/update_decision.dart';

/// How a Play update screen ended.
enum UpdateOutcome { success, denied, failed }

/// Google Play's in-app update API. The seam tests replace; the controller
/// never sees a plugin type.
abstract class AppUpdateGateway {
  /// False where there is no Play to ask (iOS, web, tests).
  bool get isSupported;

  /// What Play offers this phone. Throws when Play cannot answer: no Play
  /// Store, or a sideloaded or debug install (`ERROR_APP_NOT_OWNED`).
  Future<PlayUpdateState> check();

  /// Play's own blocking screen. Returns once the user leaves it; on success
  /// Play normally restarts the app before this is ever seen.
  Future<UpdateOutcome> performImmediate();

  /// Play's own consent dialog; the download then runs in the background and
  /// ends with an event on [downloads].
  Future<UpdateOutcome> startFlexible();

  /// Installs a downloaded flexible update. Play restarts the app.
  Future<void> completeFlexible();

  /// One event each time a flexible update finishes downloading.
  Stream<void> get downloads;
}

class UnsupportedAppUpdateGateway implements AppUpdateGateway {
  const UnsupportedAppUpdateGateway();

  @override
  bool get isSupported => false;

  @override
  Future<PlayUpdateState> check() => throw UnsupportedError('No Play');

  @override
  Future<UpdateOutcome> performImmediate() => throw UnsupportedError('No Play');

  @override
  Future<UpdateOutcome> startFlexible() => throw UnsupportedError('No Play');

  @override
  Future<void> completeFlexible() => throw UnsupportedError('No Play');

  @override
  Stream<void> get downloads => const Stream<void>.empty();
}

/// The `in_app_update` plugin, which wraps Play's `app-update` library.
class PlayAppUpdateGateway implements AppUpdateGateway {
  const PlayAppUpdateGateway();

  @override
  bool get isSupported => true;

  @override
  Future<PlayUpdateState> check() async {
    final play.AppUpdateInfo info = await play.InAppUpdate.checkForUpdate();
    return PlayUpdateState(
      availability: switch (info.updateAvailability) {
        play.UpdateAvailability.updateAvailable => PlayAvailability.available,
        play.UpdateAvailability.developerTriggeredUpdateInProgress =>
          PlayAvailability.inProgress,
        play.UpdateAvailability.updateNotAvailable ||
        play.UpdateAvailability.unknown =>
          PlayAvailability.none,
      },
      availableVersionCode: info.availableVersionCode ?? 0,
      immediateAllowed: info.immediateUpdateAllowed,
      flexibleAllowed: info.flexibleUpdateAllowed,
      downloaded: info.installStatus == play.InstallStatus.downloaded,
      lastStartedFlow: null,
    );
  }

  @override
  Future<UpdateOutcome> performImmediate() async =>
      _outcome(await play.InAppUpdate.performImmediateUpdate());

  @override
  Future<UpdateOutcome> startFlexible() async =>
      _outcome(await play.InAppUpdate.startFlexibleUpdate());

  @override
  Future<void> completeFlexible() => play.InAppUpdate.completeFlexibleUpdate();

  @override
  Stream<void> get downloads => play.InAppUpdate.installUpdateListener
      .where((play.InstallStatus s) => s == play.InstallStatus.downloaded);

  static UpdateOutcome _outcome(play.AppUpdateResult result) =>
      switch (result) {
        play.AppUpdateResult.success => UpdateOutcome.success,
        play.AppUpdateResult.userDeniedUpdate => UpdateOutcome.denied,
        play.AppUpdateResult.inAppUpdateFailed => UpdateOutcome.failed,
      };
}
