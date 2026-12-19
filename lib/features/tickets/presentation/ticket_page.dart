import 'dart:async';

import 'package:flutter/material.dart';

import '../../../app/app_scope.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/routing/smooth_route.dart';
import '../../../core/widgets/app_snack.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/fade_slide_in.dart';
import '../../../core/widgets/gradient_background.dart';
import '../../booking/domain/booking.dart';
import '../../seats/domain/stadium_layout.dart';
import '../../seats/domain/stand.dart';
import '../domain/cancellation_policy.dart';
import '../domain/seat_change_policy.dart';
import 'my_seats_page.dart';
import 'tickets_controller.dart';
import 'widgets/booking_status.dart';
import 'widgets/flip_card.dart';
import 'widgets/ticket_faces.dart';
import '../../../core/widgets/hover_lift.dart';
import '../../../core/widgets/pressable.dart';

/// One booking: a swipeable, flippable ticket per seat, plus cancellation.
class TicketPage extends StatefulWidget {
  const TicketPage({super.key, required this.bookingId});

  final String bookingId;

  @override
  State<TicketPage> createState() => _TicketPageState();
}

class _TicketPageState extends State<TicketPage> {
  final PageController _pages = PageController(viewportFraction: 0.92);
  int _page = 0;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  Future<void> _cancel(TicketsController tickets, Booking booking) async {
    final refund = CancellationPolicy.refundFor(booking);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.event_busy_rounded),
        title: const Text('Cancel this booking?'),
        content: Text(
          'You will be refunded ${Fmt.money(refund)}. The service fee of '
          '${Fmt.money(booking.fee)} is not refundable. Your '
          '${booking.seatCount == 1 ? 'seat is' : '${booking.seatCount} seats are'} '
          'released for other fans.',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Keep booking'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(
              foregroundColor: context.palette.danger,
            ),
            child: const Text('Cancel booking'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final result = await tickets.cancel(booking.id);
    if (!mounted) return;
    switch (result) {
      case CancelResult.cancelled:
        showAppSnack(
          context,
          'Booking cancelled. ${Fmt.money(refund)} will be refunded.',
        );
      case CancelResult.busy:
        break;
      case CancelResult.notAllowed:
      case CancelResult.notFound:
      case CancelResult.failed:
        showAppSnack(
          context,
          tickets.error ?? 'Could not cancel the booking.',
          error: true,
        );
    }
  }

  void _openSeats(Booking booking) {
    unawaited(
      Navigator.of(context).push<void>(
        SmoothRoute<void>(builder: (_) => MySeatsPage(bookingId: booking.id)),
      ),
    );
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
                        Text('Your tickets', style: theme.textTheme.titleLarge),
                      ],
                    ),
                  ),
                  Expanded(
                    child: booking == null
                        ? const EmptyState(
                            icon: Icons.confirmation_number_outlined,
                            title: 'Ticket not found',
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
    final status = statusOf(booking, now);
    final seats = <SeatRef>[];
    for (final id in booking.seatIds) {
      final ref = StadiumLayout.parse(id);
      if (ref != null) seats.add(ref);
    }
    final cancelling = tickets.cancellingId == booking.id;
    final blocked = CancellationPolicy.blockedReason(booking, now);

    return ListView(
      padding: const EdgeInsets.only(top: 12, bottom: 28),
      children: <Widget>[
        FadeSlideIn(
          child: SizedBox(
            height: ticketHeightOf(context) + 24,
            child: PageView.builder(
              controller: _pages,
              itemCount: seats.length,
              onPageChanged: (i) => setState(() => _page = i),
              itemBuilder: (context, i) => Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                child: HoverLift(
                  radius: 30,
                  child: FlipCard(
                    key: ValueKey<String>(seats[i].id),
                    front: TicketFront(
                      booking: booking,
                      seat: seats[i],
                      status: status,
                    ),
                    back: TicketBack(
                      booking: booking,
                      seat: seats[i],
                      status: status,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        if (seats.length > 1)
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              for (var i = 0; i < seats.length; i++)
                AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  curve: Curves.easeOut,
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  width: i == _page ? 22 : 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: i == _page
                        ? theme.colorScheme.primary
                        : palette.outline,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
            ],
          ),
        if (seats.length > 1)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              'Ticket ${_page + 1} of ${seats.length} · swipe for the next seat',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall,
            ),
          ),
        const SizedBox(height: 22),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              _Details(booking: booking, status: status),
              const SizedBox(height: 14),
              if (!booking.isCancelled)
                _SeatsButton(
                  open: SeatChangePolicy.blockedReason(booking, now) == null,
                  seatCount: booking.seatCount,
                  onTap: () => _openSeats(booking),
                ),
              if (!booking.isCancelled) const SizedBox(height: 14),
              if (booking.isCancelled)
                _Note(
                  icon: Icons.event_busy_rounded,
                  color: palette.danger,
                  text:
                      'Cancelled${booking.cancelledAt == null ? '' : ' on ${Fmt.dateLong(booking.cancelledAt!)}'}. '
                      '${Fmt.money(CancellationPolicy.refundFor(booking))} refunded to '
                      '${booking.cardBrand.label} •••• ${booking.cardLast4}.',
                )
              else if (blocked == null)
                OutlinedButton.icon(
                  onPressed: cancelling
                      ? null
                      : () => unawaited(_cancel(tickets, booking)),
                  icon: cancelling
                      ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.event_busy_rounded),
                  label: Text(cancelling ? 'Cancelling…' : 'Cancel booking'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: palette.danger,
                    side: BorderSide(
                      color: palette.danger.withValues(alpha: 0.6),
                    ),
                    minimumSize: const Size.fromHeight(52),
                  ),
                )
              else
                _Note(
                  icon: Icons.info_outline_rounded,
                  color: palette.muted,
                  text: blocked,
                ),
              if (!booking.isCancelled && blocked == null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    'Free cancellation until ${Fmt.dateTime(CancellationPolicy.deadline(booking))}.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Opens the "My seats" page: where the seats are and how to change them.
class _SeatsButton extends StatelessWidget {
  const _SeatsButton({
    required this.open,
    required this.seatCount,
    required this.onTap,
  });

  final bool open;
  final int seatCount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
    return HoverLift(
      radius: 20,
      child: Pressable(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: theme.colorScheme.primary.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: theme.colorScheme.primary.withValues(alpha: 0.5),
            ),
          ),
          child: Row(
            children: <Widget>[
              Icon(Icons.event_seat_rounded, color: theme.colorScheme.primary),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      seatCount == 1
                          ? 'View my seat'
                          : 'View my $seatCount seats',
                      style: theme.textTheme.titleMedium,
                    ),
                    Text(
                      open
                          ? 'See where you sit or change seat'
                          : 'See where you sit · changes are closed',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: palette.muted),
            ],
          ),
        ),
      ),
    );
  }
}

class _Details extends StatelessWidget {
  const _Details({required this.booking, required this.status});

  final Booking booking;
  final TicketStatus status;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
    return HoverLift(
      radius: 24,
      child: Container(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 8),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: palette.outline),
        ),
        child: Column(
          children: <Widget>[
            _Row(
              label: 'Status',
              trailing: StatusChip(status: status),
            ),
            Divider(height: 1, color: palette.outline),
            _Row(label: 'Reference', value: booking.id),
            Divider(height: 1, color: palette.outline),
            _Row(label: 'Booked on', value: Fmt.dateTime(booking.createdAt)),
            Divider(height: 1, color: palette.outline),
            _Row(
              label: 'Paid',
              value:
                  '${Fmt.money(booking.total)} · ${booking.cardBrand.label} •••• ${booking.cardLast4}',
            ),
          ],
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.label, this.value, this.trailing});

  final String label;
  final String? value;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 13),
      child: Row(
        children: <Widget>[
          Text(label, style: theme.textTheme.bodySmall),
          const SizedBox(width: 12),
          Expanded(
            child: Align(
              alignment: Alignment.centerRight,
              child:
                  trailing ??
                  Text(
                    value ?? '',
                    textAlign: TextAlign.end,
                    style: theme.textTheme.titleMedium,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Note extends StatelessWidget {
  const _Note({required this.icon, required this.color, required this.text});

  final IconData icon;
  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(icon, size: 20, color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: color),
            ),
          ),
        ],
      ),
    );
  }
}
