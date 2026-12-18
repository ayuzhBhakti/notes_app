import 'package:evos/house/naksha_view.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

double _wordWidth(String word, double fontSize) {
  final TextPainter painter = TextPainter(
    text: TextSpan(
      text: word,
      style: TextStyle(fontSize: fontSize, fontWeight: FontWeight.w600),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  final double width = painter.width;
  painter.dispose();
  return width;
}

void main() {
  test('keeps the size it was given when every word fits', () {
    expect(roomLabelFontSize('Bedroom', base: 10, maxWidth: 200), 10);
  });

  test('shrinks the font so the longest word fits on one line', () {
    const String name = 'சாப்பாட்டு அறை';
    final double size = roomLabelFontSize(name, base: 13, maxWidth: 60);

    expect(size, lessThan(13));
    expect(_wordWidth('சாப்பாட்டு', size), lessThanOrEqualTo(60));
  });

  test('says whether every word fits on its own line', () {
    expect(roomLabelWordsFit('Bed room', fontSize: 10, maxWidth: 200), isTrue);
    expect(roomLabelWordsFit('Bedroom', fontSize: 12, maxWidth: 8), isFalse);
  });

  test('never goes below the smallest readable size', () {
    final double size = roomLabelFontSize(
      'ശുചിമുറിശുചിമുറിശുചിമുറി',
      base: 13,
      maxWidth: 10,
    );

    expect(size, kMinRoomLabelFontSize);
  });
}
