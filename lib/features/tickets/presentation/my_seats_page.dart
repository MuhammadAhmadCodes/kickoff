import 'dart:async';

import 'package:flutter/material.dart';

import '../../../app/app_scope.dart';
import '../../../core/routing/smooth_route.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_snack.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/fade_slide_in.dart';
import '../../../core/widgets/gradient_background.dart';
import '../../../core/widgets/hover_lift.dart';
import '../../../core/widgets/pressable.dart';
import '../../booking/domain/booking.dart';
import '../../matches/presentation/widgets/tier_card.dart';
import '../../seats/domain/stadium_layout.dart';
import '../../seats/domain/stand.dart';
import '../domain/seat_change_policy.dart';
import 'change_seat_page.dart';
import 'tickets_controller.dart';
import 'widgets/mini_stadium.dart';
import 'widgets/my_seat_map.dart';

/// Shows exactly which seats the user confirmed: where they are in the
/// stadium, the stand, row and seat number, with a button to change a seat
/// while the 3-hour window is still open.
class MySeatsPage extends StatefulWidget {
  const MySeatsPage({super.key, required this.bookingId});

  final String bookingId;

  @override
  State<MySeatsPage> createState() => _MySeatsPageState();
}

class _MySeatsPageState extends State<MySeatsPage> {
  int _focus = 0;
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    // Keeps the "time left to change" text fresh while the page is open.
    _tick = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  Future<void> _change(Booking booking, String seatId) async {
    final changed = await Navigator.of(context).push<bool>(
      SmoothRoute<bool>(
        builder: (_) =>
            ChangeSeatPage(bookingId: booking.id, oldSeatId: seatId),
      ),
    );
    if (!mounted) return;
    if (changed == true) {
      showAppSnack(
        context,
        'Seat changed. Your ticket now shows the new seat.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final tickets = AppScope.of(context).tickets;
    final theme = Theme.of(context);
    return GradientBackground(
      showOrbs: false,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          bottom: false,
          child: ListenableBuilder(
            listenable: tickets,
            builder: (context, _) {
              final booking = tickets.byId(widget.bookingId);
              return Column(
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
                        Text('Your seats', style: theme.textTheme.titleLarge),
                      ],
                    ),
                  ),
                  Expanded(
                    child: booking == null
                        ? const EmptyState(
                            icon: Icons.event_seat_outlined,
                            title: 'Booking not found',
                            message: 'This booking is no longer available.',
                          )
                        : _body(context, tickets, booking),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _body(
    BuildContext context,
    TicketsController tickets,
    Booking booking,
  ) {
    final theme = Theme.of(context);
    final palette = context.palette;
    final now = tickets.now;
    final seats = <SeatRef>[];
    for (final id in booking.seatIds) {
      final ref = StadiumLayout.parse(id);
      if (ref != null) seats.add(ref);
    }
    if (seats.isEmpty) {
      return const EmptyState(
        icon: Icons.event_seat_outlined,
        title: 'No seats',
        message: 'This booking has no readable seats.',
      );
    }
    final focus = _focus.clamp(0, seats.length - 1);
    final focused = seats[focus];
    final mineIds = booking.seatIds.toSet();
    final byStand = <String, int>{};
    for (final s in seats) {
      byStand.update(s.stand.id, (n) => n + 1, ifAbsent: () => 1);
    }
    final blocked = SeatChangePolicy.blockedReason(booking, now);
    final canChange = blocked == null;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
      children: <Widget>[
        FadeSlideIn(
          child: HoverLift(
            radius: 24,
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: theme.colorScheme.surface,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: palette.outline),
              ),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          booking.match.title,
                          style: theme.textTheme.titleMedium,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          Fmt.dateTime(booking.match.kickoff),
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    seats.length == 1 ? '1 seat' : '${seats.length} seats',
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: theme.colorScheme.primary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        _WindowNote(booking: booking, now: now, blocked: blocked),
        const SizedBox(height: 16),
        Text('Where you sit', style: theme.textTheme.titleMedium),
        const SizedBox(height: 4),
        Text(
          'Lit stands hold your seats. Tap one to see it up close.',
          style: theme.textTheme.bodySmall,
        ),
        const SizedBox(height: 12),
        FadeSlideIn(
          delay: const Duration(milliseconds: 100),
          child: MiniStadium(
            seatsByStand: byStand,
            focusStandId: focused.stand.id,
            onTapStand: (Stand stand) {
              final i = seats.indexWhere((s) => s.stand.id == stand.id);
              if (i >= 0) setState(() => _focus = i);
            },
          ),
        ),
        const SizedBox(height: 20),
        Text('Seat by seat', style: theme.textTheme.titleMedium),
        const SizedBox(height: 10),
        for (var i = 0; i < seats.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _SeatCard(
              seat: seats[i],
              price: booking.match.priceFor(seats[i].stand.tier),
              selected: i == focus,
              canChange: canChange,
              onTap: () => setState(() => _focus = i),
              onChange: () => unawaited(_change(booking, seats[i].id)),
            ),
          ),
        const SizedBox(height: 12),
        Text(focused.stand.name, style: theme.textTheme.titleMedium),
        const SizedBox(height: 4),
        Text(
          'Row A is closest to the pitch. Your seat: ${focused.label}.',
          style: theme.textTheme.bodySmall,
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: palette.outline),
          ),
          child: Column(
            children: <Widget>[
              const _PitchEdge(),
              const SizedBox(height: 8),
              MySeatMap(
                stand: focused.stand,
                mineIds: mineIds,
                focusId: focused.id,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _WindowNote extends StatelessWidget {
  const _WindowNote({
    required this.booking,
    required this.now,
    required this.blocked,
  });

  final Booking booking;
  final DateTime now;
  final String? blocked;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final theme = Theme.of(context);
    final open = blocked == null;
    final color = open ? theme.colorScheme.primary : palette.muted;
    final text = open
        ? 'You can change a seat until ${Fmt.dateTime(SeatChangePolicy.deadline(booking))} '
              '(3 hours before kick-off). '
              '${SeatChangePolicy.countdown(SeatChangePolicy.timeLeft(booking, now))} left.'
        : 'Seats are locked. $blocked';
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(
            open ? Icons.swap_horiz_rounded : Icons.lock_outline_rounded,
            size: 20,
            color: color,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: theme.textTheme.bodyMedium?.copyWith(color: color),
            ),
          ),
        ],
      ),
    );
  }
}

class _SeatCard extends StatelessWidget {
  const _SeatCard({
    required this.seat,
    required this.price,
    required this.selected,
    required this.canChange,
    required this.onTap,
    required this.onChange,
  });

  final SeatRef seat;
  final int price;
  final bool selected;
  final bool canChange;
  final VoidCallback onTap;
  final VoidCallback onChange;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
    final tier = seat.stand.tier;
    return Pressable(
      onTap: onTap,
      radius: 22,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: selected ? theme.colorScheme.primary : palette.outline,
            width: selected ? 2 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: tierColor(tier).withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(tierIcon(tier), color: tierColor(tier)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(seat.stand.name, style: theme.textTheme.titleMedium),
                      Text(
                        'Row ${seat.stand.rowLabel(seat.row)} · Seat ${seat.seat + 1}',
                        style: theme.textTheme.bodyMedium,
                      ),
                      Text(
                        '${tier.label} · ${Fmt.money(price)}',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: canChange ? onChange : null,
                icon: Icon(
                  canChange
                      ? Icons.swap_horiz_rounded
                      : Icons.lock_outline_rounded,
                  size: 18,
                ),
                label: Text(canChange ? 'Change this seat' : 'Locked'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PitchEdge extends StatelessWidget {
  const _PitchEdge();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 200,
      padding: const EdgeInsets.symmetric(vertical: 5),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: context.palette.surfaceAlt,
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
