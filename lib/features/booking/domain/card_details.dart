import 'package:flutter/foundation.dart';

enum CardBrand {
  visa('Visa'),
  mastercard('Mastercard'),
  unknown('Card');

  const CardBrand(this.label);
  final String label;
}

/// What the user typed into the payment form. It only lives in memory while
/// paying; the app saves just the brand and the last four digits.
@immutable
class CardDetails {
  CardDetails({
    required String number,
    required String holder,
    required this.expiry,
    required this.cvv,
  }) : number = number.replaceAll(RegExp(r'\s'), ''),
       holder = holder.trim();

  /// Digits only.
  final String number;
  final String holder;

  /// "MM/YY".
  final String expiry;
  final String cvv;

  String get last4 =>
      number.length >= 4 ? number.substring(number.length - 4) : number;

  CardBrand get brand => detectBrand(number);

  static CardBrand detectBrand(String digits) {
    if (digits.startsWith('4')) return CardBrand.visa;
    if (digits.length >= 2) {
      final two = int.tryParse(digits.substring(0, 2)) ?? 0;
      if (two >= 51 && two <= 55) return CardBrand.mastercard;
    }
    if (digits.length >= 4) {
      final four = int.tryParse(digits.substring(0, 4)) ?? 0;
      if (four >= 2221 && four <= 2720) return CardBrand.mastercard;
    }
    return CardBrand.unknown;
  }

  /// Never prints the full number, even in logs and error messages.
  @override
  String toString() => 'CardDetails(${brand.label} ending $last4)';
}
