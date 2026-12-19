import 'dart:math';

import 'package:flutter/foundation.dart';

import '../../seats/data/seat_inventory.dart';
import '../../seats/domain/booking_draft.dart';
import '../data/booking_repository.dart';
import '../data/payment_gateway.dart';
import '../domain/booking.dart';
import '../domain/card_details.dart';
import '../domain/pricing.dart';

enum CheckoutState { editing, processing, done }

/// Runs the purchase: hold the seats, take the payment, save the booking.
/// If any step fails, earlier steps are undone, so the user is never charged
/// for seats they did not get and seats are never held for a failed payment.
class CheckoutController extends ChangeNotifier {
  CheckoutController({
    required this.draft,
    required this.userId,
    required SeatInventory inventory,
    required PaymentGateway payments,
    required BookingRepository bookings,
    DateTime Function()? now,
    String Function()? newReference,
  }) : _inventory = inventory,
       _payments = payments,
       _bookings = bookings,
       _now = now ?? DateTime.now,
       _newReference = newReference ?? _randomReference;

  final BookingDraft draft;
  final String userId;
  final SeatInventory _inventory;
  final PaymentGateway _payments;
  final BookingRepository _bookings;
  final DateTime Function() _now;
  final String Function() _newReference;

  CheckoutState _state = CheckoutState.editing;
  String? _error;
  bool _seatsLost = false;
  Booking? _booking;
  bool _disposed = false;

  CheckoutState get state => _state;
  bool get isProcessing => _state == CheckoutState.processing;

  /// Readable reason the last attempt failed.
  String? get error => _error;

  /// True when the failure was that some seats are gone. The user must go back
  /// and choose again; paying again cannot help.
  bool get seatsLost => _seatsLost;

  /// The finished booking after a successful [pay].
  Booking? get booking => _booking;

  int get subtotal => draft.total;
  int get fee => BookingPricing.feeFor(draft.seatCount);
  int get total => BookingPricing.totalFor(draft.total, draft.seatCount);

  /// Returns true when the booking was created.
  Future<bool> pay(CardDetails card) async {
    if (_state != CheckoutState.editing) return false;
    _state = CheckoutState.processing;
    _error = null;
    _seatsLost = false;
    _notify();

    final ok = await _run(card);
    if (ok) {
      _state = CheckoutState.done;
    } else {
      _state = CheckoutState.editing;
    }
    _notify();
    return ok;
  }

  Future<bool> _run(CardDetails card) async {
    final match = draft.match;
    final seats = draft.seatIds.toSet();

    if (match.hasStarted(_now())) {
      _error = 'Ticket sales for this match have closed.';
      return false;
    }

    // 1. Hold the seats. Fails if another booking took any of them.
    try {
      await _inventory.reserve(match, seats);
    } on SeatsTakenException catch (e) {
      _error = e.message;
      _seatsLost = true;
      return false;
    } on Object {
      _error = 'Could not reserve your seats. Please try again.';
      return false;
    }

    // 2. Take the payment. On failure give the seats back.
    final PaymentReceipt receipt;
    try {
      receipt = await _payments.charge(amount: total, card: card);
    } on PaymentException catch (e) {
      await _releaseQuietly(match.id, seats);
      _error = e.message;
      return false;
    } on Object {
      await _releaseQuietly(match.id, seats);
      _error = 'The payment could not be completed. You have not been charged.';
      return false;
    }

    // 3. Save the booking. If that fails, undo the payment and the hold.
    final booking = Booking(
      id: _newReference(),
      userId: userId,
      match: match,
      seatIds: draft.seatIds,
      subtotal: subtotal,
      fee: fee,
      createdAt: _now(),
      cardBrand: receipt.brand,
      cardLast4: receipt.last4,
      transactionId: receipt.transactionId,
    );
    try {
      await _bookings.save(booking);
    } on Object {
      try {
        await _payments.refund(receipt.transactionId);
      } on Object {
        // Nothing more can be done here; the message below still holds.
      }
      await _releaseQuietly(match.id, seats);
      _error =
          'We could not save your booking, so your payment was cancelled. Please try again.';
      return false;
    }

    _booking = booking;
    return true;
  }

  Future<void> _releaseQuietly(String matchId, Set<String> seats) async {
    try {
      await _inventory.release(matchId, seats);
    } on Object {
      // Best effort: a failed release only leaves the seats unavailable.
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  /// "KO" + 6 letters/digits (no 0, O, 1, I, which are easy to misread).
  static String _randomReference() {
    const alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final random = Random.secure();
    final code = List<String>.generate(
      6,
      (_) => alphabet[random.nextInt(alphabet.length)],
    );
    return 'KO${code.join()}';
  }
}
