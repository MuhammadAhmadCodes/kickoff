import 'package:flutter/material.dart';

import '../../../core/theme/app_palette.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_snack.dart';
import '../../../core/widgets/gradient_background.dart';
import '../../matches/presentation/widgets/tier_card.dart';
import '../domain/stand.dart';
import 'seat_selection_controller.dart';
import 'widgets/seat_grid.dart';
import 'widgets/selection_bar.dart';

/// Seat-by-seat view of one stand. Shares the selection with the map page.
class StandSeatsPage extends StatelessWidget {
  const StandSeatsPage({
    super.key,
    required this.stand,
    required this.controller,
  });

  final Stand stand;
  final SeatSelectionController controller;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
    final price = controller.match.priceFor(stand.tier);
    return GradientBackground(
      showOrbs: false,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          bottom: false,
          child: Column(
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 8, 20, 0),
                child: Row(
                  children: <Widget>[
                    IconButton(
                      tooltip: 'Back',
                      icon: const Icon(Icons.arrow_back_rounded),
                      onPressed: () => Navigator.of(context).maybePop(),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(stand.name, style: theme.textTheme.titleLarge),
                          ListenableBuilder(
                            listenable: controller,
                            builder: (context, _) => Text(
                              '${stand.tier.label} · ${Fmt.money(price)} per seat · '
                              '${controller.availableIn(stand.id)} free',
                              style: theme.textTheme.bodySmall,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(tierIcon(stand.tier), color: tierColor(stand.tier)),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              _PitchBar(color: palette.surfaceAlt),
              const SizedBox(height: 6),
              Text(
                'Row A is closest to the pitch',
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: 8),
              _Legend(showMine: controller.ownSeatIds.isNotEmpty),
              const SizedBox(height: 8),
              Expanded(
                child: Container(
                  margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surface,
                    borderRadius: BorderRadius.circular(26),
                    border: Border.all(color: palette.outline),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Stack(
                    children: <Widget>[
                      Positioned.fill(
                        child: SeatGrid(
                          stand: stand,
                          controller: controller,
                          onLimitReached: () => showAppSnack(
                            context,
                            'You can select up to ${controller.maxSeats} seats per booking.',
                            error: true,
                            icon: Icons.info_outline_rounded,
                          ),
                        ),
                      ),
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 10,
                        child: IgnorePointer(
                          child: Center(
                            child: Text(
                              'Pinch to zoom · tap a seat to select',
                              style: theme.textTheme.bodySmall,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        bottomNavigationBar: SelectionBar(
          controller: controller,
          label: 'Done',
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
    );
  }
}

class _PitchBar extends StatelessWidget {
  const _PitchBar({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 220,
      padding: const EdgeInsets.symmetric(vertical: 6),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color,
        borderRadius: const BorderRadius.vertical(
          bottom: Radius.circular(40),
          top: Radius.circular(8),
        ),
      ),
      child: Text(
        'PITCH',
        style: Theme.of(context).textTheme.labelLarge?.copyWith(
          letterSpacing: 3,
          color: context.palette.muted,
        ),
      ),
    );
  }
}

/// Seat state legend, shared by the map page and the seat grid page.
class _Legend extends StatelessWidget {
  const _Legend({this.showMine = false});

  /// Adds the "Your seat" entry (only when changing a seat).
  final bool showMine;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: <Widget>[
        _Dot(color: palette.seatAvailable, label: 'Available'),
        const SizedBox(width: 18),
        _Dot(color: palette.seatSelected, label: 'Selected'),
        const SizedBox(width: 18),
        _Dot(color: palette.seatBooked, label: 'Taken'),
        if (showMine) ...<Widget>[
          const SizedBox(width: 18),
          _Dot(
            color: palette.seatBooked,
            label: 'Yours',
            ring: palette.seatSelected,
          ),
        ],
      ],
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot({required this.color, required this.label, this.ring});

  final Color color;
  final String label;
  final Color? ring;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(
          width: 14,
          height: 14,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(5),
            border: ring == null ? null : Border.all(color: ring!, width: 2),
          ),
        ),
        const SizedBox(width: 6),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}
