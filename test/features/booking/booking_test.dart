import 'package:flutter_test/flutter_test.dart';
import 'package:kickoff/core/services/key_value_store.dart';
import 'package:kickoff/features/booking/data/booking_repository.dart';
import 'package:kickoff/features/booking/data/payment_gateway.dart';
import 'package:kickoff/features/booking/domain/booking.dart';
import 'package:kickoff/features/booking/domain/card_details.dart';
import 'package:kickoff/features/booking/domain/pricing.dart';
import 'package:kickoff/features/booking/presentation/checkout_controller.dart';
import 'package:kickoff/features/matches/data/match_repository.dart';
import 'package:kickoff/features/matches/domain/football_match.dart';
import 'package:kickoff/features/matches/domain/ticket_tier.dart';
import 'package:kickoff/features/seats/data/seat_inventory.dart';
import 'package:kickoff/features/seats/domain/booking_draft.dart';
import 'package:kickoff/features/seats/domain/sold_seats.dart';
import 'package:kickoff/features/seats/domain/stadium_layout.dart';

final DateTime now = DateTime(2026, 11, 30, 18, 0);

FootballMatch get match => MatchSeed.generate(now).first; // m1, multiplier 1.3

List<String> freeSeats(String standId, int count, {FootballMatch? forMatch}) {
  final m = forMatch ?? match;
  final sold = SoldSeats.forMatch(m);
  final stand = StadiumLayout.standById(standId)!;
  final ids = <String>[];
  for (var r = 0; r < stand.rows; r++) {
    for (var c = 0; c < stand.seatsPerRow; c++) {
      final id = stand.seatId(r, c);
      if (!sold.contains(id)) ids.add(id);
    }
  }
  return ids.take(count).toList();
}

BookingDraft draftOf(List<String> seats, {FootballMatch? forMatch}) {
  final m = forMatch ?? match;
  var total = 0;
  for (final id in seats) {
    total += m.priceFor(StadiumLayout.parse(id)!.stand.tier);
  }
  return BookingDraft(match: m, seatIds: seats, total: total);
}

CardDetails card([String number = '4242 4242 4242 4242']) => CardDetails(
  number: number,
  holder: 'Muhammad Ahmad',
  expiry: '12/30',
  cvv: '123',
);

class _CountingGateway implements PaymentGateway {
  _CountingGateway(this.inner);
  final SimulatedPaymentGateway inner;
  int charges = 0;
  int refunds = 0;
  bool throwUnexpected = false;

  @override
  Future<PaymentReceipt> charge({
    required int amount,
    required CardDetails card,
  }) {
    charges++;
    if (throwUnexpected) throw StateError('boom');
    return inner.charge(amount: amount, card: card);
  }

  @override
  Future<void> refund(String transactionId, {int? amount}) {
    refunds++;
    return inner.refund(transactionId, amount: amount);
  }
}

class _FailingBookings implements BookingRepository {
  @override
  Future<void> save(Booking booking) async => throw StateError('disk full');
  @override
  Future<List<Booking>> listFor(String userId) async => <Booking>[];
  @override
  Future<Booking?> byId(String id) async => null;
}

class _Rig {
  _Rig({
    FootballMatch? forMatch,
    BookingRepository? bookings,
    KeyValueStore? store,
  }) : store = store ?? InMemoryStore() {
    inventory = LocalSeatInventory(this.store);
    simulated = SimulatedPaymentGateway(now: () => now);
    gateway = _CountingGateway(simulated);
    this.bookings = bookings ?? LocalBookingRepository(this.store);
    this.forMatch = forMatch ?? match;
  }

  final KeyValueStore store;
  late final LocalSeatInventory inventory;
  late final SimulatedPaymentGateway simulated;
  late final _CountingGateway gateway;
  late final BookingRepository bookings;
  late final FootballMatch forMatch;

  CheckoutController controller(List<String> seats, {DateTime? at}) {
    var counter = 0;
    return CheckoutController(
      draft: draftOf(seats, forMatch: forMatch),
      userId: 'u1',
      inventory: inventory,
      payments: gateway,
      bookings: bookings,
      now: () => at ?? now,
      newReference: () => 'KOTEST${counter++}',
    );
  }
}

void main() {
  group('BookingPricing', () {
    test('adds a fee per ticket', () {
      expect(BookingPricing.feeFor(0), equals(0));
      expect(BookingPricing.feeFor(3), equals(3 * BookingPricing.feePerTicket));
      expect(
        BookingPricing.totalFor(10000, 2),
        equals(10000 + 2 * BookingPricing.feePerTicket),
      );
    });
  });

  group('CardDetails', () {
    test('removes spaces and keeps only the last four digits visible', () {
      final c = card();
      expect(c.number, equals('4242424242424242'));
      expect(c.last4, equals('4242'));
      expect(c.toString(), isNot(contains('4242424242424242')));
      expect(c.toString(), contains('4242'));
    });

    test('detects the brand', () {
      expect(
        CardDetails.detectBrand('4242424242424242'),
        equals(CardBrand.visa),
      );
      expect(
        CardDetails.detectBrand('5555555555554444'),
        equals(CardBrand.mastercard),
      );
      expect(
        CardDetails.detectBrand('2223003122003222'),
        equals(CardBrand.mastercard),
      );
      expect(
        CardDetails.detectBrand('3782822463100005'),
        equals(CardBrand.unknown),
      );
      expect(CardDetails.detectBrand(''), equals(CardBrand.unknown));
      expect(CardDetails.detectBrand('5'), equals(CardBrand.unknown));
    });
  });

  group('Match and Booking JSON', () {
    test('a match survives a round trip', () {
      final back = FootballMatch.tryFromJson(match.toJson())!;
      expect(back, equals(match));
      expect(back.home.name, equals(match.home.name));
      expect(back.home.colorValue, equals(match.home.colorValue));
      expect(back.priceMultiplier, equals(match.priceMultiplier));
      expect(back.featured, equals(match.featured));
      expect(
        back.priceFor(TicketTier.vip),
        equals(match.priceFor(TicketTier.vip)),
      );
    });

    test('damaged match data gives null', () {
      expect(FootballMatch.tryFromJson(null), isNull);
      expect(FootballMatch.tryFromJson('x'), isNull);
      expect(FootballMatch.tryFromJson(<String, Object?>{'id': 'm1'}), isNull);
    });

    Booking sample() => Booking(
      id: 'KOABC234',
      userId: 'u1',
      match: match,
      seatIds: freeSeats('west', 2),
      subtotal: 19500,
      fee: 100,
      createdAt: now,
      cardBrand: CardBrand.visa,
      cardLast4: '4242',
      transactionId: 'TXN1',
    );

    test('a booking survives a round trip', () {
      final b = sample();
      final back = Booking.tryFromJson(b.toJson())!;
      expect(back.id, equals(b.id));
      expect(back.seatIds, equals(b.seatIds));
      expect(back.total, equals(19600));
      expect(back.match, equals(b.match));
      expect(back.cardBrand, equals(CardBrand.visa));
      expect(back.status, equals(BookingStatus.confirmed));
      expect(back.createdAt, equals(now));
    });

    test('seat labels and upcoming/cancelled logic', () {
      final b = sample();
      expect(b.seatLabels.first, startsWith('West Premium'));
      expect(b.isUpcoming(now), isTrue);
      expect(
        b.isUpcoming(match.kickoff.add(const Duration(minutes: 1))),
        isFalse,
      );
      final cancelled = b.copyWith(status: BookingStatus.cancelled);
      expect(cancelled.isCancelled, isTrue);
      expect(cancelled.isUpcoming(now), isFalse);
      expect(b.isCancelled, isFalse);
    });

    test('unknown seats are dropped and no seats at all means damaged', () {
      final json = sample().toJson();
      json['seats'] = <Object>['bogus', ...freeSeats('west', 1)];
      expect(Booking.tryFromJson(json)!.seatIds.length, equals(1));
      json['seats'] = <Object>['bogus'];
      expect(Booking.tryFromJson(json), isNull);
    });

    test('seat list cannot be changed from outside', () {
      expect(() => sample().seatIds.add('x'), throwsUnsupportedError);
    });
  });

  group('SimulatedPaymentGateway', () {
    final gateway = SimulatedPaymentGateway(now: () => now);

    test('charges a valid card', () async {
      final r = await gateway.charge(amount: 5000, card: card());
      expect(r.amount, equals(5000));
      expect(r.last4, equals('4242'));
      expect(r.brand, equals(CardBrand.visa));
      expect(r.transactionId, startsWith('TXN'));
    });

    test('every charge gets its own transaction id', () async {
      final a = await gateway.charge(amount: 100, card: card());
      final b = await gateway.charge(amount: 100, card: card());
      expect(a.transactionId, isNot(equals(b.transactionId)));
    });

    test('special card endings fail in different ways', () async {
      await expectLater(
        () => gateway.charge(amount: 100, card: card('4000 0000 0000 0002')),
        throwsA(
          predicate<PaymentException>(
            (e) => e.message.contains('declined') && !e.retryable,
          ),
        ),
      );
      await expectLater(
        () => gateway.charge(amount: 100, card: card('4000 0000 0000 9995')),
        throwsA(
          predicate<PaymentException>(
            (e) => e.message.contains('Insufficient'),
          ),
        ),
      );
      await expectLater(
        () => gateway.charge(amount: 100, card: card('4000 0000 0000 0119')),
        throwsA(predicate<PaymentException>((e) => e.retryable)),
      );
    });

    test('rejects bad card data and bad amounts', () async {
      await expectLater(
        () => gateway.charge(amount: 100, card: card('1234 5678 9012 3456')),
        throwsA(isA<PaymentException>()),
      );
      await expectLater(
        () => gateway.charge(
          amount: 100,
          card: CardDetails(
            number: '4242424242424242',
            holder: 'A B',
            expiry: '01/20',
            cvv: '123',
          ),
        ),
        throwsA(isA<PaymentException>()),
      );
      await expectLater(
        () => gateway.charge(amount: 0, card: card()),
        throwsA(isA<PaymentException>()),
      );
    });

    group('lenient cards (demo mode)', () {
      final lenient = SimulatedPaymentGateway(
        now: () => now,
        lenientCards: true,
      );

      test('any 16-digit number and any expiry are charged', () async {
        final r = await lenient.charge(
          amount: 100,
          card: CardDetails(
            number: '1111 1111 1111 1111',
            holder: 'A B',
            expiry: '01/20',
            cvv: '000',
          ),
        );
        expect(r.last4, equals('1111'));
      });

      test('special endings still fail', () async {
        await expectLater(
          () => lenient.charge(amount: 100, card: card('1111 1111 1111 0002')),
          throwsA(isA<PaymentException>()),
        );
        await expectLater(
          () => lenient.charge(amount: 100, card: card('1111 1111 1111 0119')),
          throwsA(predicate<PaymentException>((e) => e.retryable)),
        );
      });

      test('still needs 16 digits, a name and a CVV', () async {
        await expectLater(
          () => lenient.charge(amount: 100, card: card('1111')),
          throwsA(isA<PaymentException>()),
        );
        await expectLater(
          () => lenient.charge(
            amount: 100,
            card: CardDetails(
              number: '1111 1111 1111 1111',
              holder: '',
              expiry: '12/30',
              cvv: '123',
            ),
          ),
          throwsA(isA<PaymentException>()),
        );
        await expectLater(
          () => lenient.charge(
            amount: 100,
            card: CardDetails(
              number: '1111 1111 1111 1111',
              holder: 'A B',
              expiry: '12/30',
              cvv: '1',
            ),
          ),
          throwsA(isA<PaymentException>()),
        );
      });
    });

    test('refund removes an active charge', () async {
      final g = SimulatedPaymentGateway(now: () => now);
      final r = await g.charge(amount: 100, card: card());
      expect(g.activeCharges, contains(r.transactionId));
      await g.refund(r.transactionId);
      expect(g.activeCharges, isEmpty);
    });
  });

  group('LocalBookingRepository', () {
    Booking make(String id, String user, DateTime created) => Booking(
      id: id,
      userId: user,
      match: match,
      seatIds: freeSeats('north', 1),
      subtotal: 2600,
      fee: 50,
      createdAt: created,
      cardBrand: CardBrand.visa,
      cardLast4: '4242',
      transactionId: 't$id',
    );

    test('lists only the user\'s bookings, newest first', () async {
      final repo = LocalBookingRepository(InMemoryStore());
      await repo.save(make('A', 'u1', DateTime(2026, 11, 1)));
      await repo.save(make('B', 'u2', DateTime(2026, 11, 2)));
      await repo.save(make('C', 'u1', DateTime(2026, 11, 3)));
      final mine = await repo.listFor('u1');
      expect(mine.map((b) => b.id).toList(), equals(<String>['C', 'A']));
      expect(await repo.listFor('nobody'), isEmpty);
    });

    test('saving the same id replaces the booking', () async {
      final repo = LocalBookingRepository(InMemoryStore());
      final b = make('A', 'u1', DateTime(2026, 11, 1));
      await repo.save(b);
      await repo.save(b.copyWith(status: BookingStatus.cancelled));
      final all = await repo.listFor('u1');
      expect(all.length, equals(1));
      expect(all.single.isCancelled, isTrue);
    });

    test('byId finds or returns null', () async {
      final repo = LocalBookingRepository(InMemoryStore());
      await repo.save(make('A', 'u1', DateTime(2026, 11, 1)));
      expect((await repo.byId('A'))!.id, equals('A'));
      expect(await repo.byId('missing'), isNull);
    });

    test('data survives reopening the store', () async {
      final store = InMemoryStore();
      await LocalBookingRepository(
        store,
      ).save(make('A', 'u1', DateTime(2026, 11, 1)));
      expect(
        (await LocalBookingRepository(store).listFor('u1')).length,
        equals(1),
      );
    });

    test('damaged entries are skipped, good ones kept', () async {
      final store = InMemoryStore();
      final repo = LocalBookingRepository(store);
      await repo.save(make('A', 'u1', DateTime(2026, 11, 1)));
      final good =
          store.readJson(LocalBookingRepository.storageKey)! as List<Object?>;
      await store.writeJson(LocalBookingRepository.storageKey, <Object?>[
        ...good,
        'garbage',
        <String, Object?>{'id': 'broken'},
      ]);
      expect((await repo.listFor('u1')).length, equals(1));

      await store.setString(LocalBookingRepository.storageKey, '{oops');
      expect(await repo.listFor('u1'), isEmpty);
    });

    test('parallel saves do not lose any booking', () async {
      final repo = LocalBookingRepository(
        InMemoryStore(),
        latency: const Duration(milliseconds: 3),
      );
      await Future.wait(<Future<void>>[
        for (var i = 0; i < 8; i++)
          repo.save(make('B$i', 'u1', DateTime(2026, 11, 1 + i))),
      ]);
      expect((await repo.listFor('u1')).length, equals(8));
    });
  });

  group('CheckoutController', () {
    test('totals include the fee', () {
      final rig = _Rig();
      final seats = freeSeats('west', 2);
      final c = rig.controller(seats);
      expect(c.subtotal, equals(2 * match.priceFor(TicketTier.premium)));
      expect(c.fee, equals(2 * BookingPricing.feePerTicket));
      expect(c.total, equals(c.subtotal + c.fee));
    });

    test('a good payment books the seats and saves the booking', () async {
      final rig = _Rig();
      final seats = freeSeats('west', 2);
      final c = rig.controller(seats);
      expect(await c.pay(card()), isTrue);

      expect(c.state, equals(CheckoutState.done));
      final b = c.booking!;
      expect(b.id, equals('KOTEST0'));
      expect(b.seatIds, equals(seats));
      expect(b.total, equals(c.total));
      expect(b.cardLast4, equals('4242'));
      expect(b.status, equals(BookingStatus.confirmed));

      expect((await rig.bookings.listFor('u1')).single.id, equals(b.id));
      final unavailable = await rig.inventory.unavailableSeats(match);
      expect(unavailable.containsAll(seats), isTrue);
      expect(rig.gateway.charges, equals(1));
    });

    test('the amount charged equals subtotal plus fee', () async {
      final rig = _Rig();
      final c = rig.controller(freeSeats('north', 3));
      await c.pay(card());
      expect(rig.simulated.activeCharges.length, equals(1));
      expect(
        c.booking!.total,
        equals(3 * match.priceFor(TicketTier.economy) + 3 * 50),
      );
    });

    test('a declined card keeps the seats free and nothing is saved', () async {
      final rig = _Rig();
      final seats = freeSeats('west', 2);
      final c = rig.controller(seats);
      expect(await c.pay(card('4000 0000 0000 0002')), isFalse);

      expect(c.state, equals(CheckoutState.editing));
      expect(c.error, contains('declined'));
      expect(c.seatsLost, isFalse);
      expect(
        (await rig.inventory.unavailableSeats(
          match,
        )).intersection(seats.toSet()),
        isEmpty,
      );
      expect(await rig.bookings.listFor('u1'), isEmpty);
    });

    test('after a decline the user can retry with another card', () async {
      final rig = _Rig();
      final c = rig.controller(freeSeats('west', 1));
      expect(await c.pay(card('4000 0000 0000 0002')), isFalse);
      expect(await c.pay(card()), isTrue);
      expect(c.error, isNull);
      expect(c.state, equals(CheckoutState.done));
    });

    test('an unexpected gateway crash still releases the seats', () async {
      final rig = _Rig();
      rig.gateway.throwUnexpected = true;
      final seats = freeSeats('west', 1);
      final c = rig.controller(seats);
      expect(await c.pay(card()), isFalse);
      expect(c.error, contains('not been charged'));
      expect(
        (await rig.inventory.unavailableSeats(
          match,
        )).intersection(seats.toSet()),
        isEmpty,
      );
    });

    test(
      'if saving fails, the payment is refunded and the seats freed',
      () async {
        final rig = _Rig(bookings: _FailingBookings());
        final seats = freeSeats('west', 2);
        final c = rig.controller(seats);
        expect(await c.pay(card()), isFalse);

        expect(c.error, contains('payment was cancelled'));
        expect(rig.gateway.charges, equals(1));
        expect(rig.gateway.refunds, equals(1));
        expect(rig.simulated.activeCharges, isEmpty);
        expect(
          (await rig.inventory.unavailableSeats(
            match,
          )).intersection(seats.toSet()),
          isEmpty,
        );
      },
    );

    test(
      'seats taken by someone else: no charge, user told to choose again',
      () async {
        final rig = _Rig();
        final seats = freeSeats('west', 2);
        await rig.inventory.reserve(match, <String>{seats[0]});

        final c = rig.controller(seats);
        expect(await c.pay(card()), isFalse);
        expect(c.seatsLost, isTrue);
        expect(c.error, contains('just taken'));
        expect(rig.gateway.charges, equals(0));
        // The free seat of the pair was not left held.
        expect(
          (await rig.inventory.unavailableSeats(match)).contains(seats[1]),
          isFalse,
        );
      },
    );

    test(
      'two buyers of the same seat: exactly one succeeds, one charge',
      () async {
        final rig = _Rig();
        final seats = freeSeats('west', 1);
        final a = rig.controller(seats);
        final b = rig.controller(seats);
        final results = await Future.wait(<Future<bool>>[
          a.pay(card()),
          b.pay(card()),
        ]);
        expect(results.where((r) => r).length, equals(1));
        expect(rig.gateway.charges, equals(1));
        expect(
          <bool>[a.seatsLost, b.seatsLost].where((l) => l).length,
          equals(1),
        );
      },
    );

    test('tapping pay twice quickly charges once', () async {
      final rig = _Rig();
      final c = rig.controller(freeSeats('west', 1));
      final results = await Future.wait(<Future<bool>>[
        c.pay(card()),
        c.pay(card()),
      ]);
      expect(results, equals(<bool>[true, false]));
      expect(rig.gateway.charges, equals(1));
      expect(c.state, equals(CheckoutState.done));
    });

    test('cannot pay again after a finished booking', () async {
      final rig = _Rig();
      final c = rig.controller(freeSeats('west', 1));
      await c.pay(card());
      expect(await c.pay(card()), isFalse);
      expect(rig.gateway.charges, equals(1));
    });

    test('sales are closed once the match has started', () async {
      final rig = _Rig();
      final seats = freeSeats('west', 1);
      final c = rig.controller(
        seats,
        at: match.kickoff.add(const Duration(minutes: 5)),
      );
      expect(await c.pay(card()), isFalse);
      expect(c.error, contains('closed'));
      expect(rig.gateway.charges, equals(0));
      expect(
        (await rig.inventory.unavailableSeats(
          match,
        )).intersection(seats.toSet()),
        isEmpty,
      );
    });

    test(
      'processing state is visible while waiting, and listeners hear it',
      () async {
        final rig = _Rig();
        final c = rig.controller(freeSeats('west', 1));
        final states = <CheckoutState>[];
        c.addListener(() => states.add(c.state));
        await c.pay(card());
        expect(states.first, equals(CheckoutState.processing));
        expect(states.last, equals(CheckoutState.done));
      },
    );

    test(
      'references look like KO + 6 safe characters when auto-generated',
      () async {
        final store = InMemoryStore();
        final inv = LocalSeatInventory(store);
        final c = CheckoutController(
          draft: draftOf(freeSeats('west', 1)),
          userId: 'u1',
          inventory: inv,
          payments: SimulatedPaymentGateway(now: () => now),
          bookings: LocalBookingRepository(store),
          now: () => now,
        );
        await c.pay(card());
        expect(
          RegExp(r'^KO[A-HJ-NP-Z2-9]{6}$').hasMatch(c.booking!.id),
          isTrue,
          reason: c.booking!.id,
        );
      },
    );

    test('does not notify after dispose', () async {
      final rig = _Rig();
      final c = rig.controller(freeSeats('west', 1));
      final pending = c.pay(card());
      c.dispose();
      await pending;
    });
  });
}
