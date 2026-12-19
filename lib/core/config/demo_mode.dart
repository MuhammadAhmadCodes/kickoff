/// Switches that make the app easy to demonstrate. Turn them off before the
/// app handles anything real.
abstract final class DemoMode {
  /// When `true`, the payment form accepts any 16-digit card number (no
  /// check-digit test) and any MM/YY expiry, even one in the past. The name
  /// and a 3-4 digit CVV are still required. The special endings 0002, 9995
  /// and 0119 still trigger the failure cases.
  static const bool anyCard = true;
}
