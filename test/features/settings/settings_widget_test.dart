import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kickoff/app/app.dart';
import 'package:kickoff/app/app_dependencies.dart';
import 'package:kickoff/core/theme/theme_controller.dart';
import 'package:kickoff/features/booking/domain/booking.dart';
import 'package:kickoff/features/booking/domain/card_details.dart';
import 'package:kickoff/features/matches/domain/football_match.dart';
import 'package:kickoff/features/matches/domain/team.dart';

/// Widget tests for settings, profile editing and reminders. They need the
/// Flutter engine, so run them on your machine with `flutter test`.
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

Future<void> _openSettings(WidgetTester tester) async {
  await tester.tap(find.text('Profile'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Settings'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('the appearance buttons change and save the theme', (
    tester,
  ) async {
    final deps = await _signedInDeps();
    await _openHome(tester, deps);
    await _openSettings(tester);

    expect(deps.theme.mode, equals(AppThemeMode.dark)); // the default

    await tester.tap(find.text('Light'));
    await tester.pumpAndSettle();
    expect(deps.theme.mode, equals(AppThemeMode.light));

    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();
    expect(deps.theme.mode, equals(AppThemeMode.dark));
  });

  testWidgets('turning reminders off hides the lead-time choices', (
    tester,
  ) async {
    final deps = await _signedInDeps();
    await _openHome(tester, deps);
    await _openSettings(tester);

    expect(find.text('1 hour before'), findsOneWidget);
    await tester.tap(find.text('Match-day reminders'));
    await tester.pumpAndSettle();

    expect(deps.reminders.settings.enabled, isFalse);
    expect(find.text('1 hour before'), findsNothing);
  });

  testWidgets('editing the profile saves the new name', (tester) async {
    final deps = await _signedInDeps();
    await _openHome(tester, deps);
    await _openSettings(tester);

    await tester.tap(find.text('Edit profile'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'Ahmad Khan');
    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();

    expect(deps.auth.user!.name, equals('Ahmad Khan'));
    expect(find.text('Profile updated.'), findsOneWidget);
  });

  testWidgets('an invalid phone number blocks saving', (tester) async {
    final deps = await _signedInDeps();
    await _openHome(tester, deps);
    await _openSettings(tester);

    await tester.tap(find.text('Edit profile'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(1), '123');
    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();

    expect(find.text('Enter a valid phone number'), findsOneWidget);
    expect(deps.auth.user!.phone, equals('03001234567'));
  });

  testWidgets('a match starting soon shows a reminder that can be dismissed', (
    tester,
  ) async {
    final deps = await _signedInDeps();
    final match = FootballMatch(
      id: 'soon',
      home: const Team(id: 'a', name: 'Indus Lions', colorValue: 0xFF1F7A4D),
      away: const Team(
        id: 'b',
        name: 'Karakoram Hawks',
        colorValue: 0xFF2E9C95,
      ),
      kickoff: DateTime.now().add(const Duration(hours: 2)),
      competition: 'Friendly',
      venue: 'KickOff Arena',
      priceMultiplier: 1,
    );
    await deps.bookings.save(
      Booking(
        id: 'KOSOON1',
        userId: deps.auth.user!.id,
        match: match,
        seatIds: const <String>['north:0:0'],
        subtotal: 2000,
        fee: 50,
        createdAt: DateTime.now(),
        cardBrand: CardBrand.visa,
        cardLast4: '4242',
        transactionId: 'T1',
      ),
    );
    await _openHome(tester, deps);

    expect(find.textContaining('Kick-off in'), findsOneWidget);
    expect(find.text('View ticket'), findsOneWidget);

    await tester.tap(find.byTooltip('Dismiss reminder'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Kick-off in'), findsNothing);
  });
}
