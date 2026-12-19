import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kickoff/app/app_dependencies.dart';
import 'package:kickoff/app/app_scope.dart';
import 'package:kickoff/core/routing/app_router.dart';
import 'package:kickoff/core/theme/app_theme.dart';
import 'package:kickoff/features/booking/presentation/checkout_page.dart';
import 'package:kickoff/features/matches/data/match_repository.dart';
import 'package:kickoff/features/seats/domain/booking_draft.dart';
import 'package:kickoff/features/seats/domain/sold_seats.dart';
import 'package:kickoff/features/seats/domain/stadium_layout.dart';

/// Widget tests for checkout. They need the Flutter engine, so run them on
/// your machine with `flutter test`.
Future<AppDependencies> _pumpCheckout(WidgetTester tester) async {
  final deps = AppDependencies.inMemory();
  await deps.auth.signUp(
    name: 'Muhammad Ahmad',
    email: 'ahmad@example.com',
    phone: '03001234567',
    password: 'Secret123',
  );
  final match = MatchSeed.generate(DateTime.now()).first;
  final sold = SoldSeats.forMatch(match);
  final seat = StadiumLayout.allSeatIds.firstWhere((id) => !sold.contains(id));
  final tier = StadiumLayout.parse(seat)!.stand.tier;
  final draft = BookingDraft(
    match: match,
    seatIds: <String>[seat],
    total: match.priceFor(tier),
  );

  await tester.pumpWidget(
    AppScope(
      deps: deps,
      child: MaterialApp(
        theme: AppTheme.light,
        onGenerateRoute: AppRouter.onGenerateRoute,
        home: CheckoutPage(draft: draft),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return deps;
}

Future<void> _fillTestCard(WidgetTester tester) async {
  await tester.ensureVisible(find.text('Fill in a test card'));
  await tester.tap(find.text('Fill in a test card'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('shows the order summary, the fee and a pay button', (
    tester,
  ) async {
    await _pumpCheckout(tester);

    expect(find.text('Checkout'), findsOneWidget);
    expect(find.text('Service fee'), findsOneWidget);
    expect(find.textContaining('Pay Rs'), findsOneWidget);
  });

  testWidgets('an empty form is not submitted', (tester) async {
    final deps = await _pumpCheckout(tester);

    await tester.tap(find.textContaining('Pay Rs'));
    await tester.pumpAndSettle();

    expect(find.text('Enter your card number'), findsOneWidget);
    expect(find.text('Booking confirmed!'), findsNothing);
    expect(await deps.bookings.listFor(deps.auth.user!.id), isEmpty);
  });

  testWidgets(
    'paying with the test card shows the confirmation and saves the booking',
    (tester) async {
      final deps = await _pumpCheckout(tester);
      await _fillTestCard(tester);

      await tester.tap(find.textContaining('Pay Rs'));
      await tester.pumpAndSettle();

      expect(find.text('Booking confirmed!'), findsOneWidget);
      expect(find.text('View my tickets'), findsOneWidget);
      expect(
        (await deps.bookings.listFor(deps.auth.user!.id)).length,
        equals(1),
      );
    },
  );

  testWidgets('a declined card shows the reason and books nothing', (
    tester,
  ) async {
    final deps = await _pumpCheckout(tester);
    await _fillTestCard(tester);
    await tester.enterText(
      find.byType(TextFormField).first,
      '4000000000000002',
    );
    await tester.pumpAndSettle();

    await tester.tap(find.textContaining('Pay Rs'));
    await tester.pumpAndSettle();

    expect(find.textContaining('declined'), findsOneWidget);
    expect(find.text('Booking confirmed!'), findsNothing);
    expect(await deps.bookings.listFor(deps.auth.user!.id), isEmpty);
  });
}
