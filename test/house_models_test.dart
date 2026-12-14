import 'dart:convert';
import 'dart:io';

import 'package:evos/house/house_models.dart';
import 'package:flutter_test/flutter_test.dart';

// The house plan as the app reads it. The fixture is a reply made by the
// server's own code (house_service.ts), so a field renamed there fails here.

Map<String, Object?> fixture() =>
    jsonDecode(File('test/fixtures/house_reply.json').readAsStringSync())
        as Map<String, Object?>;

void main() {
  group('a reply from house-generate', () {
    test('is read whole: the plot, the plan, the cost and what is left today',
        () {
      final HouseResult? result = HouseResult.fromJson(fixture());

      expect(result, isNotNull);
      final HouseSession session = result!.session;
      expect(session.id, '00000000-0000-4000-8000-000000000001');
      expect(session.form.pincode, '560058');
      expect(session.form.widthFt, 20);
      expect(session.form.lengthFt, 30);
      expect(session.form.upperFloors, 1);
      expect(session.form.quality, HouseQuality.standard);
      expect(session.form.scope, HouseScope.full);
      expect(session.createdAt, DateTime.utc(2026, 12, 14, 14, 52));
      expect(session.nakshaStatus, NakshaStatus.ready);
      expect(result.quota.limit, 3);
      expect(result.quota.used, 1);
      expect(result.quota.remaining, 2);
      expect(result.notesApplied, isNull);
    });

    test('the plan keeps every floor, room and door', () {
      final Naksha naksha = HouseResult.fromJson(fixture())!.session.naksha!;

      expect(naksha.widthFt, 20);
      expect(naksha.lengthFt, 30);
      expect(naksha.floors.map((PlanFloor f) => f.level), <int>[0, 1]);
      final PlanFloor ground = naksha.floors.first;
      expect(ground.rooms.first.type, 'parking');
      expect(ground.rooms.first.width, 14);
      expect(ground.rooms.first.depth, 8);
      expect(ground.doors.where((PlanDoor d) => d.entrance), hasLength(1));
      // A room boxed into a corner of another is told apart.
      final PlanFloor upper = naksha.floors.last;
      expect(
        upper.rooms.where((PlanRoom r) => r.inset).map((PlanRoom r) => r.type),
        <String>['toilet', 'toilet'],
      );
      expect(upper.rooms.where((PlanRoom r) => !r.inset), hasLength(4));
    });

    test('the cost keeps its total, range and every head', () {
      final Kharcha kharcha = HouseResult.fromJson(fixture())!.session.kharcha!;

      expect(kharcha.total, 2280000);
      expect(kharcha.low, 2052000);
      expect(kharcha.high, 2508000);
      expect(kharcha.builtUpSqft, 1200);
      expect(kharcha.storeys, 2);
      expect(kharcha.ratePerSqft, 1900);
      expect(kharcha.items, hasLength(10));
      expect(kharcha.items.first.key, 'cement');
      expect(kharcha.items.first.percent, 16);
      expect(
        kharcha.items.fold<int>(0, (int sum, CostItem i) => sum + i.amount),
        kharcha.total,
      );
    });
  });

  group('a session', () {
    Map<String, Object?> session() =>
        fixture()['session']! as Map<String, Object?>;

    test('with no plan and no cost is still a plot', () {
      final HouseSession? read = HouseSession.fromJson(<String, Object?>{
        ...session(),
        'naksha_status': null,
        'naksha': null,
        'kharcha': null,
      });
      expect(read, isNotNull);
      expect(read!.naksha, isNull);
      expect(read.kharcha, isNull);
      expect(read.nakshaStatus, isNull);
    });

    test('whose form cannot be read is not a session', () {
      expect(
        HouseSession.fromJson(<String, Object?>{...session(), 'inputs': 7}),
        isNull,
      );
      expect(
        HouseSession.fromJson(<String, Object?>{...session(), 'id': null}),
        isNull,
      );
      expect(HouseSession.fromJson('nonsense'), isNull);
    });

    test('with a plan the app cannot read shows as having none, not a crash',
        () {
      final HouseSession? read = HouseSession.fromJson(<String, Object?>{
        ...session(),
        'naksha': <String, Object?>{'plot': 'wide', 'floors': 3},
      });
      expect(read, isNotNull);
      expect(read!.naksha, isNull);
    });

    test('still being made after a few minutes was cut off', () {
      final HouseSession making = HouseSession.fromJson(<String, Object?>{
        ...session(),
        'naksha_status': 'PROCESSING',
        'naksha': null,
        'updated_at': '2026-12-14T14:52:00Z',
      })!;
      expect(
        making.nakshaStateAt(DateTime.utc(2026, 12, 14, 14, 53)),
        NakshaStatus.processing,
      );
      expect(
        making.nakshaStateAt(DateTime.utc(2026, 12, 14, 14, 58)),
        NakshaStatus.failed,
      );
    });
  });

  group('the form', () {
    const HouseForm form = HouseForm(
      pincode: '560058',
      widthFt: 20,
      lengthFt: 60,
      upperFloors: 2,
      quality: HouseQuality.premium,
      scope: HouseScope.structure,
      notes: '3 bedrooms',
    );

    test('is sent in the names the server reads', () {
      expect(form.toJson(), <String, Object?>{
        'pincode': '560058',
        'plot_width_ft': 20,
        'plot_length_ft': 60,
        'upper_floors': 2,
        'quality': 'premium',
        'scope': 'structure',
        'notes': '3 bedrooms',
      });
    });

    test('comes back as it was sent', () {
      final HouseForm? back = HouseForm.fromJson(form.toJson());
      expect(back?.toJson(), form.toJson());
    });

    test('names its floors the way builders do', () {
      expect(form.floorsLabel, 'G+2');
      expect(form.copyWith(upperFloors: 0).floorsLabel, 'G');
    });
  });

  group('a refusal', () {
    test('names what was refused, and carries what is left today', () {
      final HouseFailure? limit = HouseFailure.fromReply(<String, Object?>{
        'error': 'daily_limit',
        'quota': <String, Object?>{'limit': 3, 'used': 3, 'remaining': 0},
      });
      expect(limit?.kind, HouseError.dailyLimit);
      expect(limit?.quota?.remaining, 0);

      final HouseFailure? field = HouseFailure.fromReply(
        <String, Object?>{'error': 'invalid_input', 'field': 'pincode'},
      );
      expect(field?.kind, HouseError.invalidInput);
      expect(field?.field, 'pincode');

      HouseError? kindOf(String error) =>
          HouseFailure.fromReply(<String, Object?>{'error': error})?.kind;
      expect(kindOf('changes_unavailable'), HouseError.changesUnavailable);
      expect(kindOf('changes_failed'), HouseError.changesFailed);
      expect(kindOf('changes_not_applied'), HouseError.changesNotApplied);
      expect(
        kindOf('subscription_required'),
        HouseError.subscriptionRequired,
      );
      expect(kindOf('generate_failed'), HouseError.failed);
      expect(kindOf('rates_unavailable'), HouseError.failed);
      expect(kindOf('too_many'), HouseError.dailyLimit);
    });

    test("that is not one of the house function's own is left to the caller",
        () {
      expect(
        HouseFailure.fromReply(<String, Object?>{'error': 'server_error'}),
        isNull,
      );
      expect(HouseFailure.fromReply('Bad gateway'), isNull);
      expect(HouseFailure.fromReply(null), isNull);
    });
  });
}
