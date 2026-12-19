import 'package:flutter/foundation.dart';

import 'team.dart';
import 'ticket_tier.dart';

/// A fixture that tickets can be booked for.
/// (Named `FootballMatch` so it does not clash with `dart:core`'s `Match`.)
@immutable
class FootballMatch {
  const FootballMatch({
    required this.id,
    required this.home,
    required this.away,
    required this.kickoff,
    required this.competition,
    required this.venue,
    this.priceMultiplier = 1.0,
    this.featured = false,
  });

  final String id;
  final Team home;
  final Team away;
  final DateTime kickoff;
  final String competition;
  final String venue;

  /// Bigger fixtures cost more: scales every tier's base price.
  final double priceMultiplier;
  final bool featured;

  String get title => '${home.name} vs ${away.name}';

  /// Ticket price for [tier], rounded to the nearest Rs 50.
  int priceFor(TicketTier tier) {
    return ((tier.basePrice * priceMultiplier) / 50).round() * 50;
  }

  /// The cheapest ticket, shown as "From Rs ...".
  int get startingPrice => priceFor(TicketTier.economy);

  DateTime get gatesOpen => kickoff.subtract(const Duration(hours: 2));

  Duration timeUntilKickoff(DateTime now) => kickoff.difference(now);

  bool hasStarted(DateTime now) => !kickoff.isAfter(now);

  bool involves(String teamId) => home.id == teamId || away.id == teamId;

  Map<String, Object?> toJson() => <String, Object?>{
    'id': id,
    'home': home.toJson(),
    'away': away.toJson(),
    'kickoff': kickoff.toIso8601String(),
    'competition': competition,
    'venue': venue,
    'multiplier': priceMultiplier,
    'featured': featured,
  };

  /// Returns `null` instead of throwing when the data is damaged.
  static FootballMatch? tryFromJson(Object? json) {
    if (json is! Map) return null;
    final id = json['id'];
    final home = Team.tryFromJson(json['home']);
    final away = Team.tryFromJson(json['away']);
    final kickoffText = json['kickoff'];
    final kickoff = kickoffText is String
        ? DateTime.tryParse(kickoffText)
        : null;
    final competition = json['competition'];
    final venue = json['venue'];
    final multiplier = json['multiplier'];
    if (id is! String ||
        home == null ||
        away == null ||
        kickoff == null ||
        competition is! String ||
        venue is! String ||
        multiplier is! num) {
      return null;
    }
    return FootballMatch(
      id: id,
      home: home,
      away: away,
      kickoff: kickoff,
      competition: competition,
      venue: venue,
      priceMultiplier: multiplier.toDouble(),
      featured: json['featured'] == true,
    );
  }

  @override
  bool operator ==(Object other) {
    return other is FootballMatch && other.id == id && other.kickoff == kickoff;
  }

  @override
  int get hashCode => Object.hash(id, kickoff);
}
