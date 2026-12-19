import 'package:flutter_test/flutter_test.dart';
import 'package:kickoff/core/services/key_value_store.dart';
import 'package:kickoff/core/theme/theme_controller.dart';
import 'package:kickoff/features/booking/domain/booking.dart';
import 'package:kickoff/features/booking/domain/card_details.dart';
import 'package:kickoff/features/matches/data/match_repository.dart';
import 'package:kickoff/features/matches/domain/football_match.dart';
import 'package:kickoff/features/settings/domain/reminder_rules.dart';
import 'package:kickoff/features/settings/domain/reminder_settings.dart';
import 'package:kickoff/features/settings/presentation/reminder_controller.dart';

final DateTime seedNow = DateTime(2026, 12, 2, 12, 0);

List<FootballMatch> get matches => MatchSeed.generate(seedNow);
FootballMatch get m1 => matches[0];
FootballMatch get m2 => matches[1];

Booking bookingFor(
  FootballMatch match, {
  String id = 'KOA',
  BookingStatus status = BookingStatus.confirmed,
}) {
  return Booking(
    id: id,
    userId: 'u1',
    match: match,
    seatIds: const <String>['north:0:0'],
    subtotal: 2600,
    fee: 50,
    createdAt: seedNow,
    cardBrand: CardBrand.visa,
    cardLast4: '4242',
    transactionId: 't$id',
    status: status,
  );
}

DateTime beforeKickoff(FootballMatch m, Duration d) => m.kickoff.subtract(d);

void main() {
  group('ReminderSettings', () {
    test('defaults: on, 3 hours before', () {
      const s = ReminderSettings();
      expect(s.enabled, isTrue);
      expect(s.lead, equals(ReminderLead.threeHours));
    });

    test('round trips through JSON', () {
      const s = ReminderSettings(enabled: false, lead: ReminderLead.oneDay);
      expect(ReminderSettings.fromJson(s.toJson()), equals(s));
    });

    test('damaged JSON falls back to defaults', () {
      expect(ReminderSettings.fromJson(null), equals(const ReminderSettings()));
      expect(ReminderSettings.fromJson('x'), equals(const ReminderSettings()));
      expect(
        ReminderSettings.fromJson(<String, Object?>{
          'enabled': 'yes',
          'lead': 'nope',
        }),
        equals(const ReminderSettings()),
      );
    });

    test('lead times are ordered from longest to shortest', () {
      expect(
        ReminderLead.oneDay.duration.inMinutes,
        greaterThan(ReminderLead.threeHours.duration.inMinutes),
      );
      expect(
        ReminderLead.threeHours.duration.inMinutes,
        greaterThan(ReminderLead.oneHour.duration.inMinutes),
      );
    });
  });

  group('ReminderRules.due', () {
    const settings = ReminderSettings();

    List<Reminder> due(
      DateTime now, {
      ReminderSettings s = settings,
      Set<String> dismissed = const <String>{},
      List<Booking>? bookings,
    }) {
      return ReminderRules.due(
        bookings: bookings ?? <Booking>[bookingFor(m1)],
        now: now,
        settings: s,
        dismissed: dismissed,
      );
    }

    test('nothing yet when kick-off is further away than the lead time', () {
      expect(due(beforeKickoff(m1, const Duration(hours: 4))), isEmpty);
    });

    test('appears exactly when the lead time starts, and shows time left', () {
      final r = due(beforeKickoff(m1, const Duration(hours: 3)));
      expect(r.length, equals(1));
      expect(r.single.timeLeft, equals(const Duration(hours: 3)));
      expect(
        due(beforeKickoff(m1, const Duration(hours: 2, minutes: 59))).length,
        equals(1),
      );
    });

    test('disappears once the match has started', () {
      expect(due(m1.kickoff.add(const Duration(minutes: 1))), isEmpty);
    });

    test('a disabled setting shows nothing', () {
      final off = settings.copyWith(enabled: false);
      expect(due(beforeKickoff(m1, const Duration(hours: 1)), s: off), isEmpty);
    });

    test('cancelled bookings never remind', () {
      final cancelled = bookingFor(m1, status: BookingStatus.cancelled);
      expect(
        due(
          beforeKickoff(m1, const Duration(hours: 1)),
          bookings: <Booking>[cancelled],
        ),
        isEmpty,
      );
    });

    test('a dismissed reminder stays hidden', () {
      final now = beforeKickoff(m1, const Duration(hours: 1));
      final key = ReminderRules.keyFor(bookingFor(m1), ReminderLead.threeHours);
      expect(due(now, dismissed: <String>{key}), isEmpty);
    });

    test('changing the lead time reminds again for a dismissed booking', () {
      final now = beforeKickoff(m1, const Duration(minutes: 30));
      final dismissedThree = ReminderRules.keyFor(
        bookingFor(m1),
        ReminderLead.threeHours,
      );
      final oneHour = settings.copyWith(lead: ReminderLead.oneHour);
      expect(
        due(now, s: oneHour, dismissed: <String>{dismissedThree}).length,
        equals(1),
      );
    });

    test('a longer lead time reminds earlier', () {
      final now = beforeKickoff(m1, const Duration(hours: 20));
      expect(due(now), isEmpty);
      expect(
        due(now, s: settings.copyWith(lead: ReminderLead.oneDay)).length,
        equals(1),
      );
    });

    test('several matches are ordered by who starts first', () {
      final a = bookingFor(m1, id: 'KOA');
      final b = bookingFor(m2, id: 'KOB');
      // A moment where both are inside a 1-day window is needed: check the ordering rule directly.
      final oneDay = settings.copyWith(lead: ReminderLead.oneDay);
      final now = m1.kickoff.subtract(const Duration(hours: 2));
      final r = ReminderRules.due(
        bookings: <Booking>[b, a],
        now: now,
        settings: oneDay,
        dismissed: const <String>{},
      );
      expect(r.map((x) => x.booking.id).first, equals('KOA'));
    });
  });

  group('ReminderController', () {
    test('starts with defaults on an empty store', () {
      final c = ReminderController(InMemoryStore());
      expect(c.settings, equals(const ReminderSettings()));
    });

    test('settings are saved and restored', () async {
      final store = InMemoryStore();
      final c = ReminderController(store);
      await c.setEnabled(false);
      await c.setLead(ReminderLead.oneDay);
      final reopened = ReminderController(store);
      expect(reopened.settings.enabled, isFalse);
      expect(reopened.settings.lead, equals(ReminderLead.oneDay));
    });

    test('notifies only when something changed', () async {
      final c = ReminderController(InMemoryStore());
      var n = 0;
      c.addListener(() => n++);
      await c.setEnabled(true); // already true
      expect(n, equals(0));
      await c.setEnabled(false);
      expect(n, equals(1));
    });

    test(
      'due() respects dismissals, and dismissals survive a restart',
      () async {
        final store = InMemoryStore();
        final c = ReminderController(store);
        final now = beforeKickoff(m1, const Duration(hours: 1));
        final bookings = <Booking>[bookingFor(m1)];
        final reminders = c.due(bookings, now);
        expect(reminders.length, equals(1));

        await c.dismiss(reminders.single.key);
        expect(c.due(bookings, now), isEmpty);
        expect(ReminderController(store).due(bookings, now), isEmpty);
      },
    );

    test('dismissing twice is harmless', () async {
      final c = ReminderController(InMemoryStore());
      var n = 0;
      c.addListener(() => n++);
      await c.dismiss('x');
      await c.dismiss('x');
      expect(n, equals(1));
    });

    test('old dismissals are trimmed so storage cannot grow forever', () async {
      final store = InMemoryStore();
      final c = ReminderController(store);
      for (var i = 0; i < ReminderController.maxDismissed + 25; i++) {
        await c.dismiss('k$i');
      }
      final saved =
          store.readJson(ReminderController.dismissedKey)! as List<Object?>;
      expect(saved.length, equals(ReminderController.maxDismissed));
      expect(saved.last, equals('k${ReminderController.maxDismissed + 24}'));
      expect(saved, isNot(contains('k0')));
    });

    test(
      'damaged storage falls back to defaults instead of crashing',
      () async {
        final store = InMemoryStore();
        await store.setString(ReminderController.settingsKey, '{broken');
        await store.setString(ReminderController.dismissedKey, '42');
        final c = ReminderController(store);
        expect(c.settings, equals(const ReminderSettings()));
        expect(
          c.due(<Booking>[
            bookingFor(m1),
          ], beforeKickoff(m1, const Duration(hours: 1))).length,
          equals(1),
        );
      },
    );

    test('non-text entries in the dismissed list are ignored', () async {
      final store = InMemoryStore();
      await store.writeJson(ReminderController.dismissedKey, <Object>[
        'a',
        7,
        true,
      ]);
      final c = ReminderController(store);
      await c.dismiss('b');
      final saved =
          store.readJson(ReminderController.dismissedKey)! as List<Object?>;
      expect(saved, equals(<Object?>['a', 'b']));
    });
  });

  group('ThemeController (used by the settings screen)', () {
    test('choice is saved and restored', () async {
      final store = InMemoryStore();
      await ThemeController(store).setMode(AppThemeMode.light);
      expect(ThemeController(store).mode, equals(AppThemeMode.light));
    });

    test('unknown saved value falls back to the dark default', () async {
      final store = InMemoryStore();
      await store.setString('theme_mode', 'purple');
      expect(ThemeController(store).mode, equals(AppThemeMode.dark));
    });
  });
}
