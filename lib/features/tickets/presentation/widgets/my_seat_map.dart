import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../matches/presentation/widgets/tier_card.dart';
import '../../../seats/domain/stand.dart';
import '../../../seats/presentation/seat_grid_geometry.dart';

/// Read-only picture of one stand with the user's seats lit up and the seat
/// being looked at ringed. Nothing here can be tapped.
class MySeatMap extends StatelessWidget {
  const MySeatMap({
    super.key,
    required this.stand,
    required this.mineIds,
    required this.focusId,
  });

  final Stand stand;

  /// All seats the user holds (any stand; other stands are simply ignored).
  final Set<String> mineIds;

  /// The seat to point out.
  final String focusId;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final theme = Theme.of(context);
    final geometry = SeatGridGeometry(
      rows: stand.rows,
      seatsPerRow: stand.seatsPerRow,
    );
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: SizedBox(
        width: geometry.width,
        height: geometry.height,
        child: CustomPaint(
          painter: _MySeatPainter(
            stand: stand,
            geometry: geometry,
            mineIds: mineIds,
            focusId: focusId,
            other: palette.seatBooked.withValues(alpha: 0.55),
            mine: palette.seatSelected,
            edge: tierColor(stand.tier),
            label: palette.muted,
            mark: const Color(0xFF132207),
            textStyle:
                theme.textTheme.bodySmall ?? const TextStyle(fontSize: 12),
          ),
        ),
      ),
    );
  }
}

class _MySeatPainter extends CustomPainter {
  _MySeatPainter({
    required this.stand,
    required this.geometry,
    required this.mineIds,
    required this.focusId,
    required this.other,
    required this.mine,
    required this.edge,
    required this.label,
    required this.mark,
    required this.textStyle,
  });

  final Stand stand;
  final SeatGridGeometry geometry;
  final Set<String> mineIds;
  final String focusId;
  final Color other;
  final Color mine;
  final Color edge;
  final Color label;
  final Color mark;
  final TextStyle textStyle;

  @override
  void paint(Canvas canvas, Size size) {
    final fill = Paint();
    final tick = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = mark;
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..color = mine;
    final halo = Paint()..color = mine.withValues(alpha: 0.28);

    for (var r = 0; r < stand.rows; r++) {
      final tp = TextPainter(
        text: TextSpan(
          text: stand.rowLabel(r),
          style: textStyle.copyWith(color: label, fontWeight: FontWeight.w700),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(
        canvas,
        Offset(
          SeatGridGeometry.padding +
              (SeatGridGeometry.labelWidth - tp.width) / 2 -
              4,
          geometry.seatTop(r) + (SeatGridGeometry.seatSize - tp.height) / 2,
        ),
      );

      for (var c = 0; c < stand.seatsPerRow; c++) {
        final id = stand.seatId(r, c);
        final rect = Rect.fromLTWH(
          geometry.seatLeft(c),
          geometry.seatTop(r),
          SeatGridGeometry.seatSize,
          SeatGridGeometry.seatSize,
        );
        final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(8));
        if (id == focusId) {
          canvas.drawRRect(
            RRect.fromRectAndRadius(rect.inflate(5), const Radius.circular(12)),
            halo,
          );
        }
        if (mineIds.contains(id)) {
          canvas.drawRRect(rrect, fill..color = mine);
          final p = rect.center;
          final s = rect.width * 0.2;
          canvas.drawPath(
            Path()
              ..moveTo(p.dx - s, p.dy)
              ..lineTo(p.dx - s * 0.25, p.dy + s * 0.85)
              ..lineTo(p.dx + s, p.dy - s * 0.7),
            tick,
          );
          if (id == focusId) canvas.drawRRect(rrect.inflate(2), ring);
        } else {
          canvas.drawRRect(rrect, fill..color = other);
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _MySeatPainter old) {
    return old.stand != stand ||
        old.focusId != focusId ||
        old.mineIds != mineIds ||
        old.other != other ||
        old.mine != mine ||
        old.label != label;
  }
}
