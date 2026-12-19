import '../../booking/domain/booking.dart';

/// Rules for cancelling a booking.
///
/// A booking can be cancelled for free until 24 hours before kick-off. The
/// ticket price is refunded; the service fee is not.
abstract final class CancellationPolicy {
  static const Duration cutoff = Duration(hours: 24);

  /// Last moment a booking can be cancelled.
  static DateTime deadline(Booking booking) =>
      booking.match.kickoff.subtract(cutoff);

  static bool canCancel(Booking booking, DateTime now) {
    return !booking.isCancelled && !now.isAfter(deadline(booking));
  }

  /// Money returned on cancellation (the ticket price, without the fee).
  static int refundFor(Booking booking) => booking.subtotal;

  /// Why [booking] cannot be cancelled, or `null` if it can.
  static String? blockedReason(Booking booking, DateTime now) {
    if (booking.isCancelled) return 'This booking is already cancelled.';
    if (booking.match.hasStarted(now)) return 'This match has already started.';
    if (!canCancel(booking, now)) {
      return 'Bookings can only be cancelled up to 24 hours before kick-off.';
    }
    return null;
  }
}
