/// Form validators. Each returns an error message, or `null` when valid,
/// which is exactly what `TextFormField.validator` expects.
abstract final class Validators {
  static final RegExp _email = RegExp(r'^[\w.+\-]+@[\w\-]+(\.[\w\-]+)+$');

  static String? name(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Please enter your name';
    if (v.length < 2) return 'Name is too short';
    return null;
  }

  static String? email(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Please enter your email';
    if (!_email.hasMatch(v)) return 'Enter a valid email address';
    return null;
  }

  static String? password(String? value) {
    final v = value ?? '';
    if (v.isEmpty) return 'Please enter a password';
    if (v.length < 6) return 'Use at least 6 characters';
    return null;
  }

  static String? Function(String?) confirmPassword(String Function() original) {
    return (String? value) {
      if ((value ?? '').isEmpty) return 'Please confirm your password';
      if (value != original()) return 'Passwords do not match';
      return null;
    };
  }

  static String? phone(String? value) {
    final digits = (value ?? '').replaceAll(RegExp(r'[\s\-+()]'), '');
    if (digits.isEmpty) return 'Please enter your phone number';
    if (!RegExp(r'^\d{10,13}$').hasMatch(digits)) {
      return 'Enter a valid phone number';
    }
    return null;
  }

  /// Card number: 16 digits, spaces allowed. The check-digit (Luhn) test is
  /// skipped when [checkDigit] is `false` (demo mode accepts any number).
  static String? cardNumber(String? value, {bool checkDigit = true}) {
    final digits = (value ?? '').replaceAll(RegExp(r'\s'), '');
    if (digits.isEmpty) return 'Enter your card number';
    if (!RegExp(r'^\d{16}$').hasMatch(digits)) {
      return 'Card number must be 16 digits';
    }
    if (checkDigit && !_luhn(digits)) return 'Card number is not valid';
    return null;
  }

  /// Expiry in MM/YY form that is not in the past relative to [now]. With
  /// [allowPast] only the format and the month (01 to 12) are checked.
  static String? Function(String?) expiry(
    DateTime Function() now, {
    bool allowPast = false,
  }) {
    return (String? value) {
      final v = (value ?? '').trim();
      final m = RegExp(r'^(\d{2})\s*/\s*(\d{2})$').firstMatch(v);
      if (m == null) return 'Use MM/YY';
      final month = int.parse(m.group(1)!);
      final year = 2000 + int.parse(m.group(2)!);
      if (month < 1 || month > 12) return 'Invalid month';
      if (allowPast) return null;
      final current = now();
      final endOfMonth = DateTime(year, month + 1);
      if (!endOfMonth.isAfter(DateTime(current.year, current.month))) {
        return 'Card has expired';
      }
      return null;
    };
  }

  static String? cvv(String? value) {
    final v = (value ?? '').trim();
    if (!RegExp(r'^\d{3,4}$').hasMatch(v)) return 'Invalid CVV';
    return null;
  }

  static bool _luhn(String digits) {
    var sum = 0;
    var alternate = false;
    for (var i = digits.length - 1; i >= 0; i--) {
      var d = int.parse(digits[i]);
      if (alternate) {
        d *= 2;
        if (d > 9) d -= 9;
      }
      sum += d;
      alternate = !alternate;
    }
    return sum % 10 == 0;
  }
}
