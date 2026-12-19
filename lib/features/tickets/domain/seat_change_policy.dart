import '../../booking/domain/booking.dart';
import '../../seats/domain/stadium_layout.dart';

/// Rules for moving a booked seat to another seat.
///
/// A seat can be changed until 3 hours before kick-off. The new seat must be
/// free and in the same ticket category, so the price stays the same and no
/// extra payment or refund is ever needed.
abstract final class SeatChangePolicy {
  static const Duration cutoff = Duration(hours: 3);

  /// Last moment a seat can be changed.
  static DateTime deadline(Booking booking) =>
      booking.match.kickoff.subtract(cutoff);

  static bool canChange(Booking booking, DateTime now) {
    return !booking.isCancelled && !now.isAfter(deadline(booking));
  }

  /// Time left before the change window closes (zero once it has closed).
  static Duration timeLeft(Booking booking, DateTime now) {
    final left = deadline(booking).difference(now);
    return left.isNegative ? Duration.zero : left;
  }

  /// Why the seats of [booking] cannot be changed, or `null` if they can.
  static String? blockedReason(Booking booking, DateTime now) {
    if (booking.isCancelled) return 'This booking is cancelled.';
    if (booking.match.hasStarted(now)) return 'This match has already started.';
    if (!canChange(booking, now)) {
      return 'Seats can only be changed up to 3 hours before kick-off.';
    }
    return null;
  }

  /// Why [oldSeatId] cannot be swapped for [newSeatId] in [booking] (apart
  /// from the time limit and availability), or `null` if the swap is valid.
  static String? invalidSwap(
    Booking booking,
    String oldSeatId,
    String newSeatId,
  ) {
    if (!booking.seatIds.contains(oldSeatId)) {
      return 'That seat is not part of this booking.';
    }
    final from = StadiumLayout.parse(oldSeatId);
    final to = StadiumLayout.parse(newSeatId);
    if (from == null || to == null) return 'That seat does not exist.';
    if (booking.seatIds.contains(newSeatId)) {
      return 'You already hold that seat.';
    }
    if (from.stand.tier != to.stand.tier) {
      return 'You can only move to a seat in the same category '
          '(${from.stand.tier.label}).';
    }
    return null;
  }

  /// A short "2 h 10 min" style text for a remaining [left] time.
  static String countdown(Duration left) {
    if (left <= Duration.zero) return 'closed';
    final days = left.inDays;
    final hours = left.inHours % 24;
    final minutes = left.inMinutes % 60;
    if (days > 0) return '$days d $hours h';
    if (left.inHours > 0) return '${left.inHours} h $minutes min';
    return '${left.inMinutes < 1 ? 1 : left.inMinutes} min';
  }
}
