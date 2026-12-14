import 'update_policy.dart';

/// Which of Play's two flows the app last started. Play reports both as "in
/// progress" without saying which, so the app remembers.
enum UpdateFlow { immediate, flexible }

enum PlayAvailability {
  /// No update for this phone (none exists, or a staged rollout has not
  /// reached it).
  none,
  available,

  /// A flow the app started is running or finished downloading.
  inProgress,
}

/// What Play said, with no plugin types so [decide] stays a pure function.
class PlayUpdateState {
  const PlayUpdateState({
    required this.availability,
    required this.availableVersionCode,
    required this.immediateAllowed,
    required this.flexibleAllowed,
    required this.downloaded,
    required this.lastStartedFlow,
  });

  final PlayAvailability availability;
  final int availableVersionCode;
  final bool immediateAllowed;
  final bool flexibleAllowed;

  /// A flexible update has finished downloading and waits to be installed.
  final bool downloaded;
  final UpdateFlow? lastStartedFlow;

  /// The same answer with the flow the app remembers starting, which Play
  /// itself never reports.
  PlayUpdateState withLastStartedFlow(UpdateFlow? flow) => PlayUpdateState(
        availability: availability,
        availableVersionCode: availableVersionCode,
        immediateAllowed: immediateAllowed,
        flexibleAllowed: flexibleAllowed,
        downloaded: downloaded,
        lastStartedFlow: flow,
      );
}

enum UpdateAction {
  none,

  /// Open Play's immediate (blocking) update.
  force,

  /// Install a downloaded update now. Only chosen when an update is forced.
  installNow,

  /// Install a downloaded update at the next app open, or once the app has
  /// been in the background for a while, never while it is in use.
  installWhenIdle,

  /// Offer Play's flexible (background) update.
  offerFlexible,
}

const Duration flexibleOfferInterval = Duration(hours: 24);

/// A forced screen closed faster than this was closed by Play itself, not the
/// user; reopening it would loop.
const Duration forcedReopenThreshold = Duration(seconds: 1);

/// Whether to open a cancelled forced update again.
bool shouldReopenForced(Duration shownFor) => shownFor >= forcedReopenThreshold;

/// The update rules, in order. Fails open: anything unknown means [none].
UpdateAction decide({
  required int installedVersionCode,
  required UpdatePolicy? policy,
  required PlayUpdateState? playState,
  required int nowMs,
  required int? lastFlexibleOfferAtMs,
}) {
  if (playState == null) return UpdateAction.none;

  final bool forced =
      policy != null && installedVersionCode < policy.minVersionCode;

  if (forced && playState.downloaded) return UpdateAction.installNow;

  if (forced && _canDeliverForced(policy.minVersionCode, playState)) {
    return UpdateAction.force;
  }

  if (playState.downloaded) return UpdateAction.installWhenIdle;

  if (policy != null &&
      policy.flexibleEnabled &&
      playState.availability == PlayAvailability.available &&
      playState.flexibleAllowed &&
      _offerDue(nowMs, lastFlexibleOfferAtMs)) {
    return UpdateAction.offerFlexible;
  }

  return UpdateAction.none;
}

/// Never force a version Play cannot give this phone yet.
bool _canDeliverForced(int minVersionCode, PlayUpdateState play) {
  if (play.availableVersionCode < minVersionCode) return false;
  switch (play.availability) {
    case PlayAvailability.available:
      return play.immediateAllowed;
    case PlayAvailability.inProgress:
      return play.lastStartedFlow != UpdateFlow.flexible;
    case PlayAvailability.none:
      return false;
  }
}

/// A clock set back (the last offer is in the future) counts as a day gone.
bool _offerDue(int nowMs, int? lastOfferMs) {
  if (lastOfferMs == null) return true;
  if (nowMs < lastOfferMs) return true;
  return nowMs - lastOfferMs >= flexibleOfferInterval.inMilliseconds;
}
