import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kickoff/app/app.dart';
import 'package:kickoff/app/app_dependencies.dart';
import 'package:kickoff/features/explore/domain/squad.dart';
import 'package:kickoff/features/explore/presentation/leaders_page.dart';
import 'package:kickoff/features/explore/presentation/player_page.dart';
import 'package:kickoff/features/explore/presentation/players_page.dart';
import 'package:kickoff/features/explore/presentation/top_teams_page.dart';
import 'package:kickoff/features/matches/presentation/match_details_page.dart';

/// Widget tests for the dashboard extras. They need the Flutter engine, so run
/// them on your machine with `flutter test`.
Future<AppDependencies> _deps() async {
  final deps = AppDependencies.inMemory();
  await deps.auth.signUp(
    name: 'Muhammad Ahmad',
    email: 'ahmad@example.com',
    phone: '03001234567',
    password: 'Secret123',
  );
  return deps;
}

Future<void> _openHome(WidgetTester tester, AppDependencies deps) async {
  await tester.pumpWidget(KickoffApp(deps: deps));
  await tester.pump(const Duration(milliseconds: 4800));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('dashboard shows fan points and the three shortcuts', (
    tester,
  ) async {
    await _openHome(tester, await _deps());

    expect(find.text('FAN POINTS'), findsOneWidget);
    expect(find.text('Rookie'), findsOneWidget);
    expect(find.text('Top Teams'), findsOneWidget);
    expect(find.text('Players'), findsOneWidget);
    expect(find.text('Leaders'), findsOneWidget);
  });

  testWidgets('Top Teams lists every team and opens a team sheet', (
    tester,
  ) async {
    final deps = await _deps();
    await _openHome(tester, deps);

    await tester.tap(find.text('Top Teams'));
    await tester.pumpAndSettle();
    expect(find.byType(TopTeamsPage), findsOneWidget);
    expect(find.text('#1'), findsOneWidget);

    await tester.tap(find.text('#1'));
    await tester.pumpAndSettle();
    expect(find.text('See matches'), findsOneWidget);
    expect(find.text('Star player'), findsOneWidget);
  });

  testWidgets('See matches filters the dashboard by that team', (tester) async {
    final deps = await _deps();
    await _openHome(tester, deps);

    await tester.tap(find.text('Top Teams'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('#1'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('See matches'));
    await tester.pumpAndSettle();

    expect(find.byType(TopTeamsPage), findsNothing);
    expect(deps.matches.teamId, isNotNull);
  });

  testWidgets('Players opens a profile with stats', (tester) async {
    final deps = await _deps();
    await _openHome(tester, deps);

    await tester.tap(find.text('Players'));
    await tester.pumpAndSettle();
    expect(find.byType(PlayersPage), findsOneWidget);

    final star = SquadSeed.squadFor(deps.matches.teams.first).star;
    await tester.tap(find.text(star.name));
    await tester.pumpAndSettle();
    expect(find.byType(PlayerPage), findsOneWidget);
    expect(find.text('Goals'), findsOneWidget);
    expect(find.text('Assists'), findsOneWidget);
    expect(find.text('IMPACT'), findsOneWidget);
  });

  testWidgets('Leaders shows the user among the fans', (tester) async {
    await _openHome(tester, await _deps());

    await tester.tap(find.text('Leaders'));
    await tester.pumpAndSettle();
    expect(find.byType(LeadersPage), findsOneWidget);
    expect(find.text('YOUR RANK'), findsOneWidget);
    expect(find.text('Muhammad Ahmad (you)'), findsOneWidget);
  });

  testWidgets('match details has switchable line-ups', (tester) async {
    final deps = await _deps();
    await _openHome(tester, deps);

    final match = deps.matches.visible.first;
    await tester.tap(find.text(match.home.name).first);
    await tester.pumpAndSettle();
    expect(find.byType(MatchDetailsPage), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Predicted line-ups'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Predicted line-ups'), findsOneWidget);
    await tester.tap(find.text(match.away.name).last);
    await tester.pumpAndSettle();
    expect(find.text('Predicted line-ups'), findsOneWidget);
  });
}
