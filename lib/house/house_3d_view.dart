import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import 'house_3d_model.dart';
import 'house_models.dart';
import 'house_strings.dart';
import 'naksha_view.dart';

/// Where the camera looks from. [yaw] turns it around the house (0 is
/// straight from the road), [pitch] raises it (0 is level with the ground),
/// [zoom] enlarges the picture.
@immutable
class House3dCamera {
  const House3dCamera({
    this.yaw = defaultYaw,
    this.pitch = defaultPitch,
    this.zoom = 1,
  });

  /// From the road, a little to the left: the front and one side show.
  static const double defaultYaw = -0.6;
  static const double defaultPitch = 0.9;

  /// Outside is a look at the house nearer eye level, so its front (windows,
  /// entrance) shows rather than mostly its roof (owner's phone, 2026-12-17).
  static const double outsidePitch = 0.5;

  /// Where each mode starts, and where a double tap puts it back.
  static House3dCamera startFor(House3dMode mode) => mode == House3dMode.outside
      ? const House3dCamera(pitch: outsidePitch)
      : const House3dCamera();

  /// Never level with the ground (nothing is drawn from below) and never
  /// straight down (the picture would spin about its middle).
  static const double minPitch = 0.2;
  static const double maxPitch = 1.45;
  static const double minZoom = 0.6;
  static const double maxZoom = 3;

  /// Radians per logical pixel of drag.
  static const double _turnPerPixel = 0.01;

  final double yaw;
  final double pitch;
  final double zoom;

  House3dCamera turnedBy(Offset drag) => House3dCamera(
        yaw: yaw - drag.dx * _turnPerPixel,
        pitch: (pitch + drag.dy * _turnPerPixel).clamp(minPitch, maxPitch),
        zoom: zoom,
      );

  House3dCamera zoomedTo(double value) => House3dCamera(
        yaw: yaw,
        pitch: pitch,
        zoom: value.clamp(minZoom, maxZoom),
      );

  @override
  bool operator ==(Object other) =>
      other is House3dCamera &&
      other.yaw == yaw &&
      other.pitch == pitch &&
      other.zoom == zoom;

  @override
  int get hashCode => Object.hash(yaw, pitch, zoom);
}

/// The house in 3D, its floor and view switches, turned by a finger.
///
/// [mode] is held by the caller, so the choice outlives a switch of tabs.
class House3dView extends StatefulWidget {
  const House3dView({
    super.key,
    required this.naksha,
    required this.strings,
    required this.mode,
    required this.onModeChanged,
    this.pictureKey,
  });

  final Naksha naksha;
  final HouseStrings strings;
  final House3dMode mode;
  final ValueChanged<House3dMode> onModeChanged;

  /// On the drawing's [RepaintBoundary], so it can be shared as a picture.
  final GlobalKey? pictureKey;

  @override
  State<House3dView> createState() => _House3dViewState();
}

class _House3dViewState extends State<House3dView> {
  /// Two taps this close together put the camera back.
  static const Duration _doubleTapWithin = Duration(milliseconds: 300);
  static const double _tapSlop = 18;

  /// The drawing is square, and no taller than this on a big screen.
  static const double _maxSide = 520;

  late House3dModel _model = House3dModel.fromNaksha(widget.naksha);

  /// The floor shown in the dollhouse, by level; null shows them all.
  int? _level;
  House3dCamera _camera = const House3dCamera();
  double _zoomAtStart = 1;

  // For telling a tap from a drag, and two taps from one.
  final Map<int, (Offset, Duration)> _downs = <int, (Offset, Duration)>{};
  Duration? _lastTap;

  @override
  void initState() {
    super.initState();
    _level = _model.levels.first;
    _camera = House3dCamera.startFor(widget.mode);
  }

  @override
  void didUpdateWidget(House3dView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.mode != widget.mode) {
      _camera = House3dCamera.startFor(widget.mode);
    }
    if (oldWidget.naksha != widget.naksha) {
      _model = House3dModel.fromNaksha(widget.naksha);
      if (_level != null && !_model.levels.contains(_level)) {
        _level = _model.levels.first;
      }
    }
  }

  void _onPointerDown(PointerDownEvent event) =>
      _downs[event.pointer] = (event.position, event.timeStamp);

  void _onPointerUp(PointerUpEvent event) {
    final (Offset, Duration)? down = _downs.remove(event.pointer);
    if (down == null || _downs.isNotEmpty) return;
    final bool tap = (event.position - down.$1).distance < _tapSlop &&
        event.timeStamp - down.$2 < _doubleTapWithin;
    if (!tap) {
      _lastTap = null;
      return;
    }
    final Duration? last = _lastTap;
    if (last != null && event.timeStamp - last < _doubleTapWithin) {
      _lastTap = null;
      setState(() => _camera = House3dCamera.startFor(widget.mode));
      return;
    }
    _lastTap = event.timeStamp;
  }

  void _onScaleStart(ScaleStartDetails details) => _zoomAtStart = _camera.zoom;

  void _onScaleUpdate(ScaleUpdateDetails details) {
    final House3dCamera next = details.pointerCount >= 2
        ? _camera.zoomedTo(_zoomAtStart * details.scale)
        : _camera.turnedBy(details.focalPointDelta);
    if (next != _camera) setState(() => _camera = next);
  }

  int get _upToLevel => _level ?? _model.topLevel;

  @override
  Widget build(BuildContext context) {
    final HouseStrings strings = widget.strings;
    final bool outside = widget.mode == House3dMode.outside;
    final List<HouseBox> boxes =
        _model.visibleBoxes(mode: widget.mode, upToLevel: _upToLevel);
    final List<PlanFloor> floors = <PlanFloor>[...widget.naksha.floors]
      ..sort((PlanFloor a, PlanFloor b) => a.level.compareTo(b.level));
    final PlanFloor labelled = floors.lastWhere(
      (PlanFloor f) => f.level <= _upToLevel,
      orElse: () => floors.first,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Semantics(
          container: true,
          identifier: 'house_3d_mode_toggle',
          child: SegmentedButton<House3dMode>(
            showSelectedIcon: false,
            segments: <ButtonSegment<House3dMode>>[
              ButtonSegment<House3dMode>(
                value: House3dMode.dollhouse,
                icon: const Icon(Icons.view_in_ar_outlined),
                label: _fitted(strings.model3dInside),
              ),
              ButtonSegment<House3dMode>(
                value: House3dMode.outside,
                icon: const Icon(Icons.house_outlined),
                label: _fitted(strings.model3dOutside),
              ),
            ],
            selected: <House3dMode>{widget.mode},
            onSelectionChanged: (Set<House3dMode> selected) =>
                widget.onModeChanged(selected.first),
          ),
        ),
        if (_model.levels.length > 1) ...<Widget>[
          const SizedBox(height: 10),
          SegmentedButton<int>(
            showSelectedIcon: false,
            segments: <ButtonSegment<int>>[
              for (final int level in _model.levels)
                ButtonSegment<int>(
                  value: level,
                  label: Semantics(
                    identifier: 'house_3d_floor_$level',
                    child: _fitted(level == 0 ? 'G' : 'G+$level'),
                  ),
                ),
              ButtonSegment<int>(
                value: _allFloors,
                label: Semantics(
                  identifier: 'house_3d_floor_all',
                  child: _fitted(strings.model3dAllFloors),
                ),
              ),
            ],
            selected: <int>{_level ?? _allFloors},
            // Outside, the whole house is shown whatever the floor.
            onSelectionChanged: outside
                ? null
                : (Set<int> selected) => setState(
                      () => _level =
                          selected.first == _allFloors ? null : selected.first,
                    ),
          ),
        ],
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final double side = math.min(constraints.maxWidth, _maxSide);
            return Center(
              child: Semantics(
                container: true,
                identifier: 'house_3d_view',
                label: '${strings.model3dLabel}, '
                    '${outside ? strings.model3dOutside : strings.floorName(labelled.level)}',
                image: true,
                child: SizedBox.square(
                  dimension: side,
                  child: Listener(
                    onPointerDown: _onPointerDown,
                    onPointerUp: _onPointerUp,
                    onPointerCancel: (PointerCancelEvent e) =>
                        _downs.remove(e.pointer),
                    child: RawGestureDetector(
                      gestures: <Type, GestureRecognizerFactory>{
                        _EagerScaleGestureRecognizer:
                            GestureRecognizerFactoryWithHandlers<
                                _EagerScaleGestureRecognizer>(
                          _EagerScaleGestureRecognizer.new,
                          (_EagerScaleGestureRecognizer recognizer) =>
                              recognizer
                                ..onStart = _onScaleStart
                                ..onUpdate = _onScaleUpdate,
                        ),
                      },
                      child: RepaintBoundary(
                        key: widget.pictureKey,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: CustomPaint(
                            size: Size.square(side),
                            painter: House3dPainter(
                              model: _model,
                              boxes: boxes,
                              camera: _camera,
                              labels: outside
                                  ? const <PlanRoom>[]
                                  : labelled.rooms,
                              labelLevel: labelled.level,
                              strings: strings,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  /// The floor switch's value for "every floor".
  static const int _allFloors = -1;

  /// One line, shrunk to fit: the switches must hold at 320 dp and a large
  /// text size.
  static Widget _fitted(String text) => FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(text, maxLines: 1),
      );
}

/// Takes every touch that starts on the drawing: turning the house is the
/// point of it, and the page's scrolling would otherwise win every upward
/// or downward drag. The page still scrolls from everywhere else.
class _EagerScaleGestureRecognizer extends ScaleGestureRecognizer {
  @override
  void addAllowedPointer(PointerDownEvent event) {
    super.addAllowedPointer(event);
    resolve(GestureDisposition.accepted);
  }
}

/// A point in feet.
@immutable
class _V3 {
  const _V3(this.x, this.y, this.z);

  final double x;
  final double y;
  final double z;

  _V3 operator +(_V3 o) => _V3(x + o.x, y + o.y, z + o.z);
  _V3 operator -(_V3 o) => _V3(x - o.x, y - o.y, z - o.z);
  _V3 operator *(double s) => _V3(x * s, y * s, z * s);
  double dot(_V3 o) => x * o.x + y * o.y + z * o.z;
  _V3 cross(_V3 o) =>
      _V3(y * o.z - z * o.y, z * o.x - x * o.z, x * o.y - y * o.x);
  double get length => math.sqrt(dot(this));
  _V3 get unit => this * (1 / length);
  double at(int axis) => axis == 0 ? x : (axis == 1 ? y : z);
}

/// A perspective camera on a sphere around what is shown.
class _Projection {
  factory _Projection(Size size, House3dCamera camera, List<HouseBox> boxes) {
    double x0 = 0, y0 = 0, z0 = 0, x1 = 1, y1 = 1, z1 = 1;
    if (boxes.isNotEmpty) {
      x0 = boxes.map((HouseBox b) => b.x0).reduce(math.min);
      y0 = boxes.map((HouseBox b) => b.y0).reduce(math.min);
      z0 = boxes.map((HouseBox b) => b.z0).reduce(math.min);
      x1 = boxes.map((HouseBox b) => b.x1).reduce(math.max);
      y1 = boxes.map((HouseBox b) => b.y1).reduce(math.max);
      z1 = boxes.map((HouseBox b) => b.z1).reduce(math.max);
    }
    final _V3 target = _V3((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2);
    final double radius =
        _V3(x1 - x0, y1 - y0, z1 - z0).length / 2 * _framing;
    final double distance = radius / math.sin(_halfFov);
    final _V3 toEye = _V3(
      math.sin(camera.yaw) * math.cos(camera.pitch),
      -math.cos(camera.yaw) * math.cos(camera.pitch),
      math.sin(camera.pitch),
    );
    final _V3 eye = target + toEye * distance;
    final _V3 forward = (target - eye).unit;
    final _V3 right = forward.cross(const _V3(0, 0, 1)).unit;
    final _V3 up = right.cross(forward);
    final double focal =
        size.shortestSide / 2 / math.tan(_halfFov) * camera.zoom;
    return _Projection._(eye, forward, right, up, focal, size.center(Offset.zero));
  }

  _Projection._(
    this.eye,
    this._forward,
    this._right,
    this._up,
    this._focal,
    this._centre,
  );

  /// A slight perspective: a narrow lens from far away.
  static const double _halfFov = 0.33;

  /// A margin around the house, as a share of its size.
  static const double _framing = 1.05;

  /// Nearer than this, a point is not drawn in front of the lens.
  static const double _near = 0.1;

  final _V3 eye;
  final _V3 _forward;
  final _V3 _right;
  final _V3 _up;
  final double _focal;
  final Offset _centre;

  Offset project(_V3 p) {
    final _V3 v = p - eye;
    final double depth = math.max(_near, v.dot(_forward));
    return _centre +
        Offset(v.dot(_right) / depth * _focal, -v.dot(_up) / depth * _focal);
  }
}

/// Draws boxes back to front, each face shaded by a fixed light, so the
/// sides of the house read differently from its top.
class House3dPainter extends CustomPainter {
  House3dPainter({
    required this.model,
    required this.boxes,
    required this.camera,
    required this.labels,
    required this.labelLevel,
    required this.strings,
  });

  final House3dModel model;
  final List<HouseBox> boxes;
  final House3dCamera camera;

  /// The rooms named on their floors; none outside.
  final List<PlanRoom> labels;
  final int labelLevel;
  final HouseStrings strings;

  static const Color _sky = Color(0xFFF3F6FA);
  static const Color _ground = Color(0xFFE4EBDD);
  static const Color _road = Color(0xFFB8BDC4);
  static const Color _roadLine = Color(0xFFF8FAFC);
  static const Color _ink = Color(0xFF111827);
  static const Color _edge = Color(0x40111827);
  static const Color _slabEdge = Color(0xFFD9D4CC);

  /// The light comes from above, the road side and the left.
  static final _V3 _light = const _V3(-0.45, -0.65, 0.9).unit;

  /// Around the plot, and the road in front of it, in feet.
  static const double _groundMargin = 5;
  static const double _roadFrom = 2;
  static const double _roadDepth = 10;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = _sky);
    final _Projection view = _Projection(size, camera, boxes);
    _paintGround(canvas, view);

    final Map<HouseBox, List<HouseFace>> faces = model.facesOf(boxes);
    final Paint fill = Paint()..isAntiAlias = true;
    final Paint edge = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.6
      ..color = _edge;
    for (final HouseBox box in _backToFront(view)) {
      for (final HouseFace face in faces[box] ?? const <HouseFace>[]) {
        // A floor's top is the room's colour; its edges are the concrete
        // slab, seen from outside between the storeys.
        final Color base = box.kind == HouseBoxKind.floor && face.axis != 2
            ? _slabEdge
            : colourOf(box);
        final double side =
            face.positive ? box.max(face.axis) : box.min(face.axis);
        final double eye = view.eye.at(face.axis);
        // Turned away from the camera.
        if (face.positive ? eye <= side : eye >= side) continue;
        final Path path = _facePath(view, box, face);
        fill.color = _shaded(base, face);
        canvas.drawPath(path, fill);
        canvas.drawPath(path, edge);
      }
    }
    if (labels.isNotEmpty) _paintLabels(canvas, view);
  }

  void _paintGround(Canvas canvas, _Projection view) {
    Path quad(double x0, double y0, double x1, double y1) => Path()
      ..addPolygon(<Offset>[
        view.project(_V3(x0, y0, 0)),
        view.project(_V3(x1, y0, 0)),
        view.project(_V3(x1, y1, 0)),
        view.project(_V3(x0, y1, 0)),
      ], true);
    final double w = model.widthFt;
    final double l = model.lengthFt;
    const double m = _groundMargin;
    canvas
      ..drawPath(
        quad(-m, -_roadFrom, w + m, l + m),
        Paint()..color = _ground,
      )
      ..drawPath(
        quad(-m, -_roadFrom - _roadDepth, w + m, -_roadFrom),
        Paint()..color = _road,
      );
    // The road's middle line, in dashes.
    const double dash = 2.5;
    final double middle = -_roadFrom - _roadDepth / 2;
    final Paint line = Paint()
      ..color = _roadLine
      ..strokeWidth = 1.5;
    for (double x = -m; x + dash <= w + m; x += dash * 2) {
      canvas.drawLine(
        view.project(_V3(x, middle, 0)),
        view.project(_V3(x + dash, middle, 0)),
        line,
      );
    }
  }

  /// Every box, ordered so a box is drawn before any it may hide behind.
  ///
  /// For two boxes that do not overlap there is a plane between them; the
  /// one on the camera's side of it can hide the other, never the other way
  /// round. Boxes whose pictures do not overlap are left in any order, and
  /// a tie the rule leaves open goes to the farther box.
  List<HouseBox> _backToFront(_Projection view) {
    final int n = boxes.length;
    final List<Rect> extent = <Rect>[
      for (final HouseBox b in boxes) _screenBounds(view, b),
    ];
    final List<double> distance = <double>[
      for (final HouseBox b in boxes)
        (_V3((b.x0 + b.x1) / 2, (b.y0 + b.y1) / 2, (b.z0 + b.z1) / 2) -
                view.eye)
            .length,
    ];
    final List<List<int>> after = List<List<int>>.generate(n, (int _) => <int>[]);
    final List<int> waiting = List<int>.filled(n, 0);
    for (int i = 0; i < n; i++) {
      for (int j = i + 1; j < n; j++) {
        if (!extent[i].overlaps(extent[j])) continue;
        final int order = _order(boxes[i], boxes[j], view.eye);
        if (order < 0) {
          after[i].add(j);
          waiting[j] += 1;
        } else if (order > 0) {
          after[j].add(i);
          waiting[i] += 1;
        }
      }
    }
    final List<bool> done = List<bool>.filled(n, false);
    final List<HouseBox> out = <HouseBox>[];
    for (int k = 0; k < n; k++) {
      // The farthest box that waits for nothing; in a loop the rule cannot
      // settle, the farthest of those waiting least.
      int pick = -1;
      for (int i = 0; i < n; i++) {
        if (done[i]) continue;
        if (pick < 0 ||
            waiting[i] < waiting[pick] ||
            (waiting[i] == waiting[pick] && distance[i] > distance[pick])) {
          pick = i;
        }
      }
      done[pick] = true;
      out.add(boxes[pick]);
      for (final int j in after[pick]) {
        waiting[j] -= 1;
      }
    }
    return out;
  }

  /// -1 when [a] is to be drawn first, 1 when [b] is, 0 when neither can
  /// hide the other or the planes between them do not say.
  ///
  /// [a] cannot hide [b] when a plane between them has [b] and the camera
  /// on the same side. Every axis is asked: two boxes apart on two axes can
  /// each be "behind" on one, and taking the first answer would make loops.
  static int _order(HouseBox a, HouseBox b, _V3 eye) {
    bool aBehind = false;
    bool bBehind = false;
    for (int axis = 0; axis < 3; axis++) {
      final double e = eye.at(axis);
      if (a.max(axis) <= b.min(axis) + _touch) {
        if (e >= b.min(axis)) aBehind = true;
        if (e <= a.max(axis)) bBehind = true;
      } else if (b.max(axis) <= a.min(axis) + _touch) {
        if (e >= a.min(axis)) bBehind = true;
        if (e <= b.max(axis)) aBehind = true;
      }
    }
    if (aBehind == bBehind) return 0;
    return aBehind ? -1 : 1;
  }

  /// Boxes this close count as touching.
  static const double _touch = 0.001;

  static Rect _screenBounds(_Projection view, HouseBox b) {
    double left = double.infinity, top = double.infinity;
    double right = -double.infinity, bottom = -double.infinity;
    for (final double x in <double>[b.x0, b.x1]) {
      for (final double y in <double>[b.y0, b.y1]) {
        for (final double z in <double>[b.z0, b.z1]) {
          final Offset p = view.project(_V3(x, y, z));
          left = math.min(left, p.dx);
          top = math.min(top, p.dy);
          right = math.max(right, p.dx);
          bottom = math.max(bottom, p.dy);
        }
      }
    }
    return Rect.fromLTRB(left, top, right, bottom);
  }

  static Path _facePath(_Projection view, HouseBox box, HouseFace face) {
    final int u = (face.axis + 1) % 3;
    final int v = (face.axis + 2) % 3;
    final double w = face.positive ? box.max(face.axis) : box.min(face.axis);
    _V3 point(double a, double b) {
      final List<double> c = <double>[0, 0, 0];
      c[face.axis] = w;
      c[u] = a;
      c[v] = b;
      return _V3(c[0], c[1], c[2]);
    }

    return Path()
      ..addPolygon(<Offset>[
        view.project(point(box.min(u), box.min(v))),
        view.project(point(box.max(u), box.min(v))),
        view.project(point(box.max(u), box.max(v))),
        view.project(point(box.min(u), box.max(v))),
      ], true);
  }

  static Color _shaded(Color base, HouseFace face) {
    final double sign = face.positive ? 1 : -1;
    final double lit = math.max(0, _light.at(face.axis) * sign);
    // Never black: a face in shade is still the colour it is.
    final double brightness = 0.7 + 0.3 * lit;
    return Color.from(
      alpha: base.a,
      red: base.r * brightness,
      green: base.g * brightness,
      blue: base.b * brightness,
    );
  }

  /// Floors in a pastel per kind of room; walls in plaster; glass in sky.
  static Color colourOf(HouseBox box) => switch (box.kind) {
        HouseBoxKind.floor => roomColour(box.roomType),
        HouseBoxKind.wall => const Color(0xFFF7F4EE),
        HouseBoxKind.glass => const Color(0xCC9CC8E6),
        HouseBoxKind.stairs => const Color(0xFFD3CBC0),
        HouseBoxKind.roof => const Color(0xFFDAD5CD),
        HouseBoxKind.parapet => const Color(0xFFEDE8E0),
        HouseBoxKind.step => const Color(0xFFBDB4A8),
      };

  /// The server's room kinds; a kind this version does not know is grey.
  static Color roomColour(String? type) => switch (type) {
        'living' => const Color(0xFFF6E6C6),
        'dining' => const Color(0xFFF8DCC8),
        'kitchen' => const Color(0xFFFBE7A9),
        'bedroom' => const Color(0xFFD8E6F5),
        'master_bedroom' => const Color(0xFFC9DAF1),
        'toilet' => const Color(0xFFD3EFEC),
        'pooja' => const Color(0xFFFFDDB0),
        'parking' => const Color(0xFFDEDEDE),
        'store' => const Color(0xFFE7DFD5),
        'utility' => const Color(0xFFE1E8D8),
        'balcony' => const Color(0xFFDCEFD3),
        'study' => const Color(0xFFE4DAF3),
        'lounge' => const Color(0xFFF3E0EA),
        'shop' => const Color(0xFFF3DCCF),
        'stairs' => const Color(0xFFE2DDD6),
        _ => const Color(0xFFEAEAEA),
      };

  /// Each room's name on its floor, sized to the room as it is seen now,
  /// as the plan drawing sizes its words ([roomLabelFontSize]).
  void _paintLabels(Canvas canvas, _Projection view) {
    final List<PlanRoom> insets =
        labels.where((PlanRoom r) => r.inset).toList();
    final double floorZ = House3dModel.floorTop(labelLevel);
    for (final PlanRoom room in labels) {
      double y1 = room.y + room.depth;
      if (!room.inset) {
        // Boxed-in rooms sit at the back, as in the plan drawing.
        for (final PlanRoom inset in insets) {
          final bool overlaps = inset.x < room.x + room.width &&
              room.x < inset.x + inset.width &&
              inset.y < y1 &&
              room.y < inset.y + inset.depth;
          if (overlaps) y1 = math.min(y1, inset.y);
        }
      }
      final double cx = room.x + room.width / 2;
      final double cy = (room.y + y1) / 2;
      final Offset centre = view.project(_V3(cx, cy, floorZ));
      final Offset left = view.project(_V3(room.x, cy, floorZ));
      final Offset right = view.project(_V3(room.x + room.width, cy, floorZ));
      final Offset front = view.project(_V3(cx, room.y, floorZ));
      final Offset back = view.project(_V3(cx, y1, floorZ));
      final double across = math.max(
        (right.dx - left.dx).abs(),
        (back.dx - front.dx).abs(),
      );
      final double deep = math.max(
        (right.dy - left.dy).abs(),
        (back.dy - front.dy).abs(),
      );
      final double maxWidth = across * 0.85;
      if (maxWidth < 22) continue;
      final String name = strings.roomName(room);
      final double fontSize = roomLabelFontSize(
        name,
        base: (math.min(across, deep * 2) / 5).clamp(7, 12).toDouble(),
        maxWidth: maxWidth - 6,
      );
      // A room too narrow for its longest word even at the smallest size
      // gets no name: a word broken in the middle reads worse than none.
      if (!roomLabelWordsFit(name, fontSize: fontSize, maxWidth: maxWidth - 6)) {
        continue;
      }
      final TextPainter text = TextPainter(
        text: TextSpan(
          text: name,
          style: TextStyle(
            color: _ink,
            fontSize: fontSize,
            fontWeight: FontWeight.w600,
            height: 1.15,
          ),
        ),
        textAlign: TextAlign.center,
        textDirection: TextDirection.ltr,
        maxLines: 2,
        ellipsis: '…',
      )..layout(maxWidth: maxWidth - 6);
      final Rect box = Rect.fromCenter(
        center: centre,
        width: text.width + 6,
        height: text.height + 2,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(box, const Radius.circular(4)),
        Paint()..color = const Color(0xD9FFFFFF),
      );
      text
        ..paint(canvas, box.topLeft + const Offset(3, 1))
        ..dispose();
    }
  }

  @override
  bool shouldRepaint(House3dPainter oldDelegate) =>
      oldDelegate.camera != camera ||
      oldDelegate.boxes != boxes ||
      oldDelegate.labels != labels ||
      oldDelegate.strings != strings ||
      oldDelegate.model != model;
}
