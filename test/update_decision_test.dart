import 'package:evos/models/update_decision.dart';
import 'package:evos/models/update_policy.dart';
import 'package:flutter_test/flutter_test.dart';

const int _installed = 10;
const int _now = 1000 * 60 * 60 * 100;
const Duration _day = Duration(hours: 24);

const UpdatePolicy _forced =
    UpdatePolicy(minVersionCode: 11, flexibleEnabled: false);
const UpdatePolicy _flexibleOn =
    UpdatePolicy(minVersionCode: 0, flexibleEnabled: true);

PlayUpdateState _play({
  PlayAvailability availability = PlayAvailability.available,
  int availableVersionCode = 11,
  bool immediateAllowed = true,
  bool flexibleAllowed = true,
  bool downloaded = false,
  UpdateFlow? lastStartedFlow,
}) =>
    PlayUpdateState(
      availability: availability,
      availableVersionCode: availableVersionCode,
      immediateAllowed: immediateAllowed,
      flexibleAllowed: flexibleAllowed,
      downloaded: downloaded,
      lastStartedFlow: lastStartedFlow,
    );

UpdateAction _decide({
  int installed = _installed,
  UpdatePolicy? policy = _forced,
  PlayUpdateState? play,
  int now = _now,
  int? lastOffer,
}) =>
    decide(
      installedVersionCode: installed,
      policy: policy,
      playState: play ?? _play(),
      nowMs: now,
      lastFlexibleOfferAtMs: lastOffer,
    );

void main() {
  group('forcing', () {
    test('forces when the installed version is below the minimum', () {
      expect(_decide(), UpdateAction.force);
    });

    test('does not force at the minimum', () {
      expect(_decide(installed: 11), UpdateAction.none);
    });

    test('does not force above the minimum', () {
      expect(_decide(installed: 12), UpdateAction.none);
    });

    test('resumes an interrupted forced update', () {
      final PlayUpdateState play = _play(
        availability: PlayAvailability.inProgress,
        lastStartedFlow: UpdateFlow.immediate,
      );
      expect(_decide(play: play), UpdateAction.force);
    });

    test('resumes when Play is in progress and the last flow is unknown', () {
      final PlayUpdateState play =
          _play(availability: PlayAvailability.inProgress);
      expect(_decide(play: play), UpdateAction.force);
    });

    test('does not resume an interrupted update once at the minimum', () {
      final PlayUpdateState play = _play(
        availability: PlayAvailability.inProgress,
        lastStartedFlow: UpdateFlow.immediate,
      );
      expect(_decide(installed: 11, play: play), UpdateAction.none);
    });
  });

  group('forced and optional together', () {
    test('leaves a running flexible download to finish', () {
      final PlayUpdateState play = _play(
        availability: PlayAvailability.inProgress,
        lastStartedFlow: UpdateFlow.flexible,
      );
      expect(_decide(play: play), UpdateAction.none);
    });

    test('installs the flexible download once it is downloaded', () {
      final PlayUpdateState play = _play(
        availability: PlayAvailability.inProgress,
        lastStartedFlow: UpdateFlow.flexible,
        downloaded: true,
      );
      expect(_decide(policy: null, play: play), UpdateAction.installWhenIdle);
    });

    test('installs a downloaded update right away when forced', () {
      final PlayUpdateState play = _play(
        availability: PlayAvailability.inProgress,
        lastStartedFlow: UpdateFlow.flexible,
        downloaded: true,
      );
      expect(_decide(play: play), UpdateAction.installNow);
    });
  });

  group('when Play cannot deliver a forced update', () {
    test('does not force during a staged rollout', () {
      final PlayUpdateState play =
          _play(availability: PlayAvailability.none);
      expect(_decide(play: play), UpdateAction.none);
    });

    test('does not force when Play has a version below the minimum', () {
      expect(_decide(play: _play(availableVersionCode: 10)), UpdateAction.none);
    });

    test('does not force when immediate is not allowed', () {
      expect(_decide(play: _play(immediateAllowed: false)), UpdateAction.none);
    });

    test('falls back to the optional offer when switched on', () {
      const UpdatePolicy both =
          UpdatePolicy(minVersionCode: 11, flexibleEnabled: true);
      expect(
        _decide(policy: both, play: _play(immediateAllowed: false)),
        UpdateAction.offerFlexible,
      );
    });
  });

  group('fail open', () {
    test('a null policy lets the user in', () {
      expect(_decide(policy: null), UpdateAction.none);
    });

    test('null Play info lets the user in', () {
      expect(
        decide(
          installedVersionCode: _installed,
          policy: _forced,
          playState: null,
          nowMs: _now,
          lastFlexibleOfferAtMs: null,
        ),
        UpdateAction.none,
      );
    });
  });

  group('optional update', () {
    test('is offered when the switch is on', () {
      expect(_decide(policy: _flexibleOn), UpdateAction.offerFlexible);
    });

    test('is not offered when the switch is off', () {
      const UpdatePolicy off = UpdatePolicy();
      expect(_decide(policy: off), UpdateAction.none);
    });

    test('is not offered when Play does not allow it', () {
      expect(
        _decide(policy: _flexibleOn, play: _play(flexibleAllowed: false)),
        UpdateAction.none,
      );
    });

    test('is not offered when there is no update', () {
      expect(
        _decide(
          policy: _flexibleOn,
          play: _play(availability: PlayAvailability.none),
        ),
        UpdateAction.none,
      );
    });

    test('is offered at most once per 24 hours', () {
      final int recent = _now - const Duration(hours: 23).inMilliseconds;
      expect(
        _decide(policy: _flexibleOn, lastOffer: recent),
        UpdateAction.none,
      );
    });

    test('is offered again after 24 hours', () {
      final int old = _now - _day.inMilliseconds;
      expect(
        _decide(policy: _flexibleOn, lastOffer: old),
        UpdateAction.offerFlexible,
      );
    });

    test('a clock set back does not hide it', () {
      final int future = _now + const Duration(hours: 5).inMilliseconds;
      expect(
        _decide(policy: _flexibleOn, lastOffer: future),
        UpdateAction.offerFlexible,
      );
    });

    test('a downloaded update installs at the next open, switch off', () {
      final PlayUpdateState play = _play(
        availability: PlayAvailability.inProgress,
        lastStartedFlow: UpdateFlow.flexible,
        downloaded: true,
      );
      expect(
        _decide(policy: const UpdatePolicy(), play: play),
        UpdateAction.installWhenIdle,
      );
    });
  });

  group('reopening a cancelled forced update', () {
    test('reopens when the screen was shown for a second or more', () {
      expect(shouldReopenForced(const Duration(seconds: 1)), isTrue);
      expect(shouldReopenForced(const Duration(seconds: 8)), isTrue);
    });

    test('does not reopen when it closed in under a second', () {
      expect(shouldReopenForced(const Duration(milliseconds: 999)), isFalse);
    });
  });
}
