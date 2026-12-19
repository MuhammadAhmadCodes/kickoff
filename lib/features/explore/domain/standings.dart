import 'package:flutter/foundation.dart';

import '../../matches/domain/team.dart';
import 'squad.dart';
import 'stable_hash.dart';

enum FormResult {
  win('W'),
  draw('D'),
  loss('L');

  const FormResult(this.letter);

  final String letter;
}

/// One team's season so far.
@immutable
class TeamStanding {
  const TeamStanding({
    required this.team,
    required this.played,
    required this.won,
    required this.drawn,
    required this.lost,
    required this.goalsFor,
    required this.goalsAgainst,
    required this.form,
  });

  final Team team;
  final int played;
  final int won;
  final int drawn;
  final int lost;
  final int goalsFor;
  final int goalsAgainst;

  /// Last five results, oldest first.
  final List<FormResult> form;

  int get points => won * 3 + drawn;
  int get goalDifference => goalsFor - goalsAgainst;
}

abstract final class Standings {
  static const int matchesPlayed = 12;

  /// Made-up league table for [teams], best team first. Always the same for the
  /// same teams. Wins, draws and losses add up to [matchesPlayed].
  static List<TeamStanding> forTeams(List<Team> teams) {
    final rows = <TeamStanding>[for (final t in teams) _row(t)];
    rows.sort((a, b) {
      final byPoints = b.points.compareTo(a.points);
      if (byPoints != 0) return byPoints;
      final byDiff = b.goalDifference.compareTo(a.goalDifference);
      if (byDiff != 0) return byDiff;
      final byGoals = b.goalsFor.compareTo(a.goalsFor);
      if (byGoals != 0) return byGoals;
      return a.team.name.compareTo(b.team.name);
    });
    return rows;
  }

  static TeamStanding _row(Team team) {
    final strength = SquadSeed.strengthOf(team);
    final rnd = SeededRandom('table:${team.id}');
    final won = (matchesPlayed * (0.15 + 0.6 * strength)).round().clamp(
      1,
      matchesPlayed - 1,
    );
    final drawn = rnd.nextInt((matchesPlayed - won).clamp(1, 5) + 1);
    final lost = matchesPlayed - won - drawn;
    final goalsFor = won * 2 + drawn + rnd.nextInt(6);
    final goalsAgainst = lost * 2 + drawn + rnd.nextInt(5);

    final form = <FormResult>[
      for (var i = 0; i < 5; i++)
        () {
          final roll = rnd.nextInt(matchesPlayed);
          if (roll < won) return FormResult.win;
          if (roll < won + drawn) return FormResult.draw;
          return FormResult.loss;
        }(),
    ];
    return TeamStanding(
      team: team,
      played: matchesPlayed,
      won: won,
      drawn: drawn,
      lost: lost,
      goalsFor: goalsFor,
      goalsAgainst: goalsAgainst,
      form: form,
    );
  }
}
