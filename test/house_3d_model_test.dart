import 'dart:convert';
import 'dart:io';

import 'package:evos/house/house_3d_model.dart';
import 'package:evos/house/house_models.dart';
import 'package:evos/house/house_sample.dart';
import 'package:flutter_test/flutter_test.dart';

// The 3D model is made on the phone from the plan the server drew, so it has
// to hold the same promises the plan does: every room is there, the walls
// stay on the plot, doors are open, floors stack.

const double _tol = 0.001;

Naksha _fixturePlan() {
  final Map<String, Object?> reply =
      jsonDecode(File('test/fixtures/house_reply.json').readAsStringSync())
          as Map<String, Object?>;
  return HouseResult.fromJson(reply)!.session.naksha!;
}

/// Two rooms side by side on a 20 × 20 plot, one door between them and the
/// entrance on the road.
Naksha _twoRooms({String left = 'bedroom', String right = 'kitchen'}) =>
    Naksha(
      widthFt: 20,
      lengthFt: 20,
      floors: <PlanFloor>[
        PlanFloor(
          level: 0,
          rooms: <PlanRoom>[
            PlanRoom(type: left, x: 0, y: 0, width: 10, depth: 20),
            PlanRoom(type: right, x: 10, y: 0, width: 10, depth: 20),
          ],
          doors: const <PlanDoor>[
            PlanDoor(x: 5, y: 0, vertical: false, entrance: true),
            PlanDoor(x: 10, y: 10, vertical: true, entrance: false),
          ],
        ),
      ],
    );

/// A G+2 house on a 30 × 40 plot, laid out like the packer lays one out:
/// a front strip, a middle band and a back band, with an attached toilet.
Naksha _g2() {
  PlanFloor floor(int level) => PlanFloor(
        level: level,
        rooms: <PlanRoom>[
          PlanRoom(
            type: level == 0 ? 'parking' : 'balcony',
            x: 0,
            y: 0,
            width: 22,
            depth: 9,
          ),
          const PlanRoom(type: 'stairs', x: 22, y: 0, width: 8, depth: 12),
          const PlanRoom(type: 'living', x: 0, y: 9, width: 14, depth: 15),
          const PlanRoom(type: 'dining', x: 14, y: 9, width: 8, depth: 15),
          const PlanRoom(type: 'toilet', x: 22, y: 12, width: 8, depth: 12),
          const PlanRoom(type: 'kitchen', x: 0, y: 24, width: 10, depth: 16),
          const PlanRoom(
            type: 'master_bedroom',
            x: 10,
            y: 24,
            width: 20,
            depth: 16,
          ),
          const PlanRoom(
            type: 'toilet',
            x: 24,
            y: 33,
            width: 6,
            depth: 7,
            inset: true,
          ),
        ],
        doors: <PlanDoor>[
          if (level == 0)
            const PlanDoor(x: 11, y: 0, vertical: false, entrance: true),
          const PlanDoor(x: 22, y: 4, vertical: true, entrance: false),
          const PlanDoor(x: 7, y: 9, vertical: false, entrance: false),
          const PlanDoor(x: 14, y: 16, vertical: true, entrance: false),
          const PlanDoor(x: 22, y: 18, vertical: true, entrance: false),
          const PlanDoor(x: 5, y: 24, vertical: false, entrance: false),
          const PlanDoor(x: 18, y: 24, vertical: false, entrance: false),
          const PlanDoor(x: 26, y: 33, vertical: false, entrance: false),
        ],
      );
  return Naksha(
    widthFt: 30,
    lengthFt: 40,
    floors: <PlanFloor>[floor(0), floor(1), floor(2)],
  );
}

Iterable<HouseBox> _of(House3dModel model, HouseBoxKind kind, [int? level]) =>
    model.boxes.where(
      (HouseBox b) => b.kind == kind && (level == null || b.level == level),
    );

bool _overlapsVolume(
  HouseBox box, {
  required double x0,
  required double x1,
  required double y0,
  required double y1,
  required double z0,
  required double z1,
}) =>
    box.x0 < x1 - _tol &&
    x0 < box.x1 - _tol &&
    box.y0 < y1 - _tol &&
    y0 < box.y1 - _tol &&
    box.z0 < z1 - _tol &&
    z0 < box.z1 - _tol;

void main() {
  final List<(String, Naksha)> plans = <(String, Naksha)>[
    ('the server fixture', _fixturePlan()),
    ('a G+2 30 × 40 house', _g2()),
    ('two rooms', _twoRooms()),
  ];

  for (final (String name, Naksha naksha) in plans) {
    group('$name:', () {
      final House3dModel model = House3dModel.fromNaksha(naksha);

      test("every room's floor is there, where the plan has it", () {
        for (final PlanFloor floor in naksha.floors) {
          for (final PlanRoom room in floor.rooms) {
            final Iterable<HouseBox> found = _of(
              model,
              HouseBoxKind.floor,
              floor.level,
            ).where(
              (HouseBox b) =>
                  b.roomType == room.type &&
                  b.x0 >= room.x - _tol &&
                  b.x1 <= room.x + room.width + _tol &&
                  b.y0 >= room.y - _tol &&
                  b.y1 <= room.y + room.depth + _tol &&
                  // It covers the room's middle.
                  b.x0 < room.x + room.width / 2 &&
                  b.x1 > room.x + room.width / 2 &&
                  b.y0 < room.y + room.depth / 2 &&
                  b.y1 > room.y + room.depth / 2,
            );
            expect(found, isNotEmpty, reason: '${room.type} on ${floor.level}');
          }
        }
      });

      test('no box is empty and no two boxes overlap', () {
        for (final HouseBox b in model.boxes) {
          expect(b.x1 - b.x0, greaterThan(0), reason: '$b');
          expect(b.y1 - b.y0, greaterThan(0), reason: '$b');
          expect(b.z1 - b.z0, greaterThan(0), reason: '$b');
        }
        // Drawing back to front is only right for boxes that do not overlap.
        final List<HouseBox> all = model.boxes;
        for (int i = 0; i < all.length; i++) {
          for (int j = i + 1; j < all.length; j++) {
            expect(
              all[i].overlaps(all[j]),
              isFalse,
              reason: '${all[i]} and ${all[j]}',
            );
          }
        }
      });

      test('walls, parapets and the roof lie within the plot', () {
        for (final HouseBox b in model.boxes.where(
          (HouseBox b) => b.kind != HouseBoxKind.step,
        )) {
          expect(b.x0, greaterThanOrEqualTo(-_tol), reason: '$b');
          expect(b.y0, greaterThanOrEqualTo(-_tol), reason: '$b');
          expect(b.x1, lessThanOrEqualTo(naksha.widthFt + _tol), reason: '$b');
          expect(b.y1, lessThanOrEqualTo(naksha.lengthFt + _tol), reason: '$b');
        }
      });

      test('no wall crosses a door gap', () {
        for (final PlanFloor floor in naksha.floors) {
          final double top = House3dModel.floorTop(floor.level);
          for (final PlanDoor door in floor.doors) {
            const double half = kDoorWidthFt / 2;
            // A sliver through the wall's thickness, the gap's width, the
            // door's height.
            final double x0 = door.vertical ? door.x - 0.3 : door.x - half;
            final double x1 = door.vertical ? door.x + 0.3 : door.x + half;
            final double y0 = door.vertical ? door.y - half : door.y - 0.3;
            final double y1 = door.vertical ? door.y + half : door.y + 0.3;
            for (final HouseBox wall in _of(
              model,
              HouseBoxKind.wall,
              floor.level,
            )) {
              expect(
                _overlapsVolume(
                  wall,
                  x0: x0,
                  x1: x1,
                  y0: y0,
                  y1: y1,
                  z0: top,
                  z1: top + kDoorHeightFt,
                ),
                isFalse,
                reason: 'door at ${door.x}, ${door.y} on ${floor.level}: $wall',
              );
            }
            // ...and a full-height wall has a lintel above it (a balcony's
            // or porch's low wall has nothing above a gate).
            final bool lowWall = _of(model, HouseBoxKind.wall, floor.level)
                .where(
                  (HouseBox wall) => _overlapsVolume(
                    wall,
                    x0: x0 - 1,
                    x1: x1 + 1,
                    y0: y0 - 1,
                    y1: y1 + 1,
                    z0: top,
                    z1: House3dModel.floorBase(floor.level + 1),
                  ),
                )
                .every((HouseBox wall) => wall.z1 <= top + kLowWallFt + _tol);
            if (lowWall) continue;
            expect(
              _of(model, HouseBoxKind.wall, floor.level).any(
                (HouseBox wall) => _overlapsVolume(
                  wall,
                  x0: x0,
                  x1: x1,
                  y0: y0,
                  y1: y1,
                  z0: top + kDoorHeightFt,
                  z1: House3dModel.floorBase(floor.level + 1),
                ),
              ),
              isTrue,
              reason: 'lintel over ${door.x}, ${door.y}',
            );
          }
        }
      });

      test('each floor sits one storey above the one below', () {
        for (final PlanFloor floor in naksha.floors) {
          final Iterable<HouseBox> floors =
              _of(model, HouseBoxKind.floor, floor.level)
                  .where((HouseBox b) => b.z0 == House3dModel.floorBase(floor.level));
          expect(floors, isNotEmpty);
          for (final HouseBox b in floors) {
            expect(b.z0, floor.level * kStoreyFt);
          }
          for (final HouseBox wall in _of(
            model,
            HouseBoxKind.wall,
            floor.level,
          )) {
            expect(wall.z0, greaterThanOrEqualTo(House3dModel.floorTop(floor.level) - _tol));
            expect(wall.z1, lessThanOrEqualTo((floor.level + 1) * kStoreyFt + _tol));
          }
        }
        expect(House3dModel.floorBase(1) - House3dModel.floorBase(0), 10);
        expect(House3dModel.floorBase(2) - House3dModel.floorBase(1), 10);
      });

      test('windows are only in outside walls', () {
        final Iterable<HouseOpening> windows = model.openings
            .where((HouseOpening o) => o.kind == HouseOpeningKind.window);
        for (final HouseOpening w in windows) {
          final double limit = w.vertical ? naksha.widthFt : naksha.lengthFt;
          expect(
            w.line.abs() < _tol || (w.line - limit).abs() < _tol,
            isTrue,
            reason: '$w',
          );
          expect(w.to - w.from, closeTo(kWindowWidthFt, _tol));
        }
        for (final HouseBox glass in _of(model, HouseBoxKind.glass)) {
          final bool onEdge = glass.x0 < kWallFt ||
              glass.x1 > naksha.widthFt - kWallFt ||
              glass.y0 < kWallFt ||
              glass.y1 > naksha.lengthFt - kWallFt;
          expect(onEdge, isTrue, reason: '$glass');
        }
      });

      test('a roof with a parapet tops the highest floor', () {
        final int top = naksha.floors
            .map((PlanFloor f) => f.level)
            .reduce((int a, int b) => a > b ? a : b);
        // One roof piece over each room of the top floor (not over its
        // balconies or open ground), since plans leave open space
        // (2026-12-17).
        final List<HouseBox> roofs = _of(model, HouseBoxKind.roof).toList();
        final PlanFloor highest =
            naksha.floors.firstWhere((PlanFloor f) => f.level == top);
        expect(
          roofs,
          hasLength(highest.rooms
              .where((PlanRoom r) => !r.inset && !kOpenGround.contains(r.type) && r.type != 'balcony')
              .length),
        );
        for (final HouseBox roof in roofs) {
          expect(roof.z0, (top + 1) * kStoreyFt);
        }
        final List<HouseBox> parapet =
            _of(model, HouseBoxKind.parapet).toList();
        expect(parapet.length, greaterThanOrEqualTo(4));
        for (final HouseBox p in parapet) {
          expect(p.z0, roofs.first.z1);
          expect(p.z1 - p.z0, kParapetFt);
        }
      });
    });
  }

  // A test-mode build shows the sample plans: the 3D tab must hold for them.
  test('every sample plan makes a model whose boxes do not overlap', () {
    for (final (int w, int l, int up) in <(int, int, int)>[
      (20, 30, 0),
      (30, 40, 2),
      (25, 50, 3),
      (13, 27, 1),
      (60, 40, 1),
    ]) {
      final Naksha naksha = HouseSampleBook()
          .makeNaksha(
            form: HouseForm(
              pincode: '560058',
              widthFt: w,
              lengthFt: l,
              upperFloors: up,
              quality: HouseQuality.standard,
              scope: HouseScope.full,
            ),
          )
          .session
          .naksha!;
      final House3dModel model = House3dModel.fromNaksha(naksha);
      final List<HouseBox> all = model.boxes;
      for (int i = 0; i < all.length; i++) {
        for (int j = i + 1; j < all.length; j++) {
          expect(all[i].overlaps(all[j]), isFalse,
              reason: '$w × $l G+$up: ${all[i]} and ${all[j]}');
        }
      }
      expect(model.levels, hasLength(up + 1));
      expect(model.faceCount, lessThanOrEqualTo(800), reason: '$w × $l G+$up');
    }
  });

  group('walls', () {
    test('a wall two rooms share is drawn once', () {
      final House3dModel model = House3dModel.fromNaksha(_twoRooms());

      // The wall at x = 10, both rooms' edge, door and all.
      final List<HouseBox> shared = _of(model, HouseBoxKind.wall)
          .where(
            (HouseBox b) => b.x0 < 10 && b.x1 > 10 && b.x1 - b.x0 < 1,
          )
          .toList();
      expect(shared, isNotEmpty);
      // Pieces of one wall: none of them lie over another, and together
      // they run the room's depth once, less the door.
      double fullHeightRun = 0;
      for (final HouseBox b in shared) {
        expect(b.x0, closeTo(10 - kWallFt / 2, _tol));
        expect(b.x1, closeTo(10 + kWallFt / 2, _tol));
        if (b.z0 <= House3dModel.floorTop(0) + _tol) {
          fullHeightRun += b.y1 - b.y0;
        }
      }
      expect(fullHeightRun, closeTo(20 - 2 * kWallFt - kDoorWidthFt, _tol));
    });

    test('the walls of the plot are drawn inside it, the full thickness', () {
      final House3dModel model = House3dModel.fromNaksha(_twoRooms());
      final Iterable<HouseBox> back = _of(model, HouseBoxKind.wall)
          .where((HouseBox b) => b.y1 > 20 - _tol);
      expect(back, isNotEmpty);
      for (final HouseBox b in back) {
        expect(b.y0, closeTo(20 - kWallFt, _tol));
      }
    });

    test('a balcony or a parking porch has a low wall to the outside', () {
      final House3dModel model = House3dModel.fromNaksha(_g2());
      final double top1 = House3dModel.floorTop(1);
      // The balcony's front, on the road.
      final Iterable<HouseBox> front = _of(model, HouseBoxKind.wall, 1)
          .where((HouseBox b) => b.y0 < _tol && b.x1 < 22);
      expect(front, isNotEmpty);
      for (final HouseBox b in front) {
        expect(b.z1, closeTo(top1 + kLowWallFt, _tol));
      }
    });
  });

  group('openings', () {
    test('the entrance is on the road side, with a step in front', () {
      final House3dModel model = House3dModel.fromNaksha(_twoRooms());
      final HouseOpening entrance = model.openings
          .singleWhere((HouseOpening o) => o.kind == HouseOpeningKind.entrance);
      expect(entrance.vertical, isFalse);
      expect(entrance.line, 0);
      final HouseBox step = _of(model, HouseBoxKind.step).single;
      expect(step.y1, lessThanOrEqualTo(_tol));
      expect(step.x0, lessThan(5));
      expect(step.x1, greaterThan(5));
    });

    test('a bedroom and a kitchen get windows; a toilet does not', () {
      final House3dModel rooms = House3dModel.fromNaksha(_twoRooms());
      // Each room: the back wall and its own side (the front of the bedroom
      // has the entrance, which leaves a run of 10 - 3 ft: still room).
      expect(
        rooms.openings.where((HouseOpening o) => o.kind == HouseOpeningKind.window),
        isNotEmpty,
      );

      final House3dModel toilets = House3dModel.fromNaksha(
        _twoRooms(left: 'toilet', right: 'store'),
      );
      expect(
        toilets.openings
            .where((HouseOpening o) => o.kind == HouseOpeningKind.window),
        isEmpty,
      );
    });

    test('a window sits between 3 and 7 ft, centred on its wall run', () {
      final House3dModel model = House3dModel.fromNaksha(_twoRooms());
      final HouseOpening back = model.openings.firstWhere(
        (HouseOpening o) =>
            o.kind == HouseOpeningKind.window && !o.vertical && o.line == 20,
      );
      expect(back.bottom, House3dModel.floorTop(0) + kWindowSillFt);
      expect(back.top, House3dModel.floorTop(0) + kWindowHeadFt);
      final double middle = (back.from + back.to) / 2;
      // The bedroom's back wall runs from the corner to the shared wall.
      expect(
        middle == (kWallFt + 10 - kWallFt / 2) / 2 ||
            middle == (10 + kWallFt / 2 + 20 - kWallFt) / 2,
        isTrue,
        reason: '$middle',
      );
    });

    test('a wall run too short for a window gets none', () {
      final Naksha narrow = Naksha(
        widthFt: 5,
        lengthFt: 5,
        floors: const <PlanFloor>[
          PlanFloor(
            level: 0,
            rooms: <PlanRoom>[
              PlanRoom(type: 'bedroom', x: 0, y: 0, width: 5, depth: 5),
            ],
            doors: <PlanDoor>[],
          ),
        ],
      );
      expect(House3dModel.fromNaksha(narrow).openings, isEmpty);
    });
  });

  group('stairs', () {
    test('the stairs room has a flight of steps that climbs a storey', () {
      final House3dModel model = House3dModel.fromNaksha(_g2());
      final List<HouseBox> steps = _of(model, HouseBoxKind.stairs, 0).toList();
      expect(steps, hasLength(kStairSteps));
      for (final HouseBox s in steps) {
        expect(s.x0, greaterThanOrEqualTo(22));
        expect(s.y1, lessThanOrEqualTo(12));
      }
      final double highest =
          steps.map((HouseBox s) => s.z1).reduce((double a, double b) => a > b ? a : b);
      expect(highest, closeTo(House3dModel.floorBase(1), _tol));
    });
  });

  group('what is shown', () {
    final House3dModel model = House3dModel.fromNaksha(_g2());

    test('the dollhouse has no roof and nothing above the chosen floor', () {
      final List<HouseBox> shown =
          model.visibleBoxes(mode: House3dMode.dollhouse, upToLevel: 1);
      expect(shown.any((HouseBox b) => b.level > 1), isFalse);
      expect(
        shown.any(
          (HouseBox b) =>
              b.kind == HouseBoxKind.roof || b.kind == HouseBoxKind.parapet,
        ),
        isFalse,
      );
      expect(shown.any((HouseBox b) => b.level == 1), isTrue);
    });

    test('the outside view has every floor, the roof and the parapet', () {
      final List<HouseBox> shown =
          model.visibleBoxes(mode: House3dMode.outside, upToLevel: 0);
      expect(shown, hasLength(model.boxes.length));
    });

    test('stays within the drawing budget for a G+2 30 × 40 house', () {
      // 700, not 600: the roof is one piece per room since plans leave open
      // ground (2026-12-17). About half of these are painted a frame.
      expect(model.faceCount, lessThanOrEqualTo(700));
    });
  });
}
