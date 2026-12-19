import 'package:flutter/foundation.dart';

import '../../matches/domain/football_match.dart';

/// What the user picked, handed from seat selection to checkout.
@immutable
class BookingDraft {
  BookingDraft({
    required this.match,
    required List<String> seatIds,
    required this.total,
  }) : seatIds = List<String>.unmodifiable(seatIds);

  final FootballMatch match;
  final List<String> seatIds;

  /// Sum of the ticket prices in rupees.
  final int total;

  int get seatCount => seatIds.length;
}
