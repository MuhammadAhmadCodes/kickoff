import '../../../core/cloud/remote_store.dart';
import '../../auth/domain/app_user.dart';
import '../domain/fan_stats.dart';
import '../domain/leaderboard.dart';

/// Where the fan ranking comes from, and where your own points are sent.
abstract interface class LeaderboardRepository {
  /// True when the ranking is shared with other fans (cloud database).
  bool get isShared;

  /// Stores [user]'s current points so other fans can see them.
  Future<void> publish(AppUser user, FanStats stats);

  /// Every fan stored so far; emits again whenever anybody's points change.
  Stream<List<FanRow>> watchFans();
}

/// No cloud: the made-up regulars, and nothing to publish.
class LocalLeaderboardRepository implements LeaderboardRepository {
  const LocalLeaderboardRepository();

  @override
  bool get isShared => false;

  @override
  Future<void> publish(AppUser user, FanStats stats) async {}

  @override
  Stream<List<FanRow>> watchFans() =>
      Stream<List<FanRow>>.value(FanLeaderboard.seedRows);
}

/// The ranking in the cloud database: one document `fans/<uid>` per fan.
class CloudLeaderboardRepository implements LeaderboardRepository {
  CloudLeaderboardRepository(this._store, {this.limit = 100});

  final RemoteStore _store;

  /// How many top fans are loaded.
  final int limit;

  static String path(String uid) => 'fans/$uid';

  @override
  bool get isShared => true;

  @override
  Future<void> publish(AppUser user, FanStats stats) {
    return _store.set(path(user.id), <String, Object?>{
      'name': user.name,
      'points': stats.points,
      'level': stats.level.label,
      'matchesAttended': stats.matchesAttended,
      'seatsBooked': stats.seatsBooked,
      'updatedAt': DateTime.now().toIso8601String(),
    });
  }

  static FanRow? _rowOf(RemoteDoc d) {
    final name = d.data['name'];
    final points = d.data['points'];
    if (name is! String || points is! num) return null;
    return FanRow(id: d.id, name: name, points: points.toInt());
  }

  @override
  Stream<List<FanRow>> watchFans() {
    return _store
        .watch(
          'fans',
          query: RemoteQuery(orderByDescending: 'points', limit: limit),
        )
        .map((docs) {
          final rows = <FanRow>[];
          for (final d in docs) {
            final row = _rowOf(d);
            if (row != null) rows.add(row);
          }
          return rows;
        });
  }
}
