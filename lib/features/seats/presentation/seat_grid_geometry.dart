/// Sizes and hit-testing for the seat grid of one stand. Plain numbers only,
/// so it can be unit-tested without a screen.
class SeatGridGeometry {
  const SeatGridGeometry({required this.rows, required this.seatsPerRow});

  final int rows;
  final int seatsPerRow;

  static const double seatSize = 26;
  static const double gap = 6;
  static const double pitch = seatSize + gap;
  static const double labelWidth = 30;
  static const double padding = 12;

  double get width => padding + labelWidth + seatsPerRow * pitch + padding;
  double get height => padding * 2 + rows * pitch;

  /// Left edge of the seat drawn in column [seat].
  double seatLeft(int seat) => padding + labelWidth + seat * pitch + gap / 2;

  /// Top edge of the seat drawn in row [row].
  double seatTop(int row) => padding + row * pitch + gap / 2;

  /// Which seat a touch at ([x], [y]) hits, or `null` if it is outside the
  /// seats. The whole cell counts (seat plus half the gap), so fingers can
  /// not fall between two seats.
  ({int row, int seat})? hit(double x, double y) {
    final gridX = x - padding - labelWidth;
    final gridY = y - padding;
    if (gridX < 0 || gridY < 0) return null;
    final seat = (gridX / pitch).floor();
    final row = (gridY / pitch).floor();
    if (seat >= seatsPerRow || row >= rows) return null;
    return (row: row, seat: seat);
  }
}
