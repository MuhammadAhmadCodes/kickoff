import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../booking/domain/booking.dart';

enum TicketStatus { confirmed, cancelled, completed }

TicketStatus statusOf(Booking booking, DateTime now) {
  if (booking.isCancelled) return TicketStatus.cancelled;
  if (booking.match.hasStarted(now)) return TicketStatus.completed;
  return TicketStatus.confirmed;
}

extension TicketStatusText on TicketStatus {
  String get label {
    switch (this) {
      case TicketStatus.confirmed:
        return 'Confirmed';
      case TicketStatus.cancelled:
        return 'Cancelled';
      case TicketStatus.completed:
        return 'Completed';
    }
  }

  Color color(AppPalette palette) {
    switch (this) {
      case TicketStatus.confirmed:
        return palette.success;
      case TicketStatus.cancelled:
        return palette.danger;
      case TicketStatus.completed:
        return palette.muted;
    }
  }
}

/// Small coloured pill: "Confirmed", "Cancelled" or "Completed".
class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.status});

  final TicketStatus status;

  @override
  Widget build(BuildContext context) {
    final color = status.color(context.palette);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status.label,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
