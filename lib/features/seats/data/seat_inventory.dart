import 'dart:async';

import '../../../core/services/key_value_store.dart';
import '../../matches/domain/football_match.dart';
import '../domain/sold_seats.dart';
import '../domain/stadium_layout.dart';

/// Thrown by [SeatInventory.reserve] when some seats were taken in the meantime.
class SeatsTakenException implements Exception {
  SeatsTakenException(Set<String> seatIds)
    : seatIds = Set<String>.unmodifiable(seatIds);

  final Set<String> seatIds;

  String get message => seatIds.length == 1
      ? 'One of your seats was just taken. Please choose another.'
      : '${seatIds.length} of your seats were just taken. Please choose others.';

  @override
  String toString() => 'SeatsTakenException($message)';
}

/// Source of truth for which seats can still be bought.
abstract interface class SeatInventory {
  /// Seats that cannot be selected: already sold plus booked in this app.
  Future<Set<String>> unavailableSeats(FootballMatch match);

  /// Books [seatIds] all together or not at all. Throws [SeatsTakenException]
  /// if any seat is no longer free, and [ArgumentError] for unknown seats.
  Future<void> reserve(FootballMatch match, Set<String> seatIds);

  /// Frees seats again (used when a ticket is cancelled).
  Future<void> release(String matchId, Set<String> seatIds);

  /// The same set as [unavailableSeats], pushed again every time any fan
  /// books or frees a seat. Inventories kept on one device never change under
  /// your feet, so they return an empty stream.
  Stream<Set<String>> watchUnavailable(FootballMatch match);
}

/// Keeps bookings on the device. Operations run one after another, so two
/// quick taps can never book the same seat twice.
class LocalSeatInventory implements SeatInventory {
  LocalSeatInventory(this._store, {this.latency = Duration.zero});

  static const String storageKey = 'seat_bookings_v1';

  final KeyValueStore _store;
  final Duration latency;
  Future<void> _queue = Future<void>.value();

  Future<T> _serial<T>(Future<T> Function() op) {
    final result = _queue.then((_) => op());
    // Keep the queue alive even if this operation fails.
    _queue = result.then<void>((_) {}, onError: (Object _) {});
    return result;
  }

  Map<String, Set<String>> _readBooked() {
    final raw = _store.readJson(storageKey);
    final result = <String, Set<String>>{};
    if (raw is! Map) return result;
    raw.forEach((Object? key, Object? value) {
      if (key is String && value is List) {
        result[key] = <String>{
          for (final id in value)
            if (id is String && StadiumLayout.parse(id) != null) id,
        };
      }
    });
    return result;
  }

  Future<void> _writeBooked(Map<String, Set<String>> booked) {
    return _store.writeJson(storageKey, <String, Object>{
      for (final e in booked.entries)
        if (e.value.isNotEmpty) e.key: e.value.toList()..sort(),
    });
  }

  @override
  Future<Set<String>> unavailableSeats(FootballMatch match) {
    return _serial(() async {
      if (latency > Duration.zero) await Future<void>.delayed(latency);
      return <String>{
        ...SoldSeats.forMatch(match),
        ...?_readBooked()[match.id],
      };
    });
  }

  @override
  Future<void> reserve(FootballMatch match, Set<String> seatIds) {
    if (seatIds.isEmpty) {
      throw ArgumentError.value(seatIds, 'seatIds', 'must not be empty');
    }
    final unknown = seatIds.where((id) => StadiumLayout.parse(id) == null);
    if (unknown.isNotEmpty) {
      throw ArgumentError.value(unknown.first, 'seatIds', 'unknown seat');
    }
    return _serial(() async {
      if (latency > Duration.zero) await Future<void>.delayed(latency);
      final booked = _readBooked();
      final taken = <String>{
        ...SoldSeats.forMatch(match),
        ...?booked[match.id],
      };
      final conflicts = seatIds.intersection(taken);
      if (conflicts.isNotEmpty) throw SeatsTakenException(conflicts);
      booked[match.id] = <String>{...?booked[match.id], ...seatIds};
      await _writeBooked(booked);
    });
  }

  @override
  Stream<Set<String>> watchUnavailable(FootballMatch match) =>
      const Stream<Set<String>>.empty();

  @override
  Future<void> release(String matchId, Set<String> seatIds) {
    return _serial(() async {
      final booked = _readBooked();
      final current = booked[matchId];
      if (current == null) return;
      booked[matchId] = current.difference(seatIds);
      await _writeBooked(booked);
    });
  }
}
