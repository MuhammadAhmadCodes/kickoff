import '../../matches/domain/football_match.dart';
import 'stadium_layout.dart';

/// Pretend ticket sales that already happened before the user opened the app,
/// so the map always shows a realistic mix of free and taken seats.
/// The result depends only on the match, so it is identical on every launch.
abstract final class SoldSeats {
  /// Share of seats already sold: bigger fixtures sell more (about 20-55%).
  static double occupancyFor(FootballMatch match) {
    return (0.20 + (match.priceMultiplier - 0.9) * 0.5).clamp(0.15, 0.70);
  }

  static Set<String> forMatch(FootballMatch match) {
    final occupancy = occupancyFor(match);
    final sold = <String>{};
    for (final id in StadiumLayout.allSeatIds) {
      if (_unit('${match.id}|$id') < occupancy) sold.add(id);
    }
    return sold;
  }

  /// FNV-1a hash mapped to [0, 1). Plain 32-bit maths, same result everywhere.
  static double _unit(String text) {
    var hash = 0x811C9DC5;
    for (final code in text.codeUnits) {
      hash ^= code;
      hash = (hash * 0x01000193) & 0xFFFFFFFF;
    }
    // Extra mixing so seats with neighbouring ids do not look alike.
    hash ^= hash >> 15;
    hash = (hash * 0x2C1B3C6D) & 0xFFFFFFFF;
    hash ^= hash >> 12;
    return hash / 0x100000000;
  }
}
