import '../../../core/cloud/remote_store.dart';
import '../../matches/domain/football_match.dart';
import '../domain/sold_seats.dart';
import '../domain/stadium_layout.dart';
import 'seat_inventory.dart';

/// Seat availability shared by every fan, kept in the cloud database.
///
/// Each booked seat is one document `matches/<matchId>/seats/<seatId>` holding
/// the id of the fan who owns it. Booking uses a transaction that checks every
/// seat and writes them all together, so two fans can never get the same seat
/// and a booking is all-or-nothing. Everyone's seat map updates live.
class CloudSeatInventory implements SeatInventory {
  CloudSeatInventory(this._store, {required String? Function() currentUserId})
    : _uid = currentUserId;

  final RemoteStore _store;
  final String? Function() _uid;

  static String seatsPath(String matchId) => 'matches/$matchId/seats';

  static String seatPath(String matchId, String seatId) =>
      '${seatsPath(matchId)}/$seatId';

  Set<String> _merge(FootballMatch match, List<RemoteDoc> docs) {
    return <String>{
      ...SoldSeats.forMatch(match),
      for (final d in docs)
        if (StadiumLayout.parse(d.id) != null) d.id,
    };
  }

  @override
  Future<Set<String>> unavailableSeats(FootballMatch match) async {
    return _merge(match, await _store.list(seatsPath(match.id)));
  }

  @override
  Stream<Set<String>> watchUnavailable(FootballMatch match) {
    return _store.watch(seatsPath(match.id)).map((docs) => _merge(match, docs));
  }

  @override
  Future<void> reserve(FootballMatch match, Set<String> seatIds) async {
    if (seatIds.isEmpty) {
      throw ArgumentError.value(seatIds, 'seatIds', 'must not be empty');
    }
    final unknown = seatIds.where((id) => StadiumLayout.parse(id) == null);
    if (unknown.isNotEmpty) {
      throw ArgumentError.value(unknown.first, 'seatIds', 'unknown seat');
    }
    final uid = _uid();
    if (uid == null) throw StateError('Sign in before booking seats.');

    final sold = seatIds.intersection(SoldSeats.forMatch(match));
    if (sold.isNotEmpty) throw SeatsTakenException(sold);

    final now = DateTime.now().toIso8601String();
    // The transaction hands back the seats that were already taken instead of
    // throwing, because errors thrown inside Firestore transactions are not
    // always passed on unchanged.
    final taken = await _store.transaction<Set<String>>((tx) async {
      final already = <String>{};
      for (final id in seatIds) {
        if (await tx.get(seatPath(match.id, id)) != null) already.add(id);
      }
      if (already.isNotEmpty) return already;
      for (final id in seatIds) {
        tx.set(seatPath(match.id, id), <String, Object?>{
          'uid': uid,
          'at': now,
        });
      }
      return const <String>{};
    });
    if (taken.isNotEmpty) throw SeatsTakenException(taken);
  }

  @override
  Future<void> release(String matchId, Set<String> seatIds) async {
    // Deletes are independent; if one fails the rest still go through.
    Object? firstError;
    for (final id in seatIds) {
      try {
        await _store.delete(seatPath(matchId, id));
      } on Object catch (e) {
        firstError ??= e;
      }
    }
    if (firstError != null) throw firstError;
  }
}
