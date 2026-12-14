import 'package:a11y_arabic/arabic_digits.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Arabic-Indic digits fold to ASCII', () {
    expect(foldDigits('١٢٣٤٥٦٧٨٩٠'), '1234567890');
  });

  test('Eastern Arabic-Indic digits fold too, because Persian and Urdu '
      'keyboards produce them', () {
    expect(foldDigits('۱۲۳۴۵۶۷۸۹۰'), '1234567890');
  });

  test('a mixed string folds without moving anything else', () {
    expect(foldDigits('Order ٤٢ shipped 12'), 'Order 42 shipped 12');
  });

  test('an amount written the way an Arabic keyboard writes it is parsed', () {
    // ١٬٢٣٤٫٥ is 1,234.5 with the Arabic thousands and decimal separators.
    expect(parseNumber('١٬٢٣٤٫٥'), 1234.5);
    expect(parseNumber(' ٧٥٠ '), 750);
  });

  test('bidi marks are dropped, so a pasted number still parses', () {
    expect(parseNumber('\u200F١٢٣\u200E'), 123);
  });

  test('text that is not a number parses to null', () {
    expect(parseNumber(''), isNull);
    expect(parseNumber('١٢٣ ريال'), isNull);
    expect(parseNumber('abc'), isNull);
  });

  test('ASCII digits render as Arabic-Indic for display', () {
    expect(toArabicIndic('1234.50'), '١٢٣٤.٥٠');
  });
}
