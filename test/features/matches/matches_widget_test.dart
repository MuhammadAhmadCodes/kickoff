import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kickoff/app/app.dart';
import 'package:kickoff/app/app_dependencies.dart';
import 'package:kickoff/features/matches/presentation/match_details_page.dart';

/// Widget tests for the matches tab and details page. They need the Flutter
/// engine, so run them on your machine with `flutter test`.
Future<AppDependencies> _signedInDeps() async {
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
  testWidgets('home shows the greeting and upcoming matches', (tester) async {
    await _openHome(tester, await _signedInDeps());

    expect(find.text('Hello, Muhammad'), findsOneWidget);
    expect(find.text('Upcoming matches'), findsOneWidget);
    expect(find.text('Matches'), findsOneWidget); // navigation label
  });

  testWidgets('searching narrows the list and can be cleared', (tester) async {
    final deps = await _signedInDeps();
    await _openHome(tester, deps);

    await tester.enterText(find.byType(TextField), 'zzz-no-such-team');
    await tester.pumpAndSettle();
    expect(find.text('No matches found'), findsOneWidget);

    await tester.tap(find.text('Clear search and filters'));
    await tester.pumpAndSettle();
    expect(find.text('No matches found'), findsNothing);
    expect(find.text('Upcoming matches'), findsOneWidget);
  });

  testWidgets('tapping a match opens its details page', (tester) async {
    final deps = await _signedInDeps();
    await _openHome(tester, deps);

    final first = deps.matches.visible.first;
    await tester.tap(find.text(first.home.name).first);
    await tester.pumpAndSettle();

    expect(find.byType(MatchDetailsPage), findsOneWidget);
    expect(find.text('Select seats'), findsOneWidget);
    expect(find.text('Ticket categories'), findsOneWidget);
  });

  testWidgets('navigation bar switches to the tickets and profile tabs', (
    tester,
  ) async {
    await _openHome(tester, await _signedInDeps());

    await tester.tap(find.text('Tickets'));
    await tester.pumpAndSettle();
    expect(find.text('No tickets yet'), findsOneWidget);

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('Muhammad Ahmad'), findsOneWidget);
  });
}
