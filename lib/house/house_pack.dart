import 'dart:isolate';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';

import '../models/app_info.dart';
import 'house_models.dart';
import 'house_pack_pages.dart';
import 'house_pdf.dart';
import 'house_strings.dart';

/// The house pack: one PDF of a plot, made on the phone, to show a builder
/// or a mistri (owner's request, 2026-12-17). No server, no AI, ₹0. The
/// pages are drawn by [HousePackLayout]; this turns them into pictures and
/// the pictures into a PDF ([buildImagePdf]).
class HousePack {
  const HousePack({
    required this.bytes,
    required this.pageCount,
    required this.fileName,
  });

  final Uint8List bytes;
  final int pageCount;
  final String fileName;
}

const String kHousePackMimeType = 'application/pdf';

/// `GharAI_<pincode>_<width>x<length>.pdf`, digits only in the pincode.
String housePackFileName(HouseForm form) {
  final String pincode = form.pincode.replaceAll(RegExp(r'[^0-9]'), '');
  return 'GharAI_${pincode.isEmpty ? 'plot' : pincode}_'
      '${form.widthFt}x${form.lengthFt}.pdf';
}

/// Makes the pack of [session], which must have a plan. Each page is drawn,
/// read back as pixels and compressed in another isolate (so the screen keeps
/// moving), one at a time: only one page's pixels are held at once.
Future<HousePack> makeHousePack({
  required HouseSession session,
  required HouseStrings strings,
  DateTime? now,
}) async {
  final Naksha? naksha = session.naksha;
  if (naksha == null) throw StateError('A house pack needs a plan');
  final DateTime made = now ?? DateTime.now();
  final ui.Image? logo = await _loadLogo();
  try {
    final HousePackLayout layout = HousePackLayout(
      session: session,
      naksha: naksha,
      strings: strings,
      appName: kAboutAppName,
      date: made,
      logo: logo,
    );
    final List<PdfPageImage> pages = <PdfPageImage>[
      for (int i = 0; i < layout.pageCount; i++) await _pageImage(layout, i),
    ];
    return HousePack(
      bytes: buildImagePdf(
        pages,
        title: '$kAboutAppName house pack ${session.form.pincode}',
        created: made,
      ),
      pageCount: pages.length,
      fileName: housePackFileName(session.form),
    );
  } finally {
    logo?.dispose();
  }
}

Future<PdfPageImage> _pageImage(HousePackLayout layout, int index) async {
  final int width = (kPackPageSize.width * kPackScale).round();
  final int height = (kPackPageSize.height * kPackScale).round();
  final ui.Picture picture = layout.record(index);
  ui.Image? image;
  try {
    image = await picture.toImage(width, height);
    final ByteData? data =
        await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    if (data == null) throw StateError('Page ${index + 1} could not be drawn');
    return await _encode(data.buffer.asUint8List(), width, height);
  } finally {
    picture.dispose();
    image?.dispose();
  }
}

/// Kept apart so the isolate's closure holds only these three values.
Future<PdfPageImage> _encode(Uint8List rgba, int width, int height) =>
    Isolate.run(() => encodePdfPageImage(rgba, width, height));

/// The logo for the pages' header; none (and no failure) if it cannot load.
Future<ui.Image?> _loadLogo() async {
  const int logoPixels = 96;
  try {
    final ByteData data = await rootBundle.load(kAboutLogoAsset);
    final ui.Codec codec = await ui.instantiateImageCodec(
      data.buffer.asUint8List(),
      targetWidth: logoPixels,
    );
    final ui.FrameInfo frame = await codec.getNextFrame();
    codec.dispose();
    return frame.image;
  } catch (_) {
    return null;
  }
}
