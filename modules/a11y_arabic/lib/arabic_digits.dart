/// The digits people actually type, and the digits the rest of the code wants.
///
/// Two Arabic digit sets turn up in real input: Arabic-Indic (U+0660 to U+0669)
/// and Eastern Arabic-Indic (U+06F0 to U+06F9), which is what Persian and Urdu
/// keyboards produce. A field that accepts one and rejects the other is a field
/// that tells a user their number is wrong when it is not.
const _arabicIndic = '٠١٢٣٤٥٦٧٨٩';
const _easternArabicIndic = '۰۱۲۳۴۵۶۷۸۹';
const _ascii = '0123456789';

/// Characters that change how text is laid out and mean nothing to a number:
/// the marks, the embeddings, and the isolates.
final _bidiMarks = RegExp('[\u061C\u200E\u200F\u202A-\u202E\u2066-\u2069]');

/// Arabic decimal separator and thousands separator.
const _arabicDecimal = '\u066B';
const _arabicThousands = '\u066C';

/// Every digit in [input] as ASCII, leaving everything else where it was.
String foldDigits(String input) {
  final buffer = StringBuffer();
  for (final rune in input.runes) {
    final character = String.fromCharCode(rune);
    final arabic = _arabicIndic.indexOf(character);
    if (arabic >= 0) {
      buffer.write(_ascii[arabic]);
      continue;
    }
    final eastern = _easternArabicIndic.indexOf(character);
    if (eastern >= 0) {
      buffer.write(_ascii[eastern]);
      continue;
    }
    buffer.write(character);
  }
  return buffer.toString();
}

/// Every ASCII digit in [input] as Arabic-Indic, for display.
String toArabicIndic(String input) {
  final buffer = StringBuffer();
  for (final rune in input.runes) {
    final character = String.fromCharCode(rune);
    final ascii = _ascii.indexOf(character);
    buffer.write(ascii >= 0 ? _arabicIndic[ascii] : character);
  }
  return buffer.toString();
}

/// The number [input] was trying to be, or null when it was not one.
///
/// This is the function that belongs at the edge of the app: it takes what the
/// keyboard produced, in either digit set, with the separators that come with
/// them, and gives back something the API and the arithmetic can use.
num? parseNumber(String input) {
  final cleaned = foldDigits(input)
      .replaceAll(_bidiMarks, '')
      .replaceAll(_arabicDecimal, '.')
      .replaceAll(_arabicThousands, '')
      .replaceAll(',', '')
      .replaceAll(' ', '')
      .replaceAll('\u00A0', '');
  if (cleaned.isEmpty) {
    return null;
  }
  return num.tryParse(cleaned);
}
