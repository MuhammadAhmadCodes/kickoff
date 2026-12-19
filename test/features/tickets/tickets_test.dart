import 'package:flutter_test/flutter_test.dart';
import 'package:kickoff/core/services/key_value_store.dart';
import 'package:kickoff/features/booking/data/booking_repository.dart';
import 'package:kickoff/features/booking/data/payment_gateway.dart';
import 'package:kickoff/features/booking/domain/booking.dart';
import 'package:kickoff/features/booking/domain/card_details.dart';
import 'package:kickoff/features/booking/presentation/checkout_controller.dart';
import 'package:kickoff/features/matches/data/match_repository.dart';
import 'package:kickoff/features/matches/domain/football_match.dart';
import 'package:kickoff/features/matches/presentation/matches_controller.dart';
import 'package:kickoff/features/seats/data/seat_inventory.dart';
import 'package:kickoff/features/seats/domain/booking_draft.dart';
import 'package:kickoff/features/seats/domain/sold_seats.dart';
import 'package:kickoff/features/seats/domain/stadium_layout.dart';
import 'package:kickoff/features/tickets/domain/cancellation_policy.dart';
import 'package:kickoff/features/tickets/domain/seat_change_policy.dart';
import 'package:kickoff/features/tickets/domain/ticket_code.dart';
import 'package:kickoff/features/tickets/presentation/tickets_controller.dart';

final DateTime now = DateTime(2026, 12, 1, 18, 0);

List<FootballMatch> get matches => MatchSeed.generate(now);
FootballMatch get m1 => matches[0]; // kicks off in about 49 hours
FootballMatch get m2 => matches[1];

List<String> freeSeats(
  FootballMatch m,
  String standId,
  int count, {
  int skip = 0,
}) {
  final sold = SoldSeats.forMatch(m);
  final stand = StadiumLayout.standById(standId)!;
  final ids = <String>[];
  for (var r = 0; r < stand.rows; r++) {
    for (var c = 0; c < stand.seatsPerRow; c++) {
      final id = stand.seatId(r, c);
      if (!sold.contains(id)) ids.add(id);
    }
  }
  return ids.skip(skip).take(count).toList();
}

class _Failing implements PaymentGateway {
  _Failing(this.inner);
  final SimulatedPaymentGateway inner;
  bool failRefund = false;

  @override
  Future<PaymentReceipt> charge({
    required int amount,
    required CardDetails card,
  }) => inner.charge(amount: amount, card: card);

  @override
  Future<void> refund(String transactionId, {int? amount}) {
    if (failRefund) throw const PaymentException('bank down');
    return inner.refund(transactionId, amount: amount);
  }
}

class _FlakyBookings implements BookingRepository {
  _FlakyBookings(this.inner);
  final BookingRepository inner;
  bool failSave = false;
  int saves = 0;

  @override
  Future<void> save(Booking booking) {
    saves++;
    if (failSave) throw StateError('disk full');
    return inner.save(booking);
  }

  @override
  Future<List<Booking>> listFor(String userId) => inner.listFor(userId);
  @override
  Future<Booking?> byId(String id) => inner.byId(id);
}

class _Rig {
  _Rig() {
    inventory = LocalSeatInventory(store);
    simulated = SimulatedPaymentGateway(now: () => now);
    gateway = _Failing(simulated);
    repo = _FlakyBookings(LocalBookingRepository(store));
  }

  final InMemoryStore store = InMemoryStore();
  late final LocalSeatInventory inventory;
  late final SimulatedPaymentGateway simulated;
  late final _Failing gateway;
  late final _FlakyBookings repo;
  int _ref = 0;

  /// Makes a real booking through checkout, so payments and seats are real.
  Future<Booking> book(
    FootballMatch match,
    List<String> seats, {
    String userId = 'u1',
  }) async {
    var total = 0;
    for (final id in seats) {
      total += match.priceFor(StadiumLayout.parse(id)!.stand.tier);
    }
    final c = CheckoutController(
      draft: BookingDraft(match: match, seatIds: seats, total: total),
      userId: userId,
      inventory: inventory,
      payments: gateway,
      bookings: repo,
      now: () => now,
      newReference: () => 'KOREF${_ref++}',
    );
    final ok = await c.pay(
      CardDetails(
        number: '4242424242424242',
        holder: 'A B',
        expiry: '12/30',
        cvv: '123',
      ),
    );
    expect(ok, isTrue, reason: c.error);
    return c.booking!;
  }

  TicketsController controller({DateTime? at}) => TicketsController(
    bookings: repo,
    inventory: inventory,
    payments: gateway,
    now: () => at ?? now,
  );
}

void main() {
  group('CancellationPolicy', () {
    late Booking booking;
    setUp(() async {
      booking = await _Rig().book(m1, freeSeats(m1, 'west', 2));
    });

    test('free cancellation until 24 hours before kick-off', () {
      final deadline = CancellationPolicy.deadline(booking);
      expect(deadline, equals(m1.kickoff.subtract(const Duration(hours: 24))));
      expect(CancellationPolicy.canCancel(booking, now), isTrue);
      expect(CancellationPolicy.canCancel(booking, deadline), isTrue);
      expect(
        CancellationPolicy.canCancel(
          booking,
          deadline.add(const Duration(seconds: 1)),
        ),
        isFalse,
      );
    });

    test('the refund is the ticket price without the service fee', () {
      expect(CancellationPolicy.refundFor(booking), equals(booking.subtotal));
      expect(CancellationPolicy.refundFor(booking), lessThan(booking.total));
    });

    test('explains why a booking cannot be cancelled', () {
      expect(CancellationPolicy.blockedReason(booking, now), isNull);
      final late = m1.kickoff.subtract(const Duration(hours: 5));
      expect(
        CancellationPolicy.blockedReason(booking, late),
        contains('24 hours'),
      );
      final started = m1.kickoff.add(const Duration(minutes: 1));
      expect(
        CancellationPolicy.blockedReason(booking, started),
        contains('started'),
      );
      final cancelled = booking.copyWith(status: BookingStatus.cancelled);
      expect(
        CancellationPolicy.blockedReason(cancelled, now),
        contains('already'),
      );
      expect(CancellationPolicy.canCancel(cancelled, now), isFalse);
    });
  });

  group('TicketCode', () {
    final seat = StadiumLayout.eastVip.seatId(1, 4);

    test('round trips', () {
      final code = TicketCode.encode('KOABC234', seat);
      expect(code, startsWith('KO1:KOABC234:east-vip:1:4:'));
      final back = TicketCode.decode(code)!;
      expect(back.bookingId, equals('KOABC234'));
      expect(back.seatId, equals(seat));
    });

    test('is the same every time and different per seat and booking', () {
      expect(
        TicketCode.encode('KOA', seat),
        equals(TicketCode.encode('KOA', seat)),
      );
      expect(
        TicketCode.encode('KOA', seat),
        isNot(
          equals(TicketCode.encode('KOA', StadiumLayout.eastVip.seatId(1, 5))),
        ),
      );
      expect(
        TicketCode.encode('KOA', seat),
        isNot(equals(TicketCode.encode('KOB', seat))),
      );
    });

    test('rejects changed, made-up and damaged codes', () {
      final good = TicketCode.encode('KOABC234', seat);
      expect(
        TicketCode.decode(good.replaceFirst(':1:4:', ':1:5:')),
        isNull,
      ); // other seat
      expect(
        TicketCode.decode(good.replaceFirst('KOABC234', 'KOXYZ234')),
        isNull,
      );
      expect(TicketCode.decode(good.substring(0, good.length - 1)), isNull);
      expect(TicketCode.decode(good.replaceFirst('KO1', 'KO2')), isNull);
      expect(TicketCode.decode(''), isNull);
      expect(TicketCode.decode('hello'), isNull);
      expect(TicketCode.decode('KO1:KOA:nowhere:0:0:deadbeef'), isNull);
    });

    test('tolerates surrounding spaces from a scanner', () {
      final code = TicketCode.encode('KOABC234', seat);
      expect(TicketCode.decode('  $code\n'), isNotNull);
    });
  });

  group('TicketsController lists', () {
    test(
      'loads only the user\'s bookings, split into upcoming and past',
      () async {
        final rig = _Rig();
        final a = await rig.book(m1, freeSeats(m1, 'west', 1));
        final b = await rig.book(m2, freeSeats(m2, 'west', 1));
        await rig.book(m1, freeSeats(m1, 'north', 1), userId: 'other');

        final c = rig.controller();
        expect(c.state, equals(LoadState.idle));
        await c.load('u1');
        expect(c.state, equals(LoadState.loaded));
        expect(
          c.upcoming.map((x) => x.id).toList(),
          equals(<String>[a.id, b.id]),
        ); // soonest first
        expect(c.past, isEmpty);
      },
    );

    test('a match that has started moves a booking to the past list', () async {
      final rig = _Rig();
      final a = await rig.book(m1, freeSeats(m1, 'west', 1));
      final c = rig.controller(at: m1.kickoff.add(const Duration(minutes: 1)));
      await c.load('u1');
      expect(c.upcoming, isEmpty);
      expect(c.past.single.id, equals(a.id));
    });

    test('switching user clears the previous user\'s tickets first', () async {
      final rig = _Rig();
      await rig.book(m1, freeSeats(m1, 'west', 1));
      final c = rig.controller();
      await c.load('u1');
      expect(c.upcoming.length, equals(1));
      await c.load('u2');
      expect(c.upcoming, isEmpty);
      expect(c.byId('KOREF0'), isNull);
    });

    test('clear forgets everything', () async {
      final rig = _Rig();
      await rig.book(m1, freeSeats(m1, 'west', 1));
      final c = rig.controller();
      await c.load('u1');
      c.clear();
      expect(c.state, equals(LoadState.idle));
      expect(c.upcoming, isEmpty);
    });

    test('a failing first load shows an error and can be retried', () async {
      final repo = _ThrowingRepo()..fail = true;
      final c = TicketsController(
        bookings: repo,
        inventory: LocalSeatInventory(InMemoryStore()),
        payments: SimulatedPaymentGateway(now: () => now),
        now: () => now,
      );
      await c.load('u1');
      expect(c.state, equals(LoadState.error));
      repo.fail = false;
      await c.load('u1');
      expect(c.state, equals(LoadState.loaded));
    });

    test('a failing refresh keeps showing the old tickets', () async {
      final rig = _Rig();
      await rig.book(m1, freeSeats(m1, 'west', 1));
      final repo = _ThrowingRepo(rig.repo);
      final c = TicketsController(
        bookings: repo,
        inventory: rig.inventory,
        payments: rig.gateway,
        now: () => now,
      );
      await c.load('u1');
      repo.fail = true;
      await c.load('u1');
      expect(c.state, equals(LoadState.loaded));
      expect(c.upcoming.length, equals(1));
    });
  });

  group('TicketsController cancel', () {
    test(
      'cancelling refunds the ticket price, frees the seats and moves it to past',
      () async {
        final rig = _Rig();
        final seats = freeSeats(m1, 'west', 2);
        final booking = await rig.book(m1, seats);
        final c = rig.controller();
        await c.load('u1');

        expect(await c.cancel(booking.id), equals(CancelResult.cancelled));

        expect(c.upcoming, isEmpty);
        final cancelled = c.past.single;
        expect(cancelled.isCancelled, isTrue);
        expect(cancelled.cancelledAt, equals(now));
        expect(
          rig.simulated.refunds[booking.transactionId],
          equals(booking.subtotal),
        );
        expect(
          (await rig.inventory.unavailableSeats(
            m1,
          )).intersection(seats.toSet()),
          isEmpty,
        );
        // Saved for good, not only in memory.
        expect((await rig.repo.byId(booking.id))!.isCancelled, isTrue);
      },
    );

    test('freed seats can be booked again by someone else', () async {
      final rig = _Rig();
      final seats = freeSeats(m1, 'west', 1);
      final booking = await rig.book(m1, seats);
      final c = rig.controller();
      await c.load('u1');
      await c.cancel(booking.id);
      final again = await rig.book(m1, seats, userId: 'u2');
      expect(again.seatIds, equals(seats));
    });

    test('too close to kick-off: not allowed, nothing changes', () async {
      final rig = _Rig();
      final seats = freeSeats(m1, 'west', 1);
      final booking = await rig.book(m1, seats);
      final c = rig.controller(
        at: m1.kickoff.subtract(const Duration(hours: 10)),
      );
      await c.load('u1');

      expect(await c.cancel(booking.id), equals(CancelResult.notAllowed));
      expect(c.error, contains('24 hours'));
      expect(c.byId(booking.id)!.isCancelled, isFalse);
      expect(rig.simulated.refunds, isEmpty);
      expect(
        (await rig.inventory.unavailableSeats(m1)).containsAll(seats),
        isTrue,
      );
    });

    test('cancelling twice is refused the second time', () async {
      final rig = _Rig();
      final booking = await rig.book(m1, freeSeats(m1, 'west', 1));
      final c = rig.controller();
      await c.load('u1');
      expect(await c.cancel(booking.id), equals(CancelResult.cancelled));
      expect(await c.cancel(booking.id), equals(CancelResult.notAllowed));
      expect(rig.simulated.refunds.length, equals(1));
    });

    test('unknown booking id', () async {
      final rig = _Rig();
      final c = rig.controller();
      await c.load('u1');
      expect(await c.cancel('nope'), equals(CancelResult.notFound));
    });

    test('another user\'s booking cannot be cancelled', () async {
      final rig = _Rig();
      final theirs = await rig.book(
        m1,
        freeSeats(m1, 'west', 1),
        userId: 'other',
      );
      final c = rig.controller();
      await c.load('u1');
      expect(await c.cancel(theirs.id), equals(CancelResult.notFound));
      expect(rig.simulated.refunds, isEmpty);
    });

    test(
      'if the refund fails the booking is restored and seats stay booked',
      () async {
        final rig = _Rig();
        final seats = freeSeats(m1, 'west', 1);
        final booking = await rig.book(m1, seats);
        final c = rig.controller();
        await c.load('u1');

        rig.gateway.failRefund = true;
        expect(await c.cancel(booking.id), equals(CancelResult.failed));
        expect(c.error, contains('refund'));
        expect(c.byId(booking.id)!.isCancelled, isFalse);
        expect((await rig.repo.byId(booking.id))!.isCancelled, isFalse);
        expect(
          (await rig.inventory.unavailableSeats(m1)).containsAll(seats),
          isTrue,
        );

        // The user can simply try again once the bank is back.
        rig.gateway.failRefund = false;
        expect(await c.cancel(booking.id), equals(CancelResult.cancelled));
      },
    );

    test('if saving fails nothing is refunded', () async {
      final rig = _Rig();
      final seats = freeSeats(m1, 'west', 1);
      final booking = await rig.book(m1, seats);
      final c = rig.controller();
      await c.load('u1');

      rig.repo.failSave = true;
      expect(await c.cancel(booking.id), equals(CancelResult.failed));
      expect(rig.simulated.refunds, isEmpty);
      expect(c.byId(booking.id)!.isCancelled, isFalse);
      expect(
        (await rig.inventory.unavailableSeats(m1)).containsAll(seats),
        isTrue,
      );
    });

    test('a second tap while cancelling is ignored', () async {
      final rig = _Rig();
      final booking = await rig.book(m1, freeSeats(m1, 'west', 1));
      final c = rig.controller();
      await c.load('u1');
      final results = await Future.wait(<Future<CancelResult>>[
        c.cancel(booking.id),
        c.cancel(booking.id),
      ]);
      expect(
        results,
        equals(<CancelResult>[CancelResult.cancelled, CancelResult.busy]),
      );
      expect(rig.simulated.refunds.length, equals(1));
      expect(c.cancellingId, isNull);
    });

    test('listeners hear the start and the end of a cancellation', () async {
      final rig = _Rig();
      final booking = await rig.book(m1, freeSeats(m1, 'west', 1));
      final c = rig.controller();
      await c.load('u1');
      final seen = <String?>[];
      c.addListener(() => seen.add(c.cancellingId));
      await c.cancel(booking.id);
      expect(seen.first, equals(booking.id));
      expect(seen.last, isNull);
    });

    test('does not notify after dispose', () async {
      final rig = _Rig();
      final booking = await rig.book(m1, freeSeats(m1, 'west', 1));
      final c = rig.controller();
      await c.load('u1');
      final pending = c.cancel(booking.id);
      c.dispose();
      await pending;
    });
  });

  group('SeatChangePolicy', () {
    late Booking booking;
    setUp(() async {
      booking = await _Rig().book(m1, freeSeats(m1, 'west', 2));
    });

    test('seats can be changed until 3 hours before kick-off', () {
      final deadline = SeatChangePolicy.deadline(booking);
      expect(deadline, equals(m1.kickoff.subtract(const Duration(hours: 3))));
      expect(SeatChangePolicy.canChange(booking, now), isTrue);
      expect(SeatChangePolicy.canChange(booking, deadline), isTrue);
      expect(
        SeatChangePolicy.canChange(
          booking,
          deadline.add(const Duration(seconds: 1)),
        ),
        isFalse,
      );
    });

    test('is stricter than nothing but looser than cancelling', () {
      // 5 hours before kick-off: cancelling is closed, changing is still open.
      final fiveHours = m1.kickoff.subtract(const Duration(hours: 5));
      expect(CancellationPolicy.canCancel(booking, fiveHours), isFalse);
      expect(SeatChangePolicy.canChange(booking, fiveHours), isTrue);
    });

    test('explains why a change is blocked', () {
      expect(SeatChangePolicy.blockedReason(booking, now), isNull);
      final late = m1.kickoff.subtract(const Duration(hours: 2));
      expect(
        SeatChangePolicy.blockedReason(booking, late),
        contains('3 hours'),
      );
      final started = m1.kickoff.add(const Duration(minutes: 1));
      expect(
        SeatChangePolicy.blockedReason(booking, started),
        contains('started'),
      );
      final cancelled = booking.copyWith(status: BookingStatus.cancelled);
      expect(
        SeatChangePolicy.blockedReason(cancelled, now),
        contains('cancelled'),
      );
    });

    test('time left counts down and never goes below zero', () {
      final deadline = SeatChangePolicy.deadline(booking);
      expect(
        SeatChangePolicy.timeLeft(
          booking,
          deadline.subtract(const Duration(hours: 2, minutes: 10)),
        ),
        equals(const Duration(hours: 2, minutes: 10)),
      );
      expect(
        SeatChangePolicy.timeLeft(
          booking,
          deadline.add(const Duration(hours: 1)),
        ),
        equals(Duration.zero),
      );
    });

    test('countdown text', () {
      expect(SeatChangePolicy.countdown(Duration.zero), equals('closed'));
      expect(
        SeatChangePolicy.countdown(const Duration(seconds: 20)),
        equals('1 min'),
      );
      expect(
        SeatChangePolicy.countdown(const Duration(minutes: 45)),
        equals('45 min'),
      );
      expect(
        SeatChangePolicy.countdown(const Duration(hours: 2, minutes: 5)),
        equals('2 h 5 min'),
      );
      expect(
        SeatChangePolicy.countdown(const Duration(days: 1, hours: 3)),
        equals('1 d 3 h'),
      );
    });

    test('a swap must stay in the same category and the same booking', () {
      final own = booking.seatIds.first;
      final other = booking.seatIds.last;
      final westFree = freeSeats(m1, 'west', 1, skip: 9).single;
      final eastFree = freeSeats(m1, 'east-n', 1).single;
      final eastSouthFree = freeSeats(m1, 'east-s', 1).single;
      final northFree = freeSeats(m1, 'north', 1).single;

      expect(SeatChangePolicy.invalidSwap(booking, own, westFree), isNull);
      expect(
        SeatChangePolicy.invalidSwap(booking, own, northFree),
        contains('same category'),
      );
      expect(
        SeatChangePolicy.invalidSwap(booking, own, eastFree),
        contains('Premium'),
      );
      expect(
        SeatChangePolicy.invalidSwap(booking, own, other),
        contains('already'),
      );
      expect(
        SeatChangePolicy.invalidSwap(booking, westFree, own),
        contains('not part'),
      );
      expect(
        SeatChangePolicy.invalidSwap(booking, own, 'nowhere:1:1'),
        contains('exist'),
      );

      // Two different stands of one tier are interchangeable.
      final std = booking.copyWith(seatIds: <String>[eastFree]);
      expect(
        SeatChangePolicy.invalidSwap(std, eastFree, eastSouthFree),
        isNull,
      );
    });
  });

  group('TicketsController changeSeat', () {
    test(
      'moves one seat, keeps the price, frees the old seat, takes the new',
      () async {
        final rig = _Rig();
        final seats = freeSeats(m1, 'west', 2);
        final booking = await rig.book(m1, seats);
        final c = rig.controller();
        await c.load('u1');
        final target = freeSeats(m1, 'west', 1, skip: 9).single;

        expect(
          await c.changeSeat(booking.id, seats[0], target),
          equals(SeatChangeResult.changed),
        );

        final updated = c.byId(booking.id)!;
        expect(updated.seatIds, equals(<String>[target, seats[1]]));
        expect(updated.subtotal, equals(booking.subtotal));
        expect(updated.total, equals(booking.total));
        expect(updated.transactionId, equals(booking.transactionId));
        expect(c.changingId, isNull);

        final taken = await rig.inventory.unavailableSeats(m1);
        expect(taken, contains(target));
        expect(taken, contains(seats[1]));
        expect(taken, isNot(contains(seats[0])));

        // Saved for good, not only in memory.
        expect(
          (await rig.repo.byId(booking.id))!.seatIds,
          equals(updated.seatIds),
        );
      },
    );

    test('moving to a different stand of the same category works', () async {
      final rig = _Rig();
      final from = freeSeats(m1, 'east-n', 1).single;
      final booking = await rig.book(m1, <String>[from]);
      final c = rig.controller();
      await c.load('u1');
      final to = freeSeats(m1, 'east-s', 1).single;

      expect(
        await c.changeSeat(booking.id, from, to),
        equals(SeatChangeResult.changed),
      );
      expect(
        c.byId(booking.id)!.seatLabels.single,
        startsWith('East Standard South'),
      );
    });

    test('the ticket QR code follows the new seat', () async {
      final rig = _Rig();
      final seats = freeSeats(m1, 'west', 1);
      final booking = await rig.book(m1, seats);
      final c = rig.controller();
      await c.load('u1');
      final target = freeSeats(m1, 'west', 1, skip: 9).single;
      await c.changeSeat(booking.id, seats.single, target);

      final code = TicketCode.encode(
        booking.id,
        c.byId(booking.id)!.seatIds.single,
      );
      expect(code, isNot(equals(TicketCode.encode(booking.id, seats.single))));
      expect(TicketCode.decode(code)!.seatId, equals(target));
    });

    test('is refused less than 3 hours before kick-off', () async {
      final rig = _Rig();
      final seats = freeSeats(m1, 'west', 1);
      final booking = await rig.book(m1, seats);
      final c = rig.controller(
        at: m1.kickoff.subtract(const Duration(hours: 2, minutes: 59)),
      );
      await c.load('u1');
      final target = freeSeats(m1, 'west', 1, skip: 9).single;

      expect(
        await c.changeSeat(booking.id, seats.single, target),
        equals(SeatChangeResult.notAllowed),
      );
      expect(c.error, contains('3 hours'));
      expect(c.byId(booking.id)!.seatIds, equals(seats));
      expect(await rig.inventory.unavailableSeats(m1), isNot(contains(target)));
    });

    test('is allowed exactly at the deadline', () async {
      final rig = _Rig();
      final seats = freeSeats(m1, 'west', 1);
      final booking = await rig.book(m1, seats);
      final c = rig.controller(
        at: m1.kickoff.subtract(const Duration(hours: 3)),
      );
      await c.load('u1');
      final target = freeSeats(m1, 'west', 1, skip: 9).single;
      expect(
        await c.changeSeat(booking.id, seats.single, target),
        equals(SeatChangeResult.changed),
      );
    });

    test('a cancelled booking cannot be changed', () async {
      final rig = _Rig();
      final seats = freeSeats(m1, 'west', 1);
      final booking = await rig.book(m1, seats);
      final c = rig.controller();
      await c.load('u1');
      await c.cancel(booking.id);
      final target = freeSeats(m1, 'west', 1, skip: 9).single;
      expect(
        await c.changeSeat(booking.id, seats.single, target),
        equals(SeatChangeResult.notAllowed),
      );
    });

    test(
      'another category, an own seat or a stranger seat is rejected',
      () async {
        final rig = _Rig();
        final seats = freeSeats(m1, 'west', 2);
        final booking = await rig.book(m1, seats);
        final c = rig.controller();
        await c.load('u1');

        final north = freeSeats(m1, 'north', 1).single;
        expect(
          await c.changeSeat(booking.id, seats[0], north),
          equals(SeatChangeResult.invalid),
        );
        expect(c.error, contains('same category'));
        expect(
          await c.changeSeat(booking.id, seats[0], seats[1]),
          equals(SeatChangeResult.invalid),
        );
        final free = freeSeats(m1, 'west', 2, skip: 9);
        expect(
          await c.changeSeat(booking.id, free[0], free[1]),
          equals(SeatChangeResult.invalid),
        );
        expect(c.byId(booking.id)!.seatIds, equals(seats));
        expect(
          await rig.inventory.unavailableSeats(m1),
          isNot(contains(north)),
        );
      },
    );

    test(
      'a seat someone else just took is refused and nothing changes',
      () async {
        final rig = _Rig();
        final seats = freeSeats(m1, 'west', 1);
        final booking = await rig.book(m1, seats);
        final c = rig.controller();
        await c.load('u1');
        final target = freeSeats(m1, 'west', 1, skip: 9).single;
        await rig.inventory.reserve(m1, <String>{target}); // someone else

        expect(
          await c.changeSeat(booking.id, seats.single, target),
          equals(SeatChangeResult.seatTaken),
        );
        expect(c.error, contains('just taken'));
        expect(c.byId(booking.id)!.seatIds, equals(seats));
        expect(
          await rig.inventory.unavailableSeats(m1),
          contains(seats.single),
        );
      },
    );

    test('a sold-out seat from the stadium data is refused', () async {
      final rig = _Rig();
      final seats = freeSeats(m1, 'west', 1);
      final booking = await rig.book(m1, seats);
      final c = rig.controller();
      await c.load('u1');
      final sold = SoldSeats.forMatch(
        m1,
      ).where((id) => id.startsWith('west:')).first;
      expect(
        await c.changeSeat(booking.id, seats.single, sold),
        equals(SeatChangeResult.seatTaken),
      );
    });

    test(
      'if saving fails the new seat is given back and the old one kept',
      () async {
        final rig = _Rig();
        final seats = freeSeats(m1, 'west', 1);
        final booking = await rig.book(m1, seats);
        final c = rig.controller();
        await c.load('u1');
        final target = freeSeats(m1, 'west', 1, skip: 9).single;

        rig.repo.failSave = true;
        expect(
          await c.changeSeat(booking.id, seats.single, target),
          equals(SeatChangeResult.failed),
        );
        expect(c.byId(booking.id)!.seatIds, equals(seats));
        final taken = await rig.inventory.unavailableSeats(m1);
        expect(taken, isNot(contains(target)));
        expect(taken, contains(seats.single));

        // And it works again once the problem is gone.
        rig.repo.failSave = false;
        expect(
          await c.changeSeat(booking.id, seats.single, target),
          equals(SeatChangeResult.changed),
        );
      },
    );

    test('two quick taps do not run twice', () async {
      final rig = _Rig();
      final seats = freeSeats(m1, 'west', 1);
      final booking = await rig.book(m1, seats);
      final c = rig.controller();
      await c.load('u1');
      final targets = freeSeats(m1, 'west', 2, skip: 9);

      final first = c.changeSeat(booking.id, seats.single, targets[0]);
      final second = c.changeSeat(booking.id, seats.single, targets[1]);
      expect(await second, equals(SeatChangeResult.busy));
      expect(await first, equals(SeatChangeResult.changed));
      expect(c.byId(booking.id)!.seatIds, equals(<String>[targets[0]]));
      expect(
        await rig.inventory.unavailableSeats(m1),
        isNot(contains(targets[1])),
      );
    });

    test('an unknown booking is reported', () async {
      final rig = _Rig();
      final c = rig.controller();
      await c.load('u1');
      expect(
        await c.changeSeat('nope', 'west:0:0', 'west:0:1'),
        equals(SeatChangeResult.notFound),
      );
    });

    test('a seat can be changed twice in a row', () async {
      final rig = _Rig();
      final seats = freeSeats(m1, 'west', 1);
      final booking = await rig.book(m1, seats);
      final c = rig.controller();
      await c.load('u1');
      final t = freeSeats(m1, 'west', 2, skip: 9);
      expect(
        await c.changeSeat(booking.id, seats.single, t[0]),
        equals(SeatChangeResult.changed),
      );
      expect(
        await c.changeSeat(booking.id, t[0], t[1]),
        equals(SeatChangeResult.changed),
      );
      expect(c.byId(booking.id)!.seatIds, equals(<String>[t[1]]));
      final taken = await rig.inventory.unavailableSeats(m1);
      expect(taken, contains(t[1]));
      expect(taken, isNot(contains(t[0])));
      expect(taken, isNot(contains(seats.single)));
    });
  });

  group('Booking copyWith seats', () {
    test('replaces seats only and survives a save/load round trip', () async {
      final rig = _Rig();
      final booking = await rig.book(m1, freeSeats(m1, 'west', 2));
      final moved = booking.copyWith(
        seatIds: <String>['west:6:11', 'west:6:10'],
      );
      expect(moved.id, equals(booking.id));
      expect(moved.subtotal, equals(booking.subtotal));
      expect(
        Booking.tryFromJson(moved.toJson())!.seatIds,
        equals(moved.seatIds),
      );
      expect(booking.copyWith().seatIds, equals(booking.seatIds));
    });
  });

  group('Booking cancelledAt', () {
    test('is saved and restored', () async {
      final rig = _Rig();
      final booking = await rig.book(m1, freeSeats(m1, 'west', 1));
      expect(Booking.tryFromJson(booking.toJson())!.cancelledAt, isNull);
      final cancelled = booking.copyWith(
        status: BookingStatus.cancelled,
        cancelledAt: now,
      );
      final back = Booking.tryFromJson(cancelled.toJson())!;
      expect(back.isCancelled, isTrue);
      expect(back.cancelledAt, equals(now));
    });
  });
}

class _ThrowingRepo implements BookingRepository {
  _ThrowingRepo([BookingRepository? inner])
    : inner = inner ?? LocalBookingRepository(InMemoryStore());
  final BookingRepository inner;
  bool fail = false;

  @override
  Future<void> save(Booking booking) => inner.save(booking);
  @override
  Future<List<Booking>> listFor(String userId) async {
    if (fail) throw StateError('offline');
    return inner.listFor(userId);
  }

  @override
  Future<Booking?> byId(String id) => inner.byId(id);
}
