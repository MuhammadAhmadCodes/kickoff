import 'package:flutter/foundation.dart';

/// Where a player stands on the pitch: [x] from the left touchline (0) to the
/// right (1), [y] from the opponent's goal (0) down to his own goal (1).
@immutable
class PitchSpot {
  const PitchSpot(this.x, this.y);

  final double x;
  final double y;
}

/// A team shape such as 4-3-3. The goalkeeper is always added.
@immutable
class Formation {
  const Formation(this.name, this.lines);

  static const Formation f433 = Formation('4-3-3', <int>[4, 3, 3]);
  static const Formation f442 = Formation('4-4-2', <int>[4, 4, 2]);
  static const Formation f352 = Formation('3-5-2', <int>[3, 5, 2]);
  static const Formation f4231 = Formation('4-2-3-1', <int>[4, 2, 3, 1]);

  static const List<Formation> all = <Formation>[f433, f442, f352, f4231];

  final String name;

  /// Players per line from defence to attack (goalkeeper not included).
  final List<int> lines;

  int get playerCount => 1 + lines.fold<int>(0, (a, b) => a + b);

  /// Spots for the goalkeeper followed by each line from defence to attack.
  List<PitchSpot> get spots {
    final result = <PitchSpot>[const PitchSpot(0.5, 0.88)];
    final count = lines.length;
    for (var i = 0; i < count; i++) {
      final y = count == 1 ? 0.5 : 0.70 - (0.70 - 0.14) * i / (count - 1);
      final n = lines[i];
      for (var j = 0; j < n; j++) {
        result.add(PitchSpot((j + 1) / (n + 1), y));
      }
    }
    return result;
  }
}
