import 'package:flutter_test/flutter_test.dart';
import 'package:kickoff/features/matches/data/match_repository.dart';
import 'package:kickoff/features/matches/domain/football_match.dart';
import 'package:kickoff/features/matches/domain/match_filters.dart';
import 'package:kickoff/features/matches/domain/ticket_tier.dart';
import 'package:kickoff/features/matches/presentation/matches_controller.dart';

final DateTime now = DateTime(2026, 11, 29, 16, 0);

List<FootballMatch> seed([DateTime? at]) => MatchSeed.generate(at ?? now);

class _FakeRepository implements MatchRepository {
  _FakeRepository(this.matches);
  List<FootballMatch> matches;
  bool fail = false;
  int calls = 0;

  @override
  Future<List<FootballMatch>> fetchMatches() async {
    calls++;
    if (fail) throw StateError('network down');
    return matches;
  }
}

void main() {
  group('TicketTier', () {
    test('base prices fall from VIP to economy', () {
      final prices = TicketTier.values.map((t) => t.basePrice).toList();
      for (var i = 1; i < prices.length; i++) {
        expect(prices[i], lessThan(prices[i - 1]));
      }
      expect(TicketTier.values.first, equals(TicketTier.vip));
      expect(TicketTier.values.last, equals(TicketTier.economy));
    });
  });

  group('FootballMatch pricing', () {
    FootballMatch withMultiplier(double m) => FootballMatch(
      id: 'x',
      home: MatchSeed.indus,
      away: MatchSeed.sindh,
      kickoff: DateTime(2026, 12, 1, 19),
      competition: 'c',
      venue: 'v',
      priceMultiplier: m,
    );

    test('a multiplier of 1 keeps the base price', () {
      final m = withMultiplier(1);
      for (final t in TicketTier.values) {
        expect(m.priceFor(t), equals(t.basePrice));
      }
    });

    test('scales and rounds to the nearest Rs 50', () {
      final m = withMultiplier(1.3);
      expect(m.priceFor(TicketTier.economy), equals(2600));
      expect(m.priceFor(TicketTier.standard), equals(5850));
      expect(m.priceFor(TicketTier.premium), equals(9750));
      expect(m.priceFor(TicketTier.vip), equals(15600));
      expect(withMultiplier(1.07).priceFor(TicketTier.economy) % 50, equals(0));
    });

    test('every seeded price is a multiple of 50 and tiers stay ordered', () {
      for (final m in seed()) {
        var previous = 1 << 30;
        for (final t in TicketTier.values) {
          final p = m.priceFor(t);
          expect(p % 50, equals(0), reason: '${m.id} ${t.name}');
          expect(p, lessThan(previous), reason: '${m.id} ${t.name}');
          previous = p;
        }
      }
    });

    test('starting price is the economy price', () {
      final m = withMultiplier(1.5);
      expect(m.startingPrice, equals(m.priceFor(TicketTier.economy)));
    });
  });

  group('FootballMatch timing', () {
    final m = FootballMatch(
      id: 'x',
      home: MatchSeed.indus,
      away: MatchSeed.sindh,
      kickoff: DateTime(2026, 12, 1, 19, 30),
      competition: 'c',
      venue: 'v',
    );
    test('gates open two hours before kick-off', () {
      expect(m.gatesOpen, equals(DateTime(2026, 12, 1, 17, 30)));
    });
    test('hasStarted flips exactly at kick-off', () {
      expect(m.hasStarted(DateTime(2026, 12, 1, 19, 29, 59)), isFalse);
      expect(m.hasStarted(DateTime(2026, 12, 1, 19, 30)), isTrue);
      expect(m.hasStarted(DateTime(2026, 12, 2)), isTrue);
    });
    test('timeUntilKickoff is negative after the start', () {
      expect(
        m.timeUntilKickoff(DateTime(2026, 12, 1, 18, 30)),
        equals(const Duration(hours: 1)),
      );
      expect(m.timeUntilKickoff(DateTime(2026, 12, 1, 20)).isNegative, isTrue);
    });
    test('involves checks both teams', () {
      expect(m.involves('indus'), isTrue);
      expect(m.involves('sindh'), isTrue);
      expect(m.involves('thar'), isFalse);
    });
    test('title reads home vs away', () {
      expect(m.title, equals('Indus Lions vs Sindh Sharks'));
    });
  });

  group('MatchSeed', () {
    test('builds ten unique, sorted, future fixtures', () {
      final matches = seed();
      expect(matches, hasLength(10));
      expect(matches.map((m) => m.id).toSet(), hasLength(10));
      for (var i = 0; i < matches.length; i++) {
        expect(matches[i].kickoff.isAfter(now), isTrue);
        if (i > 0) {
          expect(matches[i].kickoff.isAfter(matches[i - 1].kickoff), isTrue);
        }
        expect(matches[i].home, isNot(equals(matches[i].away)));
        expect(matches[i].kickoff.hour, inInclusiveRange(16, 21));
      }
    });

    test(
      'stays in the future on awkward dates (late night, year end, leap day)',
      () {
        for (final at in <DateTime>[
          DateTime(2026, 12, 31, 23, 59),
          DateTime(2027, 1, 1, 0, 0),
          DateTime(2028, 2, 28, 23, 0),
          DateTime(2026, 3, 31, 12, 0),
        ]) {
          final matches = seed(at);
          expect(
            matches.every((m) => m.kickoff.isAfter(at)),
            isTrue,
            reason: '$at',
          );
          expect(matches.first.kickoff.isBefore(matches.last.kickoff), isTrue);
        }
        expect(
          seed(DateTime(2026, 12, 31, 23, 59)).last.kickoff.year,
          equals(2027),
        );
      },
    );

    test('has three featured fixtures and is deterministic', () {
      expect(seed().where((m) => m.featured), hasLength(3));
      expect(seed(), equals(seed()));
    });

    test('repository returns the seed after the latency', () async {
      final repo = LocalMatchRepository(
        now: () => now,
        latency: const Duration(milliseconds: 40),
      );
      final sw = Stopwatch()..start();
      final result = await repo.fetchMatches();
      expect(sw.elapsedMilliseconds, greaterThanOrEqualTo(35));
      expect(result, equals(seed()));
    });
  });

  group('filterMatches', () {
    final all = seed();
    List<String> ids(List<FootballMatch> l) => l.map((m) => m.id).toList();

    test('no filters returns everything upcoming, soonest first', () {
      expect(ids(filterMatches(all, now: now)), equals(ids(all)));
    });

    test('hides matches that already started', () {
      final later = now.add(const Duration(days: 10));
      final result = filterMatches(all, now: later);
      expect(result.every((m) => m.kickoff.isAfter(later)), isTrue);
      expect(result.length, lessThan(all.length));
    });

    test('search finds team names case-insensitively', () {
      expect(
        ids(filterMatches(all, now: now, query: 'INDUS')),
        equals(<String>['m1', 'm6', 'm9']),
      );
      expect(
        ids(filterMatches(all, now: now, query: '  ravi ')),
        equals(<String>['m4', 'm8']),
      );
    });

    test('every word of the search must match', () {
      expect(
        ids(filterMatches(all, now: now, query: 'indus sharks')),
        equals(<String>['m9']),
      );
      expect(filterMatches(all, now: now, query: 'indus zebra'), isEmpty);
    });

    test('search also covers competition and venue', () {
      expect(
        ids(filterMatches(all, now: now, query: 'shield')),
        equals(<String>['m5', 'm9']),
      );
      expect(filterMatches(all, now: now, query: 'arena'), hasLength(10));
    });

    test('date filters use rolling windows', () {
      final week = filterMatches(
        all,
        now: now,
        dateFilter: DateFilter.thisWeek,
      );
      expect(ids(week), equals(<String>['m1', 'm2', 'm3']));
      final month = filterMatches(
        all,
        now: now,
        dateFilter: DateFilter.thisMonth,
      );
      expect(
        month.every(
          (m) => m.kickoff.isBefore(now.add(const Duration(days: 30))),
        ),
        isTrue,
      );
      expect(month.length, greaterThan(week.length));
      expect(month.length, lessThan(all.length));
    });

    test('price filters use the starting price', () {
      final budget = filterMatches(
        all,
        now: now,
        priceFilter: PriceFilter.budget,
      );
      expect(budget.every((m) => m.startingPrice <= 2000), isTrue);
      expect(budget, isNotEmpty);
      final mid = filterMatches(all, now: now, priceFilter: PriceFilter.mid);
      expect(mid.every((m) => m.startingPrice <= 2500), isTrue);
      expect(mid.length, greaterThan(budget.length));
    });

    test('team filter keeps home and away fixtures', () {
      expect(
        ids(filterMatches(all, now: now, teamId: 'thar')),
        equals(<String>['m3', 'm6']),
      );
    });

    test('filters combine', () {
      final r = filterMatches(
        all,
        now: now,
        query: 'league',
        teamId: 'margalla',
        dateFilter: DateFilter.thisMonth,
      );
      expect(ids(r), equals(<String>['m1']));
    });

    test('no results is an empty list, not an error', () {
      expect(filterMatches(all, now: now, query: 'zzz'), isEmpty);
    });

    test('does not change the list it was given', () {
      final copy = List<FootballMatch>.of(all.reversed);
      filterMatches(copy, now: now);
      expect(copy.first.id, equals('m10'));
    });
  });

  group('MatchesController', () {
    late _FakeRepository repo;
    late MatchesController controller;
    setUp(() {
      repo = _FakeRepository(seed());
      controller = MatchesController(repo, now: () => now);
    });

    test('starts idle and loads the fixtures', () async {
      expect(controller.state, equals(LoadState.idle));
      final states = <LoadState>[];
      controller.addListener(() => states.add(controller.state));
      await controller.load();
      expect(states.first, equals(LoadState.loading));
      expect(controller.state, equals(LoadState.loaded));
      expect(controller.visible, hasLength(10));
    });

    test('a failed first load shows an error and can be retried', () async {
      repo.fail = true;
      await controller.load();
      expect(controller.state, equals(LoadState.error));
      expect(controller.error, isNotNull);
      repo.fail = false;
      await controller.load();
      expect(controller.state, equals(LoadState.loaded));
      expect(controller.error, isNull);
    });

    test('a failed refresh keeps the data on screen', () async {
      await controller.load();
      repo.fail = true;
      await controller.load();
      expect(controller.state, equals(LoadState.loaded));
      expect(controller.visible, hasLength(10));
    });

    test('overlapping loads only hit the repository once', () async {
      final a = controller.load();
      final b = controller.load();
      await Future.wait(<Future<void>>[a, b]);
      expect(repo.calls, equals(1));
    });

    test(
      'search and filters update the visible list and notify once each',
      () async {
        await controller.load();
        var notifications = 0;
        controller.addListener(() => notifications++);
        controller.setQuery('indus');
        expect(controller.visible, hasLength(3));
        controller.setQuery('indus');
        expect(notifications, equals(1));
        controller.setTeam('sindh');
        expect(controller.visible.map((m) => m.id), equals(<String>['m9']));
        controller.setDateFilter(DateFilter.thisWeek);
        expect(controller.visible, isEmpty);
        expect(notifications, equals(3));
      },
    );

    test('active filter count ignores the search text', () async {
      await controller.load();
      expect(controller.activeFilterCount, equals(0));
      controller.setQuery('x');
      expect(controller.activeFilterCount, equals(0));
      expect(controller.hasActiveSearchOrFilter, isTrue);
      controller.setDateFilter(DateFilter.thisMonth);
      controller.setPriceFilter(PriceFilter.mid);
      controller.setTeam('thar');
      expect(controller.activeFilterCount, equals(3));
    });

    test('clearFilters resets everything', () async {
      await controller.load();
      controller
        ..setQuery('indus')
        ..setDateFilter(DateFilter.thisWeek)
        ..setPriceFilter(PriceFilter.budget)
        ..setTeam('indus');
      controller.clearFilters();
      expect(controller.query, equals(''));
      expect(controller.activeFilterCount, equals(0));
      expect(controller.visible, hasLength(10));
      expect(controller.hasActiveSearchOrFilter, isFalse);
    });

    test('lists the eight teams alphabetically', () async {
      await controller.load();
      final names = controller.teams.map((t) => t.name).toList();
      expect(names, hasLength(8));
      expect(names, equals(List<String>.of(names)..sort()));
    });

    test('featured ignores filters and shows at most three', () async {
      await controller.load();
      controller.setQuery('zzz');
      expect(controller.featured, hasLength(3));
      expect(controller.featured.every((m) => m.featured), isTrue);
    });

    test('byId finds a match or returns null', () async {
      await controller.load();
      expect(
        controller.byId('m5')?.title,
        equals('Margalla Falcons vs Sindh Sharks'),
      );
      expect(controller.byId('nope'), isNull);
    });
  });
}
