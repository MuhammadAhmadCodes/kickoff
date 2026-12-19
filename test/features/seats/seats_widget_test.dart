import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kickoff/app/app_dependencies.dart';
import 'package:kickoff/app/app_scope.dart';
import 'package:kickoff/core/theme/app_theme.dart';
import 'package:kickoff/features/matches/data/match_repository.dart';
import 'package:kickoff/features/seats/domain/sold_seats.dart';
import 'package:kickoff/features/seats/domain/stadium_layout.dart';
import 'package:kickoff/features/seats/presentation/seat_grid_geometry.dart';
import 'package:kickoff/features/seats/presentation/seat_selection_page.dart';

/// Widget tests for seat selection. They need the Flutter engine, so run them
/// on your machine with `flutter test`.
Future<AppDependencies> _pumpPage(WidgetTester tester) async {
  final deps = AppDependencies.inMemory();
  final match = MatchSeed.generate(DateTime.now()).first;
  await tester.pumpWidget(
    AppScope(
      deps: deps,
      child: MaterialApp(
        theme: AppTheme.light,
        home: SeatSelectionPage(match: match),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return deps;
}

void main() {
  testWidgets('shows the map with every stand and a disabled Continue', (
    tester,
  ) async {
    await _pumpPage(tester);

    expect(find.text('Choose a stand'), findsOneWidget);
    expect(find.text('North End'), findsOneWidget);
    expect(find.text('VIP'), findsWidgets);
    expect(find.text('No seats selected'), findsOneWidget);
  });

  testWidgets('tapping a free seat selects it and updates the total', (
    tester,
  ) async {
    await _pumpPage(tester);

    await tester.tap(find.text('North End'));
    await tester.pumpAndSettle();

    // Tap the first free seat of the stand. The test screen is wider than the
    // grid, so the grid is drawn at 100% and no scaling is needed.
    final match = MatchSeed.generate(DateTime.now()).first;
    final sold = SoldSeats.forMatch(match);
    const stand = StadiumLayout.north;
    final freeSeat = <({int row, int seat})>[
      for (var r = 0; r < stand.rows; r++)
        for (var c = 0; c < stand.seatsPerRow; c++)
          if (!sold.contains(stand.seatId(r, c))) (row: r, seat: c),
    ].first;

    const geo = SeatGridGeometry(rows: 6, seatsPerRow: 14);
    final topLeft = tester.getTopLeft(find.byType(CustomPaint).last);
    await tester.tapAt(
      topLeft +
          Offset(
            geo.seatLeft(freeSeat.seat) + SeatGridGeometry.seatSize / 2,
            geo.seatTop(freeSeat.row) + SeatGridGeometry.seatSize / 2,
          ),
    );
    await tester.pumpAndSettle();

    expect(find.text('1 seat'), findsOneWidget);
  });
}
