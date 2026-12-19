/// How the amount to pay is made up.
abstract final class BookingPricing {
  /// Service fee added to every ticket, in rupees.
  static const int feePerTicket = 50;

  static int feeFor(int ticketCount) => feePerTicket * ticketCount;

  static int totalFor(int subtotal, int ticketCount) =>
      subtotal + feeFor(ticketCount);
}
