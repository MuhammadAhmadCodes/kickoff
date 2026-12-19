import 'dart:async';

import '../../../core/services/key_value_store.dart';
import '../domain/booking.dart';

abstract interface class BookingRepository {
  /// Adds a booking, or replaces the one with the same id.
  Future<void> save(Booking booking);

  /// All bookings of [userId], newest first.
  Future<List<Booking>> listFor(String userId);

  Future<Booking?> byId(String id);
}

/// Keeps bookings on the device.
class LocalBookingRepository implements BookingRepository {
  LocalBookingRepository(this._store, {this.latency = Duration.zero});

  static const String storageKey = 'bookings_v1';

  final KeyValueStore _store;
  final Duration latency;
  Future<void> _queue = Future<void>.value();

  Future<T> _serial<T>(Future<T> Function() op) {
    final result = _queue.then((_) => op());
    _queue = result.then<void>((_) {}, onError: (Object _) {});
    return result;
  }

  List<Booking> _readAll() {
    final raw = _store.readJson(storageKey);
    if (raw is! List) return <Booking>[];
    final result = <Booking>[];
    for (final item in raw) {
      final booking = Booking.tryFromJson(item);
      if (booking != null) result.add(booking);
    }
    return result;
  }

  @override
  Future<void> save(Booking booking) {
    return _serial(() async {
      if (latency > Duration.zero) await Future<void>.delayed(latency);
      final all = _readAll();
      final index = all.indexWhereId(booking.id);
      if (index >= 0) {
        all[index] = booking;
      } else {
        all.add(booking);
      }
      await _store.writeJson(storageKey, <Object>[
        for (final b in all) b.toJson(),
      ]);
    });
  }

  @override
  Future<List<Booking>> listFor(String userId) {
    return _serial(() async {
      if (latency > Duration.zero) await Future<void>.delayed(latency);
      final mine = _readAll().where((b) => b.userId == userId).toList();
      mine.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return mine;
    });
  }

  @override
  Future<Booking?> byId(String id) {
    return _serial(() async {
      for (final b in _readAll()) {
        if (b.id == id) return b;
      }
      return null;
    });
  }
}

extension on List<Booking> {
  int indexWhereId(String id) => indexWhere((b) => b.id == id);
}
