/// Pure helpers that shape card input as the user types.
abstract final class CardFormat {
  static String digitsOnly(String text) => text.replaceAll(RegExp(r'\D'), '');

  /// "4242424242424242" -> "4242 4242 4242 4242" (at most 16 digits).
  static String groupNumber(String text) {
    var digits = digitsOnly(text);
    if (digits.length > 16) digits = digits.substring(0, 16);
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && i % 4 == 0) buffer.write(' ');
      buffer.write(digits[i]);
    }
    return buffer.toString();
  }

  /// "1228" -> "12/28". A first digit above 1 becomes "0x" ("4" -> "04").
  /// The slash only appears once a third digit is typed, so backspace works.
  static String expiry(String text) {
    var digits = digitsOnly(text);
    if (digits.length > 4) digits = digits.substring(0, 4);
    if (digits.isNotEmpty && int.parse(digits[0]) > 1) digits = '0$digits';
    if (digits.length > 4) digits = digits.substring(0, 4);
    if (digits.length <= 2) return digits;
    return '${digits.substring(0, 2)}/${digits.substring(2)}';
  }

  /// How the number looks on the card preview: typed digits, then bullets.
  static String preview(String text) {
    final digits = digitsOnly(text);
    final padded = digits.padRight(16, '•');
    final buffer = StringBuffer();
    for (var i = 0; i < 16; i++) {
      if (i > 0 && i % 4 == 0) buffer.write(' ');
      buffer.write(padded[i]);
    }
    return buffer.toString();
  }
}
