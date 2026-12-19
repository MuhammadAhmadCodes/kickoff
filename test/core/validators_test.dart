import 'package:flutter_test/flutter_test.dart';
import 'package:kickoff/core/utils/validators.dart';

void main() {
  group('Validators.name', () {
    test('rejects empty and one-letter names', () {
      expect(Validators.name(null), isNotNull);
      expect(Validators.name('   '), isNotNull);
      expect(Validators.name('A'), isNotNull);
    });
    test('accepts a normal name', () {
      expect(Validators.name('Muhammad Ahmad'), isNull);
    });
  });

  group('Validators.email', () {
    test('accepts valid addresses', () {
      expect(Validators.email('ahmad@example.com'), isNull);
      expect(Validators.email(' a.b+c@uni.edu.pk '), isNull);
    });
    test('rejects invalid addresses', () {
      expect(Validators.email(''), isNotNull);
      expect(Validators.email('ahmad'), isNotNull);
      expect(Validators.email('ahmad@'), isNotNull);
      expect(Validators.email('ahmad@example'), isNotNull);
      expect(Validators.email('@example.com'), isNotNull);
    });
  });

  group('Validators.password', () {
    test('needs at least 6 characters', () {
      expect(Validators.password(''), isNotNull);
      expect(Validators.password('12345'), isNotNull);
      expect(Validators.password('123456'), isNull);
    });
  });

  group('Validators.confirmPassword', () {
    test('must match the original', () {
      final check = Validators.confirmPassword(() => 'secret1');
      expect(check(''), isNotNull);
      expect(check('secret2'), isNotNull);
      expect(check('secret1'), isNull);
    });
  });

  group('Validators.phone', () {
    test('accepts common formats', () {
      expect(Validators.phone('03001234567'), isNull);
      expect(Validators.phone('+92 300 1234567'), isNull);
      expect(Validators.phone('0300-1234567'), isNull);
    });
    test('rejects short or non-numeric input', () {
      expect(Validators.phone(''), isNotNull);
      expect(Validators.phone('12345'), isNotNull);
      expect(Validators.phone('abcdefghijk'), isNotNull);
    });
  });

  group('Validators.cardNumber', () {
    test('accepts a Luhn-valid 16 digit number', () {
      expect(Validators.cardNumber('4242 4242 4242 4242'), isNull);
    });
    test('rejects wrong length and failed checksum', () {
      expect(Validators.cardNumber(''), isNotNull);
      expect(Validators.cardNumber('4242 4242'), isNotNull);
      expect(Validators.cardNumber('4242 4242 4242 4241'), isNotNull);
    });
  });

  group('Validators demo mode (relaxed card rules)', () {
    test('any 16 digits pass without the check digit', () {
      expect(Validators.cardNumber('1111 1111 1111 1111'), isNotNull);
      expect(
        Validators.cardNumber('1111 1111 1111 1111', checkDigit: false),
        isNull,
      );
    });

    test('length and digits are still required', () {
      expect(Validators.cardNumber('1111', checkDigit: false), isNotNull);
      expect(Validators.cardNumber('', checkDigit: false), isNotNull);
      expect(
        Validators.cardNumber('1111 1111 1111 abcd', checkDigit: false),
        isNotNull,
      );
    });

    test('an old expiry passes only when past dates are allowed', () {
      final strict = Validators.expiry(() => DateTime(2026, 11, 28));
      final lenient = Validators.expiry(
        () => DateTime(2026, 11, 28),
        allowPast: true,
      );
      expect(strict('01/20'), isNotNull);
      expect(lenient('01/20'), isNull);
    });

    test('format and month are still checked when past dates are allowed', () {
      final lenient = Validators.expiry(
        () => DateTime(2026, 11, 28),
        allowPast: true,
      );
      expect(lenient('1/2'), isNotNull);
      expect(lenient('13/30'), isNotNull);
      expect(lenient('00/30'), isNotNull);
      expect(lenient(''), isNotNull);
    });
  });

  group('Validators.expiry', () {
    final check = Validators.expiry(() => DateTime(2026, 11, 28));
    test('accepts current month and the future', () {
      expect(check('11/26'), isNull);
      expect(check('01/29'), isNull);
    });
    test('rejects past dates and bad formats', () {
      expect(check('10/26'), isNotNull);
      expect(check('12/25'), isNotNull);
      expect(check('13/28'), isNotNull);
      expect(check('1/28'), isNotNull);
      expect(check(''), isNotNull);
    });
  });

  group('Validators.cvv', () {
    test('accepts 3 or 4 digits only', () {
      expect(Validators.cvv('123'), isNull);
      expect(Validators.cvv('1234'), isNull);
      expect(Validators.cvv('12'), isNotNull);
      expect(Validators.cvv('12a'), isNotNull);
    });
  });
}
