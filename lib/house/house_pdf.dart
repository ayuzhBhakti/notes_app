import 'dart:convert';
import 'dart:io' show ZLibEncoder;
import 'dart:typed_data';

/// A tiny PDF writer for the house pack: one picture per page, nothing else.
///
/// Why our own and not the `pdf` package: a PDF of page pictures needs only
/// a page tree, an image per page and an xref table, about a hundred lines,
/// and the pages are drawn by Flutter itself (the only way Devanagari,
/// Tamil, Telugu, Kannada and Malayalam come out shaped correctly; PDF
/// libraries do not shape them). So no new dependency.
///
/// Each page's picture is stored as RGB rows with the PNG row filters
/// (`/Predictor 15`) and compressed with zlib (`/FlateDecode`): flat
/// drawings with a few colours shrink to a small share of their raw size.

/// One page's picture, ready to be written: [data] is the zlib stream of
/// [encodePdfPageImage].
class PdfPageImage {
  const PdfPageImage({
    required this.width,
    required this.height,
    required this.data,
  });

  final int width;
  final int height;
  final Uint8List data;
}

/// A4 in PDF points (1/72 inch). Every page is A4, the picture filling it.
const double kPdfA4Width = 595.28;
const double kPdfA4Height = 841.89;

const int _bytesPerPixelIn = 4;
const int _bytesPerPixelOut = 3;

/// [rgba] (a picture's raw RGBA bytes, row by row, as `ui.Image.toByteData`
/// gives them) as a page picture: RGB rows, each led by the PNG filter that
/// makes it smallest of None, Sub and Up, then compressed.
///
/// Plain Dart with no Flutter: it can run in another isolate.
PdfPageImage encodePdfPageImage(Uint8List rgba, int width, int height) {
  if (width <= 0 || height <= 0 || rgba.length != width * height * 4) {
    throw ArgumentError('rgba is not $width × $height RGBA');
  }
  final int stride = width * _bytesPerPixelOut;
  final Uint8List previous = Uint8List(stride);
  final Uint8List row = Uint8List(stride);
  final Uint8List sub = Uint8List(stride);
  final Uint8List up = Uint8List(stride);
  final Uint8List out = Uint8List(height * (stride + 1));
  int at = 0;
  for (int y = 0; y < height; y++) {
    int from = y * width * _bytesPerPixelIn;
    for (int i = 0; i < stride; i += _bytesPerPixelOut) {
      row[i] = rgba[from];
      row[i + 1] = rgba[from + 1];
      row[i + 2] = rgba[from + 2];
      from += _bytesPerPixelIn;
    }
    int costNone = 0;
    int costSub = 0;
    int costUp = 0;
    for (int i = 0; i < stride; i++) {
      final int left = i >= _bytesPerPixelOut ? row[i - _bytesPerPixelOut] : 0;
      final int s = (row[i] - left) & 0xFF;
      final int u = (row[i] - previous[i]) & 0xFF;
      sub[i] = s;
      up[i] = u;
      // A byte's cost is its distance from zero, read as signed.
      costNone += row[i] < 128 ? row[i] : 256 - row[i];
      costSub += s < 128 ? s : 256 - s;
      costUp += u < 128 ? u : 256 - u;
    }
    final (int filter, Uint8List chosen) = costUp <= costSub && costUp <= costNone
        ? (2, up)
        : (costSub <= costNone ? (1, sub) : (0, row));
    out[at++] = filter;
    out.setRange(at, at + stride, chosen);
    at += stride;
    previous.setRange(0, stride, row);
  }
  return PdfPageImage(
    width: width,
    height: height,
    data: Uint8List.fromList(ZLibEncoder().convert(out)),
  );
}

/// The PDF of [pages], one A4 page each, in order. [title] goes in the
/// document's properties; only printable ASCII of it is kept.
Uint8List buildImagePdf(
  List<PdfPageImage> pages, {
  required String title,
  required DateTime created,
}) {
  if (pages.isEmpty) throw ArgumentError('A PDF needs a page');
  final _PdfWriter pdf = _PdfWriter();
  const int catalog = 1;
  const int pageTree = 2;
  const int info = 3;
  int pageObject(int i) => 4 + i * 3;

  pdf.object(catalog, '<< /Type /Catalog /Pages $pageTree 0 R >>');
  final String kids =
      <String>[for (int i = 0; i < pages.length; i++) '${pageObject(i)} 0 R']
          .join(' ');
  pdf.object(
    pageTree,
    '<< /Type /Pages /Kids [$kids] /Count ${pages.length} >>',
  );
  pdf.object(
    info,
    '<< /Title (${_pdfText(title)}) /Producer (Ghar AI) '
    '/CreationDate (D:${_pdfDate(created)}) >>',
  );
  final String a4 = '[0 0 $kPdfA4Width $kPdfA4Height]';
  for (int i = 0; i < pages.length; i++) {
    final PdfPageImage page = pages[i];
    final int content = pageObject(i) + 1;
    final int image = pageObject(i) + 2;
    pdf.object(
      pageObject(i),
      '<< /Type /Page /Parent $pageTree 0 R /MediaBox $a4 '
      '/Resources << /XObject << /Im0 $image 0 R >> >> '
      '/Contents $content 0 R >>',
    );
    pdf.stream(
      content,
      '',
      ascii.encode('q\n$kPdfA4Width 0 0 $kPdfA4Height 0 0 cm\n/Im0 Do\nQ\n'),
    );
    pdf.stream(
      image,
      '/Type /XObject /Subtype /Image /Width ${page.width} '
      '/Height ${page.height} /ColorSpace /DeviceRGB /BitsPerComponent 8 '
      '/Filter /FlateDecode /DecodeParms << /Predictor 15 /Colors 3 '
      '/BitsPerComponent 8 /Columns ${page.width} >>',
      page.data,
    );
  }
  return pdf.finish(root: catalog, info: info);
}

/// Writes objects in order and remembers where each starts, for the xref.
class _PdfWriter {
  _PdfWriter() {
    // The second line's bytes above 127 tell tools the file is binary.
    _out
      ..add(ascii.encode('%PDF-1.4\n%'))
      ..add(<int>[0xE2, 0xE3, 0xCF, 0xD3, 0x0A]);
  }

  final BytesBuilder _out = BytesBuilder(copy: false);
  final Map<int, int> _offsets = <int, int>{};

  void object(int number, String body) {
    _offsets[number] = _out.length;
    _out.add(ascii.encode('$number 0 obj\n$body\nendobj\n'));
  }

  void stream(int number, String dictionary, List<int> data) {
    _offsets[number] = _out.length;
    _out
      ..add(
        ascii.encode(
          '$number 0 obj\n<< $dictionary /Length ${data.length} >>\nstream\n',
        ),
      )
      ..add(data)
      ..add(ascii.encode('\nendstream\nendobj\n'));
  }

  Uint8List finish({required int root, required int info}) {
    final int count = _offsets.length + 1;
    final int xref = _out.length;
    final StringBuffer table = StringBuffer('xref\n0 $count\n')
      ..write('0000000000 65535 f \n');
    for (int number = 1; number < count; number++) {
      final int? offset = _offsets[number];
      if (offset == null) throw StateError('PDF object $number is missing');
      table.write('${offset.toString().padLeft(10, '0')} 00000 n \n');
    }
    table
      ..write('trailer\n<< /Size $count /Root $root 0 R /Info $info 0 R >>\n')
      ..write('startxref\n$xref\n%%EOF\n');
    _out.add(ascii.encode(table.toString()));
    return _out.takeBytes();
  }
}

/// [text] as a PDF string's contents: printable ASCII only, with the three
/// characters that need it escaped.
String _pdfText(String text) => text
    .runes
    .where((int c) => c >= 0x20 && c < 0x7F)
    .map(String.fromCharCode)
    .join()
    .replaceAll(r'\', r'\\')
    .replaceAll('(', r'\(')
    .replaceAll(')', r'\)');

String _pdfDate(DateTime at) {
  final DateTime utc = at.toUtc();
  String two(int v) => v.toString().padLeft(2, '0');
  return '${utc.year}${two(utc.month)}${two(utc.day)}'
      '${two(utc.hour)}${two(utc.minute)}${two(utc.second)}Z';
}
