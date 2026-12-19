import 'package:flutter_test/flutter_test.dart';
import 'package:kickoff/features/booking/domain/booking.dart';
import 'package:kickoff/features/booking/domain/card_details.dart';
import 'package:kickoff/features/explore/domain/fan_stats.dart';
import 'package:kickoff/features/explore/domain/formation.dart';
import 'package:kickoff/features/explore/domain/leaderboard.dart';
import 'package:kickoff/features/explore/domain/player.dart';
import 'package:kickoff/features/explore/domain/squad.dart';
import 'package:kickoff/features/explore/domain/stable_hash.dart';
import 'package:kickoff/features/explore/domain/standings.dart';
import 'package:kickoff/features/matches/data/match_repository.dart';
import 'package:kickoff/features/matches/domain/football_match.dart';
import 'package:kickoff/features/matches/domain/team.dart';

final DateTime now = DateTime(2026, 12, 2, 12, 0);

List<Team> get teams {
  final seen = <String, Team>{};
  for (final m in MatchSeed.generate(now)) {
    seen[m.home.id] = m.home;
    seen[m.away.id] = m.away;
  }
  return seen.values.toList();
}

Booking booking(
  FootballMatch match, {
  required int seats,
  String id = 'KOX',
  BookingStatus status = BookingStatus.confirmed,
}) {
  return Booking(
    id: id,
    userId: 'u1',
    match: match,
    seatIds: <String>[for (var i = 0; i < seats; i++) 'north:0:$i'],
    subtotal: 1000 * seats,
    fee: 50,
    createdAt: now,
    cardBrand: CardBrand.visa,
    cardLast4: '4242',
    transactionId: 't$id',
    status: status,
  );
}

void main() {
  group('stableHash and SeededRandom', () {
    test('same text gives the same hash, different text differs', () {
      expect(stableHash('indus'), equals(stableHash('indus')));
      expect(stableHash('indus'), isNot(equals(stableHash('ravi'))));
      expect(stableHash(''), equals(0x811C9DC5));
    });

    test('known value (FNV-1a of "a")', () {
      expect(stableHash('a'), equals(0xE40C292C));
    });

    test('hash stays inside 32 bits', () {
      for (final t in <String>['a', 'Indus Lions', 'x' * 200]) {
        final h = stableHash(t);
        expect(h, greaterThanOrEqualTo(0));
        expect(h, lessThan(4294967296));
      }
    });

    test('same seed gives the same sequence', () {
      final a = SeededRandom('seed');
      final b = SeededRandom('seed');
      for (var i = 0; i < 50; i++) {
        expect(a.nextInt(1000), equals(b.nextInt(1000)));
      }
    });

    test('values stay inside the requested range', () {
      final r = SeededRandom('range');
      for (var i = 0; i < 500; i++) {
        expect(r.nextInt(7), inInclusiveRange(0, 6));
        final d = r.nextDouble();
        expect(d, greaterThanOrEqualTo(0));
        expect(d, lessThan(1));
        expect(r.range(2, 3), inInclusiveRange(2, 3));
      }
    });

    test('different seeds give different sequences', () {
      final a = SeededRandom('one');
      final b = SeededRandom('two');
      final same = List<bool>.generate(
        20,
        (_) => a.nextInt(100000) == b.nextInt(100000),
      );
      expect(same.contains(false), isTrue);
    });
  });

  group('Formation', () {
    test('every shape has eleven spots inside the pitch', () {
      for (final f in Formation.all) {
        expect(f.playerCount, equals(11), reason: f.name);
        final spots = f.spots;
        expect(spots, hasLength(11), reason: f.name);
        for (final s in spots) {
          expect(s.x, inExclusiveRange(0, 1));
          expect(s.y, inInclusiveRange(0, 1));
        }
      }
    });

    test('goalkeeper is at the back and lines move up the pitch', () {
      for (final f in Formation.all) {
        final spots = f.spots;
        expect(spots.first.y, greaterThan(0.85));
        var previousY = 1.0;
        var index = 1;
        for (final n in f.lines) {
          final y = spots[index].y;
          expect(y, lessThan(previousY), reason: f.name);
          previousY = y;
          index += n;
        }
      }
    });

    test('lines are far enough apart that name labels never overlap', () {
      // A player marker plus its name needs roughly 55 px; the pitch is about
      // 335 px tall on a small phone, so lines must be 0.16 of the height apart.
      for (final f in Formation.all) {
        final ys = <double>{for (final s in f.spots) s.y}.toList()..sort();
        for (var i = 1; i < ys.length; i++) {
          expect(ys[i] - ys[i - 1], greaterThanOrEqualTo(0.16), reason: f.name);
        }
      }
    });

    test('players in one line are spread evenly and symmetric', () {
      const f = Formation.f433;
      final back = f.spots.sublist(1, 5);
      expect(back.map((s) => s.y).toSet(), hasLength(1));
      for (var i = 0; i < 2; i++) {
        expect(back[i].x + back[3 - i].x, closeTo(1, 1e-9));
      }
    });
  });

  group('SquadSeed', () {
    test('each team has a stable, believable eleven', () {
      for (final team in teams) {
        final a = SquadSeed.squadFor(team);
        final b = SquadSeed.squadFor(team);
        expect(a.players, hasLength(11), reason: team.name);
        expect(
          a.players.map((p) => p.name).toList(),
          equals(b.players.map((p) => p.name).toList()),
        );
        expect(a.players.map((p) => p.name).toSet(), hasLength(11));
        expect(a.players.map((p) => p.number).toSet(), hasLength(11));
        expect(a.players.first.position, equals(PlayerPosition.goalkeeper));
        expect(a.players.first.number, equals(1));
      }
    });

    test('positions follow the formation lines', () {
      for (final team in teams) {
        final squad = SquadSeed.squadFor(team);
        final lines = squad.formation.lines;
        final defenders = squad.players
            .where((p) => p.position == PlayerPosition.defender)
            .length;
        final forwards = squad.players
            .where((p) => p.position == PlayerPosition.forward)
            .length;
        expect(defenders, equals(lines.first), reason: team.name);
        expect(forwards, equals(lines.last), reason: team.name);
      }
    });

    test('number 10 is the star and a midfielder', () {
      for (final team in teams) {
        final star = SquadSeed.squadFor(team).star;
        expect(star.number, equals(10), reason: team.name);
        expect(star.position, equals(PlayerPosition.midfielder));
      }
    });

    test('all numbers stay in sensible ranges', () {
      for (final team in teams) {
        for (final p in SquadSeed.squadFor(team).players) {
          expect(p.rating, inInclusiveRange(5.5, 9.4));
          expect(p.recentRatings, hasLength(10));
          for (final r in p.recentRatings) {
            expect(r, inInclusiveRange(5.0, 10.0));
          }
          for (final v in p.attributes.values) {
            expect(v, inInclusiveRange(35, 97));
          }
          expect(p.age, inInclusiveRange(19, 34));
          expect(p.games, inInclusiveRange(9, 16));
          expect(p.goals, greaterThanOrEqualTo(0));
          expect(p.assists, greaterThanOrEqualTo(0));
          expect(p.impactPercent, inInclusiveRange(0, 100));
        }
      }
    });

    test('goalkeepers do not score, forwards score more than defenders', () {
      for (final team in teams) {
        final players = SquadSeed.squadFor(team).players;
        expect(players.first.goals, equals(0));
        final fwd = players
            .where((p) => p.position == PlayerPosition.forward)
            .fold<int>(0, (a, p) => a + p.goals);
        final def = players
            .where((p) => p.position == PlayerPosition.defender)
            .fold<int>(0, (a, p) => a + p.goals);
        expect(fwd, greaterThan(def), reason: team.name);
      }
    });

    test('a stronger team has a better star', () {
      final ranked = teams.toList()
        ..sort(
          (a, b) => SquadSeed.strengthOf(a).compareTo(SquadSeed.strengthOf(b)),
        );
      final weakest = SquadSeed.squadFor(ranked.first).star.rating;
      final strongest = SquadSeed.squadFor(ranked.last).star.rating;
      expect(strongest, greaterThanOrEqualTo(weakest));
    });

    test('player helpers', () {
      final p = SquadSeed.squadFor(teams.first).star;
      expect(p.name, equals('${p.firstName} ${p.lastName}'));
      expect(p.contributions, equals(p.goals + p.assists));
      expect(p.attributes.average, inInclusiveRange(35, 97));
      expect(PlayerAttributes.labels, hasLength(6));
    });

    test('byId finds a player and returns null for an unknown id', () {
      final squad = SquadSeed.squadFor(teams.first);
      expect(squad.byId(squad.players[3].id), same(squad.players[3]));
      expect(squad.byId('nobody'), isNull);
    });
  });

  group('Standings', () {
    test('every row adds up and the table is sorted', () {
      final table = Standings.forTeams(teams);
      expect(table, hasLength(teams.length));
      for (final row in table) {
        expect(row.won + row.drawn + row.lost, equals(Standings.matchesPlayed));
        expect(row.played, equals(Standings.matchesPlayed));
        expect(row.points, equals(row.won * 3 + row.drawn));
        expect(row.form, hasLength(5));
        expect(row.goalsFor, greaterThanOrEqualTo(0));
        expect(row.goalsAgainst, greaterThanOrEqualTo(0));
      }
      for (var i = 1; i < table.length; i++) {
        expect(table[i - 1].points, greaterThanOrEqualTo(table[i].points));
      }
    });

    test('same teams always give the same table', () {
      final a = Standings.forTeams(teams);
      final b = Standings.forTeams(teams.reversed.toList());
      expect(
        a.map((r) => r.team.id).toList(),
        equals(b.map((r) => r.team.id).toList()),
      );
      expect(
        a.map((r) => r.points).toList(),
        equals(b.map((r) => r.points).toList()),
      );
    });

    test('an empty team list gives an empty table', () {
      expect(Standings.forTeams(const <Team>[]), isEmpty);
    });

    test('form letters', () {
      expect(FormResult.win.letter, equals('W'));
      expect(FormResult.draw.letter, equals('D'));
      expect(FormResult.loss.letter, equals('L'));
    });
  });

  group('FanStats', () {
    final all = MatchSeed.generate(now);

    test('nobody has points before booking anything', () {
      final s = FanStats.from(upcoming: const [], past: const []);
      expect(s.points, equals(0));
      expect(s.level, equals(FanLevel.rookie));
      expect(s.progress, equals(0));
      expect(s.pointsToNext, equals(150));
    });

    test('seats earn 40 points before the match and 100 for attended', () {
      final s = FanStats.from(
        upcoming: <Booking>[booking(all[0], seats: 2, id: 'A')],
        past: <Booking>[booking(all[1], seats: 3, id: 'B')],
      );
      expect(s.matchesUpcoming, equals(1));
      expect(s.matchesAttended, equals(1));
      expect(s.seatsBooked, equals(5));
      expect(s.points, equals(2 * 40 + 3 * 100));
    });

    test('cancelled bookings earn nothing', () {
      final s = FanStats.from(
        upcoming: const [],
        past: <Booking>[
          booking(all[0], seats: 4, status: BookingStatus.cancelled),
        ],
      );
      expect(s.points, equals(0));
      expect(s.matchesAttended, equals(0));
      expect(s.seatsBooked, equals(0));
    });

    test('levels change at their thresholds', () {
      expect(FanLevel.forPoints(0), equals(FanLevel.rookie));
      expect(FanLevel.forPoints(149), equals(FanLevel.rookie));
      expect(FanLevel.forPoints(150), equals(FanLevel.regular));
      expect(FanLevel.forPoints(499), equals(FanLevel.regular));
      expect(FanLevel.forPoints(500), equals(FanLevel.supporter));
      expect(FanLevel.forPoints(1200), equals(FanLevel.legend));
      expect(FanLevel.forPoints(99999), equals(FanLevel.legend));
      expect(FanLevel.legend.next, isNull);
      expect(FanLevel.rookie.next, equals(FanLevel.regular));
    });

    test('progress and points to the next level', () {
      const s = FanStats(
        matchesAttended: 1,
        matchesUpcoming: 0,
        seatsBooked: 3,
        points: 300,
      );
      expect(s.level, equals(FanLevel.regular));
      expect(s.pointsToNext, equals(200));
      expect(s.progress, closeTo((300 - 150) / (500 - 150), 1e-9));
    });

    test('the top level is full and needs nothing more', () {
      const s = FanStats(
        matchesAttended: 9,
        matchesUpcoming: 0,
        seatsBooked: 20,
        points: 2000,
      );
      expect(s.level, equals(FanLevel.legend));
      expect(s.pointsToNext, equals(0));
      expect(s.progress, equals(1));
    });
  });

  group('FanLeaderboard.rank (shared fans)', () {
    const rows = <FanRow>[
      FanRow(id: 'a', name: 'Ali', points: 300),
      FanRow(id: 'b', name: 'Bea', points: 500),
      FanRow(id: 'me', name: 'Old Name', points: 40),
      FanRow(id: 'c', name: 'Cem', points: 300),
    ];

    test(
      'sorts by points, ties by name, and shows you once with fresh data',
      () {
        final r = FanLeaderboard.rank(
          rows: rows,
          youId: 'me',
          youName: 'Ahmad',
          youPoints: 320,
        );
        expect(
          r.map((e) => e.name),
          equals(<String>['Bea', 'Ahmad', 'Ali', 'Cem']),
        );
        expect(r.where((e) => e.isYou).length, equals(1));
        expect(r.singleWhere((e) => e.isYou).points, equals(320));
        expect([for (final e in r) e.rank], equals(<int>[1, 2, 3, 4]));
      },
    );

    test('a tie keeps the other fan ahead of you', () {
      final r = FanLeaderboard.rank(
        rows: rows,
        youId: 'me',
        youName: 'Ahmad',
        youPoints: 300,
      );
      expect(
        r.map((e) => e.name),
        equals(<String>['Bea', 'Ali', 'Cem', 'Ahmad']),
      );
    });

    test('works with nobody else yet, and when you are not stored yet', () {
      final r = FanLeaderboard.rank(
        rows: const <FanRow>[],
        youId: 'me',
        youName: 'Ahmad',
        youPoints: 0,
      );
      expect(r.single.isYou, isTrue);
      expect(r.single.rank, equals(1));
      final s = FanLeaderboard.rank(
        rows: rows.take(2).toList(),
        youId: 'zz',
        youName: 'New',
        youPoints: 900,
      );
      expect(s.first.name, equals('New'));
    });
  });

  group('FanLeaderboard', () {
    test('ranks run 1..n without gaps and points never increase', () {
      final rows = FanLeaderboard.build(youName: 'Ahmad', youPoints: 500);
      expect(rows, hasLength(11));
      for (var i = 0; i < rows.length; i++) {
        expect(rows[i].rank, equals(i + 1));
        if (i > 0) {
          expect(rows[i - 1].points, greaterThanOrEqualTo(rows[i].points));
        }
      }
      expect(rows.where((r) => r.isYou), hasLength(1));
    });

    test('a new user with no points is last', () {
      final rows = FanLeaderboard.build(youName: 'New', youPoints: 0);
      expect(rows.last.isYou, isTrue);
      expect(rows.last.rank, equals(11));
    });

    test('a big spender is first', () {
      final rows = FanLeaderboard.build(youName: 'Big', youPoints: 5000);
      expect(rows.first.isYou, isTrue);
      expect(rows.first.rank, equals(1));
    });

    test('on a tie the existing fan stays ahead of you', () {
      final rows = FanLeaderboard.build(youName: 'Tie', youPoints: 960);
      final you = rows.firstWhere((r) => r.isYou);
      final bilal = rows.firstWhere((r) => r.name == 'Bilal A.');
      expect(bilal.rank, lessThan(you.rank));
    });

    test('entries know their level', () {
      final rows = FanLeaderboard.build(youName: 'x', youPoints: 0);
      expect(rows.first.level, equals(FanLevel.legend));
      expect(rows.last.level, equals(FanLevel.rookie));
    });
  });
}
