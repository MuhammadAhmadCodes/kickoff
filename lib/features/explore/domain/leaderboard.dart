import 'package:flutter/foundation.dart';

import 'fan_stats.dart';

@immutable
class LeaderEntry {
  const LeaderEntry({
    required this.rank,
    required this.name,
    required this.points,
    required this.isYou,
  });

  final int rank;
  final String name;
  final int points;
  final bool isYou;

  FanLevel get level => FanLevel.forPoints(points);
}

/// One fan as stored, before ranking.
@immutable
class FanRow {
  const FanRow({required this.id, required this.name, required this.points});

  final String id;
  final String name;
  final int points;
}

/// The fan ranking: some made-up regulars plus the signed-in user.
abstract final class FanLeaderboard {
  /// The made-up regulars shown when there is no cloud database.
  static List<FanRow> get seedRows => <FanRow>[
    for (var i = 0; i < _fans.length; i++)
      FanRow(id: 'seed-$i', name: _fans[i].name, points: _fans[i].points),
  ];

  /// Ranks [rows] (everyone stored) together with you. Your own stored row, if
  /// any, is replaced by the fresh [youName] and [youPoints], so your rank
  /// reacts at once. On a tie the other fan stays ahead of you, and other
  /// ties are broken by name so the order never jumps around.
  static List<LeaderEntry> rank({
    required List<FanRow> rows,
    required String youId,
    required String youName,
    required int youPoints,
  }) {
    final others = rows.where((r) => r.id != youId).toList()
      ..sort((a, b) {
        final byPoints = b.points.compareTo(a.points);
        return byPoints != 0 ? byPoints : a.name.compareTo(b.name);
      });
    var at = others.length;
    for (var i = 0; i < others.length; i++) {
      if (youPoints > others[i].points) {
        at = i;
        break;
      }
    }
    final all = <({String name, int points, bool you})>[
      for (final r in others) (name: r.name, points: r.points, you: false),
    ]..insert(at, (name: youName, points: youPoints, you: true));
    return <LeaderEntry>[
      for (var i = 0; i < all.length; i++)
        LeaderEntry(
          rank: i + 1,
          name: all[i].name,
          points: all[i].points,
          isYou: all[i].you,
        ),
    ];
  }

  static const List<({String name, int points})> _fans =
      <({String name, int points})>[
        (name: 'Ayesha R.', points: 1840),
        (name: 'Hamza K.', points: 1520),
        (name: 'Sana M.', points: 1210),
        (name: 'Bilal A.', points: 960),
        (name: 'Mariam S.', points: 780),
        (name: 'Usman T.', points: 640),
        (name: 'Zoya H.', points: 480),
        (name: 'Danish L.', points: 330),
        (name: 'Hira N.', points: 210),
        (name: 'Faizan Q.', points: 120),
      ];

  /// Everyone ranked by points, using the made-up regulars.
  static List<LeaderEntry> build({
    required String youName,
    required int youPoints,
  }) {
    return rank(
      rows: seedRows,
      youId: 'you',
      youName: youName,
      youPoints: youPoints,
    );
  }
}
