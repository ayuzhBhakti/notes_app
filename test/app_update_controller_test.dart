import 'dart:async';

import 'package:evos/models/update_decision.dart';
import 'package:evos/models/update_policy.dart';
import 'package:evos/services/analytics.dart';
import 'package:evos/services/app_update_controller.dart';
import 'package:evos/services/app_update_gateway.dart';
import 'package:evos/services/update_policy_service.dart';
import 'package:evos/services/update_state_store.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/harness.dart' show Recorder;

/// A phone with a controllable Play and a clock the tests move by hand.
class FakeGateway implements AppUpdateGateway {
  FakeGateway(this.clock);

  final FakeClock clock;

  @override
  bool isSupported = true;

  PlayUpdateState info = const PlayUpdateState(
    availability: PlayAvailability.available,
    availableVersionCode: 11,
    immediateAllowed: true,
    flexibleAllowed: true,
    downloaded: false,
    lastStartedFlow: null,
  );
  Object? checkError;
  Duration checkDelay = Duration.zero;

  /// What each immediate update returns, with how long the screen stays up.
  final List<(UpdateOutcome, Duration)> immediateRuns =
      <(UpdateOutcome, Duration)>[];
  UpdateOutcome flexibleOutcome = UpdateOutcome.success;

  int checks = 0;
  int immediateCalls = 0;
  int flexibleCalls = 0;
  int completions = 0;
  final StreamController<void> downloadsController =
      StreamController<void>.broadcast();

  @override
  Stream<void> get downloads => downloadsController.stream;

  @override
  Future<PlayUpdateState> check() async {
    checks++;
    await Future<void>.delayed(checkDelay);
    if (checkError != null) throw checkError!;
    return info;
  }

  @override
  Future<UpdateOutcome> performImmediate() async {
    immediateCalls++;
    final (UpdateOutcome outcome, Duration shownFor) = immediateRuns.isEmpty
        ? (UpdateOutcome.success, const Duration(seconds: 5))
        : immediateRuns.removeAt(0);
    clock.advance(shownFor);
    return outcome;
  }

  @override
  Future<UpdateOutcome> startFlexible() async {
    flexibleCalls++;
    return flexibleOutcome;
  }

  @override
  Future<void> completeFlexible() async => completions++;
}

class FakeClock {
  int nowMs = 1000 * 60 * 60 * 100;
  void advance(Duration by) => nowMs += by.inMilliseconds;
}

const int _installed = 10;

void main() {
  late FakeClock clock;
  late FakeGateway gateway;
  late Recorder recorder;
  late UpdatePolicy? policy;
  late bool foreground;
  int? installed;

  AppUpdateController build() => AppUpdateController(
        gateway: gateway,
        loadPolicy: () async => policy,
        store: UpdateStateStore(),
        installedVersionCode: () async => installed,
        analytics: Analytics(recorder),
        nowMs: () => clock.nowMs,
        isForeground: () => foreground,
        idleInstallDelay: const Duration(milliseconds: 40),
        decisionCap: const Duration(milliseconds: 200),
        playTimeout: const Duration(milliseconds: 100),
      );

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    clock = FakeClock();
    gateway = FakeGateway(clock);
    recorder = Recorder();
    policy = const UpdatePolicy(minVersionCode: 11);
    foreground = true;
    installed = _installed;
  });

  group('forced update', () {
    test('opens Play and reports it', () async {
      final AppUpdateController controller = build();

      await controller.checkOnLaunch();

      expect(gateway.immediateCalls, 1);
      expect(recorder.events, <String>[
        'App Update Prompted',
        'App Update Answered',
      ]);
      expect(recorder.properties('App Update Prompted'), <String, Object?>{
        'mode': 'forced',
        'available_version_code': 11,
      });
      expect(recorder.properties('App Update Answered'), <String, Object?>{
        'mode': 'forced',
        'accepted': true,
      });
    });

    test('reopens when the user backed out after a second or more', () async {
      gateway.immediateRuns.addAll(<(UpdateOutcome, Duration)>[
        (UpdateOutcome.denied, const Duration(seconds: 3)),
        (UpdateOutcome.success, const Duration(seconds: 3)),
      ]);

      await build().checkOnLaunch();

      expect(gateway.immediateCalls, 2);
    });

    test('lets the user in when Play closed itself in under a second',
        () async {
      gateway.immediateRuns.add(
        (UpdateOutcome.denied, const Duration(milliseconds: 300)),
      );

      await build().checkOnLaunch();

      expect(gateway.immediateCalls, 1);
    });

    test('lets the user in when the update failed', () async {
      gateway.immediateRuns.add((UpdateOutcome.failed, Duration.zero));

      await build().checkOnLaunch();

      expect(gateway.immediateCalls, 1);
    });

    test('installs a downloaded update instead of opening Play', () async {
      gateway.info = const PlayUpdateState(
        availability: PlayAvailability.inProgress,
        availableVersionCode: 11,
        immediateAllowed: true,
        flexibleAllowed: true,
        downloaded: true,
        lastStartedFlow: null,
      );

      await build().checkOnLaunch();

      expect(gateway.completions, 1);
      expect(gateway.immediateCalls, 0);
    });

    test('remembers that the immediate flow was the last one started',
        () async {
      await build().checkOnLaunch();

      expect(await UpdateStateStore().lastFlow(), UpdateFlow.immediate);
    });
  });

  group('fail open', () {
    test('no update flow when Play throws', () async {
      gateway.checkError = PlatformException(code: 'TASK_FAILURE');

      await build().checkOnLaunch();

      expect(gateway.immediateCalls, 0);
      expect(recorder.events, isEmpty);
    });

    test('no update flow when Play is too slow, and the launch is not held',
        () async {
      gateway.checkDelay = const Duration(seconds: 2);

      final Stopwatch watch = Stopwatch()..start();
      await build().checkOnLaunch();

      expect(watch.elapsed, lessThan(const Duration(seconds: 1)));
      expect(gateway.immediateCalls, 0);
    });

    test('no update flow without a policy', () async {
      policy = null;

      await build().checkOnLaunch();

      expect(gateway.immediateCalls, 0);
    });

    test('no update flow when the installed version is unknown', () async {
      installed = null;

      await build().checkOnLaunch();

      expect(gateway.immediateCalls, 0);
    });

    test('does nothing at all where Play is not available', () async {
      gateway.isSupported = false;

      await build().checkOnLaunch();

      expect(gateway.checks, 0);
    });

    test('does not start a flow while the app is not in the foreground',
        () async {
      foreground = false;

      await build().checkOnResume();

      expect(gateway.immediateCalls, 0);
    });
  });

  group('one check at a time', () {
    test('a check that arrives while one runs is skipped', () async {
      gateway.checkDelay = const Duration(milliseconds: 50);
      final AppUpdateController controller = build();

      await Future.wait(<Future<void>>[
        controller.checkOnResume(),
        controller.checkOnResume(),
      ]);

      expect(gateway.checks, 1);
    });
  });

  group('optional update', () {
    setUp(() => policy = const UpdatePolicy(flexibleEnabled: true));

    test('is offered once and reported', () async {
      final AppUpdateController controller = build();

      await controller.checkOnResume();
      await controller.checkOnResume();

      expect(gateway.flexibleCalls, 1);
      expect(recorder.properties('App Update Prompted')['mode'], 'optional');
      expect(recorder.properties('App Update Answered'), <String, Object?>{
        'mode': 'optional',
        'accepted': true,
      });
    });

    test('is offered again a day later', () async {
      final AppUpdateController controller = build();

      await controller.checkOnResume();
      clock.advance(const Duration(hours: 24));
      await controller.checkOnResume();

      expect(gateway.flexibleCalls, 2);
    });

    test('a refusal is reported as not accepted', () async {
      gateway.flexibleOutcome = UpdateOutcome.denied;

      await build().checkOnResume();

      expect(recorder.properties('App Update Answered')['accepted'], false);
    });

    test('reports the download', () async {
      final AppUpdateController controller = build();
      await controller.checkOnResume();

      gateway.downloadsController.add(null);
      await Future<void>.delayed(Duration.zero);

      expect(recorder.events, contains('App Update Downloaded'));
    });
  });

  group('launch', () {
    test('does not offer the optional update, which waits for a resume',
        () async {
      policy = const UpdatePolicy(flexibleEnabled: true);

      await build().checkOnLaunch();

      expect(gateway.flexibleCalls, 0);
    });

    test('a slow policy does not hide a downloaded update', () async {
      gateway.info = const PlayUpdateState(
        availability: PlayAvailability.inProgress,
        availableVersionCode: 11,
        immediateAllowed: true,
        flexibleAllowed: true,
        downloaded: true,
        lastStartedFlow: UpdateFlow.flexible,
      );
      final AppUpdateController controller = AppUpdateController(
        gateway: gateway,
        loadPolicy: () =>
            Future<UpdatePolicy?>.delayed(const Duration(seconds: 2)),
        store: UpdateStateStore(),
        installedVersionCode: () async => installed,
        analytics: Analytics(recorder),
        nowMs: () => clock.nowMs,
        decisionCap: const Duration(milliseconds: 100),
        playTimeout: const Duration(milliseconds: 100),
      );

      await controller.checkOnLaunch();

      expect(gateway.completions, 1);
    });
  });

  group('a downloaded optional update', () {
    setUp(() {
      policy = const UpdatePolicy();
      gateway.info = const PlayUpdateState(
        availability: PlayAvailability.inProgress,
        availableVersionCode: 11,
        immediateAllowed: true,
        flexibleAllowed: true,
        downloaded: true,
        lastStartedFlow: UpdateFlow.flexible,
      );
    });

    test('installs at the next app open', () async {
      await build().checkOnLaunch();

      expect(gateway.completions, 1);
    });

    test('is not installed while the app is in use', () async {
      final AppUpdateController controller = build();

      await controller.checkOnResume();
      await Future<void>.delayed(const Duration(milliseconds: 100));

      expect(gateway.completions, 0);
    });

    test('installs once the app has been in the background long enough',
        () async {
      final AppUpdateController controller = build();
      await controller.checkOnResume();

      controller.appBackgrounded();
      await Future<void>.delayed(const Duration(milliseconds: 120));

      expect(gateway.completions, 1);
    });

    test('coming back cancels the install', () async {
      final AppUpdateController controller = build();
      await controller.checkOnResume();

      controller.appBackgrounded();
      controller.appForegrounded();
      await Future<void>.delayed(const Duration(milliseconds: 120));

      expect(gateway.completions, 0);
    });
  });

  group('UpdatePolicyService', () {
    test('caches the answer for an hour', () async {
      int loads = 0;
      final UpdatePolicyService service = UpdatePolicyService(
        () async {
          loads++;
          return <String, String>{'update_min_version_code': '5'};
        },
        nowMs: () => clock.nowMs,
      );

      final UpdatePolicy? first = await service.load();
      await service.load();
      clock.advance(const Duration(hours: 1));
      await service.load();

      expect(first?.minVersionCode, 5);
      expect(loads, 2);
    });

    test('returns null on failure and does not cache it', () async {
      int loads = 0;
      final UpdatePolicyService service = UpdatePolicyService(
        () async {
          loads++;
          throw StateError('offline');
        },
        nowMs: () => clock.nowMs,
      );

      expect(await service.load(), isNull);
      expect(await service.load(), isNull);
      expect(loads, 2);
    });

    test('returns null when the backend is too slow', () async {
      final UpdatePolicyService service = UpdatePolicyService(
        () => Future<Map<String, String>>.delayed(
          const Duration(seconds: 2),
          () => <String, String>{},
        ),
        nowMs: () => clock.nowMs,
        timeout: const Duration(milliseconds: 50),
      );

      expect(await service.load(), isNull);
    });
  });
}
