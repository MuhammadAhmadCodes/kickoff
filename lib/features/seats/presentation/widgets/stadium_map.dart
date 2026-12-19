import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/pressable.dart';
import '../../../matches/presentation/widgets/tier_card.dart';
import '../../domain/stadium_layout.dart';
import '../../domain/stand.dart';
import '../seat_selection_controller.dart';

/// Top-down view of the stadium. Each stand is a tappable block tinted with
/// its ticket category, showing how many seats are still free.
class StadiumMap extends StatelessWidget {
  const StadiumMap({
    super.key,
    required this.controller,
    required this.onOpenStand,
  });

  final SeatSelectionController controller;
  final ValueChanged<Stand> onOpenStand;

  static const double aspect = 1.2; // height / width

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final h = w * aspect;
        return SizedBox(
          width: w,
          height: h,
          child: Stack(
            children: <Widget>[
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: palette.surfaceAlt,
                    borderRadius: BorderRadius.circular(36),
                  ),
                ),
              ),
              Positioned.fromRect(
                rect: Rect.fromLTWH(w * 0.22, h * 0.20, w * 0.56, h * 0.60),
                child: const RepaintBoundary(
                  child: CustomPaint(painter: PitchPainter()),
                ),
              ),
              for (final stand in StadiumLayout.stands)
                _positioned(stand, w, h),
            ],
          ),
        );
      },
    );
  }

  Widget _positioned(Stand stand, double w, double h) {
    final slot = _slots[stand.id]!;
    return Positioned.fromRect(
      rect: Rect.fromLTWH(
        w * slot.left,
        h * slot.top,
        w * slot.width,
        h * slot.height,
      ),
      child: _StandTile(
        stand: stand,
        label: slot.label,
        quarterTurns: slot.quarterTurns,
        controller: controller,
        onTap: () => onOpenStand(stand),
      ),
    );
  }

  /// Where a stand sits on the map, as fractions of its width and height:
  /// (left, top, width, height), its short name and how many quarter turns
  /// its text is rotated. `null` for an unknown stand.
  static ({
    double left,
    double top,
    double width,
    double height,
    String label,
    int quarterTurns,
  })?
  slotOf(String standId) {
    final s = _slots[standId];
    if (s == null) return null;
    return (
      left: s.left,
      top: s.top,
      width: s.width,
      height: s.height,
      label: s.label,
      quarterTurns: s.quarterTurns,
    );
  }

  static const Map<String, _Slot> _slots = <String, _Slot>{
    'north': _Slot('North End', 0.22, 0.04, 0.56, 0.14, 0),
    'south': _Slot('South End', 0.22, 0.82, 0.56, 0.14, 0),
    'west': _Slot('West Premium', 0.02, 0.20, 0.18, 0.60, 3),
    'east-n': _Slot('Standard N', 0.80, 0.20, 0.18, 0.20, 1),
    'east-vip': _Slot('VIP', 0.80, 0.42, 0.18, 0.16, 1),
    'east-s': _Slot('Standard S', 0.80, 0.60, 0.18, 0.20, 1),
  };
}

class _Slot {
  const _Slot(
    this.label,
    this.left,
    this.top,
    this.width,
    this.height,
    this.quarterTurns,
  );

  final String label;
  final double left;
  final double top;
  final double width;
  final double height;
  final int quarterTurns;
}

class _StandTile extends StatelessWidget {
  const _StandTile({
    required this.stand,
    required this.label,
    required this.quarterTurns,
    required this.controller,
    required this.onTap,
  });

  final Stand stand;
  final String label;
  final int quarterTurns;
  final SeatSelectionController controller;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
    final color = tierColor(stand.tier);

    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final locked = controller.isStandLocked(stand.id);
        final free = controller.availableIn(stand.id);
        final picked = controller.selectedIn(stand.id);
        final own = controller.ownSeatIds
            .where((id) => id.startsWith('${stand.id}:'))
            .length;
        final soldOut = locked || free == 0;
        final subtitle = locked
            ? 'Other category'
            : soldOut
            ? 'Sold out'
            : '$free free';
        final tint = soldOut ? palette.seatBooked : color;

        Widget content = FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                label,
                style: theme.textTheme.labelLarge?.copyWith(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                subtitle,
                style: theme.textTheme.bodySmall?.copyWith(fontSize: 11),
              ),
              if (!locked)
                Text(
                  Fmt.money(controller.match.priceFor(stand.tier)),
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontSize: 10.5,
                    color: soldOut ? palette.muted : color,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              if (own > 0)
                Text(
                  own == 1 ? 'Your seat' : 'Your seats',
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontSize: 10.5,
                    color: palette.seatSelected,
                    fontWeight: FontWeight.w800,
                  ),
                ),
            ],
          ),
        );
        if (quarterTurns != 0) {
          content = RotatedBox(quarterTurns: quarterTurns, child: content);
        }

        return Semantics(
          button: true,
          label:
              '${stand.name}, ${stand.tier.label}, $subtitle, '
              '${Fmt.money(controller.match.priceFor(stand.tier))} per seat'
              '${own > 0 ? ', you hold $own' : ''}'
              '${picked > 0 ? ', $picked selected' : ''}',
          child: ExcludeSemantics(
            child: Pressable(
              onTap: onTap,
              child: Stack(
                clipBehavior: Clip.none,
                children: <Widget>[
                  Positioned.fill(
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      curve: Curves.easeOut,
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: tint.withValues(alpha: soldOut ? 0.5 : 0.20),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: picked > 0 || own > 0
                              ? palette.seatSelected
                              : tint.withValues(alpha: 0.7),
                          width: picked > 0 ? 2.5 : (own > 0 ? 1.8 : 1.2),
                        ),
                      ),
                      child: Center(child: content),
                    ),
                  ),
                  Positioned(
                    top: -6,
                    right: -6,
                    child: AnimatedScale(
                      scale: picked > 0 ? 1 : 0,
                      duration: const Duration(milliseconds: 220),
                      curve: Curves.easeOutBack,
                      child: Container(
                        constraints: const BoxConstraints(
                          minWidth: 22,
                          minHeight: 22,
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: palette.seatSelected,
                          shape: picked > 9
                              ? BoxShape.rectangle
                              : BoxShape.circle,
                          borderRadius: picked > 9
                              ? BorderRadius.circular(11)
                              : null,
                        ),
                        child: Text(
                          '$picked',
                          style: const TextStyle(
                            color: Color(0xFF132207),
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// The football pitch, drawn top-down. Shared by the stadium maps.
class PitchPainter extends CustomPainter {
  const PitchPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(14));
    canvas.save();
    canvas.clipRRect(rrect);

    const stripes = 8;
    final stripeH = size.height / stripes;
    final dark = Paint()..color = const Color(0xFF2B8250);
    final light = Paint()..color = const Color(0xFF328C58);
    for (var i = 0; i < stripes; i++) {
      canvas.drawRect(
        Rect.fromLTWH(0, i * stripeH, size.width, stripeH + 0.5),
        i.isEven ? dark : light,
      );
    }

    final line = Paint()
      ..color = Colors.white.withValues(alpha: 0.75)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;
    final field = rect.deflate(8);
    canvas.drawRect(field, line);
    canvas.drawLine(
      Offset(field.left, size.height / 2),
      Offset(field.right, size.height / 2),
      line,
    );
    canvas.drawCircle(rect.center, size.width * 0.15, line);
    canvas.drawCircle(rect.center, 2.2, Paint()..color = line.color);

    final boxW = field.width * 0.56;
    final boxH = field.height * 0.15;
    final goalW = field.width * 0.26;
    final goalH = field.height * 0.06;
    for (final top in <bool>[true, false]) {
      final y = top ? field.top : field.bottom;
      final dir = top ? 1.0 : -1.0;
      canvas.drawRect(
        Rect.fromPoints(
          Offset(rect.center.dx - boxW / 2, y),
          Offset(rect.center.dx + boxW / 2, y + dir * boxH),
        ),
        line,
      );
      canvas.drawRect(
        Rect.fromPoints(
          Offset(rect.center.dx - goalW / 2, y),
          Offset(rect.center.dx + goalW / 2, y + dir * goalH),
        ),
        line,
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
