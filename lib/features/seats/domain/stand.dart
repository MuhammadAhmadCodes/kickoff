import 'package:flutter/foundation.dart';

import '../../matches/domain/ticket_tier.dart';

/// One block of seats in the stadium: a grid of [rows] x [seatsPerRow].
@immutable
class Stand {
  const Stand({
    required this.id,
    required this.name,
    required this.tier,
    required this.rows,
    required this.seatsPerRow,
  });

  /// Short stable id used inside seat ids. Never contains ':'.
  final String id;
  final String name;
  final TicketTier tier;
  final int rows;
  final int seatsPerRow;

  int get capacity => rows * seatsPerRow;

  /// "A", "B", ... for row index 0, 1, ...
  String rowLabel(int row) => String.fromCharCode(0x41 + row);

  /// Id of the seat at zero-based [row] and [seat] position in this stand.
  String seatId(int row, int seat) => '$id:$row:$seat';
}

/// A parsed seat id.
@immutable
class SeatRef {
  const SeatRef({required this.stand, required this.row, required this.seat});

  final Stand stand;
  final int row;
  final int seat;

  String get id => stand.seatId(row, seat);

  /// "East VIP, Row B, Seat 5" (seat numbers start at 1 for people).
  String get label =>
      '${stand.name}, Row ${stand.rowLabel(row)}, Seat ${seat + 1}';

  /// "B5": compact label for chips and tickets.
  String get shortLabel => '${stand.rowLabel(row)}${seat + 1}';
}
