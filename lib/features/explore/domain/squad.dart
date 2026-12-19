import 'package:flutter/foundation.dart';

import '../../matches/domain/team.dart';
import 'formation.dart';
import 'player.dart';
import 'stable_hash.dart';

/// A team's starting eleven in a formation.
@immutable
class Squad {
  const Squad({
    required this.team,
    required this.formation,
    required this.players,
  });

  final Team team;
  final Formation formation;

  /// Goalkeeper first, then each line from defence to attack. Same order as
  /// [Formation.spots].
  final List<Player> players;

  /// The number 10, the team's best-known player.
  Player get star => players.firstWhere(
    (p) => p.number == 10,
    orElse: () => players.reduce((a, b) => a.rating >= b.rating ? a : b),
  );

  Player? byId(String id) {
    for (final p in players) {
      if (p.id == id) return p;
    }
    return null;
  }
}

/// Builds believable, fully made-up squads. Everything is derived from the
/// team id, so a team always has the same players.
abstract final class SquadSeed {
  static const List<String> _first = <String>[
    'Ali',
    'Hamza',
    'Bilal',
    'Usman',
    'Zain',
    'Farhan',
    'Imran',
    'Saad',
    'Taimoor',
    'Daniyal',
    'Hassan',
    'Rehan',
    'Kamran',
    'Junaid',
    'Shahid',
    'Omar',
    'Adeel',
    'Faizan',
    'Haris',
    'Waqar',
    'Talha',
    'Arslan',
    'Noman',
    'Salman',
  ];

  static const List<String> _last = <String>[
    'Khan',
    'Malik',
    'Qureshi',
    'Baig',
    'Raza',
    'Chaudhry',
    'Siddiqui',
    'Abbasi',
    'Butt',
    'Niazi',
    'Awan',
    'Mirza',
    'Gill',
    'Bhatti',
    'Rana',
    'Sheikh',
    'Javed',
    'Hashmi',
    'Lodhi',
    'Durrani',
  ];

  /// Team strength between 0.35 and 0.95; the same team always gets the same.
  static double strengthOf(Team team) {
    final r = SeededRandom('strength:${team.id}');
    return 0.35 + 0.6 * r.nextDouble();
  }

  static Formation formationOf(Team team) {
    final index = stableHash('shape:${team.id}') % Formation.all.length;
    return Formation.all[index];
  }

  static Squad squadFor(Team team) {
    final formation = formationOf(team);
    final strength = strengthOf(team);
    final rnd = SeededRandom('squad:${team.id}');
    final spots = formation.spots;

    // Roles and shirt numbers line by line.
    final roles = <PlayerPosition>[PlayerPosition.goalkeeper];
    final numbers = <int>[1];
    const defenderNumbers = <int>[2, 3, 4, 5, 15];
    const midfieldNumbers = <int>[6, 8, 10, 14, 16];
    const forwardNumbers = <int>[9, 7, 11, 17];
    var d = 0;
    var m = 0;
    var f = 0;
    for (var i = 0; i < formation.lines.length; i++) {
      final PlayerPosition role;
      if (i == 0) {
        role = PlayerPosition.defender;
      } else if (i == formation.lines.length - 1) {
        role = PlayerPosition.forward;
      } else {
        role = PlayerPosition.midfielder;
      }
      for (var j = 0; j < formation.lines[i]; j++) {
        roles.add(role);
        switch (role) {
          case PlayerPosition.defender:
            numbers.add(defenderNumbers[d++]);
          case PlayerPosition.midfielder:
            numbers.add(midfieldNumbers[m++]);
          case PlayerPosition.forward:
            numbers.add(forwardNumbers[f++]);
          case PlayerPosition.goalkeeper:
            break;
        }
      }
    }

    // Number 10 is the playmaker and gets the best numbers.
    final used = <String>{};
    final players = <Player>[];
    for (var i = 0; i < spots.length; i++) {
      final name = _uniqueName(rnd, used);
      final role = roles[i];
      final number = numbers[i];
      final isStar = number == 10;
      players.add(
        _makePlayer(
          rnd: rnd,
          id: '${team.id}-$number',
          teamId: team.id,
          name: name,
          number: number,
          role: role,
          strength: strength,
          star: isStar,
        ),
      );
    }
    return Squad(team: team, formation: formation, players: players);
  }

  static String _uniqueName(SeededRandom rnd, Set<String> used) {
    for (var attempt = 0; attempt < 50; attempt++) {
      final name =
          '${_first[rnd.nextInt(_first.length)]} ${_last[rnd.nextInt(_last.length)]}';
      if (used.add(name)) return name;
    }
    final fallback = 'Player ${used.length + 1}';
    used.add(fallback);
    return fallback;
  }

  static Player _makePlayer({
    required SeededRandom rnd,
    required String id,
    required String teamId,
    required String name,
    required int number,
    required PlayerPosition role,
    required double strength,
    required bool star,
  }) {
    final base = 6.1 + 1.7 * strength + rnd.range(-0.35, 0.35);
    final rating = (star ? base + 0.7 : base).clamp(5.5, 9.4).toDouble();
    final games = 9 + rnd.nextInt(8);
    final (int goals, int assists) = switch (role) {
      PlayerPosition.goalkeeper => (0, rnd.nextInt(2)),
      PlayerPosition.defender => (rnd.nextInt(3), rnd.nextInt(4)),
      PlayerPosition.midfielder => (
        (strength * (star ? 11 : 6)).round() + rnd.nextInt(3),
        (strength * (star ? 12 : 7)).round() + rnd.nextInt(3),
      ),
      PlayerPosition.forward => (
        3 + (strength * 12).round() + rnd.nextInt(5),
        (strength * 5).round() + rnd.nextInt(3),
      ),
    };

    final recent = <double>[
      for (var i = 0; i < 10; i++)
        (rating + rnd.range(-1.2, 1.2)).clamp(5.0, 10.0).toDouble(),
    ];

    int stat(int low, int high) =>
        (low + (high - low) * strength + rnd.range(-5, 5)).round().clamp(
          35,
          97,
        );

    final attributes = switch (role) {
      PlayerPosition.goalkeeper => PlayerAttributes(
        pace: stat(40, 55),
        shooting: stat(30, 45),
        passing: stat(50, 70),
        dribbling: stat(35, 50),
        defending: stat(65, 92),
        physical: stat(60, 85),
      ),
      PlayerPosition.defender => PlayerAttributes(
        pace: stat(50, 75),
        shooting: stat(35, 55),
        passing: stat(50, 75),
        dribbling: stat(40, 65),
        defending: stat(65, 92),
        physical: stat(65, 90),
      ),
      PlayerPosition.midfielder => PlayerAttributes(
        pace: stat(55, 80),
        shooting: stat(50, 82),
        passing: stat(65, 94),
        dribbling: stat(60, 90),
        defending: stat(45, 70),
        physical: stat(55, 80),
      ),
      PlayerPosition.forward => PlayerAttributes(
        pace: stat(65, 92),
        shooting: stat(68, 95),
        passing: stat(50, 78),
        dribbling: stat(62, 92),
        defending: stat(25, 45),
        physical: stat(55, 82),
      ),
    };

    return Player(
      id: id,
      teamId: teamId,
      name: name,
      number: number,
      position: role,
      age: 19 + rnd.nextInt(16),
      games: games,
      goals: goals,
      assists: assists,
      rating: double.parse(rating.toStringAsFixed(1)),
      recentRatings: <double>[
        for (final r in recent) double.parse(r.toStringAsFixed(1)),
      ],
      attributes: attributes,
    );
  }
}
