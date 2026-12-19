import 'package:flutter_test/flutter_test.dart';
import 'package:kickoff/core/services/key_value_store.dart';
import 'package:kickoff/features/matches/data/match_repository.dart';
import 'package:kickoff/features/matches/domain/football_match.dart';
import 'package:kickoff/features/matches/domain/ticket_tier.dart';
import 'package:kickoff/features/matches/presentation/matches_controller.dart';
import 'package:kickoff/features/seats/data/seat_inventory.dart';
import 'package:kickoff/features/seats/domain/sold_seats.dart';
import 'package:kickoff/features/seats/domain/stadium_layout.dart';
import 'package:kickoff/features/seats/presentation/seat_selection_controller.dart';

final DateTime now = DateTime(2026, 11, 29, 16, 0);

List<FootballMatch> matches() => MatchSeed.generate(now);
FootballMatch get m1 => matches().first; // multiplier 1.3
FootballMatch get m4 => matches()[3]; // multiplier 0.9

/// First [count] seats of [standId] that are free for [match].
List<String> freeSeats(FootballMatch match, String standId, int count) {
  final sold = SoldSeats.forMatch(match);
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

SeatSelectionController newController({
  FootballMatch? match,
  KeyValueStore? store,
}) {
  return SeatSelectionController(
    match ?? m1,
    LocalSeatInventory(store ?? InMemoryStore()),
  );
}

void main() {
  group('StadiumLayout', () {
    test('has six stands with unique ids and the right total', () {
      expect(StadiumLayout.stands.length, equals(6));
      final ids = StadiumLayout.stands.map((s) => s.id).toSet();
      expect(ids.length, equals(6));
      expect(StadiumLayout.totalSeats, equals(84 + 84 + 84 + 84 + 40 + 84));
    });

    test('every seat id is unique', () {
      final ids = StadiumLayout.allSeatIds.toList();
      expect(ids.length, equals(StadiumLayout.totalSeats));
      expect(ids.toSet().length, equals(ids.length));
    });

    test('ids round trip through parse', () {
      for (final id in StadiumLayout.allSeatIds) {
        final ref = StadiumLayout.parse(id);
        expect(ref, isNotNull);
        expect(ref!.id, equals(id));
      }
    });

    test('parse rejects anything that is not a real seat', () {
      for (final bad in <String>[
        '',
        'north',
        'north:0',
        'north:0:0:0',
        'nowhere:0:0',
        'north:6:0', // only rows 0-5 exist
        'north:0:14', // only seats 0-13 exist
        'north:-1:0',
        'north:a:b',
      ]) {
        expect(StadiumLayout.parse(bad), isNull, reason: bad);
      }
    });

    test('labels are friendly', () {
      final ref = StadiumLayout.parse('east-vip:1:4')!;
      expect(ref.label, equals('East VIP, Row B, Seat 5'));
      expect(ref.shortLabel, equals('B5'));
      expect(ref.stand.tier, equals(TicketTier.vip));
    });

    test('goal ends are economy and the VIP block is VIP', () {
      expect(StadiumLayout.north.tier, equals(TicketTier.economy));
      expect(StadiumLayout.south.tier, equals(TicketTier.economy));
      expect(StadiumLayout.eastVip.tier, equals(TicketTier.vip));
    });
  });

  group('SoldSeats', () {
    test('is the same every time for one match', () {
      expect(SoldSeats.forMatch(m1), equals(SoldSeats.forMatch(m1)));
    });

    test('differs between matches', () {
      final a = SoldSeats.forMatch(matches()[0]);
      final b = SoldSeats.forMatch(matches()[1]);
      expect(a, isNot(equals(b)));
    });

    test('only contains real seats', () {
      for (final id in SoldSeats.forMatch(m1)) {
        expect(StadiumLayout.parse(id), isNotNull);
      }
    });

    test('sells roughly the expected share of seats', () {
      for (final match in matches()) {
        final share =
            SoldSeats.forMatch(match).length / StadiumLayout.totalSeats;
        final expected = SoldSeats.occupancyFor(match);
        expect(
          (share - expected).abs(),
          lessThan(0.06),
          reason: '${match.id}: $share vs $expected',
        );
      }
    });

    test('bigger fixtures are busier, and always some seats stay free', () {
      expect(
        SoldSeats.occupancyFor(m1),
        greaterThan(SoldSeats.occupancyFor(m4)),
      );
      for (final match in matches()) {
        expect(SoldSeats.occupancyFor(match), inInclusiveRange(0.15, 0.70));
        expect(
          SoldSeats.forMatch(match).length,
          lessThan(StadiumLayout.totalSeats),
        );
      }
    });
  });

  group('LocalSeatInventory', () {
    test('starts with only the pre-sold seats unavailable', () async {
      final inv = LocalSeatInventory(InMemoryStore());
      expect(await inv.unavailableSeats(m1), equals(SoldSeats.forMatch(m1)));
    });

    test('reserve makes seats unavailable for that match only', () async {
      final inv = LocalSeatInventory(InMemoryStore());
      final seats = freeSeats(m1, 'west', 2).toSet();
      await inv.reserve(m1, seats);
      expect((await inv.unavailableSeats(m1)).containsAll(seats), isTrue);

      final other = matches()[1];
      final sold = SoldSeats.forMatch(other);
      final unavailable = await inv.unavailableSeats(other);
      expect(unavailable, equals(sold));
    });

    test('reserving a taken seat fails and books nothing', () async {
      final inv = LocalSeatInventory(InMemoryStore());
      final free = freeSeats(m1, 'west', 3);
      await inv.reserve(m1, <String>{free[0]});

      await expectLater(
        () => inv.reserve(m1, <String>{free[0], free[1], free[2]}),
        throwsA(isA<SeatsTakenException>()),
      );
      final unavailable = await inv.unavailableSeats(m1);
      expect(unavailable.contains(free[1]), isFalse);
      expect(unavailable.contains(free[2]), isFalse);
    });

    test('a pre-sold seat cannot be reserved', () async {
      final inv = LocalSeatInventory(InMemoryStore());
      final sold = SoldSeats.forMatch(m1).first;
      await expectLater(
        () => inv.reserve(m1, <String>{sold}),
        throwsA(isA<SeatsTakenException>()),
      );
    });

    test('the exception names the conflicting seats', () async {
      final inv = LocalSeatInventory(InMemoryStore());
      final free = freeSeats(m1, 'north', 2);
      await inv.reserve(m1, <String>{free[0]});
      try {
        await inv.reserve(m1, <String>{free[0], free[1]});
        fail('should have thrown');
      } on SeatsTakenException catch (e) {
        expect(e.seatIds, equals(<String>{free[0]}));
        expect(e.message, contains('just taken'));
      }
    });

    test(
      'two simultaneous reservations of the same seat: only one wins',
      () async {
        final inv = LocalSeatInventory(
          InMemoryStore(),
          latency: const Duration(milliseconds: 5),
        );
        final seat = freeSeats(m1, 'south', 1).toSet();
        var wins = 0;
        var losses = 0;
        await Future.wait(<Future<void>>[
          for (var i = 0; i < 5; i++)
            inv
                .reserve(m1, seat)
                .then(
                  (_) => wins++,
                  onError: (Object e) {
                    if (e is SeatsTakenException) losses++;
                  },
                ),
        ]);
        expect(wins, equals(1));
        expect(losses, equals(4));
      },
    );

    test('rejects empty and unknown seat ids', () async {
      final inv = LocalSeatInventory(InMemoryStore());
      expect(() => inv.reserve(m1, <String>{}), throwsArgumentError);
      expect(() => inv.reserve(m1, <String>{'bogus'}), throwsArgumentError);
    });

    test('bookings survive restarting the app (same store)', () async {
      final store = InMemoryStore();
      final seats = freeSeats(m1, 'east-vip', 2).toSet();
      await LocalSeatInventory(store).reserve(m1, seats);
      final reopened = LocalSeatInventory(store);
      expect((await reopened.unavailableSeats(m1)).containsAll(seats), isTrue);
    });

    test('release frees seats again', () async {
      final inv = LocalSeatInventory(InMemoryStore());
      final seats = freeSeats(m1, 'west', 2).toSet();
      await inv.reserve(m1, seats);
      await inv.release(m1.id, seats);
      final unavailable = await inv.unavailableSeats(m1);
      expect(unavailable.intersection(seats), isEmpty);
      // ...and they can be booked again.
      await inv.reserve(m1, seats);
    });

    test('releasing a pre-sold seat does nothing', () async {
      final inv = LocalSeatInventory(InMemoryStore());
      final sold = SoldSeats.forMatch(m1).take(3).toSet();
      await inv.release(m1.id, sold);
      expect((await inv.unavailableSeats(m1)).containsAll(sold), isTrue);
    });

    test('damaged storage is ignored instead of crashing', () async {
      final store = InMemoryStore();
      await store.setString(LocalSeatInventory.storageKey, '{not json');
      final inv = LocalSeatInventory(store);
      expect(await inv.unavailableSeats(m1), equals(SoldSeats.forMatch(m1)));

      await store.writeJson(LocalSeatInventory.storageKey, <String, Object>{
        m1.id: <Object>['bogus', 42, 'north:0:0'],
        'm2': 'not a list',
      });
      final unavailable = await inv.unavailableSeats(m1);
      expect(unavailable.contains('bogus'), isFalse);
      expect(unavailable.contains('north:0:0'), isTrue);
    });
  });

  group('SeatSelectionController', () {
    test('loads and reports availability per stand', () async {
      final c = newController();
      expect(c.state, equals(LoadState.idle));
      await c.load();
      expect(c.state, equals(LoadState.loaded));

      final sold = SoldSeats.forMatch(m1);
      for (final s in StadiumLayout.stands) {
        final soldHere = sold.where((id) => id.startsWith('${s.id}:')).length;
        expect(
          c.availableIn(s.id),
          equals(s.capacity - soldHere),
          reason: s.id,
        );
      }
      expect(c.availableIn('nowhere'), equals(0));
    });

    test('statusOf tells free, taken and selected apart', () async {
      final c = newController();
      await c.load();
      final free = freeSeats(m1, 'west', 1).first;
      final sold = SoldSeats.forMatch(m1).first;
      expect(c.statusOf(free), equals(SeatStatus.available));
      expect(c.statusOf(sold), equals(SeatStatus.booked));
      c.toggle(free);
      expect(c.statusOf(free), equals(SeatStatus.selected));
    });

    test('toggle selects, unselects and notifies', () async {
      final c = newController();
      await c.load();
      var notified = 0;
      c.addListener(() => notified++);
      final seat = freeSeats(m1, 'west', 1).first;

      expect(c.toggle(seat), equals(ToggleResult.selected));
      expect(c.selectedCount, equals(1));
      expect(c.toggle(seat), equals(ToggleResult.deselected));
      expect(c.selectedCount, equals(0));
      expect(notified, equals(2));
    });

    test('a taken or invalid seat cannot be selected', () async {
      final c = newController();
      await c.load();
      final sold = SoldSeats.forMatch(m1).first;
      expect(c.toggle(sold), equals(ToggleResult.unavailable));
      expect(c.toggle('bogus'), equals(ToggleResult.unavailable));
      expect(c.selectedCount, equals(0));
    });

    test(
      'at most six seats, but a selected seat can still be removed',
      () async {
        final c = newController();
        await c.load();
        final seats = freeSeats(m1, 'west', 7);
        for (var i = 0; i < 6; i++) {
          expect(c.toggle(seats[i]), equals(ToggleResult.selected));
        }
        expect(c.isFull, isTrue);
        expect(c.toggle(seats[6]), equals(ToggleResult.limitReached));
        expect(c.selectedCount, equals(6));

        expect(c.toggle(seats[0]), equals(ToggleResult.deselected));
        expect(c.toggle(seats[6]), equals(ToggleResult.selected));
      },
    );

    test('total uses each seat\'s tier price for this match', () async {
      final c = newController();
      await c.load();
      final vip = freeSeats(m1, 'east-vip', 1).first;
      final eco = freeSeats(m1, 'north', 2);
      c.toggle(vip);
      c.toggle(eco[0]);
      c.toggle(eco[1]);

      final expected =
          m1.priceFor(TicketTier.vip) + 2 * m1.priceFor(TicketTier.economy);
      expect(c.total, equals(expected));
      expect(c.countsByTier[TicketTier.vip], equals(1));
      expect(c.countsByTier[TicketTier.economy], equals(2));
      expect(c.countsByTier[TicketTier.premium], isNull);
    });

    test('selectedIn counts per stand and keeps pick order', () async {
      final c = newController();
      await c.load();
      final w = freeSeats(m1, 'west', 2);
      final n = freeSeats(m1, 'north', 1);
      c.toggle(w[0]);
      c.toggle(n[0]);
      c.toggle(w[1]);
      expect(c.selectedIn('west'), equals(2));
      expect(c.selectedIn('north'), equals(1));
      expect(c.selectedIn('south'), equals(0));
      expect(c.selectedIds, equals(<String>[w[0], n[0], w[1]]));
    });

    test('clear empties the selection', () async {
      final c = newController();
      await c.load();
      c.toggle(freeSeats(m1, 'west', 1).first);
      c.clear();
      expect(c.hasSelection, isFalse);
      expect(c.total, equals(0));
      expect(c.draft, isNull);
    });

    test('draft carries match, seats and total', () async {
      final c = newController();
      await c.load();
      final seats = freeSeats(m1, 'west', 2);
      seats.forEach(c.toggle);
      final draft = c.draft!;
      expect(draft.match, equals(m1));
      expect(draft.seatIds, equals(seats));
      expect(draft.seatCount, equals(2));
      expect(draft.total, equals(2 * m1.priceFor(TicketTier.premium)));
      expect(() => draft.seatIds.add('x'), throwsUnsupportedError);
    });

    test('prepareCheckout passes when nothing changed', () async {
      final c = newController();
      await c.load();
      c.toggle(freeSeats(m1, 'west', 1).first);
      expect(await c.prepareCheckout(), isEmpty);
      expect(c.selectedCount, equals(1));
    });

    test('prepareCheckout drops seats that were taken meanwhile', () async {
      final store = InMemoryStore();
      final c = newController(store: store);
      await c.load();
      final seats = freeSeats(m1, 'west', 3);
      seats.forEach(c.toggle);

      // Someone else (another controller on the same store) books one of them.
      await LocalSeatInventory(store).reserve(m1, <String>{seats[1]});

      final removed = await c.prepareCheckout();
      expect(removed, equals(<String>[seats[1]]));
      expect(c.selectedIds, equals(<String>[seats[0], seats[2]]));
      expect(c.statusOf(seats[1]), equals(SeatStatus.booked));
    });

    test('a failed refresh keeps showing the last known seats', () async {
      final repo = _FlakyInventory();
      final c = SeatSelectionController(m1, repo);
      await c.load();
      expect(c.state, equals(LoadState.loaded));
      repo.fail = true;
      await c.load();
      expect(c.state, equals(LoadState.loaded));
    });

    test('a failed first load shows an error and can be retried', () async {
      final repo = _FlakyInventory()..fail = true;
      final c = SeatSelectionController(m1, repo);
      await c.load();
      expect(c.state, equals(LoadState.error));
      repo.fail = false;
      await c.load();
      expect(c.state, equals(LoadState.loaded));
    });

    test('does not notify after dispose', () async {
      final repo = _FlakyInventory();
      final c = SeatSelectionController(m1, repo);
      final pending = c.load();
      c.dispose();
      await pending; // must complete without "used after dispose" errors
    });
  });
}

class _FlakyInventory implements SeatInventory {
  bool fail = false;

  @override
  Future<Set<String>> unavailableSeats(FootballMatch match) async {
    if (fail) throw StateError('offline');
    return SoldSeats.forMatch(match);
  }

  @override
  Future<void> reserve(FootballMatch match, Set<String> seatIds) async {}

  @override
  Future<void> release(String matchId, Set<String> seatIds) async {}

  @override
  Stream<Set<String>> watchUnavailable(FootballMatch match) =>
      const Stream<Set<String>>.empty();
}
