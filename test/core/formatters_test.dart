import 'package:flutter_test/flutter_test.dart';
import 'package:kickoff/core/utils/formatters.dart';

void main() {
  group('Fmt.money', () {
    test('groups thousands', () {
      expect(Fmt.money(0), equals('Rs 0'));
      expect(Fmt.money(950), equals('Rs 950'));
      expect(Fmt.money(1000), equals('Rs 1,000'));
      expect(Fmt.money(125000), equals('Rs 125,000'));
      expect(Fmt.money(1234567), equals('Rs 1,234,567'));
    });
    test('handles negatives', () {
      expect(Fmt.money(-2500), equals('Rs -2,500'));
    });
  });

  group('Fmt dates and times', () {
    // 2026-12-05 is a Saturday.
    final d = DateTime(2026, 12, 5, 19, 30);
    test('date', () => expect(Fmt.date(d), equals('Sat, 5 Dec')));
    test('dateLong', () => expect(Fmt.dateLong(d), equals('5 Dec 2026')));
    test('time evening', () => expect(Fmt.time(d), equals('7:30 PM')));
    test('time midnight', () {
      expect(Fmt.time(DateTime(2026, 1, 1, 0, 5)), equals('12:05 AM'));
    });
    test('time noon', () {
      expect(Fmt.time(DateTime(2026, 1, 1, 12, 0)), equals('12:00 PM'));
    });
    test(
      'dateTime',
      () => expect(Fmt.dateTime(d), equals('Sat, 5 Dec · 7:30 PM')),
    );
  });

  group('Fmt.countdown', () {
    test('picks a friendly unit', () {
      expect(Fmt.countdown(const Duration(days: 5)), equals('5 days'));
      expect(Fmt.countdown(const Duration(days: 1, hours: 3)), equals('1 day'));
      expect(Fmt.countdown(const Duration(hours: 6)), equals('6 hr'));
      expect(Fmt.countdown(const Duration(minutes: 20)), equals('20 min'));
      expect(Fmt.countdown(const Duration(seconds: 10)), equals('Soon'));
      expect(Fmt.countdown(const Duration(minutes: -1)), equals('Started'));
    });
  });

  group('Fmt.initials', () {
    test('uses the first letters of the first two words', () {
      expect(Fmt.initials('Indus Lions'), equals('IL'));
      expect(Fmt.initials('Karakoram Eagles FC'), equals('KE'));
      expect(Fmt.initials('Wolves'), equals('W'));
      expect(Fmt.initials('  '), equals('?'));
    });
  });
}
