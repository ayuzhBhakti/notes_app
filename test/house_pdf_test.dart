import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:evos/house/house_pdf.dart';
import 'package:flutter_test/flutter_test.dart';

// The house pack's own PDF writer (lib/house/house_pdf.dart): one picture
// per page. Checked here the way a PDF reader reads it: the header, the end
// marker, the xref table that says where every object starts, the page
// tree, and each picture decoded back to its pixels.

/// A [width] × [height] RGBA picture of stripes and a gradient: rows that
/// suit each PNG filter.
Uint8List _rgba(int width, int height) {
  final Uint8List out = Uint8List(width * height * 4);
  for (int y = 0; y < height; y++) {
    for (int x = 0; x < width; x++) {
      final int i = (y * width + x) * 4;
      out[i] = (x * 7) & 0xFF;
      out[i + 1] = y.isEven ? 200 : 30;
      out[i + 2] = (x + y) & 0xFF;
      out[i + 3] = 255;
    }
  }
  return out;
}

/// The PNG filters undone: the RGB bytes the picture holds.
Uint8List _unfilter(Uint8List data, int width, int height) {
  final int stride = width * 3;
  final Uint8List out = Uint8List(stride * height);
  for (int y = 0; y < height; y++) {
    final int filter = data[y * (stride + 1)];
    for (int i = 0; i < stride; i++) {
      final int raw = data[y * (stride + 1) + 1 + i];
      final int left = i >= 3 ? out[y * stride + i - 3] : 0;
      final int up = y > 0 ? out[(y - 1) * stride + i] : 0;
      out[y * stride + i] = switch (filter) {
        0 => raw,
        1 => (raw + left) & 0xFF,
        2 => (raw + up) & 0xFF,
        _ => throw StateError('filter $filter'),
      };
    }
  }
  return out;
}

String _latin(Uint8List bytes) => latin1.decode(bytes);

void main() {
  final DateTime made = DateTime.utc(2026, 12, 17, 10, 30);

  group('a page picture', () {
    test('keeps every pixel, as RGB, through the filters and zlib', () {
      const int width = 37;
      const int height = 23;
      final Uint8List rgba = _rgba(width, height);

      final PdfPageImage page = encodePdfPageImage(rgba, width, height);

      final Uint8List rows = Uint8List.fromList(zlib.decode(page.data));
      expect(rows.length, height * (1 + width * 3));
      final Uint8List rgb = _unfilter(rows, width, height);
      for (int p = 0; p < width * height; p++) {
        expect(rgb.sublist(p * 3, p * 3 + 3), rgba.sublist(p * 4, p * 4 + 3));
      }
    });

    test('of one flat colour shrinks to almost nothing', () {
      final Uint8List rgba = Uint8List(400 * 300 * 4)..fillRange(0, 400 * 300 * 4, 255);
      final PdfPageImage page = encodePdfPageImage(rgba, 400, 300);
      expect(page.data.length, lessThan(2000));
    });

    test('refuses bytes of the wrong size', () {
      expect(
        () => encodePdfPageImage(Uint8List(10), 2, 2),
        throwsArgumentError,
      );
    });
  });

  group('the document', () {
    final List<PdfPageImage> pages = <PdfPageImage>[
      for (int i = 0; i < 3; i++) encodePdfPageImage(_rgba(20, 28), 20, 28),
    ];
    final Uint8List pdf =
        buildImagePdf(pages, title: 'Ghar AI (house) pack 560058', created: made);
    final String text = _latin(pdf);

    test('starts with %PDF- and ends with %%EOF', () {
      expect(text.startsWith('%PDF-1.4\n'), isTrue);
      expect(text.endsWith('%%EOF\n'), isTrue);
    });

    test('has one A4 page per picture, in one page tree', () {
      expect(RegExp(r'/Type /Page\b(?!s)').allMatches(text).length, 3);
      expect(text, contains('/Type /Pages /Kids [4 0 R 7 0 R 10 0 R] /Count 3'));
      expect(text, contains('/MediaBox [0 0 595.28 841.89]'));
      expect(text, contains('/Width 20 /Height 28 /ColorSpace /DeviceRGB'));
    });

    test('says in its xref exactly where every object starts', () {
      final RegExpMatch start =
          RegExp(r'startxref\n(\d+)\n%%EOF\n$').firstMatch(text)!;
      final int xref = int.parse(start.group(1)!);
      expect(text.substring(xref, xref + 5), 'xref\n');
      final Match header =
          RegExp(r'xref\n0 (\d+)\n').matchAsPrefix(text, xref)!;
      final int count = int.parse(header.group(1)!);
      expect(count, 1 + 3 + 3 * 3);
      int at = header.end;
      expect(text.substring(at, at + 20), '0000000000 65535 f \n');
      for (int number = 1; number < count; number++) {
        at += 20;
        final String entry = text.substring(at, at + 20);
        expect(entry, matches(RegExp(r'^\d{10} 00000 n \n$')));
        final int offset = int.parse(entry.substring(0, 10));
        expect(
          text.substring(offset).startsWith('$number 0 obj\n'),
          isTrue,
          reason: 'object $number',
        );
      }
      expect(text.substring(at + 20), startsWith('trailer\n<< /Size $count /Root 1 0 R'));
    });

    test('gives each stream its exact length', () {
      for (final RegExpMatch m
          in RegExp(r'/Length (\d+) >>\nstream\n').allMatches(text)) {
        final int length = int.parse(m.group(1)!);
        expect(text.substring(m.end + length, m.end + length + 10), '\nendstream');
      }
    });

    test('keeps only plain characters of the title, escaped', () {
      expect(text, contains(r'/Title (Ghar AI \(house\) pack 560058)'));
      expect(text, contains('/CreationDate (D:20261217103000Z)'));
      final String other = _latin(
        buildImagePdf(pages.sublist(0, 1), title: 'घर \\ x', created: made),
      );
      expect(other, contains(r'/Title ( \\ x)'));
    });

    test('needs a page', () {
      expect(
        () => buildImagePdf(const <PdfPageImage>[], title: 't', created: made),
        throwsArgumentError,
      );
    });
  });
}
