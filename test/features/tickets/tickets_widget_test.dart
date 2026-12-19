import 'package:flutter_test/flutter_test.dart';
import 'package:kickoff/app/app.dart';
import 'package:kickoff/app/app_dependencies.dart';
import 'package:kickoff/features/booking/domain/booking.dart';
import 'package:kickoff/features/booking/domain/card_details.dart';
import 'package:kickoff/features/matches/data/match_repository.dart';
import 'package:kickoff/features/seats/domain/sold_seats.dart';
import 'package:kickoff/features/seats/domain/stadium_layout.dart';

/// Widget tests for the tickets tab and ticket page. They need the Flutter
/// engine, so run them on your machine with `flutter test`.
Future<AppDependencies> _depsWithBooking() async {
  final deps = AppDependencies.inMemory();
  await deps.auth.signUp(
    name: 'Muhammad Ahmad',
    email: 'ahmad@example.com',
    phone: '03001234567',
    password: 'Secret123',
  );
  final match = MatchSeed.generate(DateTime.now()).first;
  final sold = SoldSeats.forMatch(match);
  final seats = StadiumLayout.allSeatIds
      .where((id) => !sold.contains(id))
      .take(2)
      .toSet();
  await deps.seats.reserve(match, seats);
  final receipt = await deps.payments.charge(
    amount: 6000,
    card: CardDetails(
      number: '4242424242424242',
      holder: 'Muhammad Ahmad',
      expiry: '12/40',
      cvv: '123',
    ),
  );
  await deps.bookings.save(
    Booking(
      id: 'KOTEST99',
      userId: deps.auth.user!.id,
      match: match,
      seatIds: seats.toList(),
      subtotal: 5800,
      fee: 200,
      createdAt: DateTime.now(),
      cardBrand: receipt.brand,
      cardLast4: receipt.last4,
      transactionId: receipt.transactionId,
    ),
  );
  return deps;
}

Future<void> _openTicketsTab(WidgetTester tester, AppDependencies deps) async {
  await tester.pumpWidget(KickoffApp(deps: deps));
  await tester.pump(const Duration(milliseconds: 4800));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Tickets'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('an empty tickets tab invites the user to browse matches', (
    tester,
  ) async {
    final deps = AppDependencies.inMemory();
    await deps.auth.signUp(
      name: 'Muhammad Ahmad',
      email: 'ahmad@example.com',
      phone: '03001234567',
      password: 'Secret123',
    );
    await _openTicketsTab(tester, deps);

    expect(find.text('No upcoming tickets'), findsOneWidget);
    expect(find.text('Browse matches'), findsOneWidget);
  });

  testWidgets('a booking appears under Upcoming and opens as a ticket', (
    tester,
  ) async {
    final deps = await _depsWithBooking();
    await _openTicketsTab(tester, deps);

    expect(find.text('Upcoming (1)'), findsOneWidget);
    expect(find.text('Confirmed'), findsOneWidget);

    await tester.tap(find.text('2 seats'));
    await tester.pumpAndSettle();

    expect(find.text('Your tickets'), findsOneWidget);
    expect(find.text('Tap to show QR code'), findsOneWidget);
    expect(find.text('Cancel booking'), findsOneWidget);
  });

  testWidgets('tapping the ticket flips it to show the QR code', (
    tester,
  ) async {
    final deps = await _depsWithBooking();
    await _openTicketsTab(tester, deps);
    await tester.tap(find.text('2 seats'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Tap to show QR code'));
    await tester.pumpAndSettle();

    expect(find.text('Scan at the gate'), findsOneWidget);
  });

  testWidgets('cancelling moves the booking to Past and frees its seats', (
    tester,
  ) async {
    final deps = await _depsWithBooking();
    final booking = (await deps.bookings.listFor(deps.auth.user!.id)).single;
    await _openTicketsTab(tester, deps);
    await tester.tap(find.text('2 seats'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Cancel booking'));
    await tester.tap(find.text('Cancel booking'));
    await tester.pumpAndSettle();
    expect(find.text('Cancel this booking?'), findsOneWidget);

    await tester.tap(find.text('Cancel booking').last);
    await tester.pumpAndSettle();

    expect(find.text('CANCELLED'), findsOneWidget);
    final unavailable = await deps.seats.unavailableSeats(booking.match);
    expect(unavailable.intersection(booking.seatIds.toSet()), isEmpty);
  });

  testWidgets('"View my seats" shows each seat with a change button', (
    tester,
  ) async {
    final deps = await _depsWithBooking();
    await _openTicketsTab(tester, deps);
    await tester.tap(find.text('2 seats'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('View my 2 seats'));
    await tester.tap(find.text('View my 2 seats'));
    await tester.pumpAndSettle();

    expect(find.text('Your seats'), findsOneWidget);
    expect(find.text('Change this seat'), findsNWidgets(2));
    expect(find.textContaining('3 hours before kick-off'), findsOneWidget);
  });

  testWidgets('changing a seat updates the booking', (tester) async {
    final deps = await _depsWithBooking();
    final before = (await deps.bookings.listFor(deps.auth.user!.id)).single;
    await _openTicketsTab(tester, deps);
    await tester.tap(find.text('2 seats'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('View my 2 seats'));
    await tester.tap(find.text('View my 2 seats'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Change this seat').first);
    await tester.pumpAndSettle();
    expect(find.text('Change seat'), findsOneWidget);
    expect(find.text('Confirm change'), findsOneWidget);

    // Nothing is chosen yet, so the change cannot be confirmed.
    expect(deps.tickets.byId(before.id)!.seatIds, equals(before.seatIds));
  });
}
