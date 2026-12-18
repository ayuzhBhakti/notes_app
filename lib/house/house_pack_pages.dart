import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'house_3d_model.dart';
import 'house_3d_view.dart';
import 'house_models.dart';
import 'house_strings.dart';
import 'naksha_view.dart';

/// The house pack's pages, drawn by Flutter itself (its text engine shapes
/// every Indian script the app speaks; PDF libraries do not). Each page is an
/// A4 sheet of [kPackPageSize] logical pixels, recorded onto a canvas and
/// later turned into a picture [kPackScale] times as large.
///
/// The pages, in order: a cover (the details and a large 3D view from the
/// road), the house from two more sides, one page per floor (its plan, the
/// 3D view inside it and its rooms), and the cost when there is one. Every
/// page ends with the plan's concept note (AGENT_CONTEXT rule 32), the cost
/// page also with the estimate note, then "Made with …" and its number.

/// A4 (1 : 1.414) in logical pixels.
const Size kPackPageSize = Size(620, 877);

/// 1240 × 1754 pixels: about 150 dots an inch on A4.
const double kPackScale = 2;

/// One row of a floor's room table, in the order of the plan.
@immutable
class HousePackRoomRow {
  const HousePackRoomRow({
    required this.name,
    required this.size,
    required this.area,
  });

  final String name;

  /// Width × depth, as the plan writes lengths: `12' × 10'6"`.
  final String size;

  /// Square feet, rounded, with its unit.
  final String area;
}

/// [floor]'s rooms as the pack lists them: every room the plan has, boxed-in
/// ones too, in the plan's own order. Open ground (lawn, open space,
/// terrace) and passages are not rooms and are left out (2026-12-17).
List<HousePackRoomRow> housePackRooms(PlanFloor floor, HouseStrings strings) =>
    <HousePackRoomRow>[
      for (final PlanRoom room in floor.rooms)
        if (!kOpenGround.contains(room.type) && room.type != 'passage')
        HousePackRoomRow(
          name: strings.roomName(room),
          size: '${feetLabel(room.width)} × ${feetLabel(room.depth)}',
          area: '${groupedIndian((room.width * room.depth).round())} '
              '${strings.sqft}',
        ),
    ];

enum _PageKind { cover, sides, floor, cost }

/// Draws the pack of one plot, page by page.
class HousePackLayout {
  HousePackLayout({
    required this.session,
    required this.naksha,
    required this.strings,
    required this.appName,
    required this.date,
    this.logo,
  }) : model = House3dModel.fromNaksha(naksha);

  final HouseSession session;
  final Naksha naksha;
  final HouseStrings strings;
  final String appName;

  /// The day the pack was made, as written on the cover.
  final DateTime date;
  final ui.Image? logo;
  final House3dModel model;

  /// The floors, lowest first.
  late final List<PlanFloor> floors = <PlanFloor>[...naksha.floors]
    ..sort((PlanFloor a, PlanFloor b) => a.level.compareTo(b.level));

  /// Cover and sides, a page per floor, and the cost when there is one.
  int get pageCount => 2 + floors.length + (session.kharcha == null ? 0 : 1);

  /// The yaw of the two extra outside views: from behind on the left, and
  /// from the right a little towards the road. The road side is yaw 0.
  static const double backLeftYaw = -2.5;
  static const double rightYaw = 1.3;

  _PageKind _kindOf(int index) {
    if (index == 0) return _PageKind.cover;
    if (index == 1) return _PageKind.sides;
    if (index < 2 + floors.length) return _PageKind.floor;
    return _PageKind.cost;
  }

  /// Draws page [index] (from 0) onto [canvas], in logical pixels. Returns
  /// false when something did not fit on it (it is then cut off, not
  /// spilled onto the footer).
  bool paintPage(Canvas canvas, int index) {
    final _Sheet sheet = _Sheet(canvas, this, index);
    switch (_kindOf(index)) {
      case _PageKind.cover:
        _cover(sheet);
      case _PageKind.sides:
        _sides(sheet);
      case _PageKind.floor:
        _floor(sheet, floors[index - 2]);
      case _PageKind.cost:
        _cost(sheet, session.kharcha!);
    }
    return !sheet.overflowed;
  }

  /// Page [index] as a picture of [kPackPageSize] × [kPackScale] pixels.
  ui.Picture record(int index) {
    final ui.PictureRecorder recorder = ui.PictureRecorder();
    final Canvas canvas = Canvas(recorder)..scale(kPackScale);
    paintPage(canvas, index);
    return recorder.endRecording();
  }

  String get _plotLine {
    final HouseForm form = session.form;
    return '${form.widthFt} × ${form.lengthFt} ${strings.feet} · '
        '${form.floorsLabel} · ${strings.qualities[form.quality]}';
  }

  void _cover(_Sheet sheet) {
    final HouseForm form = session.form;
    final Kharcha? kharcha = session.kharcha;
    sheet
      ..text(strings.packTitle, size: 26, weight: FontWeight.w700)
      ..gap(4)
      ..text(strings.packSubtitle, size: 11.5, color: _Sheet.faint, maxLines: 3)
      ..gap(16)
      ..details(<(String, String)>[
        (strings.packPincode, form.pincode),
        (strings.packPlotSize, '${form.widthFt} × ${form.lengthFt} ${strings.feet}'),
        (strings.statFloors, form.floorsLabel),
        (strings.fieldQuality, strings.qualities[form.quality] ?? ''),
        (strings.packDate, _day(date)),
        if (kharcha != null) (strings.estimate, strings.money(kharcha.total)),
      ]);
    if (kharcha == null) {
      sheet
        ..gap(6)
        ..text(strings.packNoCost, size: 10.5, color: _Sheet.faint, maxLines: 3);
    }
    sheet.gap(16);
    final double side = math.min(sheet.width, sheet.left - _Sheet.captionSpace);
    sheet.picture(
      Size(sheet.width, math.max(0, side)),
      _outside(House3dCamera.startFor(House3dMode.outside)),
      caption: strings.packFront,
    );
  }

  void _sides(_Sheet sheet) {
    sheet
      ..text(strings.packMoreSides, size: 18, weight: FontWeight.w700)
      ..gap(12);
    final double each =
        (sheet.left - _Sheet.captionSpace * 2 - _Sheet.blockGap) / 2;
    final Size size = Size(sheet.width, math.max(0, each));
    sheet
      ..picture(
        size,
        _outside(const House3dCamera(
          yaw: backLeftYaw,
          pitch: House3dCamera.outsidePitch,
        )),
        caption: strings.packBackLeft,
      )
      ..gap(_Sheet.blockGap)
      ..picture(
        size,
        _outside(const House3dCamera(
          yaw: rightYaw,
          pitch: House3dCamera.outsidePitch,
        )),
        caption: strings.packRight,
      );
  }

  /// The side of a floor's 3D view, beside its room table.
  static const double _insideSide = 232;

  /// A floor's plan is never drawn shorter than this, however tall the
  /// rest of its page.
  static const double _planMinHeight = 200;

  void _floor(_Sheet sheet, PlanFloor floor) {
    sheet
      ..text(strings.floorName(floor.level), size: 18, weight: FontWeight.w700)
      ..gap(10);
    final double ratio = NakshaPainter.aspectRatio(naksha);
    // As tall as the page allows once the 3D view and its caption are under it.
    final double planMaxHeight = math.max(
      _planMinHeight,
      sheet.left -
          _Sheet.captionSpace * 2 -
          _Sheet.blockGap -
          _insideSide,
    );
    final double planWidth = math.min(sheet.width, planMaxHeight * ratio);
    sheet
      ..picture(
        Size(planWidth, planWidth / ratio),
        NakshaPainter(naksha: naksha, floor: floor, strings: strings),
        caption: strings.naksha,
      )
      ..gap(_Sheet.blockGap);

    final double top = sheet.y;
    final double side = math.min(_insideSide, sheet.left - _Sheet.captionSpace);
    final List<HouseBox> boxes =
        model.visibleBoxes(mode: House3dMode.dollhouse, upToLevel: floor.level);
    sheet.picture(
      Size.square(math.max(0, side)),
      House3dPainter(
        model: model,
        boxes: boxes,
        camera: House3dCamera.startFor(House3dMode.dollhouse),
        labels: floor.rooms,
        labelLevel: floor.level,
        strings: strings,
      ),
      caption: strings.packInside,
      align: Alignment.centerLeft,
    );
    const double gutter = 16;
    sheet
      ..y = top
      ..roomTable(
        housePackRooms(floor, strings),
        x: _Sheet.margin + side + gutter,
        width: sheet.width - side - gutter,
      );
  }

  void _cost(_Sheet sheet, Kharcha kharcha) {
    sheet
      ..text(strings.estimate, size: 18, weight: FontWeight.w700)
      ..gap(6)
      ..text(strings.money(kharcha.total), size: 30, weight: FontWeight.w700)
      ..text(
        strings.estimateRange
            .replaceFirst('{low}', strings.money(kharcha.low))
            .replaceFirst('{high}', strings.money(kharcha.high)),
        size: 11.5,
        maxLines: 2,
      )
      ..gap(14)
      ..pair(
        strings.statArea,
        '${groupedIndian(kharcha.builtUpSqft)} ${strings.sqft}',
      )
      ..pair(
        strings.statRate,
        '₹${groupedIndian(kharcha.ratePerSqft)} ${strings.perSqft}',
      )
      ..pair(strings.statFloors, session.form.floorsLabel)
      ..gap(16)
      ..text(strings.breakdown, size: 14, weight: FontWeight.w700)
      ..gap(8);
    for (final CostItem item in kharcha.items) {
      sheet
        ..pair(
          strings.costHead(item.key),
          '${strings.money(item.amount)}  ·  ${item.percent}%',
        )
        ..bar(item.percent / 100)
        ..gap(6);
    }
  }

  CustomPainter _outside(House3dCamera camera) => House3dPainter(
        model: model,
        boxes: model.visibleBoxes(
          mode: House3dMode.outside,
          upToLevel: model.topLevel,
        ),
        camera: camera,
        labels: const <PlanRoom>[],
        labelLevel: model.topLevel,
        strings: strings,
      );

  static String _day(DateTime at) {
    String two(int v) => v.toString().padLeft(2, '0');
    return '${two(at.day)}-${two(at.month)}-${at.year}';
  }
}

/// One page being drawn: its header and footer, and a cursor going down the
/// space between them. Anything that would run into the footer is cut off
/// and marks the page [overflowed].
class _Sheet {
  _Sheet(this.canvas, this.pack, this.index) {
    canvas.drawRect(Offset.zero & kPackPageSize, Paint()..color = paper);
    _header();
    _footer();
  }

  final Canvas canvas;
  final HousePackLayout pack;
  final int index;

  static const double margin = 36;
  static const double blockGap = 12;

  /// A picture's caption line and the space around it.
  static const double captionSpace = 22;

  static const Color paper = Colors.white;
  static const Color ink = Color(0xFF111827);
  static const Color faint = Color(0xFF6B7280);
  static const Color rule = Color(0xFFE5E7EB);
  static const Color accent = Color(0xFF1D4ED8);

  static const String _font = 'Poppins';
  static const double _logoSide = 24;

  double y = margin;
  late double _footerTop;
  bool overflowed = false;

  double get width => kPackPageSize.width - margin * 2;

  /// The height left above the footer.
  double get left => math.max(0, _footerTop - blockGap - y);

  TextPainter _painter(
    String text, {
    required double size,
    FontWeight weight = FontWeight.w400,
    Color color = ink,
    TextAlign align = TextAlign.start,
    required double maxWidth,
    int? maxLines,
  }) =>
      TextPainter(
        text: TextSpan(
          text: text,
          style: TextStyle(
            fontFamily: _font,
            fontSize: size,
            fontWeight: weight,
            color: color,
            height: 1.3,
          ),
        ),
        textAlign: align,
        textDirection: TextDirection.ltr,
        maxLines: maxLines,
        ellipsis: maxLines == null ? null : '…',
      )..layout(maxWidth: math.max(0, maxWidth));

  /// Draws [painter] at [at] when it fits above the footer; otherwise marks
  /// the page. Frees the painter.
  void _place(TextPainter painter, Offset at, {double? limit}) {
    if (painter.didExceedMaxLines ||
        at.dy + painter.height > (limit ?? _footerTop - blockGap) + 0.5) {
      overflowed = true;
    } else {
      painter.paint(canvas, at);
    }
    painter.dispose();
  }

  void _header() {
    double x = margin;
    final ui.Image? logo = pack.logo;
    if (logo != null) {
      paintImage(
        canvas: canvas,
        rect: Rect.fromLTWH(x, y, _logoSide, _logoSide),
        image: logo,
        filterQuality: FilterQuality.medium,
      );
      x += _logoSide + 8;
    }
    final TextPainter name = _painter(
      pack.appName,
      size: 13,
      weight: FontWeight.w700,
      maxWidth: width / 2,
      maxLines: 1,
    );
    name
      ..paint(canvas, Offset(x, y + (_logoSide - name.height) / 2))
      ..dispose();
    final TextPainter plot = _painter(
      '${pack.session.form.pincode} · ${pack._plotLine}',
      size: 9.5,
      color: faint,
      align: TextAlign.right,
      maxWidth: width / 2,
      maxLines: 1,
    );
    plot
      ..paint(
        canvas,
        Offset(margin + width - plot.width, y + (_logoSide - plot.height) / 2),
      )
      ..dispose();
    y += _logoSide + 8;
    canvas.drawLine(
      Offset(margin, y),
      Offset(margin + width, y),
      Paint()
        ..color = rule
        ..strokeWidth = 1,
    );
    y += 14;
  }

  void _footer() {
    final HouseStrings strings = pack.strings;
    final List<String> notes = <String>[
      strings.conceptNote,
      if (pack._kindOf(index) == _PageKind.cost) strings.estimateNote,
    ];
    final List<TextPainter> lines = <TextPainter>[
      for (final String note in notes)
        _painter(note, size: 8.5, color: faint, maxWidth: width, maxLines: 4),
    ];
    final TextPainter made = _painter(
      strings.shareCaption.replaceFirst('{app}', pack.appName),
      size: 8.5,
      weight: FontWeight.w600,
      maxWidth: width * 0.6,
      maxLines: 1,
    );
    final TextPainter number = _painter(
      strings.packPage
          .replaceFirst('{n}', '${index + 1}')
          .replaceFirst('{total}', '${pack.pageCount}'),
      size: 8.5,
      color: faint,
      align: TextAlign.right,
      maxWidth: width * 0.4,
      maxLines: 1,
    );
    final double notesHeight =
        lines.fold(0.0, (double sum, TextPainter p) => sum + p.height + 2);
    final double bottom = kPackPageSize.height - margin;
    _footerTop = bottom - made.height - 6 - notesHeight - 10;
    canvas.drawLine(
      Offset(margin, _footerTop),
      Offset(margin + width, _footerTop),
      Paint()
        ..color = rule
        ..strokeWidth = 1,
    );
    double at = _footerTop + 10;
    for (final TextPainter line in lines) {
      if (line.didExceedMaxLines) overflowed = true;
      final double height = line.height;
      line
        ..paint(canvas, Offset(margin, at))
        ..dispose();
      at += height + 2;
    }
    at += 6;
    if (made.didExceedMaxLines || number.didExceedMaxLines) overflowed = true;
    made
      ..paint(canvas, Offset(margin, at))
      ..dispose();
    number
      ..paint(canvas, Offset(margin + width - number.width, at))
      ..dispose();
  }

  void gap(double height) => y += height;

  void text(
    String value, {
    required double size,
    FontWeight weight = FontWeight.w400,
    Color color = ink,
    int maxLines = 2,
  }) {
    final TextPainter painter = _painter(
      value,
      size: size,
      weight: weight,
      color: color,
      maxWidth: width,
      maxLines: maxLines,
    );
    final double height = painter.height;
    _place(painter, Offset(margin, y));
    y += height;
  }

  /// Label and value in two columns, three rows at most per column pair.
  void details(List<(String, String)> items) {
    const double columnGap = 16;
    final double column = (width - columnGap) / 2;
    for (int i = 0; i < items.length; i += 2) {
      double rowHeight = 0;
      for (int j = i; j < math.min(i + 2, items.length); j++) {
        final double x = margin + (j - i) * (column + columnGap);
        final TextPainter label = _painter(
          items[j].$1,
          size: 9.5,
          color: faint,
          maxWidth: column,
          maxLines: 2,
        );
        final TextPainter value = _painter(
          items[j].$2,
          size: 13,
          weight: FontWeight.w600,
          maxWidth: column,
          maxLines: 2,
        );
        final double labelHeight = label.height;
        final double height = labelHeight + value.height;
        _place(label, Offset(x, y));
        _place(value, Offset(x, y + labelHeight));
        rowHeight = math.max(rowHeight, height);
      }
      y += rowHeight + 10;
    }
  }

  /// [label] on the left, [value] on the right; either may take two lines.
  void pair(String label, String value) {
    final TextPainter right = _painter(
      value,
      size: 11.5,
      weight: FontWeight.w600,
      align: TextAlign.right,
      maxWidth: width * 0.55,
      maxLines: 2,
    );
    final TextPainter left = _painter(
      label,
      size: 11.5,
      color: faint,
      maxWidth: width - right.width - 12,
      maxLines: 2,
    );
    final double height = math.max(left.height, right.height);
    final double rightWidth = right.width;
    _place(left, Offset(margin, y));
    _place(right, Offset(margin + width - rightWidth, y));
    y += height + 4;
  }

  /// A thin bar, [share] of it filled: how much of the cost a head is.
  void bar(double share) {
    const double thickness = 5;
    if (y + thickness > _footerTop - blockGap) {
      overflowed = true;
      return;
    }
    final RRect track = RRect.fromRectAndRadius(
      Rect.fromLTWH(margin, y, width, thickness),
      const Radius.circular(thickness / 2),
    );
    canvas.drawRRect(track, Paint()..color = rule);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(margin, y, width * share.clamp(0, 1), thickness),
        const Radius.circular(thickness / 2),
      ),
      Paint()..color = accent,
    );
    y += thickness;
  }

  /// [painter] drawn into a box of [size] on a rounded frame, with
  /// [caption] under it.
  void picture(
    Size size,
    CustomPainter painter, {
    required String caption,
    Alignment align = Alignment.center,
  }) {
    if (size.isEmpty || y + size.height > _footerTop - blockGap) {
      overflowed = true;
      return;
    }
    final double x = margin + (width - size.width) * (align.x + 1) / 2;
    final Rect box = Offset(x, y) & size;
    final RRect frame = RRect.fromRectAndRadius(box, const Radius.circular(8));
    canvas
      ..save()
      ..clipRRect(frame)
      ..translate(box.left, box.top);
    painter.paint(canvas, size);
    canvas
      ..restore()
      ..drawRRect(
        frame,
        Paint()
          ..style = PaintingStyle.stroke
          ..color = rule
          ..strokeWidth = 1,
      );
    y += size.height + 4;
    final TextPainter line = _painter(
      caption,
      size: 9.5,
      color: faint,
      align: TextAlign.center,
      maxWidth: size.width,
      maxLines: 1,
    );
    final double height = line.height;
    _place(line, Offset(x + (size.width - line.width) / 2, y));
    y += height;
  }

  /// A floor's rooms: a heading, then name, size and area per room. Shrinks
  /// its words until every room fits above the footer.
  void roomTable(
    List<HousePackRoomRow> rows, {
    required double x,
    required double width,
  }) {
    for (final double size in const <double>[10.5, 9.5, 8.5, 7.5]) {
      if (_tableHeight(rows, width, size) <= _footerTop - blockGap - y) {
        _drawTable(rows, x, width, size);
        return;
      }
    }
    overflowed = true;
    _drawTable(rows, x, width, 7.5);
  }

  /// The name column's share of the table; size and area share the rest.
  static const double _nameShare = 0.44;
  static const double _sizeShare = 0.30;

  List<double> _columns(double width) => <double>[
        width * _nameShare,
        width * _sizeShare,
        width * (1 - _nameShare - _sizeShare),
      ];

  List<TextPainter> _row(
    List<String> cells,
    double width,
    double size, {
    bool header = false,
  }) {
    final List<double> columns = _columns(width);
    return <TextPainter>[
      for (int i = 0; i < cells.length; i++)
        _painter(
          cells[i],
          size: header ? size - 1 : size,
          weight: header || i > 0 ? FontWeight.w600 : FontWeight.w400,
          color: header ? faint : ink,
          align: i == 0 ? TextAlign.start : TextAlign.right,
          maxWidth: columns[i] - 4,
          maxLines: 2,
        ),
    ];
  }

  double _tableHeight(List<HousePackRoomRow> rows, double width, double size) {
    final HouseStrings strings = pack.strings;
    double height = 0;
    final List<List<String>> all = <List<String>>[
      <String>[strings.packRooms],
      <String>[strings.packRoom, strings.packSize, strings.packArea],
      for (final HousePackRoomRow row in rows) <String>[row.name, row.size, row.area],
    ];
    for (int r = 0; r < all.length; r++) {
      final List<TextPainter> cells = r == 0
          ? <TextPainter>[
              _painter(
                all[r][0],
                size: size + 2,
                weight: FontWeight.w700,
                maxWidth: width,
                maxLines: 1,
              ),
            ]
          : _row(all[r], width, size, header: r == 1);
      height += cells.fold(
            0.0,
            (double h, TextPainter p) => math.max(h, p.height),
          ) +
          _rowGap;
      for (final TextPainter p in cells) {
        if (p.didExceedMaxLines) height = double.infinity;
        p.dispose();
      }
    }
    return height;
  }

  static const double _rowGap = 5;

  void _drawTable(
    List<HousePackRoomRow> rows,
    double x,
    double width,
    double size,
  ) {
    final HouseStrings strings = pack.strings;
    final TextPainter heading = _painter(
      strings.packRooms,
      size: size + 2,
      weight: FontWeight.w700,
      maxWidth: width,
      maxLines: 1,
    );
    final double headingHeight = heading.height;
    _place(heading, Offset(x, y));
    y += headingHeight + _rowGap;
    final List<double> columns = _columns(width);
    void line(List<TextPainter> cells, {bool ruled = true}) {
      final double height =
          cells.fold(0.0, (double h, TextPainter p) => math.max(h, p.height));
      double at = x;
      for (int i = 0; i < cells.length; i++) {
        final TextPainter cell = cells[i];
        final double cellX = i == 0 ? at : at + columns[i] - 4 - cell.width;
        _place(cell, Offset(cellX, y));
        at += columns[i];
      }
      y += height + _rowGap / 2;
      if (ruled && y <= _footerTop - blockGap) {
        canvas.drawLine(
          Offset(x, y),
          Offset(x + width, y),
          Paint()
            ..color = rule
            ..strokeWidth = 0.6,
        );
      }
      y += _rowGap / 2;
    }

    line(
      _row(
        <String>[strings.packRoom, strings.packSize, strings.packArea],
        width,
        size,
        header: true,
      ),
    );
    for (final HousePackRoomRow row in rows) {
      line(_row(<String>[row.name, row.size, row.area], width, size));
    }
  }
}
