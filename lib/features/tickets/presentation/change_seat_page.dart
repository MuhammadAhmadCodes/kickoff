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
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/skeleton.dart';
import '../../booking/domain/booking.dart';
import '../../matches/presentation/matches_controller.dart' show LoadState;
import '../../seats/domain/stadium_layout.dart';
import '../../seats/domain/stand.dart';
import '../../seats/presentation/seat_change_controller.dart';
import '../../seats/presentation/stand_seats_page.dart';
import '../../seats/presentation/widgets/stadium_map.dart';
import '../domain/seat_change_policy.dart';
import 'tickets_controller.dart';

/// Pick a new seat to replace one of your booked seats. Only free seats of the
/// same ticket category can be chosen, and only until 3 hours before kick-off.
class ChangeSeatPage extends StatefulWidget {
  const ChangeSeatPage({
    super.key,
    required this.bookingId,
    required this.oldSeatId,
  });

  final String bookingId;
  final String oldSeatId;

  @override
  State<ChangeSeatPage> createState() => _ChangeSeatPageState();
}

class _ChangeSeatPageState extends State<ChangeSeatPage> {
  SeatChangeController? _controller;
  Timer? _tick;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_controller != null) return;
    final app = AppScope.of(context);
    final booking = app.tickets.byId(widget.bookingId);
    if (booking == null || !booking.seatIds.contains(widget.oldSeatId)) return;
    final c = SeatChangeController(
      booking.match,
      app.seats,
      oldSeatId: widget.oldSeatId,
      ownSeatIds: booking.seatIds.toSet(),
    );
    _controller = c;
    c.onSeatsLost = (ids) {
      if (!mounted) return;
      showAppSnack(
        context,
        'Another fan just booked the seat you picked. Please choose another.',
        error: true,
      );
    };
    unawaited(c.load());
    c.startLive();
  }

  @override
  void dispose() {
    _tick?.cancel();
    _controller?.dispose();
    super.dispose();
  }

  void _openStand(Stand stand) {
    final c = _controller!;
    if (c.isStandLocked(stand.id)) {
      showAppSnack(
        context,
        'You can only move within your ${c.tier?.label ?? 'ticket'} category.',
        error: true,
        icon: Icons.info_outline_rounded,
      );
      return;
    }
    unawaited(
      Navigator.of(context).push<void>(
        SmoothRoute<void>(
          builder: (_) => StandSeatsPage(stand: stand, controller: c),
        ),
      ),
    );
  }

  Future<void> _confirm(TicketsController tickets, Booking booking) async {
    final c = _controller!;
    final newId = c.newSeatId;
    if (newId == null || _saving) return;
    final from = StadiumLayout.parse(widget.oldSeatId);
    final to = StadiumLayout.parse(newId);
    if (from == null || to == null) return;

    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.swap_horiz_rounded),
        title: const Text('Change your seat?'),
        content: Text(
          'From ${from.label}\nto ${to.label}.\n\n'
          'The price stays the same. Your old seat is released for other fans '
          'and your ticket QR code is updated.',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Keep my seat'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Change seat'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;

    setState(() => _saving = true);
    final result = await tickets.changeSeat(
      booking.id,
      widget.oldSeatId,
      newId,
    );
    if (!mounted) return;
    setState(() => _saving = false);

    switch (result) {
      case SeatChangeResult.changed:
        Navigator.of(context).pop(true);
      case SeatChangeResult.seatTaken:
        showAppSnack(
          context,
          tickets.error ?? 'That seat was just taken.',
          error: true,
        );
        unawaited(c.load()); // the taken seat drops out of the choice
      case SeatChangeResult.notAllowed:
        showAppSnack(
          context,
          tickets.error ?? 'Seats can no longer be changed.',
          error: true,
        );
        Navigator.of(context).pop(false);
      case SeatChangeResult.busy:
        break;
      case SeatChangeResult.notFound:
      case SeatChangeResult.invalid:
      case SeatChangeResult.failed:
        showAppSnack(
          context,
          tickets.error ?? 'Could not change the seat.',
          error: true,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final tickets = AppScope.of(context).tickets;
    final theme = Theme.of(context);
    final c = _controller;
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
                    Text('Change seat', style: theme.textTheme.titleLarge),
                  ],
                ),
              ),
              Expanded(
                child: c == null
                    ? const EmptyState(
                        icon: Icons.event_seat_outlined,
                        title: 'Seat not found',
                        message: 'This seat is no longer part of the booking.',
                      )
                    : ListenableBuilder(
                        listenable: Listenable.merge(<Listenable>[c, tickets]),
                        builder: (context, _) => _content(context, tickets, c),
                      ),
              ),
            ],
          ),
        ),
        bottomNavigationBar: c == null
            ? null
            : ListenableBuilder(
                listenable: Listenable.merge(<Listenable>[c, tickets]),
                builder: (context, _) => _bottom(context, tickets, c),
              ),
      ),
    );
  }

  Widget _bottom(
    BuildContext context,
    TicketsController tickets,
    SeatChangeController c,
  ) {
    final theme = Theme.of(context);
    final palette = context.palette;
    final booking = tickets.byId(widget.bookingId);
    final blocked = booking == null
        ? 'This booking is no longer available.'
        : SeatChangePolicy.blockedReason(booking, tickets.now);
    final to = c.newSeatId == null ? null : StadiumLayout.parse(c.newSeatId!);
    final ready = booking != null && blocked == null && to != null;
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border(top: BorderSide(color: palette.outline)),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: <Widget>[
            Expanded(
              flex: 5,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text('New seat', style: theme.textTheme.bodySmall),
                  Text(
                    to == null
                        ? 'Not chosen'
                        : '${to.stand.name} ${to.shortLabel}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: to == null
                          ? palette.muted
                          : theme.colorScheme.primary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              flex: 6,
              child: PrimaryButton(
                label: 'Confirm change',
                loading: _saving,
                onPressed: ready
                    ? () => unawaited(_confirm(tickets, booking))
                    : null,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _content(
    BuildContext context,
    TicketsController tickets,
    SeatChangeController c,
  ) {
    switch (c.state) {
      case LoadState.idle:
      case LoadState.loading:
        return const SingleChildScrollView(
          physics: NeverScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(20, 20, 20, 0),
          child: Column(
            children: <Widget>[
              SkeletonBox(height: 400, radius: 36),
              SizedBox(height: 16),
              SkeletonBox(height: 60, radius: 20),
            ],
          ),
        );
      case LoadState.error:
        return EmptyState(
          icon: Icons.event_seat_outlined,
          title: 'Could not load seats',
          message: 'Please check your connection and try again.',
          action: FilledButton(
            onPressed: () => unawaited(c.load()),
            child: const Text('Try again'),
          ),
        );
      case LoadState.loaded:
        break;
    }

    final theme = Theme.of(context);
    final palette = context.palette;
    final booking = tickets.byId(widget.bookingId);
    final from = StadiumLayout.parse(widget.oldSeatId);
    final blocked = booking == null
        ? 'This booking is no longer available.'
        : SeatChangePolicy.blockedReason(booking, tickets.now);
    final tierLabel = c.tier?.label ?? 'ticket';
    final price = from == null ? 0 : c.match.priceFor(from.stand.tier);

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      children: <Widget>[
        FadeSlideIn(
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: palette.outline),
            ),
            child: Row(
              children: <Widget>[
                Icon(
                  Icons.event_seat_rounded,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'Your current seat',
                        style: theme.textTheme.bodySmall,
                      ),
                      Text(
                        from?.label ?? widget.oldSeatId,
                        style: theme.textTheme.titleMedium,
                      ),
                      Text(
                        '$tierLabel · ${Fmt.money(price)}',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color:
                (blocked == null ? theme.colorScheme.primary : palette.danger)
                    .withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Icon(
                blocked == null
                    ? Icons.timer_outlined
                    : Icons.lock_outline_rounded,
                size: 20,
                color: blocked == null
                    ? theme.colorScheme.primary
                    : palette.danger,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  blocked ??
                      'Closes ${Fmt.dateTime(SeatChangePolicy.deadline(booking!))} · '
                          '${SeatChangePolicy.countdown(SeatChangePolicy.timeLeft(booking, tickets.now))} left. '
                          'Pick any free $tierLabel seat; the price stays the same.',
                  style: theme.textTheme.bodyMedium,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Text('Choose a new seat', style: theme.textTheme.titleMedium),
        const SizedBox(height: 4),
        Text(
          'Tap a stand in your category, then tap a free seat. Your own seats are ringed.',
          style: theme.textTheme.bodySmall,
        ),
        const SizedBox(height: 14),
        FadeSlideIn(
          delay: const Duration(milliseconds: 120),
          child: StadiumMap(controller: c, onOpenStand: _openStand),
        ),
      ],
    );
  }
}
