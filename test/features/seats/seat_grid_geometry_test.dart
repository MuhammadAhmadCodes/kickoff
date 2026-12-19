import 'package:flutter_test/flutter_test.dart';
import 'package:kickoff/features/seats/domain/stadium_layout.dart';
import 'package:kickoff/features/seats/presentation/seat_grid_geometry.dart';

void main() {
  const g = SeatGridGeometry(rows: 4, seatsPerRow: 10);

  group('SeatGridGeometry', () {
    test('size grows with rows and seats', () {
      expect(g.width, equals(12 + 30 + 10 * 32 + 12));
      expect(g.height, equals(24 + 4 * 32));
      const bigger = SeatGridGeometry(rows: 8, seatsPerRow: 14);
      expect(bigger.width, greaterThan(g.width));
      expect(bigger.height, greaterThan(g.height));
    });

    test('the centre of every drawn seat hits that seat', () {
      for (var r = 0; r < g.rows; r++) {
        for (var c = 0; c < g.seatsPerRow; c++) {
          final x = g.seatLeft(c) + SeatGridGeometry.seatSize / 2;
          final y = g.seatTop(r) + SeatGridGeometry.seatSize / 2;
          final hit = g.hit(x, y);
          expect(hit, isNotNull, reason: 'row $r seat $c');
          expect(hit!.row, equals(r));
          expect(hit.seat, equals(c));
        }
      }
    });

    test('the gap between two seats still belongs to one of them', () {
      final x = g.seatLeft(3) + SeatGridGeometry.seatSize + 1; // inside the gap
      final y = g.seatTop(1) + 5;
      final hit = g.hit(x, y);
      expect(hit, isNotNull);
      expect(hit!.seat, anyOf(equals(3), equals(4)));
    });

    test('touches on the row labels or outside the grid hit nothing', () {
      expect(g.hit(5, 40), isNull); // left padding
      expect(g.hit(30, 40), isNull); // row label column
      expect(g.hit(100, 5), isNull); // top padding
      expect(g.hit(-10, -10), isNull);
      expect(g.hit(g.width + 50, 40), isNull); // right of the grid
      expect(g.hit(100, g.height + 50), isNull); // below the grid
    });

    test('the very first and last seats are reachable', () {
      final first = g.hit(g.seatLeft(0) + 1, g.seatTop(0) + 1);
      expect(first!.row, equals(0));
      expect(first.seat, equals(0));
      final last = g.hit(
        g.seatLeft(9) + SeatGridGeometry.seatSize - 1,
        g.seatTop(3) + SeatGridGeometry.seatSize - 1,
      );
      expect(last!.row, equals(3));
      expect(last.seat, equals(9));
    });

    test('every real stand fits a phone at reduced zoom', () {
      for (final s in StadiumLayout.stands) {
        final geo = SeatGridGeometry(rows: s.rows, seatsPerRow: s.seatsPerRow);
        final scaleToFit = (360 - 24) / geo.width;
        // Seats stay at least 17 logical pixels wide when the stand is fitted.
        expect(
          SeatGridGeometry.seatSize * scaleToFit,
          greaterThan(17),
          reason: s.id,
        );
      }
    });
  });
}
