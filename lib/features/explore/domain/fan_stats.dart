import 'package:flutter/foundation.dart';

import '../../booking/domain/booking.dart';

enum FanLevel {
  rookie('Rookie', 0),
  regular('Regular', 150),
  supporter('Supporter', 500),
  legend('Legend', 1200);

  const FanLevel(this.label, this.minPoints);

  final String label;
  final int minPoints;

  static FanLevel forPoints(int points) {
    var level = FanLevel.rookie;
    for (final l in FanLevel.values) {
      if (points >= l.minPoints) level = l;
    }
    return level;
  }

  /// The next level up, or `null` for the top one.
  FanLevel? get next {
    final i = index + 1;
    return i < FanLevel.values.length ? FanLevel.values[i] : null;
  }
}

/// A fan's numbers, worked out from their bookings.
///
/// Every seat at a match you went to earns [pointsPerAttendedSeat] points and
/// every seat you have booked for a match still to come earns
/// [pointsPerBookedSeat]. Cancelled bookings earn nothing.
@immutable
class FanStats {
  const FanStats({
    required this.matchesAttended,
    required this.matchesUpcoming,
    required this.seatsBooked,
    required this.points,
  });

  static const int pointsPerAttendedSeat = 100;
  static const int pointsPerBookedSeat = 40;

  static const FanStats empty = FanStats(
    matchesAttended: 0,
    matchesUpcoming: 0,
    seatsBooked: 0,
    points: 0,
  );

  factory FanStats.from({
    required List<Booking> upcoming,
    required List<Booking> past,
  }) {
    var attended = 0;
    var attendedSeats = 0;
    for (final b in past) {
      if (b.isCancelled) continue;
      attended++;
      attendedSeats += b.seatCount;
    }
    var coming = 0;
    var comingSeats = 0;
    for (final b in upcoming) {
      if (b.isCancelled) continue;
      coming++;
      comingSeats += b.seatCount;
    }
    return FanStats(
      matchesAttended: attended,
      matchesUpcoming: coming,
      seatsBooked: attendedSeats + comingSeats,
      points:
          attendedSeats * pointsPerAttendedSeat +
          comingSeats * pointsPerBookedSeat,
    );
  }

  final int matchesAttended;
  final int matchesUpcoming;
  final int seatsBooked;
  final int points;

  FanLevel get level => FanLevel.forPoints(points);

  /// Points still needed for the next level, or 0 at the top level.
  int get pointsToNext {
    final next = level.next;
    return next == null ? 0 : next.minPoints - points;
  }

  /// Progress through the current level, 0 to 1 (1 at the top level).
  double get progress {
    final next = level.next;
    if (next == null) return 1;
    final span = next.minPoints - level.minPoints;
    return ((points - level.minPoints) / span).clamp(0.0, 1.0).toDouble();
  }
}
