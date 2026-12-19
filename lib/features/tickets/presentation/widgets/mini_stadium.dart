import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/widgets/pressable.dart';
import '../../../matches/presentation/widgets/tier_card.dart';
import '../../../seats/domain/stadium_layout.dart';
import '../../../seats/domain/stand.dart';
import '../../../seats/presentation/widgets/stadium_map.dart';

/// Small top-down stadium that shows where the user's seats are. Stands that
/// hold one of their seats light up with the number of seats; tapping one
/// points the seat view at it.
class MiniStadium extends StatelessWidget {
  const MiniStadium({
    super.key,
    required this.seatsByStand,
    required this.focusStandId,
    required this.onTapStand,
  });

  /// How many seats the user holds in each stand (stands with none are absent).
  final Map<String, int> seatsByStand;
  final String focusStandId;
  final ValueChanged<Stand> onTapStand;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final h = w * StadiumMap.aspect;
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
                _tile(context, stand, w, h),
            ],
          ),
        );
      },
    );
  }

  Widget _tile(BuildContext context, Stand stand, double w, double h) {
    final slot = StadiumMap.slotOf(stand.id);
    if (slot == null) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final palette = context.palette;
    final count = seatsByStand[stand.id] ?? 0;
    final mine = count > 0;
    final focused = stand.id == focusStandId;
    final color = tierColor(stand.tier);

    Widget content = FittedBox(
      fit: BoxFit.scaleDown,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            slot.label,
            style: theme.textTheme.labelLarge?.copyWith(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: mine ? null : palette.muted,
            ),
          ),
          if (mine)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(
                  Icons.event_seat_rounded,
                  size: 13,
                  color: palette.seatSelected,
                ),
                const SizedBox(width: 3),
                Text(
                  count == 1 ? 'Your seat' : '$count of your seats',
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    color: palette.seatSelected,
                  ),
                ),
              ],
            ),
        ],
      ),
    );
    if (slot.quarterTurns != 0) {
      content = RotatedBox(quarterTurns: slot.quarterTurns, child: content);
    }

    final box = AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: (mine ? color : palette.seatBooked).withValues(
          alpha: mine ? 0.28 : 0.35,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: focused
              ? palette.seatSelected
              : (mine ? color : palette.outline).withValues(alpha: 0.8),
          width: focused ? 2.6 : 1.2,
        ),
      ),
      child: Center(child: content),
    );

    return Positioned.fromRect(
      rect: Rect.fromLTWH(
        w * slot.left,
        h * slot.top,
        w * slot.width,
        h * slot.height,
      ),
      child: Semantics(
        button: mine,
        label: mine
            ? '${stand.name}, you hold $count '
                  '${count == 1 ? 'seat' : 'seats'}${focused ? ', shown below' : ''}'
            : stand.name,
        child: ExcludeSemantics(
          child: mine
              ? Pressable(
                  onTap: () => onTapStand(stand),
                  radius: 16,
                  child: box,
                )
              : box,
        ),
      ),
    );
  }
}
