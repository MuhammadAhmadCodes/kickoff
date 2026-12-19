import '../../matches/domain/ticket_tier.dart';
import 'stand.dart';

/// The fixed seating plan of KickOff Arena. Pitch runs north to south; the
/// goal-end stands are cheapest and the VIP block sits on the east touchline.
abstract final class StadiumLayout {
  static const Stand north = Stand(
    id: 'north',
    name: 'North End',
    tier: TicketTier.economy,
    rows: 6,
    seatsPerRow: 14,
  );
  static const Stand south = Stand(
    id: 'south',
    name: 'South End',
    tier: TicketTier.economy,
    rows: 6,
    seatsPerRow: 14,
  );
  static const Stand west = Stand(
    id: 'west',
    name: 'West Premium',
    tier: TicketTier.premium,
    rows: 7,
    seatsPerRow: 12,
  );
  static const Stand eastNorth = Stand(
    id: 'east-n',
    name: 'East Standard North',
    tier: TicketTier.standard,
    rows: 7,
    seatsPerRow: 12,
  );
  static const Stand eastVip = Stand(
    id: 'east-vip',
    name: 'East VIP',
    tier: TicketTier.vip,
    rows: 4,
    seatsPerRow: 10,
  );
  static const Stand eastSouth = Stand(
    id: 'east-s',
    name: 'East Standard South',
    tier: TicketTier.standard,
    rows: 7,
    seatsPerRow: 12,
  );

  static const List<Stand> stands = <Stand>[
    north,
    west,
    eastNorth,
    eastVip,
    eastSouth,
    south,
  ];

  static int get totalSeats => stands.fold(0, (sum, s) => sum + s.capacity);

  static Stand? standById(String id) {
    for (final s in stands) {
      if (s.id == id) return s;
    }
    return null;
  }

  /// Turns "east-vip:1:4" back into a seat. Returns `null` for anything that
  /// is not a real seat of this stadium (damaged data, old ids, typos).
  static SeatRef? parse(String id) {
    final parts = id.split(':');
    if (parts.length != 3) return null;
    final stand = standById(parts[0]);
    final row = int.tryParse(parts[1]);
    final seat = int.tryParse(parts[2]);
    if (stand == null || row == null || seat == null) return null;
    if (row < 0 || row >= stand.rows || seat < 0 || seat >= stand.seatsPerRow) {
      return null;
    }
    return SeatRef(stand: stand, row: row, seat: seat);
  }

  /// Every seat id in the stadium.
  static Iterable<String> get allSeatIds sync* {
    for (final s in stands) {
      for (var r = 0; r < s.rows; r++) {
        for (var c = 0; c < s.seatsPerRow; c++) {
          yield s.seatId(r, c);
        }
      }
    }
  }
}
