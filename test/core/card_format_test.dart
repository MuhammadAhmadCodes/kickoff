import 'package:flutter_test/flutter_test.dart';
import 'package:kickoff/core/utils/card_format.dart';

void main() {
  group('CardFormat.groupNumber', () {
    test('groups digits in fours', () {
      expect(
        CardFormat.groupNumber('4242424242424242'),
        equals('4242 4242 4242 4242'),
      );
      expect(CardFormat.groupNumber('42424'), equals('4242 4'));
      expect(CardFormat.groupNumber('4242'), equals('4242'));
      expect(CardFormat.groupNumber(''), equals(''));
    });

    test('ignores letters and existing spaces, caps at 16 digits', () {
      expect(
        CardFormat.groupNumber('42a42 4242-4242'),
        equals('4242 4242 4242'),
      );
      expect(
        CardFormat.groupNumber('42424242424242421234'),
        equals('4242 4242 4242 4242'),
      );
    });

    test('is stable when applied twice', () {
      final once = CardFormat.groupNumber('4242424242424242');
      expect(CardFormat.groupNumber(once), equals(once));
    });
  });

  group('CardFormat.expiry', () {
    test('adds the slash after the month', () {
      expect(CardFormat.expiry('1228'), equals('12/28'));
      expect(CardFormat.expiry('122'), equals('12/2'));
      expect(CardFormat.expiry('12'), equals('12'));
      expect(CardFormat.expiry('1'), equals('1'));
      expect(CardFormat.expiry(''), equals(''));
    });

    test('a first digit above 1 gets a leading zero', () {
      expect(CardFormat.expiry('4'), equals('04'));
      expect(CardFormat.expiry('428'), equals('04/28'));
      expect(CardFormat.expiry('9'), equals('09'));
    });

    test('caps at four digits and is stable when applied twice', () {
      expect(CardFormat.expiry('123456'), equals('12/34'));
      final once = CardFormat.expiry('1228');
      expect(CardFormat.expiry(once), equals(once));
    });

    test('backspacing the slash goes back to the month only', () {
      expect(CardFormat.expiry('12/'), equals('12'));
    });
  });

  group('CardFormat.preview', () {
    test('fills the rest with bullets', () {
      expect(CardFormat.preview(''), equals('•••• •••• •••• ••••'));
      expect(CardFormat.preview('4242 42'), equals('4242 42•• •••• ••••'));
      expect(
        CardFormat.preview('4242424242424242'),
        equals('4242 4242 4242 4242'),
      );
    });
  });
}
