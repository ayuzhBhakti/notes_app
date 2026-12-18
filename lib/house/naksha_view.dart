import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'house_models.dart';
import 'house_strings.dart';

/// The smallest room-name size worth drawing.
const double kMinRoomLabelFontSize = 5.5;

/// The width of [name]'s widest word at [fontSize], as room names are drawn.
double _widestWord(String name, double fontSize) {
  double widest = 0;
  for (final String word in name.split(RegExp(r'\s+'))) {
    if (word.isEmpty) continue;
    final TextPainter painter = TextPainter(
      text: TextSpan(
        text: word,
        style: TextStyle(fontSize: fontSize, fontWeight: FontWeight.w600),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    widest = math.max(widest, painter.width);
    painter.dispose();
  }
  return widest;
}

/// Whether every word of [name] fits on a line of [maxWidth] at [fontSize].
/// When it does not, a room's name is left out rather than broken inside a
/// word (the 3D view's narrow rooms, 2026-12-17).
bool roomLabelWordsFit(
  String name, {
  required double fontSize,
  required double maxWidth,
}) =>
    _widestWord(name, fontSize) <= maxWidth;

/// The font size for a room's name: [base], made smaller until its longest
/// word fits on one line in [maxWidth], so a long word (Tamil, Malayalam,
/// Telugu, Kannada names are long) wraps between words, never inside one.
double roomLabelFontSize(
  String name, {
  required double base,
  required double maxWidth,
}) {
  final double widest = _widestWord(name, base);
  if (widest <= maxWidth || widest == 0) return base;
  // Text width scales with the font size; floor() keeps a hair of margin.
  final double fitted = (base * maxWidth / widest * 10).floor() / 10;
  return math.max(kMinRoomLabelFontSize, fitted);
}

/// 12' for a whole number of feet, 12'6" for a half: how the plan drawing
/// and the house pack write a length.
String feetLabel(double value) {
  final int whole = value.floor();
  final int inches = ((value - whole) * 12).round();
  if (inches == 0) return "$whole'";
  if (inches == 12) return "${whole + 1}'";
  return "$whole'$inches\"";
}

/// One floor of a plan, drawn to scale: walls, doors, each room's name and
/// size, the plot's two measurements, and the road along the bottom.
///
/// The server gives rooms in feet with the road at y = 0; a plan is read with
/// the road at the bottom, so the drawing turns y upside down.
class NakshaView extends StatelessWidget {
  const NakshaView({
    super.key,
    required this.naksha,
    required this.floor,
    required this.strings,
    this.compact = false,
  });

  final Naksha naksha;
  final PlanFloor floor;
  final HouseStrings strings;

  /// A thumbnail: walls only, no words.
  final bool compact;

  @override
  Widget build(BuildContext context) => AspectRatio(
        aspectRatio: NakshaPainter.aspectRatio(naksha, compact: compact),
        child: CustomPaint(
          painter: NakshaPainter(
            naksha: naksha,
            floor: floor,
            strings: strings,
            compact: compact,
          ),
        ),
      );
}

/// Always ink on white paper, whatever the app's theme: it is a drawing, and
/// it is shared as one.
class NakshaPainter extends CustomPainter {
  const NakshaPainter({
    required this.naksha,
    required this.floor,
    required this.strings,
    this.compact = false,
  });

  final Naksha naksha;
  final PlanFloor floor;
  final HouseStrings strings;
  final bool compact;

  static const Color _paper = Colors.white;
  static const Color _ink = Color(0xFF111827);
  static const Color _faint = Color(0xFF6B7280);
  static const Color _insetFill = Color(0xFFF3F4F6);

  /// Room for the measurements and the road, as a share of the drawing's
  /// shorter side. A thumbnail has neither.
  static const double _marginShare = 0.11;
  static const double _compactMarginShare = 0.04;

  /// A door's opening, in feet.
  static const double _doorFt = kDoorWidthFt;

  /// The paper's shape for [naksha]: the plot's, plus the margins.
  static double aspectRatio(Naksha naksha, {bool compact = false}) {
    final double margin = compact ? _compactMarginShare : _marginShare;
    final double shorter = math.min(naksha.widthFt, naksha.lengthFt);
    final double pad = shorter * margin * 2 / (1 - margin * 2);
    return (naksha.widthFt + pad) / (naksha.lengthFt + pad);
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = _paper);
    final double margin =
        math.min(size.width, size.height) * (compact ? _compactMarginShare : _marginShare);
    final double scale = math.min(
      (size.width - margin * 2) / naksha.widthFt,
      (size.height - margin * 2) / naksha.lengthFt,
    );
    final Offset origin = Offset(
      (size.width - naksha.widthFt * scale) / 2,
      (size.height - naksha.lengthFt * scale) / 2,
    );
    // Feet to pixels, with the road (y = 0) at the bottom.
    Offset at(double x, double y) => Offset(
          origin.dx + x * scale,
          origin.dy + (naksha.lengthFt - y) * scale,
        );
    Rect rectOf(PlanRoom room) => Rect.fromPoints(
          at(room.x, room.y + room.depth),
          at(room.x + room.width, room.y),
        );

    final double wall = math.max(1, scale * 0.18);
    final Paint innerWall = Paint()
      ..color = _ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = wall;
    final Paint outerWall = Paint()
      ..color = _ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = wall * 2;

    final List<PlanRoom> rooms =
        floor.rooms.where((PlanRoom r) => !r.inset).toList();
    final List<PlanRoom> insets =
        floor.rooms.where((PlanRoom r) => r.inset).toList();

    for (final PlanRoom room in rooms) {
      canvas.drawRect(rectOf(room), innerWall);
    }
    // A boxed-in room is drawn over the room it stands in.
    for (final PlanRoom inset in insets) {
      canvas
        ..drawRect(rectOf(inset), Paint()..color = _insetFill)
        ..drawRect(rectOf(inset), innerWall);
    }
    canvas.drawRect(
      Rect.fromPoints(at(0, naksha.lengthFt), at(naksha.widthFt, 0)),
      outerWall,
    );

    for (final PlanDoor door in floor.doors) {
      _paintDoor(canvas, door, at, scale, wall);
    }
    if (compact) return;

    for (final PlanRoom room in rooms) {
      _paintLabel(canvas, room, _labelArea(room, insets, rectOf));
    }
    for (final PlanRoom inset in insets) {
      _paintLabel(canvas, inset, rectOf(inset));
    }
    _paintMeasurements(canvas, size, origin, scale, margin);
  }

  /// The gap of a door in its wall, and the leaf standing open: to the right
  /// or away from the road, and the other way only where that would draw
  /// its swing outside the house.
  void _paintDoor(
    Canvas canvas,
    PlanDoor door,
    Offset Function(double x, double y) at,
    double scale,
    double wall,
  ) {
    const double half = _doorFt / 2;
    // In feet: the two ends of the gap, and where the open leaf ends.
    final Offset hingeFt = door.vertical
        ? Offset(door.x, door.y - half)
        : Offset(door.x - half, door.y);
    final Offset latchFt = door.vertical
        ? Offset(door.x, door.y + half)
        : Offset(door.x + half, door.y);
    final Offset openFt = door.vertical
        ? hingeFt +
            Offset(door.x + _doorFt <= naksha.widthFt ? _doorFt : -_doorFt, 0)
        : hingeFt +
            Offset(0, door.y + _doorFt <= naksha.lengthFt ? _doorFt : -_doorFt);
    final Offset hinge = at(hingeFt.dx, hingeFt.dy);
    final Offset latch = at(latchFt.dx, latchFt.dy);
    final Offset open = at(openFt.dx, openFt.dy);

    canvas.drawLine(
      hinge,
      latch,
      Paint()
        ..color = _paper
        ..strokeWidth = wall * (door.entrance ? 3 : 1.6),
    );
    final Paint leaf = Paint()
      ..color = _ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(0.8, wall * 0.5);
    canvas.drawLine(hinge, open, leaf);
    // The quarter circle the leaf sweeps, from shut to open.
    final double shut = (latch - hinge).direction;
    double sweep = (open - hinge).direction - shut;
    if (sweep > math.pi) sweep -= math.pi * 2;
    if (sweep < -math.pi) sweep += math.pi * 2;
    canvas.drawArc(
      Rect.fromCircle(center: hinge, radius: _doorFt * scale),
      shut,
      sweep,
      false,
      leaf..color = _faint,
    );
  }

  /// Where a room's words go: the part of it no boxed-in room covers.
  Rect _labelArea(
    PlanRoom room,
    List<PlanRoom> insets,
    Rect Function(PlanRoom room) rectOf,
  ) {
    Rect area = rectOf(room);
    for (final PlanRoom inset in insets) {
      final Rect box = rectOf(inset);
      if (!area.overlaps(box)) continue;
      // Boxed-in rooms sit at the back, which is the top of the drawing.
      area = Rect.fromLTRB(area.left, math.max(area.top, box.bottom), area.right, area.bottom);
    }
    return area;
  }

  void _paintLabel(Canvas canvas, PlanRoom room, Rect area) {
    final double fontSize = roomLabelFontSize(
      strings.roomName(room),
      base: (math.min(area.width, area.height) / 5).clamp(6, 13),
      maxWidth: math.max(0, area.width - 4),
    );
    final String size = '${feetLabel(room.width)} × ${feetLabel(room.depth)}';
    final TextPainter text = TextPainter(
      text: TextSpan(
        style: TextStyle(color: _ink, fontSize: fontSize, height: 1.25),
        children: <TextSpan>[
          TextSpan(
            text: strings.roomName(room),
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          TextSpan(
            text: '\n$size',
            style: TextStyle(color: _faint, fontSize: fontSize * 0.85),
          ),
        ],
      ),
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
      maxLines: 3,
      ellipsis: '…',
    )..layout(maxWidth: math.max(0, area.width - 4));
    // Too small to read is worse than no words.
    if (text.height > area.height - 2 || area.width < 18) {
      text.dispose();
      return;
    }
    text
      ..paint(canvas, area.center - Offset(text.width / 2, text.height / 2))
      ..dispose();
  }

  /// The plot's width along the top, its depth down the left, and the road.
  void _paintMeasurements(
    Canvas canvas,
    Size size,
    Offset origin,
    double scale,
    double margin,
  ) {
    final double fontSize = (margin * 0.42).clamp(8, 14);
    TextPainter words(String value, {bool bold = false}) => TextPainter(
          text: TextSpan(
            text: value,
            style: TextStyle(
              color: bold ? _ink : _faint,
              fontSize: fontSize,
              fontWeight: bold ? FontWeight.w600 : FontWeight.w400,
              letterSpacing: bold ? 1.5 : 0,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();

    final double plotWidth = naksha.widthFt * scale;
    final double plotDepth = naksha.lengthFt * scale;

    final TextPainter width = words(feetLabel(naksha.widthFt));
    width
      ..paint(
        canvas,
        Offset(
          origin.dx + (plotWidth - width.width) / 2,
          origin.dy - margin / 2 - width.height / 2,
        ),
      )
      ..dispose();

    final TextPainter depth = words(feetLabel(naksha.lengthFt));
    canvas
      ..save()
      ..translate(origin.dx - margin / 2, origin.dy + plotDepth / 2)
      ..rotate(-math.pi / 2);
    depth
      ..paint(canvas, Offset(-depth.width / 2, -depth.height / 2))
      ..dispose();
    canvas.restore();

    final TextPainter road = words(strings.road, bold: true);
    road
      ..paint(
        canvas,
        Offset(
          origin.dx + (plotWidth - road.width) / 2,
          origin.dy + plotDepth + margin / 2 - road.height / 2,
        ),
      )
      ..dispose();
  }


  @override
  bool shouldRepaint(NakshaPainter oldDelegate) =>
      oldDelegate.naksha != naksha ||
      oldDelegate.floor != floor ||
      oldDelegate.strings != strings ||
      oldDelegate.compact != compact;
}

/// The plan of [floor] as a PNG, for sharing.
///
/// Drawn as it is on a phone ([_shareLongSide] logical pixels on its longer
/// side) and enlarged [_shareScale] times: the painter sizes its words for a
/// screen, so drawing straight onto a large canvas would leave them a quarter
/// of the size they are read at.
Future<Uint8List> nakshaPng({
  required Naksha naksha,
  required PlanFloor floor,
  required HouseStrings strings,
}) async {
  final double ratio = NakshaPainter.aspectRatio(naksha);
  final Size size = ratio >= 1
      ? Size(_shareLongSide, _shareLongSide / ratio)
      : Size(_shareLongSide * ratio, _shareLongSide);
  final ui.PictureRecorder recorder = ui.PictureRecorder();
  final Canvas canvas = Canvas(recorder)..scale(_shareScale);
  NakshaPainter(naksha: naksha, floor: floor, strings: strings)
      .paint(canvas, size);
  final ui.Picture picture = recorder.endRecording();
  ui.Image? image;
  try {
    image = await picture.toImage(
      (size.width * _shareScale).round(),
      (size.height * _shareScale).round(),
    );
    final ByteData? bytes =
        await image.toByteData(format: ui.ImageByteFormat.png);
    if (bytes == null) throw StateError('The plan could not be drawn');
    return bytes.buffer.asUint8List();
  } finally {
    picture.dispose();
    image?.dispose();
  }
}

const double _shareLongSide = 420;
const double _shareScale = 4;
