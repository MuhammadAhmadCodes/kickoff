import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../booking/data/booking_repository.dart';
import '../../booking/data/payment_gateway.dart';
import '../../booking/domain/booking.dart';
import '../../explore/domain/fan_stats.dart';
import '../../matches/presentation/matches_controller.dart' show LoadState;
import '../../seats/data/seat_inventory.dart';
import '../domain/cancellation_policy.dart';
import '../domain/seat_change_policy.dart';

enum CancelResult { cancelled, notAllowed, notFound, busy, failed }

enum SeatChangeResult {
  changed,
  notAllowed,
  notFound,
  invalid,
  seatTaken,
  busy,
  failed,
}

/// The signed-in user's bookings: upcoming, past, and cancelling.
class TicketsController extends ChangeNotifier {
  TicketsController({
    required BookingRepository bookings,
    required SeatInventory inventory,
    required PaymentGateway payments,
    DateTime Function()? now,
    this.onStats,
  }) : _bookings = bookings,
       _inventory = inventory,
       _payments = payments,
       _now = now ?? DateTime.now;

  final BookingRepository _bookings;
  final SeatInventory _inventory;
  final PaymentGateway _payments;
  final DateTime Function() _now;

  /// Called with the fan's fresh points every time their bookings are loaded
  /// or change, so a shared leaderboard can be kept up to date.
  final Future<void> Function(String userId, FanStats stats)? onStats;

  LoadState _state = LoadState.idle;
  List<Booking> _all = const <Booking>[];
  String? _userId;
  String? _cancellingId;
  String? _changingId;
  String? _error;
  bool _loading = false;
  bool _disposed = false;

  LoadState get state => _state;
  DateTime get now => _now();

  /// Message from the last failed cancellation or seat change.
  String? get error => _error;

  /// Id of the booking being cancelled right now, if any.
  String? get cancellingId => _cancellingId;

  /// Id of the booking whose seat is being changed right now, if any.
  String? get changingId => _changingId;

  /// Confirmed bookings for matches that have not started, soonest first.
  List<Booking> get upcoming {
    final t = now;
    return _all.where((b) => b.isUpcoming(t)).toList()
      ..sort((a, b) => a.match.kickoff.compareTo(b.match.kickoff));
  }

  /// Cancelled bookings and bookings for finished matches, latest first.
  List<Booking> get past {
    final t = now;
    return _all.where((b) => !b.isUpcoming(t)).toList()
      ..sort((a, b) => b.match.kickoff.compareTo(a.match.kickoff));
  }

  Booking? byId(String id) {
    for (final b in _all) {
      if (b.id == id) return b;
    }
    return null;
  }

  /// Loads (or refreshes) the bookings of [userId]. Switching to another user
  /// clears the old list first, so nobody ever sees someone else's tickets.
  Future<void> load(String userId) async {
    if (_loading) return;
    _loading = true;
    if (_userId != userId) {
      _userId = userId;
      _all = const <Booking>[];
      _state = LoadState.loading;
      _notify();
    } else if (_state == LoadState.idle || _state == LoadState.error) {
      _state = LoadState.loading;
      _notify();
    }
    try {
      _all = await _bookings.listFor(userId);
      _state = LoadState.loaded;
      _publishStats();
    } on Object {
      if (_state != LoadState.loaded) _state = LoadState.error;
    } finally {
      _loading = false;
    }
    _notify();
  }

  /// Sends the fan's points to [onStats]. Failures are ignored: the
  /// leaderboard is a bonus and must never break booking.
  void _publishStats() {
    final callback = onStats;
    final id = _userId;
    if (callback == null || id == null) return;
    final stats = FanStats.from(upcoming: upcoming, past: past);
    unawaited(callback(id, stats).then<void>((_) {}, onError: (Object _) {}));
  }

  /// Forgets everything (used on sign-out).
  void clear() {
    _userId = null;
    _all = const <Booking>[];
    _state = LoadState.idle;
    _error = null;
    _notify();
  }

  /// Cancels a booking: mark it cancelled, refund the ticket price, free the
  /// seats. If the refund fails the booking is put back as it was.
  Future<CancelResult> cancel(String bookingId) async {
    if (_cancellingId != null || _changingId != null) return CancelResult.busy;
    final booking = byId(bookingId);
    if (booking == null) return CancelResult.notFound;

    final t = _now();
    final reason = CancellationPolicy.blockedReason(booking, t);
    if (reason != null) {
      _error = reason;
      _notify();
      return CancelResult.notAllowed;
    }

    _cancellingId = bookingId;
    _error = null;
    _notify();
    try {
      final cancelled = booking.copyWith(
        status: BookingStatus.cancelled,
        cancelledAt: t,
      );

      try {
        await _bookings.save(cancelled);
      } on Object {
        _error = 'Could not cancel the booking. Please try again.';
        return CancelResult.failed;
      }

      try {
        await _payments.refund(
          booking.transactionId,
          amount: CancellationPolicy.refundFor(booking),
        );
      } on Object {
        try {
          await _bookings.save(booking); // put the booking back
        } on Object {
          // If even this fails the user can retry; nothing else to do here.
        }
        _error =
            'The refund could not be processed, so the booking was not cancelled. Please try again.';
        return CancelResult.failed;
      }

      try {
        await _inventory.release(booking.match.id, booking.seatIds.toSet());
      } on Object {
        // Best effort: seats just stay unavailable a little longer.
      }

      _all = <Booking>[for (final b in _all) b.id == bookingId ? cancelled : b];
      _publishStats();
      return CancelResult.cancelled;
    } finally {
      _cancellingId = null;
      _notify();
    }
  }

  /// Moves one seat of a booking to another free seat of the same category,
  /// up to 3 hours before kick-off.
  ///
  /// Order: take the new seat, save the booking, then free the old seat. If
  /// saving fails the new seat is given back, so the booking is never left
  /// without a seat and a seat is never held by nobody.
  Future<SeatChangeResult> changeSeat(
    String bookingId,
    String oldSeatId,
    String newSeatId,
  ) async {
    if (_cancellingId != null || _changingId != null) {
      return SeatChangeResult.busy;
    }
    final booking = byId(bookingId);
    if (booking == null) return SeatChangeResult.notFound;

    final reason = SeatChangePolicy.blockedReason(booking, _now());
    if (reason != null) {
      _error = reason;
      _notify();
      return SeatChangeResult.notAllowed;
    }
    final invalid = SeatChangePolicy.invalidSwap(booking, oldSeatId, newSeatId);
    if (invalid != null) {
      _error = invalid;
      _notify();
      return SeatChangeResult.invalid;
    }

    _changingId = bookingId;
    _error = null;
    _notify();
    try {
      try {
        await _inventory.reserve(booking.match, <String>{newSeatId});
      } on SeatsTakenException {
        _error = 'That seat was just taken. Please pick another.';
        return SeatChangeResult.seatTaken;
      } on Object {
        _error = 'Could not change the seat. Please try again.';
        return SeatChangeResult.failed;
      }

      final updated = booking.copyWith(
        seatIds: <String>[
          for (final id in booking.seatIds) id == oldSeatId ? newSeatId : id,
        ],
      );
      try {
        await _bookings.save(updated);
      } on Object {
        try {
          await _inventory.release(booking.match.id, <String>{newSeatId});
        } on Object {
          // Best effort: the seat just stays unavailable a little longer.
        }
        _error = 'Could not change the seat. Please try again.';
        return SeatChangeResult.failed;
      }

      try {
        await _inventory.release(booking.match.id, <String>{oldSeatId});
      } on Object {
        // Best effort: the old seat just stays unavailable a little longer.
      }

      _all = <Booking>[for (final b in _all) b.id == bookingId ? updated : b];
      return SeatChangeResult.changed;
    } finally {
      _changingId = null;
      _notify();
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
}
