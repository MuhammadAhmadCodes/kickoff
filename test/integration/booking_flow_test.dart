import 'package:flutter_test/flutter_test.dart';
import 'package:kickoff/app/app_dependencies.dart';
import 'package:kickoff/core/services/key_value_store.dart';
import 'package:kickoff/core/theme/theme_controller.dart';
import 'package:kickoff/features/booking/domain/card_details.dart';
import 'package:kickoff/features/booking/presentation/checkout_controller.dart';
import 'package:kickoff/features/matches/data/match_repository.dart';
import 'package:kickoff/features/matches/domain/football_match.dart';
import 'package:kickoff/features/matches/domain/match_filters.dart';
import 'package:kickoff/features/seats/domain/sold_seats.dart';
import 'package:kickoff/features/seats/domain/stadium_layout.dart';
import 'package:kickoff/features/seats/presentation/seat_selection_controller.dart';
import 'package:kickoff/features/tickets/presentation/tickets_controller.dart';

/// End-to-end tests of the whole app logic (everything except the screens):
/// sign up, pick a match, choose seats, pay, see the ticket, cancel, remind.
/// Several users and app restarts share one store, like a real phone.

AppDependencies newApp(KeyValueStore store) =>
    AppDependencies(store: store, includeTonightMatch: true);

CardDetails goodCard() => CardDetails(
  number: '4242 4242 4242 4242',
  holder: 'Test Fan',
  expiry: '12/40',
  cvv: '123',
);

Future<void> signUp(
  AppDependencies app, {
  String email = 'fan@example.com',
  String name = 'Test Fan',
}) async {
  final ok = await app.auth.signUp(
    name: name,
    email: email,
    phone: '03001234567',
    password: 'Secret123',
  );
  expect(ok, isTrue, reason: app.auth.error);
}

/// Picks [count] free seats in [standId], pays, and returns the checkout.
Future<CheckoutController> bookSeats(
  AppDependencies app,
  FootballMatch match,
  String standId,
  int count, {
  int skip = 0,
}) async {
  final selection = SeatSelectionController(match, app.seats);
  await selection.load();
  final stand = StadiumLayout.standById(standId)!;
  final free = <String>[
    for (var r = 0; r < stand.rows; r++)
      for (var c = 0; c < stand.seatsPerRow; c++)
        if (selection.statusOf(stand.seatId(r, c)) == SeatStatus.available)
          stand.seatId(r, c),
  ];
  for (final id in free.skip(skip).take(count)) {
    expect(selection.toggle(id), equals(ToggleResult.selected));
  }
  expect(await selection.prepareCheckout(), isEmpty);

  final checkout = CheckoutController(
    draft: selection.draft!,
    userId: app.auth.user!.id,
    inventory: app.seats,
    payments: app.payments,
    bookings: app.bookings,
  );
  expect(await checkout.pay(goodCard()), isTrue, reason: checkout.error);
  return checkout;
}

void main() {
  test(
    'the whole journey: sign up, book, see the ticket, cancel, seats come back',
    () async {
      final store = InMemoryStore();
      final app = newApp(store);
      await signUp(app);

      await app.matches.load();
      final match = app.matches.byId('m1')!;

      final checkout = await bookSeats(app, match, 'west', 2);
      final booking = checkout.booking!;
      expect(booking.seatCount, equals(2));
      expect(booking.total, equals(checkout.total));

      await app.tickets.load(app.auth.user!.id);
      expect(app.tickets.upcoming.single.id, equals(booking.id));

      // The seats now show as taken on a fresh seat map.
      final map = SeatSelectionController(match, app.seats);
      await map.load();
      for (final id in booking.seatIds) {
        expect(map.statusOf(id), equals(SeatStatus.booked));
      }

      expect(
        await app.tickets.cancel(booking.id),
        equals(CancelResult.cancelled),
      );
      expect(app.tickets.upcoming, isEmpty);
      expect(app.tickets.past.single.isCancelled, isTrue);

      await map.load();
      for (final id in booking.seatIds) {
        expect(map.statusOf(id), equals(SeatStatus.available));
      }
    },
  );

  test(
    'bookings, theme and reminder settings survive restarting the app',
    () async {
      final store = InMemoryStore();
      final first = newApp(store);
      await signUp(first);
      await first.matches.load();
      final booking = (await bookSeats(
        first,
        first.matches.byId('m2')!,
        'north',
        1,
      )).booking!;
      await first.theme.setMode(AppThemeMode.dark);
      await first.reminders.setEnabled(false);

      final second = newApp(store);
      await second.auth.restore();
      expect(second.auth.isSignedIn, isTrue);
      await second.tickets.load(second.auth.user!.id);
      expect(second.tickets.upcoming.single.id, equals(booking.id));
      expect(second.reminders.settings.enabled, isFalse);
      expect(second.theme.mode, equals(AppThemeMode.dark));
    },
  );

  test(
    'the "Tonight" demo match: reminder shows, cancelling is locked, dismiss sticks',
    () async {
      final store = InMemoryStore();
      final app = newApp(store);
      await signUp(app);
      await app.matches.load();

      final tonight = app.matches.byId('m0')!;
      expect(tonight.hasStarted(DateTime.now()), isFalse);
      final booking = (await bookSeats(app, tonight, 'south', 1)).booking!;
      await app.tickets.load(app.auth.user!.id);

      // A reminder is due (default: 3 hours before; this match is about 2.5 hours away).
      final due = app.reminders.due(app.tickets.upcoming, app.tickets.now);
      expect(due.single.booking.id, equals(booking.id));

      // Too close to kick-off to cancel.
      expect(
        await app.tickets.cancel(booking.id),
        equals(CancelResult.notAllowed),
      );
      expect(app.tickets.error, contains('24 hours'));
      expect(app.tickets.upcoming.single.isCancelled, isFalse);

      // Dismissing hides it, also after a restart.
      await app.reminders.dismiss(due.single.key);
      expect(app.reminders.due(app.tickets.upcoming, app.tickets.now), isEmpty);
      final restarted = newApp(store);
      await restarted.auth.restore();
      await restarted.tickets.load(restarted.auth.user!.id);
      expect(
        restarted.reminders.due(
          restarted.tickets.upcoming,
          restarted.tickets.now,
        ),
        isEmpty,
      );
    },
  );

  test(
    'two accounts on one phone: separate tickets, shared seat map',
    () async {
      final store = InMemoryStore();
      final app = newApp(store);

      await signUp(app, email: 'a@example.com', name: 'Fan A');
      await app.matches.load();
      final match = app.matches.byId('m3')!;
      final a = (await bookSeats(app, match, 'east-n', 2)).booking!;
      await app.tickets.load(app.auth.user!.id);
      expect(app.tickets.upcoming.length, equals(1));

      await app.auth.signOut();
      app.tickets.clear();
      expect(app.tickets.upcoming, isEmpty);

      await signUp(app, email: 'b@example.com', name: 'Fan B');
      await app.tickets.load(app.auth.user!.id);
      expect(app.tickets.upcoming, isEmpty); // B cannot see A's tickets
      expect(
        await app.tickets.cancel(a.id),
        equals(CancelResult.notFound),
      ); // nor cancel them

      // B sees A's seats as taken and cannot pay for them.
      final map = SeatSelectionController(match, app.seats);
      await map.load();
      for (final id in a.seatIds) {
        expect(map.toggle(id), equals(ToggleResult.unavailable));
      }

      // Signing A back in brings the ticket back.
      await app.auth.signOut();
      app.tickets.clear();
      expect(
        await app.auth.signIn(email: 'a@example.com', password: 'Secret123'),
        isTrue,
      );
      await app.tickets.load(app.auth.user!.id);
      expect(app.tickets.upcoming.single.id, equals(a.id));
    },
  );

  test(
    'a second buyer who had the same seat selected is stopped at checkout',
    () async {
      final app = newApp(InMemoryStore());
      await signUp(app);
      await app.matches.load();
      final match = app.matches.byId('m4')!;

      // Both screens load the map and pick the same seat.
      final early = SeatSelectionController(match, app.seats);
      final late = SeatSelectionController(match, app.seats);
      await early.load();
      await late.load();
      final seat = StadiumLayout.allSeatIds.firstWhere(
        (id) => !SoldSeats.forMatch(match).contains(id),
      );
      early.toggle(seat);
      late.toggle(seat);

      // The first one pays.
      final winner = CheckoutController(
        draft: early.draft!,
        userId: app.auth.user!.id,
        inventory: app.seats,
        payments: app.payments,
        bookings: app.bookings,
      );
      expect(await winner.pay(goodCard()), isTrue);

      // The second is told at "Continue" that the seat is gone, before any payment.
      final removed = await late.prepareCheckout();
      expect(removed, equals(<String>[seat]));
      expect(late.draft, isNull);
    },
  );

  test('tonight fixture is a rolling demo match on a quarter hour', () {
    final now = DateTime(2026, 12, 2, 13, 7);
    final m = MatchSeed.tonight(now);
    expect(m.id, equals('m0'));
    final wait = m.kickoff.difference(now);
    expect(wait.inMinutes, greaterThan(150));
    expect(wait.inMinutes, lessThanOrEqualTo(165));
    expect(m.kickoff.minute % 15, equals(0));
    expect(m.home, isNot(equals(m.away)));
  });

  test('tonight keeps its kick-off while the app stays open', () async {
    var clock = DateTime(2026, 12, 2, 13, 7);
    final repo = LocalMatchRepository(now: () => clock, includeTonight: true);
    final first = (await repo.fetchMatches()).first;
    clock = clock.add(const Duration(minutes: 40));
    final second = (await repo.fetchMatches()).first;
    expect(second.kickoff, equals(first.kickoff));
  });

  test('tonight fixture is only added when asked, and sorts first', () async {
    final plain = await LocalMatchRepository().fetchMatches();
    expect(plain.length, equals(10));
    expect(plain.any((m) => m.id == 'm0'), isFalse);

    final withTonight = await LocalMatchRepository(
      includeTonight: true,
    ).fetchMatches();
    expect(withTonight.length, equals(11));
    expect(withTonight.first.id, equals('m0'));
    for (var i = 1; i < withTonight.length; i++) {
      expect(
        withTonight[i].kickoff.isAfter(withTonight[i - 1].kickoff),
        isTrue,
        reason: withTonight[i].id,
      );
    }
  });

  test('tonight shows up in "this week" and in team search', () async {
    final app = newApp(InMemoryStore());
    await app.matches.load();
    app.matches.setDateFilter(DateFilter.thisWeek);
    expect(app.matches.visible.first.id, equals('m0'));
    app.matches.clearFilters();
    app.matches.setQuery('ravi');
    expect(app.matches.visible.map((m) => m.id), contains('m0'));
  });

  test('featured matches stay the three big fixtures', () async {
    final app = newApp(InMemoryStore());
    await app.matches.load();
    expect(
      app.matches.featured.map((m) => m.id).toSet(),
      equals(<String>{'m1', 'm5', 'm9'}),
    );
  });

  test(
    'change a booked seat: new seat taken, old seat freed, other fans see it',
    () async {
      final store = InMemoryStore();
      final app = newApp(store);
      await signUp(app);
      await app.matches.load();
      final match = app.matches.byId('m2')!;
      final booking = (await bookSeats(app, match, 'west', 2)).booking!;
      await app.tickets.load(app.auth.user!.id);

      final map = SeatSelectionController(match, app.seats);
      await map.load();
      final stand = StadiumLayout.west;
      String? target;
      for (var r = stand.rows - 1; r >= 0 && target == null; r--) {
        final id = stand.seatId(r, stand.seatsPerRow - 1);
        if (map.statusOf(id) == SeatStatus.available) target = id;
      }
      expect(target, isNotNull);

      final old = booking.seatIds.first;
      expect(
        await app.tickets.changeSeat(booking.id, old, target!),
        equals(SeatChangeResult.changed),
      );
      await map.load();
      expect(map.statusOf(old), equals(SeatStatus.available));
      expect(map.statusOf(target), equals(SeatStatus.booked));

      // Survives an app restart.
      final again = newApp(store);
      await again.auth.restore();
      await again.tickets.load(again.auth.user!.id);
      expect(
        again.tickets.upcoming.single.seatIds,
        equals(<String>[target, booking.seatIds.last]),
      );
    },
  );

  test(
    'the "Tonight" match: changing seat is locked (under 3 hours to kick-off)',
    () async {
      final app = newApp(InMemoryStore());
      await signUp(app);
      await app.matches.load();
      final tonight = app.matches.byId('m0')!;
      final booking = (await bookSeats(app, tonight, 'south', 1)).booking!;
      await app.tickets.load(app.auth.user!.id);

      final result = await app.tickets.changeSeat(
        booking.id,
        booking.seatIds.single,
        StadiumLayout.south.seatId(5, 13),
      );
      expect(result, equals(SeatChangeResult.notAllowed));
      expect(app.tickets.error, contains('3 hours'));
      expect(app.tickets.upcoming.single.seatIds, equals(booking.seatIds));
    },
  );
}
