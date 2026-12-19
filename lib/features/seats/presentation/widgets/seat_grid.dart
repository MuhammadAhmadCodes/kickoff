import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../matches/presentation/widgets/tier_card.dart';
import '../../domain/stand.dart';
import '../seat_grid_geometry.dart';
import '../seat_selection_controller.dart';

/// Zoomable grid with every seat of one stand. Tap a seat to select it.
/// All seats are drawn by one painter (no widget per seat), so even a full
/// stand scrolls and zooms smoothly.
class SeatGrid extends StatefulWidget {
  const SeatGrid({
    super.key,
    required this.stand,
    required this.controller,
    required this.onLimitReached,
  });

  final Stand stand;
  final SeatSelectionController controller;
  final VoidCallback onLimitReached;

  @override
  State<SeatGrid> createState() => _SeatGridState();
}

class _SeatGridState extends State<SeatGrid>
    with SingleTickerProviderStateMixin {
  final TransformationController _transform = TransformationController();
  late final AnimationController _pop = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 260),
  );
  late final SeatGridGeometry _geometry = SeatGridGeometry(
    rows: widget.stand.rows,
    seatsPerRow: widget.stand.seatsPerRow,
  );

  String? _popSeat;
  bool _fitted = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_fitted) return;
    _fitted = true;
    // Start zoomed out so the whole row is visible (never zoom in on start).
    final available = MediaQuery.sizeOf(context).width - 24;
    final scale = math.min(1.0, available / _geometry.width);
    _transform.value = Matrix4.diagonal3Values(scale, scale, 1);
  }

  @override
  void dispose() {
    _transform.dispose();
    _pop.dispose();
    super.dispose();
  }

  void _onTap(TapUpDetails details) {
    final hit = _geometry.hit(
      details.localPosition.dx,
      details.localPosition.dy,
    );
    if (hit == null) return;
    final id = widget.stand.seatId(hit.row, hit.seat);
    switch (widget.controller.toggle(id)) {
      case ToggleResult.selected:
        unawaited(HapticFeedback.selectionClick());
        _popSeat = id;
        unawaited(_pop.forward(from: 0));
      case ToggleResult.deselected:
        unawaited(HapticFeedback.selectionClick());
      case ToggleResult.limitReached:
        unawaited(HapticFeedback.mediumImpact());
        widget.onLimitReached();
      case ToggleResult.unavailable:
        unawaited(HapticFeedback.lightImpact());
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final theme = Theme.of(context);
    final painter = _SeatGridPainter(
      stand: widget.stand,
      controller: widget.controller,
      geometry: _geometry,
      pop: _pop,
      popSeat: () => _popSeat,
      available: palette.seatAvailable,
      booked: palette.seatBooked,
      selected: palette.seatSelected,
      edge: tierColor(widget.stand.tier),
      label: palette.muted,
      selectedMark: const Color(0xFF132207),
      textStyle: theme.textTheme.bodySmall ?? const TextStyle(fontSize: 12),
    );
    return Semantics(
      label:
          '${widget.stand.name} seat map. Pinch to zoom, tap a seat to select it.',
      child: InteractiveViewer(
        transformationController: _transform,
        constrained: false,
        minScale: 0.5,
        maxScale: 3,
        boundaryMargin: const EdgeInsets.all(48),
        child: GestureDetector(
          onTapUp: _onTap,
          child: CustomPaint(
            size: Size(_geometry.width, _geometry.height),
            painter: painter,
          ),
        ),
      ),
    );
  }
}

class _SeatGridPainter extends CustomPainter {
  _SeatGridPainter({
    required this.stand,
    required this.controller,
    required this.geometry,
    required this.pop,
    required this.popSeat,
    required this.available,
    required this.booked,
    required this.selected,
    required this.edge,
    required this.label,
    required this.selectedMark,
    required this.textStyle,
  }) : super(repaint: Listenable.merge(<Listenable>[controller, pop]));

  final Stand stand;
  final SeatSelectionController controller;
  final SeatGridGeometry geometry;
  final Animation<double> pop;
  final String? Function() popSeat;
  final Color available;
  final Color booked;
  final Color selected;
  final Color edge;
  final Color label;
  final Color selectedMark;
  final TextStyle textStyle;

  @override
  void paint(Canvas canvas, Size size) {
    final fill = Paint();
    final border = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..color = edge.withValues(alpha: 0.65);
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..color = selected;
    final mark = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = selectedMark;

    final popId = pop.isAnimating ? popSeat() : null;
    final popScale = 1 + 0.28 * math.sin(math.pi * pop.value);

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
        final status = controller.statusOf(id);
        var rect = Rect.fromLTWH(
          geometry.seatLeft(c),
          geometry.seatTop(r),
          SeatGridGeometry.seatSize,
          SeatGridGeometry.seatSize,
        );
        if (id == popId && status == SeatStatus.selected) {
          rect = Rect.fromCenter(
            center: rect.center,
            width: rect.width * popScale,
            height: rect.height * popScale,
          );
        }
        final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(8));
        switch (status) {
          case SeatStatus.available:
            canvas.drawRRect(rrect, fill..color = available);
            canvas.drawRRect(rrect, border);
          case SeatStatus.booked:
            canvas.drawRRect(rrect, fill..color = booked);
          case SeatStatus.mine:
            canvas.drawRRect(rrect, fill..color = booked);
            canvas.drawRRect(rrect, ring);
            canvas.drawCircle(
              rect.center,
              rect.width * 0.14,
              fill..color = selected,
            );
          case SeatStatus.selected:
            canvas.drawRRect(rrect, fill..color = selected);
            final p = rect.center;
            final s = rect.width * 0.2;
            canvas.drawPath(
              Path()
                ..moveTo(p.dx - s, p.dy)
                ..lineTo(p.dx - s * 0.25, p.dy + s * 0.85)
                ..lineTo(p.dx + s, p.dy - s * 0.7),
              mark,
            );
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _SeatGridPainter old) {
    return old.stand != stand ||
        old.controller != controller ||
        old.available != available ||
        old.booked != booked ||
        old.selected != selected ||
        old.edge != edge ||
        old.label != label;
  }
}
