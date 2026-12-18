/// The house as boxes in 3D, made on the phone from the plan the server drew:
/// floors, walls with doors and windows cut in them, stairs, a roof and its
/// parapet. No AI and no server call: the plan already says where every room
/// and door is, so the model matches the plan the user saw.
///
/// Pure Dart, in feet, with the plan's axes: x along the road, y away from
/// it (the road is at y = 0) and z up. Every box is kept from overlapping
/// every other, because the view draws them back to front and that is only
/// right for boxes that do not overlap (test/house_3d_model_test.dart).
library;

import 'dart:math' as math;

import 'house_models.dart';

/// Floor to floor.
const double kStoreyFt = 10;

/// 9 inches.
const double kWallFt = 0.75;
const double kSlabFt = 0.5;
const double kDoorHeightFt = 7;
const double kWindowWidthFt = 4;
const double kWindowSillFt = 3;
const double kWindowHeadFt = 7;

/// The shortest stretch of outside wall a window is put in: the window and
/// a foot of wall each side.
const double kWindowMinRunFt = kWindowWidthFt + 2;
const double kParapetFt = 3;

/// The outside wall of a balcony or a parking porch: a railing's height.
const double kLowWallFt = 3;
const int kStairSteps = 6;

/// Rooms that get a window in each outside wall long enough for one.
const Set<String> kWindowRooms = <String>{
  'bedroom',
  'master_bedroom',
  'living',
  'kitchen',
  'dining',
  'study',
};

/// Rooms open to the outside, behind a low wall.
const Set<String> kOpenRooms = <String>{'balcony', 'parking'};

/// Open ground, not a room (the no-AI planner's lawns, open space and roof
/// terraces, 2026-12-17): no walls of its own and no roof over it. A wall
/// where it meets a room comes from that room's own edge.
const Set<String> kOpenGround = <String>{'open_space', 'garden', 'terrace'};

const double _halfWall = kWallFt / 2;

/// An inset room's floor stands this much proud of the room around it, so
/// the two are separate boxes.
const double _insetFloorFt = 0.05;

/// The step in front of the entrance.
const double _stepDepthFt = 1.5;
const double _stepHalfWidthFt = 2;

/// The gap kept between a window and a door in the same wall.
const double _windowDoorGapFt = 0.5;

/// Plans come in feet with halves and the odd quarter; this is "the same".
const double _eps = 0.01;

enum HouseBoxKind { floor, wall, glass, stairs, roof, parapet, step }

/// The dollhouse has no roof and shows the floors up to the chosen one; the
/// outside view shows the whole house.
enum House3dMode { dollhouse, outside }

/// An axis-aligned box. [level] is the floor it belongs to; the roof and
/// its parapet belong to the level above the highest floor.
class HouseBox {
  const HouseBox({
    required this.kind,
    required this.level,
    required this.x0,
    required this.y0,
    required this.z0,
    required this.x1,
    required this.y1,
    required this.z1,
    this.roomType,
  });

  final HouseBoxKind kind;
  final int level;
  final double x0;
  final double y0;
  final double z0;
  final double x1;
  final double y1;
  final double z1;

  /// For a floor: the server's word for the room (`PlanRoom.type`), which
  /// picks its colour.
  final String? roomType;

  double min(int axis) => axis == 0 ? x0 : (axis == 1 ? y0 : z0);
  double max(int axis) => axis == 0 ? x1 : (axis == 1 ? y1 : z1);

  /// Whether the two share any volume (touching is not overlapping).
  bool overlaps(HouseBox other) =>
      x0 < other.x1 - _eps &&
      other.x0 < x1 - _eps &&
      y0 < other.y1 - _eps &&
      other.y0 < y1 - _eps &&
      z0 < other.z1 - _eps &&
      other.z0 < z1 - _eps;

  @override
  String toString() => 'HouseBox(${kind.name} L$level '
      'x $x0..$x1 y $y0..$y1 z $z0..$z1${roomType == null ? '' : ' $roomType'})';
}

enum HouseOpeningKind { door, entrance, window }

/// A hole cut in a wall. [vertical] as in [PlanDoor]: the wall runs away
/// from the road, at x = [line]; otherwise it runs along the road, at
/// y = [line]. [from] and [to] are along the wall, [bottom] and [top] are
/// heights.
class HouseOpening {
  const HouseOpening({
    required this.kind,
    required this.level,
    required this.vertical,
    required this.line,
    required this.from,
    required this.to,
    required this.bottom,
    required this.top,
  });

  final HouseOpeningKind kind;
  final int level;
  final bool vertical;
  final double line;
  final double from;
  final double to;
  final double bottom;
  final double top;

  @override
  String toString() => 'HouseOpening(${kind.name} L$level '
      '${vertical ? 'x' : 'y'}=$line $from..$to z $bottom..$top)';
}

class House3dModel {
  House3dModel._({
    required this.widthFt,
    required this.lengthFt,
    required this.levels,
    required this.boxes,
    required this.openings,
  });

  final double widthFt;
  final double lengthFt;

  /// The plan's floors, lowest first.
  final List<int> levels;
  final List<HouseBox> boxes;
  final List<HouseOpening> openings;

  /// Where a floor's slab starts.
  static double floorBase(int level) => level * kStoreyFt;

  /// What is stood on: the top of a floor's slab.
  static double floorTop(int level) => floorBase(level) + kSlabFt;

  int get topLevel => levels.last;

  /// The level of the roof.
  int get roofLevel => topLevel + 1;

  /// The faces the outside view can show, of every box: the most a frame
  /// paints (it skips those turned away from the camera, about half).
  late final int faceCount = exposedFaces(boxes).length;

  /// What is drawn: in the dollhouse, the floors up to [upToLevel] without a
  /// roof; outside, everything.
  ///
  /// The same list is given back for the same question, so a view can tell
  /// that nothing it shows has changed.
  List<HouseBox> visibleBoxes({
    required House3dMode mode,
    required int upToLevel,
  }) {
    if (mode == House3dMode.outside) return boxes;
    return _visible.putIfAbsent(
      upToLevel,
      () => List<HouseBox>.unmodifiable(
        boxes.where(
          (HouseBox b) =>
              b.level <= upToLevel &&
              b.kind != HouseBoxKind.roof &&
              b.kind != HouseBoxKind.parapet,
        ),
      ),
    );
  }

  final Map<int, List<HouseBox>> _visible = <int, List<HouseBox>>{};
  final Map<List<HouseBox>, Map<HouseBox, List<HouseFace>>> _faces =
      Map<List<HouseBox>, Map<HouseBox, List<HouseFace>>>.identity();

  /// [exposedFaces] of a list [visibleBoxes] gave, by box, worked out once:
  /// a frame needs them on every move of a finger.
  Map<HouseBox, List<HouseFace>> facesOf(List<HouseBox> shown) =>
      _faces.putIfAbsent(shown, () {
        final Map<HouseBox, List<HouseFace>> byBox =
            Map<HouseBox, List<HouseFace>>.identity();
        for (final HouseFace face in exposedFaces(shown)) {
          byBox.putIfAbsent(face.box, () => <HouseFace>[]).add(face);
        }
        return byBox;
      });

  factory House3dModel.fromNaksha(Naksha naksha) {
    final List<PlanFloor> floors = <PlanFloor>[...naksha.floors]
      ..sort((PlanFloor a, PlanFloor b) => a.level.compareTo(b.level));
    final List<HouseBox> boxes = <HouseBox>[];
    final List<HouseOpening> openings = <HouseOpening>[];
    for (final PlanFloor floor in floors) {
      final _FloorBuilder builder = _FloorBuilder(naksha, floor);
      boxes.addAll(builder.build());
      openings.addAll(builder.openings);
    }
    final int roofLevel = floors.last.level + 1;
    boxes.addAll(_roof(naksha, roofLevel));
    return House3dModel._(
      widthFt: naksha.widthFt,
      lengthFt: naksha.lengthFt,
      levels: List<int>.unmodifiable(
        floors.map((PlanFloor f) => f.level),
      ),
      boxes: List<HouseBox>.unmodifiable(boxes),
      openings: List<HouseOpening>.unmodifiable(openings),
    );
  }

  /// The roof over the top floor's rooms (not over its balconies, terraces
  /// or open ground), with a parapet along the outer edge of what it covers.
  static List<HouseBox> _roof(Naksha naksha, int level) {
    final double z0 = floorBase(level);
    final double top = z0 + kSlabFt;
    final List<PlanRoom> built = <PlanRoom>[
      for (final PlanRoom room in naksha.floors.last.rooms)
        // A boxed-in room (an attached toilet inside a bedroom) is under its
        // host's roof already.
        if (!room.inset && !kOpenGround.contains(room.type) && room.type != 'balcony') room,
    ];
    HouseBox box(HouseBoxKind kind, double x0, double y0, double x1, double y1, double zTop) =>
        HouseBox(kind: kind, level: level, x0: x0, y0: y0, z0: kind == HouseBoxKind.roof ? z0 : top, x1: x1, y1: y1, z1: zTop);
    final List<HouseBox> out = <HouseBox>[
      for (final PlanRoom r in built)
        box(HouseBoxKind.roof, r.x, r.y, r.x + r.width, r.y + r.depth, top),
    ];
    // An edge of a covered room is outside unless another covered room
    // touches it there.
    List<_Span> others(PlanRoom self, double line, {required bool horizontal}) => <_Span>[
          for (final PlanRoom r in built)
            if (!identical(r, self))
              if (horizontal) ...<_Span>[
                if ((r.y - line).abs() < _eps || (r.y + r.depth - line).abs() < _eps) (r.x, r.x + r.width),
              ] else ...<_Span>[
                if ((r.x - line).abs() < _eps || (r.x + r.width - line).abs() < _eps) (r.y, r.y + r.depth),
              ],
        ];
    // Parapets along the road's direction first: they own the corners, and
    // the ones across stop at them (as the walls do), so none overlap.
    final List<HouseBox> along = <HouseBox>[];
    for (final PlanRoom r in built) {
      for (final (double line, bool inward) in <(double, bool)>[(r.y, true), (r.y + r.depth, false)]) {
        for (final _Span piece in _subtract(<_Span>[(r.x, r.x + r.width)], _union(others(r, line, horizontal: true)))) {
          final double a = inward ? line : line - kWallFt;
          along.add(box(HouseBoxKind.parapet, piece.$1, a, piece.$2, a + kWallFt, top + kParapetFt));
        }
      }
    }
    out.addAll(along);
    for (final PlanRoom r in built) {
      for (final (double line, bool inward) in <(double, bool)>[(r.x, true), (r.x + r.width, false)]) {
        final double a = inward ? line : line - kWallFt;
        final List<_Span> taken = <_Span>[
          for (final HouseBox p in along)
            if (p.x0 < a + kWallFt - _eps && p.x1 > a + _eps) (p.y0, p.y1),
        ];
        final List<_Span> free = _subtract(
          _subtract(<_Span>[(r.y, r.y + r.depth)], _union(others(r, line, horizontal: false))),
          _union(taken),
        );
        for (final _Span piece in free) {
          if (piece.$2 - piece.$1 < _eps) continue;
          out.add(box(HouseBoxKind.parapet, a, piece.$1, a + kWallFt, piece.$2, top + kParapetFt));
        }
      }
    }
    return out;
  }
}

/// One side of a box: [axis] is 0 for x, 1 for y, 2 for z, and [positive]
/// the side that faces up that axis.
class HouseFace {
  const HouseFace(this.box, this.axis, {required this.positive});

  final HouseBox box;
  final int axis;
  final bool positive;
}

/// The faces of [boxes] that can be seen: not those that lie flat against
/// other boxes, such as a wall's foot on its floor or the sides of two
/// rooms' floors where they meet. Several boxes together can hide a face.
List<HouseFace> exposedFaces(List<HouseBox> boxes) {
  // Boxes by the plane each of their sides lies in.
  final List<Map<int, List<HouseBox>>> startsAt = <Map<int, List<HouseBox>>>[
    <int, List<HouseBox>>{},
    <int, List<HouseBox>>{},
    <int, List<HouseBox>>{},
  ];
  final List<Map<int, List<HouseBox>>> endsAt = <Map<int, List<HouseBox>>>[
    <int, List<HouseBox>>{},
    <int, List<HouseBox>>{},
    <int, List<HouseBox>>{},
  ];
  int key(double v) => (v * 100).round();
  for (final HouseBox b in boxes) {
    for (int axis = 0; axis < 3; axis++) {
      startsAt[axis].putIfAbsent(key(b.min(axis)), () => <HouseBox>[]).add(b);
      endsAt[axis].putIfAbsent(key(b.max(axis)), () => <HouseBox>[]).add(b);
    }
  }
  final List<HouseFace> out = <HouseFace>[];
  for (final HouseBox b in boxes) {
    for (int axis = 0; axis < 3; axis++) {
      final int u = (axis + 1) % 3;
      final int v = (axis + 2) % 3;
      for (final bool positive in <bool>[false, true]) {
        final List<HouseBox> against = positive
            ? startsAt[axis][key(b.max(axis))] ?? const <HouseBox>[]
            : endsAt[axis][key(b.min(axis))] ?? const <HouseBox>[];
        List<_Rect> open = <_Rect>[
          (b.min(u), b.max(u), b.min(v), b.max(v)),
        ];
        for (final HouseBox other in against) {
          if (identical(other, b) || open.isEmpty) continue;
          final _Rect cover =
              (other.min(u), other.max(u), other.min(v), other.max(v));
          open = <_Rect>[for (final _Rect r in open) ..._rectMinus(r, cover)];
        }
        // Nothing is seen of a side that stands on the ground.
        final bool onGround = axis == 2 && !positive && b.z0 <= _eps;
        if (open.isNotEmpty && !onGround) {
          out.add(HouseFace(b, axis, positive: positive));
        }
      }
    }
  }
  return out;
}

/// A rectangle in a box side's plane: u from, u to, v from, v to.
typedef _Rect = (double, double, double, double);

/// What is left of [r] once [c] is taken out, as up to four rectangles.
List<_Rect> _rectMinus(_Rect r, _Rect c) {
  final double u0 = math.max(r.$1, c.$1);
  final double u1 = math.min(r.$2, c.$2);
  final double v0 = math.max(r.$3, c.$3);
  final double v1 = math.min(r.$4, c.$4);
  if (u1 - u0 < _eps || v1 - v0 < _eps) return <_Rect>[r];
  return <_Rect>[
    if (u0 - r.$1 > _eps) (r.$1, u0, r.$3, r.$4),
    if (r.$2 - u1 > _eps) (u1, r.$2, r.$3, r.$4),
    if (v0 - r.$3 > _eps) (u0, u1, r.$3, v0),
    if (r.$4 - v1 > _eps) (u0, u1, v1, r.$4),
  ];
}

/// A stretch along a line, [a] to [b].
typedef _Span = (double a, double b);

/// One piece of wall along a line, before doors and windows are cut:
/// along the line from [a] to [b], [low] for a railing-height wall.
class _Piece {
  const _Piece(this.a, this.b, {required this.low});

  final double a;
  final double b;
  final bool low;
}

/// A wall ready to be cut: [horizontal] runs along x at y = [line].
class _Run {
  const _Run({
    required this.horizontal,
    required this.line,
    required this.from,
    required this.to,
    required this.low,
  });

  final bool horizontal;
  final double line;
  final double from;
  final double to;
  final bool low;
}

class _FloorBuilder {
  _FloorBuilder(this.naksha, this.floor)
      : base = House3dModel.floorBase(floor.level),
        top = House3dModel.floorTop(floor.level);

  final Naksha naksha;
  final PlanFloor floor;
  final double base;
  final double top;
  final List<HouseOpening> openings = <HouseOpening>[];

  double get _ceiling => House3dModel.floorBase(floor.level + 1);

  List<HouseBox> build() {
    final Map<int, List<_Piece>> horizontal = _lines(horizontal: true);
    final Map<int, List<_Piece>> vertical = _lines(horizontal: false);
    final List<_Run> runs = <_Run>[
      ..._horizontalRuns(horizontal),
      ..._verticalRuns(vertical, horizontal),
    ];
    _placeDoors(runs);
    _placeWindows(runs);
    return <HouseBox>[
      ..._floors(),
      for (final _Run run in runs) ..._cut(run),
      ..._stairs(),
      ..._step(),
    ];
  }

  static int _key(double line) => (line * 100).round();

  bool _onEdge(double line, {required bool horizontal}) {
    final double limit = horizontal ? naksha.lengthFt : naksha.widthFt;
    return line.abs() < _eps || (line - limit).abs() < _eps;
  }

  /// A wall's thickness across its line: the plot's own walls are inside
  /// the plot, every other wall is centred on its line.
  _Span _across(double line, {required bool horizontal}) {
    final double limit = horizontal ? naksha.lengthFt : naksha.widthFt;
    if (line.abs() < _eps) return (0, kWallFt);
    if ((line - limit).abs() < _eps) return (limit - kWallFt, limit);
    return (line - _halfWall, line + _halfWall);
  }

  /// Every room edge, by line, joined where rooms share it: a wall two
  /// rooms share is one wall.
  Map<int, List<_Piece>> _lines({required bool horizontal}) {
    final Map<int, List<_Span>> full = <int, List<_Span>>{};
    final Map<int, List<_Span>> low = <int, List<_Span>>{};
    for (final PlanRoom room in floor.rooms) {
      if (kOpenGround.contains(room.type)) continue;
      final List<(double, _Span)> edges = horizontal
          ? <(double, _Span)>[
              (room.y, (room.x, room.x + room.width)),
              (room.y + room.depth, (room.x, room.x + room.width)),
            ]
          : <(double, _Span)>[
              (room.x, (room.y, room.y + room.depth)),
              (room.x + room.width, (room.y, room.y + room.depth)),
            ];
      for (final (double line, _Span span) in edges) {
        final int key = _key(line);
        final bool open = !room.inset &&
            kOpenRooms.contains(room.type) &&
            _onEdge(line, horizontal: horizontal);
        (open ? low : full).putIfAbsent(key, () => <_Span>[]).add(span);
      }
    }
    final Map<int, List<_Piece>> pieces = <int, List<_Piece>>{};
    for (final int key in <int>{...full.keys, ...low.keys}) {
      final List<_Span> solid = _union(full[key] ?? const <_Span>[]);
      // A full-height wall wins where a low one would share its line.
      final List<_Span> railing =
          _subtract(_union(low[key] ?? const <_Span>[]), solid);
      pieces[key] = <_Piece>[
        for (final _Span s in solid) _Piece(s.$1, s.$2, low: false),
        for (final _Span s in railing) _Piece(s.$1, s.$2, low: true),
      ]..sort((_Piece p, _Piece q) => p.a.compareTo(q.a));
    }
    return pieces;
  }

  double _lineValue(int key, {required bool horizontal}) {
    // Recovered from the rooms rather than the key, to keep the plan's
    // own value (a key is rounded to hundredths).
    for (final PlanRoom room in floor.rooms) {
      final List<double> candidates = horizontal
          ? <double>[room.y, room.y + room.depth]
          : <double>[room.x, room.x + room.width];
      for (final double c in candidates) {
        if (_key(c) == key) return c;
      }
    }
    return key / 100;
  }

  /// Walls along the road own the corners where walls meet: each reaches
  /// half a wall past its ends, into the wall it meets. Where a low wall
  /// meets a full one on the same line, the full one takes the corner.
  List<_Run> _horizontalRuns(Map<int, List<_Piece>> lines) {
    final List<_Run> runs = <_Run>[];
    for (final MapEntry<int, List<_Piece>> entry in lines.entries) {
      final double line = _lineValue(entry.key, horizontal: true);
      final List<_Piece> pieces = entry.value;
      for (int i = 0; i < pieces.length; i++) {
        final _Piece piece = pieces[i];
        final _Piece? before = i > 0 && (pieces[i - 1].b - piece.a).abs() < _eps
            ? pieces[i - 1]
            : null;
        final _Piece? after =
            i + 1 < pieces.length && (pieces[i + 1].a - piece.b).abs() < _eps
                ? pieces[i + 1]
                : null;
        final double from = before != null && piece.low && !before.low
            ? piece.a + _halfWall
            : piece.a - _halfWall;
        final double to = after != null && piece.low && !after.low
            ? piece.b - _halfWall
            : piece.b + _halfWall;
        final double clampedFrom = math.max(0, from);
        final double clampedTo = math.min(naksha.widthFt, to);
        if (clampedTo - clampedFrom < _eps) continue;
        runs.add(
          _Run(
            horizontal: true,
            line: line,
            from: clampedFrom,
            to: clampedTo,
            low: piece.low,
          ),
        );
      }
    }
    return runs;
  }

  /// Walls away from the road stop where a wall along the road crosses or
  /// meets them, so no two walls share a corner.
  List<_Run> _verticalRuns(
    Map<int, List<_Piece>> lines,
    Map<int, List<_Piece>> horizontal,
  ) {
    final List<_Run> runs = <_Run>[];
    for (final MapEntry<int, List<_Piece>> entry in lines.entries) {
      final double line = _lineValue(entry.key, horizontal: false);
      final List<_Span> crossings = <_Span>[
        for (final MapEntry<int, List<_Piece>> h in horizontal.entries)
          if (h.value.any(
            (_Piece p) => p.a - _eps <= line && line <= p.b + _eps,
          ))
            _across(
              _lineValue(h.key, horizontal: true),
              horizontal: true,
            ),
      ];
      for (final _Piece piece in entry.value) {
        for (final _Span span in _subtract(
          <_Span>[(piece.a, piece.b)],
          _union(crossings),
        )) {
          runs.add(
            _Run(
              horizontal: false,
              line: line,
              from: span.$1,
              to: span.$2,
              low: piece.low,
            ),
          );
        }
      }
    }
    return runs;
  }

  bool _onRun(_Run run, {required bool horizontal, required double line}) =>
      run.horizontal == horizontal && (run.line - line).abs() < _eps;

  void _placeDoors(List<_Run> runs) {
    for (final PlanDoor door in floor.doors) {
      final bool horizontal = !door.vertical;
      final double line = horizontal ? door.y : door.x;
      final double at = horizontal ? door.x : door.y;
      final double from = at - kDoorWidthFt / 2;
      final double to = at + kDoorWidthFt / 2;
      final bool inAWall = runs.any(
        (_Run r) =>
            _onRun(r, horizontal: horizontal, line: line) &&
            r.from < to &&
            from < r.to,
      );
      // A door the walls do not reach is the plan's mistake; drawing a
      // hole in the air would not help anyone.
      if (!inAWall) continue;
      openings.add(
        HouseOpening(
          kind: door.entrance ? HouseOpeningKind.entrance : HouseOpeningKind.door,
          level: floor.level,
          vertical: door.vertical,
          line: line,
          from: from,
          to: to,
          bottom: top,
          top: top + kDoorHeightFt,
        ),
      );
    }
  }

  /// One window in each outside wall of a living room, bedroom, kitchen,
  /// dining room or study, in the middle of the longest stretch that is
  /// free of corners, boxed-in rooms and doors.
  void _placeWindows(List<_Run> runs) {
    final List<PlanRoom> insets =
        floor.rooms.where((PlanRoom r) => r.inset).toList();
    for (final PlanRoom room in floor.rooms) {
      if (room.inset || !kWindowRooms.contains(room.type)) continue;
      final List<(bool, double, _Span)> edges = <(bool, double, _Span)>[
        (true, room.y, (room.x, room.x + room.width)),
        (true, room.y + room.depth, (room.x, room.x + room.width)),
        (false, room.x, (room.y, room.y + room.depth)),
        (false, room.x + room.width, (room.y, room.y + room.depth)),
      ];
      for (final (bool horizontal, double line, _Span span) in edges) {
        if (!_onEdge(line, horizontal: horizontal)) continue;
        final _Span? free = _freeStretch(horizontal, line, span, insets);
        if (free == null) continue;
        final double middle = (free.$1 + free.$2) / 2;
        final double from = middle - kWindowWidthFt / 2;
        final double to = middle + kWindowWidthFt / 2;
        final bool inAWall = runs.any(
          (_Run r) =>
              _onRun(r, horizontal: horizontal, line: line) &&
              !r.low &&
              r.from <= from + _eps &&
              to <= r.to + _eps,
        );
        if (!inAWall) continue;
        openings.add(
          HouseOpening(
            kind: HouseOpeningKind.window,
            level: floor.level,
            vertical: !horizontal,
            line: line,
            from: from,
            to: to,
            bottom: top + kWindowSillFt,
            top: top + kWindowHeadFt,
          ),
        );
      }
    }
  }

  _Span? _freeStretch(
    bool horizontal,
    double line,
    _Span span,
    List<PlanRoom> insets,
  ) {
    final List<_Span> taken = <_Span>[
      // The corners: the walls met at each end.
      _across(span.$1, horizontal: !horizontal),
      _across(span.$2, horizontal: !horizontal),
      for (final PlanRoom inset in insets)
        if (horizontal &&
            ((inset.y - line).abs() < _eps ||
                (inset.y + inset.depth - line).abs() < _eps))
          (inset.x - _halfWall, inset.x + inset.width + _halfWall)
        else if (!horizontal &&
            ((inset.x - line).abs() < _eps ||
                (inset.x + inset.width - line).abs() < _eps))
          (inset.y - _halfWall, inset.y + inset.depth + _halfWall),
      for (final HouseOpening o in openings)
        if (o.vertical != horizontal && (o.line - line).abs() < _eps)
          (o.from - _windowDoorGapFt, o.to + _windowDoorGapFt),
    ];
    _Span? best;
    for (final _Span s in _subtract(<_Span>[span], _union(taken))) {
      if (best == null || s.$2 - s.$1 > best.$2 - best.$1) best = s;
    }
    if (best == null || best.$2 - best.$1 < kWindowMinRunFt - _eps) {
      return null;
    }
    return best;
  }

  /// A wall, less its doors and windows: solid pieces beside each hole, and
  /// below and above it where the hole does not reach.
  List<HouseBox> _cut(_Run run) {
    final _Span across = _across(run.line, horizontal: run.horizontal);
    final double z1 = run.low ? top + kLowWallFt : _ceiling;
    final List<HouseOpening> holes = openings
        .where(
          (HouseOpening o) =>
              o.vertical != run.horizontal &&
              (o.line - run.line).abs() < _eps &&
              o.from < run.to - _eps &&
              run.from < o.to - _eps,
        )
        .toList();
    final List<double> cuts = <double>{
      run.from,
      run.to,
      for (final HouseOpening o in holes) ...<double>[
        o.from.clamp(run.from, run.to),
        o.to.clamp(run.from, run.to),
      ],
    }.toList()
      ..sort();
    final List<HouseBox> out = <HouseBox>[];
    HouseBox box(double a, double b, double zLow, double zHigh, HouseBoxKind kind) {
      final _Span t = across;
      return run.horizontal
          ? HouseBox(
              kind: kind,
              level: floor.level,
              x0: a,
              y0: t.$1,
              z0: zLow,
              x1: b,
              y1: t.$2,
              z1: zHigh,
            )
          : HouseBox(
              kind: kind,
              level: floor.level,
              x0: t.$1,
              y0: a,
              z0: zLow,
              x1: t.$2,
              y1: b,
              z1: zHigh,
            );
    }

    for (int i = 0; i + 1 < cuts.length; i++) {
      final double a = cuts[i];
      final double b = cuts[i + 1];
      if (b - a < _eps) continue;
      final double middle = (a + b) / 2;
      final List<_Span> gaps = <_Span>[
        for (final HouseOpening o in holes)
          if (o.from <= middle && middle <= o.to) (o.bottom, o.top),
      ];
      for (final _Span solid in _subtract(<_Span>[(top, z1)], _union(gaps))) {
        out.add(box(a, b, solid.$1, solid.$2, HouseBoxKind.wall));
      }
    }
    // The pane fills the hole, the wall's full thickness: a thin pane
    // inside it would add four faces a window for nothing seen.
    for (final HouseOpening o in holes) {
      if (o.kind != HouseOpeningKind.window) continue;
      out.add(box(o.from, o.to, o.bottom, o.top, HouseBoxKind.glass));
    }
    return out;
  }

  /// A room's floor is its piece of the slab; a boxed-in room's floor sits
  /// on the slab, inside its own walls.
  List<HouseBox> _floors() => <HouseBox>[
        for (final PlanRoom room in floor.rooms)
          // Upstairs, open ground has nothing under it: no slab.
          if (floor.level > 0 && kOpenGround.contains(room.type) && room.type != 'terrace')
            ...<HouseBox>[]
          else if (room.inset)
            _inside(room, top, top + _insetFloorFt, HouseBoxKind.floor,
                roomType: room.type)
          else
            HouseBox(
              kind: HouseBoxKind.floor,
              level: floor.level,
              x0: room.x,
              y0: room.y,
              z0: base,
              x1: room.x + room.width,
              y1: room.y + room.depth,
              z1: top,
              roomType: room.type,
            ),
      ];

  /// The part of [room] inside its walls, from [z0] to [z1].
  HouseBox _inside(
    PlanRoom room,
    double z0,
    double z1,
    HouseBoxKind kind, {
    String? roomType,
  }) =>
      HouseBox(
        kind: kind,
        level: floor.level,
        x0: _across(room.x, horizontal: false).$2,
        y0: _across(room.y, horizontal: true).$2,
        z0: z0,
        x1: _across(room.x + room.width, horizontal: false).$1,
        y1: _across(room.y + room.depth, horizontal: true).$1,
        z1: z1,
        roomType: roomType,
      );

  /// A flight that climbs one storey, away from the road or along it,
  /// whichever way the room is longer.
  List<HouseBox> _stairs() {
    final List<HouseBox> out = <HouseBox>[];
    for (final PlanRoom room in floor.rooms) {
      if (room.type != 'stairs') continue;
      final HouseBox inner = _inside(room, top, _ceiling, HouseBoxKind.stairs);
      final bool alongY = inner.y1 - inner.y0 >= inner.x1 - inner.x0;
      final double start = alongY ? inner.y0 : inner.x0;
      final double length = (alongY ? inner.y1 : inner.x1) - start;
      if (length <= _eps || inner.x1 - inner.x0 <= _eps) continue;
      final double rise = (_ceiling - top) / kStairSteps;
      for (int i = 0; i < kStairSteps; i++) {
        final double a = start + length * i / kStairSteps;
        final double b = start + length * (i + 1) / kStairSteps;
        final double z1 = top + rise * (i + 1);
        out.add(
          HouseBox(
            kind: HouseBoxKind.stairs,
            level: floor.level,
            x0: alongY ? inner.x0 : a,
            y0: alongY ? a : inner.y0,
            z0: top,
            x1: alongY ? inner.x1 : b,
            y1: alongY ? b : inner.y1,
            z1: z1,
          ),
        );
      }
    }
    return out;
  }

  /// A step outside the way in, on whichever side of the plot it is.
  List<HouseBox> _step() {
    final List<HouseBox> out = <HouseBox>[];
    for (final HouseOpening o in openings) {
      if (o.kind != HouseOpeningKind.entrance || floor.level != 0) continue;
      final double limit = o.vertical ? naksha.widthFt : naksha.lengthFt;
      final double middle = (o.from + o.to) / 2;
      final _Span? side = o.line.abs() < _eps
          ? (-_stepDepthFt, 0)
          : (o.line - limit).abs() < _eps
              ? (limit, limit + _stepDepthFt)
              : null;
      if (side == null) continue;
      final _Span along = (middle - _stepHalfWidthFt, middle + _stepHalfWidthFt);
      out.add(
        o.vertical
            ? HouseBox(
                kind: HouseBoxKind.step,
                level: 0,
                x0: side.$1,
                y0: along.$1,
                z0: 0,
                x1: side.$2,
                y1: along.$2,
                z1: kSlabFt,
              )
            : HouseBox(
                kind: HouseBoxKind.step,
                level: 0,
                x0: along.$1,
                y0: side.$1,
                z0: 0,
                x1: along.$2,
                y1: side.$2,
                z1: kSlabFt,
              ),
      );
    }
    return out;
  }
}

/// [spans] joined where they touch or overlap, in order.
List<_Span> _union(List<_Span> spans) {
  final List<_Span> sorted = <_Span>[...spans]
    ..sort((_Span p, _Span q) => p.$1.compareTo(q.$1));
  final List<_Span> out = <_Span>[];
  for (final _Span s in sorted) {
    if (out.isNotEmpty && s.$1 <= out.last.$2 + _eps) {
      out[out.length - 1] = (out.last.$1, math.max(out.last.$2, s.$2));
    } else {
      out.add(s);
    }
  }
  return out;
}

/// What is left of [spans] once [cuts] (joined, in order) are taken out.
List<_Span> _subtract(List<_Span> spans, List<_Span> cuts) {
  final List<_Span> out = <_Span>[];
  for (final _Span s in spans) {
    double start = s.$1;
    for (final _Span c in cuts) {
      if (c.$2 <= start + _eps || c.$1 >= s.$2 - _eps) continue;
      if (c.$1 > start + _eps) out.add((start, c.$1));
      start = math.max(start, c.$2);
    }
    if (s.$2 - start > _eps) out.add((start, s.$2));
  }
  return out;
}
