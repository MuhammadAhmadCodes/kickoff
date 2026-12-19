import 'package:flutter/foundation.dart';

enum PlayerPosition {
  goalkeeper('GK', 'Goalkeeper'),
  defender('DF', 'Defender'),
  midfielder('MF', 'Midfielder'),
  forward('FW', 'Forward');

  const PlayerPosition(this.code, this.label);

  final String code;
  final String label;
}

/// Six attributes shown on the radar chart, each 0 to 100.
@immutable
class PlayerAttributes {
  const PlayerAttributes({
    required this.pace,
    required this.shooting,
    required this.passing,
    required this.dribbling,
    required this.defending,
    required this.physical,
  });

  static const List<String> labels = <String>[
    'Pace',
    'Shooting',
    'Passing',
    'Dribbling',
    'Defending',
    'Physical',
  ];

  final int pace;
  final int shooting;
  final int passing;
  final int dribbling;
  final int defending;
  final int physical;

  List<int> get values => <int>[
    pace,
    shooting,
    passing,
    dribbling,
    defending,
    physical,
  ];

  double get average => values.fold<int>(0, (a, b) => a + b) / values.length;
}

/// A (made-up) player with season numbers.
@immutable
class Player {
  const Player({
    required this.id,
    required this.teamId,
    required this.name,
    required this.number,
    required this.position,
    required this.age,
    required this.games,
    required this.goals,
    required this.assists,
    required this.rating,
    required this.recentRatings,
    required this.attributes,
  });

  final String id;
  final String teamId;
  final String name;
  final int number;
  final PlayerPosition position;
  final int age;
  final int games;
  final int goals;
  final int assists;

  /// Season average, 0 to 10.
  final double rating;

  /// Ratings of the last matches, oldest first, each 0 to 10.
  final List<double> recentRatings;
  final PlayerAttributes attributes;

  String get firstName => name.split(' ').first;
  String get lastName => name.split(' ').skip(1).join(' ');

  /// Goals plus assists.
  int get contributions => goals + assists;

  /// Share of the last matches rated 7.0 or better, as a whole percent.
  int get impactPercent {
    if (recentRatings.isEmpty) return 0;
    final good = recentRatings.where((r) => r >= 7.0).length;
    return (good * 100 / recentRatings.length).round();
  }
}
