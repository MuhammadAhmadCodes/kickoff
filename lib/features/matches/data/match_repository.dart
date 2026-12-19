import '../domain/football_match.dart';
import '../domain/team.dart';

abstract interface class MatchRepository {
  Future<List<FootballMatch>> fetchMatches();
}

/// Offline fixture list. Dates are generated relative to "now" so there are
/// always upcoming matches. A Firebase/REST version can replace this class.
class LocalMatchRepository implements MatchRepository {
  LocalMatchRepository({
    DateTime Function()? now,
    this.latency = Duration.zero,
    this.includeTonight = false,
  }) : _now = now ?? DateTime.now;

  final DateTime Function() _now;
  final Duration latency;

  /// Adds a demo match that starts about 2.5 hours from now, so reminders and
  /// the 24-hour cancellation lock can be tried without waiting.
  final bool includeTonight;

  /// Chosen once, so the demo match keeps the same kick-off while the app
  /// stays open (a booked ticket must always agree with the match list).
  FootballMatch? _tonight;

  @override
  Future<List<FootballMatch>> fetchMatches() async {
    if (latency > Duration.zero) await Future<void>.delayed(latency);
    final now = _now();
    final matches = MatchSeed.generate(now);
    if (!includeTonight) return matches;
    return <FootballMatch>[_tonight ??= MatchSeed.tonight(now), ...matches];
  }
}

abstract final class MatchSeed {
  static const Team indus = Team(
    id: 'indus',
    name: 'Indus Lions',
    colorValue: 0xFFE0A030,
  );
  static const Team margalla = Team(
    id: 'margalla',
    name: 'Margalla Falcons',
    colorValue: 0xFF3A86C8,
  );
  static const Team ravi = Team(
    id: 'ravi',
    name: 'Ravi Wolves',
    colorValue: 0xFF6B7A8F,
  );
  static const Team sindh = Team(
    id: 'sindh',
    name: 'Sindh Sharks',
    colorValue: 0xFF2A9D8F,
  );
  static const Team chenab = Team(
    id: 'chenab',
    name: 'Chenab Tigers',
    colorValue: 0xFFE76F51,
  );
  static const Team karakoram = Team(
    id: 'karakoram',
    name: 'Karakoram Eagles',
    colorValue: 0xFF8E6BBF,
  );
  static const Team himalaya = Team(
    id: 'himalaya',
    name: 'Himalaya Hawks',
    colorValue: 0xFFC0485F,
  );
  static const Team thar = Team(
    id: 'thar',
    name: 'Thar Panthers',
    colorValue: 0xFF3C6E47,
  );

  static const String venue = 'KickOff Arena';
  static const String league = 'KickOff League';
  static const String cup = 'National Cup';
  static const String shield = 'Champions Shield';

  static FootballMatch _m(
    DateTime now,
    String id,
    int days,
    int hour,
    int minute,
    Team home,
    Team away,
    String competition,
    double multiplier, {
    bool featured = false,
  }) {
    return FootballMatch(
      id: id,
      home: home,
      away: away,
      kickoff: DateTime(now.year, now.month, now.day + days, hour, minute),
      competition: competition,
      venue: venue,
      priceMultiplier: multiplier,
      featured: featured,
    );
  }

  /// Demo fixture 'm0': kicks off 2.5 to 2.75 hours after [now] (on a quarter hour).
  static FootballMatch tonight(DateTime now) {
    final t = now.add(const Duration(hours: 2, minutes: 30));
    final start = DateTime(
      t.year,
      t.month,
      t.day,
      t.hour,
      (t.minute ~/ 15) * 15,
    ).add(const Duration(minutes: 15));
    return FootballMatch(
      id: 'm0',
      home: karakoram,
      away: ravi,
      kickoff: start,
      competition: 'Tonight at KickOff',
      venue: venue,
      priceMultiplier: 1.2,
    );
  }

  /// Ten fixtures over the next five weeks, soonest first.
  static List<FootballMatch> generate(DateTime now) {
    return <FootballMatch>[
      _m(now, 'm1', 2, 19, 30, indus, margalla, league, 1.3, featured: true),
      _m(now, 'm2', 4, 17, 0, sindh, chenab, league, 1.0),
      _m(now, 'm3', 6, 20, 0, karakoram, thar, cup, 1.1),
      _m(now, 'm4', 9, 18, 30, ravi, himalaya, league, 0.9),
      _m(now, 'm5', 12, 19, 0, margalla, sindh, shield, 1.5, featured: true),
      _m(now, 'm6', 15, 16, 30, thar, indus, league, 1.2),
      _m(now, 'm7', 19, 20, 0, chenab, karakoram, cup, 1.0),
      _m(now, 'm8', 23, 19, 30, himalaya, ravi, league, 0.9),
      _m(now, 'm9', 28, 21, 0, indus, sindh, shield, 1.6, featured: true),
      _m(now, 'm10', 35, 18, 0, margalla, karakoram, league, 1.1),
    ];
  }
}
