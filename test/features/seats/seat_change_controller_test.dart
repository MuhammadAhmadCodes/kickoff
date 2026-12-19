import 'package:flutter_test/flutter_test.dart';
import 'package:kickoff/core/services/key_value_store.dart';
import 'package:kickoff/features/matches/data/match_repository.dart';
import 'package:kickoff/features/matches/domain/ticket_tier.dart';
import 'package:kickoff/features/seats/data/seat_inventory.dart';
import 'package:kickoff/features/seats/domain/sold_seats.dart';
import 'package:kickoff/features/seats/domain/stadium_layout.dart';
import 'package:kickoff/features/seats/presentation/seat_change_controller.dart';
import 'package:kickoff/features/seats/presentation/seat_selection_controller.dart';

final DateTime _now = DateTime(2026, 12, 1, 18, 0);

List<String> _free(String standId, int count, {int skip = 0}) {
  final m = MatchSeed.generate(_now)[0];
  final sold = SoldSeats.forMatch(m);
  final stand = StadiumLayout.standById(standId)!;
  return <String>[
    for (var r = 0; r < stand.rows; r++)
      for (var c = 0; c < stand.seatsPerRow; c++)
        if (!sold.contains(stand.seatId(r, c))) stand.seatId(r, c),
  ].skip(skip).take(count).toList();
}

void main() {
  final match = MatchSeed.generate(_now)[0];

  Future<(SeatChangeController, LocalSeatInventory, List<String>)> rig() async {
    final inventory = LocalSeatInventory(InMemoryStore());
    final own = _free('west', 2);
    await inventory.reserve(match, own.toSet());
    final c = SeatChangeController(
      match,
      inventory,
      oldSeatId: own[0],
      ownSeatIds: own.toSet(),
    );
    await c.load();
    return (c, inventory, own);
  }

  test('knows the category and shows the user own seats as "mine"', () async {
    final (c, _, own) = await rig();
    expect(c.tier, equals(TicketTier.premium));
    expect(c.statusOf(own[0]), equals(SeatStatus.mine));
    expect(c.statusOf(own[1]), equals(SeatStatus.mine));
    expect(c.ownSeatIds, equals(own.toSet()));
  });

  test(
    'stands of another category are locked, same category is open',
    () async {
      final (c, _, _) = await rig();
      expect(c.isStandLocked('west'), isFalse);
      expect(c.isStandLocked('north'), isTrue);
      expect(c.isStandLocked('east-vip'), isTrue);
      expect(c.isStandLocked('east-n'), isTrue);
      // Seats in a locked stand look taken and cannot be picked.
      final north = _free('north', 1).single;
      expect(c.statusOf(north), equals(SeatStatus.booked));
      expect(c.toggle(north), equals(ToggleResult.unavailable));
      expect(c.newSeatId, isNull);
    },
  );

  test('a free seat of the same category can be picked', () async {
    final (c, _, _) = await rig();
    final target = _free('west', 1, skip: 9).single;
    expect(c.statusOf(target), equals(SeatStatus.available));
    expect(c.toggle(target), equals(ToggleResult.selected));
    expect(c.newSeatId, equals(target));
    expect(c.statusOf(target), equals(SeatStatus.selected));
  });

  test('picking another seat replaces the choice (only one seat)', () async {
    final (c, _, _) = await rig();
    final seats = _free('west', 2, skip: 9);
    c.toggle(seats[0]);
    expect(c.toggle(seats[1]), equals(ToggleResult.selected));
    expect(c.selectedCount, equals(1));
    expect(c.newSeatId, equals(seats[1]));
    expect(c.statusOf(seats[0]), equals(SeatStatus.available));
  });

  test('tapping the chosen seat again unpicks it', () async {
    final (c, _, _) = await rig();
    final seat = _free('west', 1, skip: 9).single;
    c.toggle(seat);
    expect(c.toggle(seat), equals(ToggleResult.deselected));
    expect(c.newSeatId, isNull);
  });

  test('own seats and seats taken by others cannot be picked', () async {
    final (c, inventory, own) = await rig();
    expect(c.toggle(own[0]), equals(ToggleResult.unavailable));
    expect(c.toggle(own[1]), equals(ToggleResult.unavailable));

    final other = _free('west', 1, skip: 9).single;
    await inventory.reserve(match, <String>{other});
    await c.load();
    expect(c.statusOf(other), equals(SeatStatus.booked));
    expect(c.toggle(other), equals(ToggleResult.unavailable));
  });

  test(
    'a chosen seat that gets taken meanwhile is dropped on reload',
    () async {
      final (c, inventory, _) = await rig();
      final seat = _free('west', 1, skip: 9).single;
      c.toggle(seat);
      await inventory.reserve(match, <String>{seat});
      await c.load();
      expect(c.newSeatId, isNull);
    },
  );

  test('stand counts only include free seats of the category', () async {
    final (c, _, _) = await rig();
    final west = StadiumLayout.west;
    final sold = SoldSeats.forMatch(
      match,
    ).where((s) => s.startsWith('west:')).length;
    // Sold seats plus the two the user holds are not free.
    expect(c.availableIn('west'), equals(west.capacity - sold - 2));
  });

  test('the normal booking controller is unchanged', () async {
    final inventory = LocalSeatInventory(InMemoryStore());
    final c = SeatSelectionController(match, inventory);
    await c.load();
    expect(c.ownSeatIds, isEmpty);
    expect(c.isStandLocked('north'), isFalse);
    expect(c.maxSeats, equals(6));
  });
}
