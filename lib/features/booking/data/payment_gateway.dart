import 'dart:async';

import '../../../core/utils/validators.dart';
import '../domain/card_details.dart';

/// A payment problem the user can understand ("card declined").
class PaymentException implements Exception {
  const PaymentException(this.message, {this.retryable = false});

  final String message;

  /// True for temporary problems where trying again may work.
  final bool retryable;

  @override
  String toString() => 'PaymentException($message)';
}

class PaymentReceipt {
  const PaymentReceipt({
    required this.transactionId,
    required this.amount,
    required this.brand,
    required this.last4,
  });

  final String transactionId;
  final int amount;
  final CardBrand brand;
  final String last4;
}

/// Takes money for a booking. The app only depends on this interface, so the
/// simulated gateway can be replaced by a real provider later.
abstract interface class PaymentGateway {
  Future<PaymentReceipt> charge({
    required int amount,
    required CardDetails card,
  });

  /// Returns money of an earlier charge: all of it, or just [amount].
  Future<void> refund(String transactionId, {int? amount});
}

/// Demo gateway: no real money moves. Valid cards succeed, and a few special
/// card endings trigger failures so every error path can be tried by hand.
///
///  * ends with 0002: declined
///  * ends with 9995: insufficient funds
///  * ends with 0119: bank not responding (temporary, retry works)
class SimulatedPaymentGateway implements PaymentGateway {
  SimulatedPaymentGateway({
    this.latency = Duration.zero,
    DateTime Function()? now,
    this.lenientCards = false,
  }) : _now = now ?? DateTime.now;

  final Duration latency;

  /// Accept any 16-digit number and any expiry (see `DemoMode.anyCard`).
  final bool lenientCards;
  final DateTime Function() _now;
  int _counter = 0;
  final Set<String> _charged = <String>{};
  final Map<String, int> _refunded = <String, int>{};

  /// Demo card numbers shown on the payment screen.
  static const String demoSuccessCard = '4242 4242 4242 4242';
  static const String demoDeclinedCard = '4000 0000 0000 0002';

  @override
  Future<PaymentReceipt> charge({
    required int amount,
    required CardDetails card,
  }) async {
    if (latency > Duration.zero) await Future<void>.delayed(latency);

    if (amount <= 0) throw const PaymentException('Invalid amount.');
    if (Validators.cardNumber(card.number, checkDigit: !lenientCards) != null ||
        Validators.expiry(_now, allowPast: lenientCards)(card.expiry) != null ||
        Validators.cvv(card.cvv) != null ||
        Validators.name(card.holder) != null) {
      throw const PaymentException('Please check your card details.');
    }
    if (card.number.endsWith('0002')) {
      throw const PaymentException(
        'Your card was declined. Please try another card.',
      );
    }
    if (card.number.endsWith('9995')) {
      throw const PaymentException('Insufficient funds on this card.');
    }
    if (card.number.endsWith('0119')) {
      throw const PaymentException(
        'The bank is not responding. Please try again in a moment.',
        retryable: true,
      );
    }

    final id = 'TXN${_now().millisecondsSinceEpoch}${_counter++}';
    _charged.add(id);
    return PaymentReceipt(
      transactionId: id,
      amount: amount,
      brand: card.brand,
      last4: card.last4,
    );
  }

  @override
  Future<void> refund(String transactionId, {int? amount}) async {
    if (latency > Duration.zero) await Future<void>.delayed(latency);
    if (!_charged.remove(transactionId)) {
      throw const PaymentException(
        'This payment was already refunded or does not exist.',
      );
    }
    _refunded[transactionId] = amount ?? -1;
  }

  /// Amount refunded per transaction (-1 means the full charge). Used by tests.
  Map<String, int> get refunds => Map<String, int>.unmodifiable(_refunded);

  /// Charges that have not been refunded (used by tests).
  Set<String> get activeCharges => Set<String>.unmodifiable(_charged);
}
