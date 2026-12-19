import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/utils/formatters.dart';
import '../../../booking/domain/booking.dart';
import '../../../matches/presentation/widgets/team_crest.dart';
import '../../../matches/presentation/widgets/tier_card.dart';
import '../../../seats/domain/stand.dart';
import '../../domain/ticket_code.dart';
import 'booking_status.dart';

/// Height shared by both faces so the flip does not change the layout. It
/// grows with the user's text size.
double ticketHeightOf(BuildContext context) =>
    460 * MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.3);

/// A diagonal stamp over cancelled and finished tickets.
class _Stamp extends StatelessWidget {
  const _Stamp({required this.text, required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Transform.rotate(
        angle: -0.35,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
          decoration: BoxDecoration(
            border: Border.all(color: color, width: 3),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            text,
            style: TextStyle(
              color: color,
              fontSize: 26,
              fontWeight: FontWeight.w700,
              letterSpacing: 3,
            ),
          ),
        ),
      ),
    );
  }
}

/// Front of one seat's ticket: match, date, venue and the seat.
class TicketFront extends StatelessWidget {
  const TicketFront({
    super.key,
    required this.booking,
    required this.seat,
    required this.status,
  });

  final Booking booking;
  final SeatRef seat;
  final TicketStatus status;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
    final match = booking.match;
    final color = tierColor(seat.stand.tier);

    return SizedBox(
      height: ticketHeightOf(context),
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: palette.outline),
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: palette.shadow,
              blurRadius: 24,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: Stack(
          children: <Widget>[
            Column(
              children: <Widget>[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(22, 20, 22, 22),
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: AppColors.heroGradient,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        match.competition.toUpperCase(),
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 11.5,
                          letterSpacing: 1.6,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Expanded(
                            child: _Team(
                              team: match.home.name,
                              crest: TeamCrest(team: match.home),
                            ),
                          ),
                          const Padding(
                            padding: EdgeInsets.only(top: 18),
                            child: Text(
                              'VS',
                              style: TextStyle(
                                color: Colors.white70,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1.5,
                              ),
                            ),
                          ),
                          Expanded(
                            child: _Team(
                              team: match.away.name,
                              crest: TeamCrest(team: match.away),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      Row(
                        children: <Widget>[
                          const Icon(
                            Icons.event_rounded,
                            size: 16,
                            color: Colors.white70,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              Fmt.dateTime(match.kickoff),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 13.5,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: <Widget>[
                          const Icon(
                            Icons.stadium_rounded,
                            size: 16,
                            color: Colors.white70,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              '${match.venue} · gates ${Fmt.time(match.gatesOpen)}',
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 12.5,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                SizedBox(
                  height: 22,
                  child: CustomPaint(
                    size: const Size(double.infinity, 22),
                    painter: _DashPainter(palette.outline),
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(22, 4, 22, 18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            Icon(
                              tierIcon(seat.stand.tier),
                              size: 18,
                              color: color,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              seat.stand.tier.label,
                              style: theme.textTheme.bodySmall,
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          seat.stand.name,
                          style: theme.textTheme.titleLarge,
                        ),
                        const Spacer(),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: <Widget>[
                            _Field(
                              label: 'ROW',
                              value: seat.stand.rowLabel(seat.row),
                            ),
                            const SizedBox(width: 36),
                            _Field(label: 'SEAT', value: '${seat.seat + 1}'),
                            const Spacer(),
                            Icon(
                              Icons.qr_code_2_rounded,
                              color: palette.muted,
                              size: 34,
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Tap to show QR code',
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            if (status == TicketStatus.cancelled)
              _Stamp(text: 'CANCELLED', color: palette.danger),
            if (status == TicketStatus.completed)
              _Stamp(text: 'FINISHED', color: palette.muted),
          ],
        ),
      ),
    );
  }
}

class _Team extends StatelessWidget {
  const _Team({required this.team, required this.crest});

  final String team;
  final Widget crest;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: <Widget>[
        SizedBox.square(dimension: 58, child: crest),
        const SizedBox(height: 8),
        Text(
          team,
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w700,
            fontSize: 13.5,
          ),
        ),
      ],
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            letterSpacing: 1.4,
            fontSize: 11,
          ),
        ),
        Text(
          value,
          style: theme.textTheme.headlineMedium?.copyWith(
            color: theme.colorScheme.primary,
            fontSize: 34,
            height: 1.1,
          ),
        ),
      ],
    );
  }
}

class _DashPainter extends CustomPainter {
  const _DashPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    final y = size.height / 2;
    for (var x = 14.0; x < size.width - 14; x += 12) {
      canvas.drawLine(Offset(x, y), Offset(x + 6, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _DashPainter old) => old.color != color;
}

/// Back of the ticket: the QR code to scan at the gate.
class TicketBack extends StatelessWidget {
  const TicketBack({
    super.key,
    required this.booking,
    required this.seat,
    required this.status,
  });

  final Booking booking;
  final SeatRef seat;
  final TicketStatus status;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
    final valid = status == TicketStatus.confirmed;
    final code = TicketCode.encode(booking.id, seat.id);

    return SizedBox(
      height: ticketHeightOf(context),
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: palette.outline),
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: palette.shadow,
              blurRadius: 24,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: Column(
          children: <Widget>[
            Text(
              valid ? 'Scan at the gate' : status.label,
              style: theme.textTheme.titleLarge,
            ),
            const SizedBox(height: 4),
            Text(
              '${seat.stand.name} · Row ${seat.stand.rowLabel(seat.row)} · Seat ${seat.seat + 1}',
              style: theme.textTheme.bodySmall,
              textAlign: TextAlign.center,
            ),
            const Spacer(),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  // Always a light panel with dark code: scanners need contrast.
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: palette.outline),
                ),
                child: valid
                    ? QrImageView(
                        data: code,
                        size: 216,
                        padding: const EdgeInsets.all(6),
                        backgroundColor: Colors.white,
                        eyeStyle: const QrEyeStyle(
                          eyeShape: QrEyeShape.square,
                          color: Color(0xFF10261A),
                        ),
                        dataModuleStyle: const QrDataModuleStyle(
                          dataModuleShape: QrDataModuleShape.square,
                          color: Color(0xFF10261A),
                        ),
                        semanticsLabel: 'QR code for seat ${seat.shortLabel}',
                      )
                    : SizedBox.square(
                        dimension: 228,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: <Widget>[
                            Icon(
                              status == TicketStatus.cancelled
                                  ? Icons.block_rounded
                                  : Icons.check_circle_outline_rounded,
                              size: 64,
                              color: palette.muted,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              status == TicketStatus.cancelled
                                  ? 'This ticket was cancelled\nand can no longer be used.'
                                  : 'This match has finished.',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: Color(0xFF5B7266),
                                fontSize: 13.5,
                              ),
                            ),
                          ],
                        ),
                      ),
              ),
            ),
            const Spacer(),
            Text(
              booking.id,
              style: theme.textTheme.titleMedium?.copyWith(letterSpacing: 3),
            ),
            const SizedBox(height: 4),
            Text(
              valid
                  ? 'Brightness up, one scan per seat.'
                  : 'Tap to turn the ticket back.',
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}
