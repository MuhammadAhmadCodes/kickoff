import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/pressable.dart';
import '../../../booking/domain/booking.dart';
import '../../../matches/presentation/widgets/team_crest.dart';
import 'booking_status.dart';

/// One booking in the tickets list.
class BookingCard extends StatelessWidget {
  const BookingCard({
    super.key,
    required this.booking,
    required this.now,
    required this.onTap,
  });

  final Booking booking;
  final DateTime now;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
    final match = booking.match;
    final status = statusOf(booking, now);
    final dimmed = status != TicketStatus.confirmed;

    return Semantics(
      button: true,
      label:
          '${match.title}, ${status.label}, ${Fmt.dateTime(match.kickoff)}, '
          '${booking.seatCount} ${booking.seatCount == 1 ? 'seat' : 'seats'}',
      child: ExcludeSemantics(
        child: Pressable(
          onTap: onTap,
          radius: 26,
          child: Opacity(
            opacity: dimmed ? 0.78 : 1,
            child: Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: theme.colorScheme.surface,
                borderRadius: BorderRadius.circular(26),
                border: Border.all(color: palette.outline),
                boxShadow: <BoxShadow>[
                  BoxShadow(
                    color: palette.shadow,
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      StatusChip(status: status),
                      const Spacer(),
                      if (status == TicketStatus.confirmed) ...<Widget>[
                        Icon(
                          Icons.schedule_rounded,
                          size: 16,
                          color: palette.muted,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'in ${Fmt.countdown(match.timeUntilKickoff(now))}',
                          style: theme.textTheme.bodySmall,
                        ),
                      ] else
                        Text(booking.id, style: theme.textTheme.bodySmall),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: <Widget>[
                      SizedBox.square(
                        dimension: 44,
                        child: TeamCrest(team: match.home),
                      ),
                      const SizedBox(width: 6),
                      SizedBox.square(
                        dimension: 44,
                        child: TeamCrest(team: match.away),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              match.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleMedium,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              Fmt.dateTime(match.kickoff),
                              style: theme.textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Divider(height: 1, color: palette.outline),
                  const SizedBox(height: 12),
                  Row(
                    children: <Widget>[
                      Icon(
                        Icons.event_seat_rounded,
                        size: 18,
                        color: palette.muted,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        booking.seatCount == 1
                            ? '1 seat'
                            : '${booking.seatCount} seats',
                        style: theme.textTheme.bodySmall,
                      ),
                      const Spacer(),
                      Text(
                        Fmt.money(booking.total),
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: theme.colorScheme.primary,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(Icons.chevron_right_rounded, color: palette.muted),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
