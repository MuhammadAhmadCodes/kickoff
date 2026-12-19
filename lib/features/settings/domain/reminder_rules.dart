import 'package:flutter/foundation.dart';

import '../../booking/domain/booking.dart';
import 'reminder_settings.dart';

/// One reminder to show: "your match starts in ...".
@immutable
class Reminder {
  const Reminder({
    required this.booking,
    required this.timeLeft,
    required this.key,
  });

  final Booking booking;
  final Duration timeLeft;

  /// Identifies this reminder so a dismissed one stays dismissed. It includes
  /// the lead time, so choosing another lead time can remind again.
  final String key;
}

abstract final class ReminderRules {
  static String keyFor(Booking booking, ReminderLead lead) =>
      '${booking.id}|${lead.name}';

  /// Reminders that should be on screen right now, soonest match first.
  static List<Reminder> due({
    required Iterable<Booking> bookings,
    required DateTime now,
    required ReminderSettings settings,
    required Set<String> dismissed,
  }) {
    if (!settings.enabled) return const <Reminder>[];
    final result = <Reminder>[];
    for (final booking in bookings) {
      if (!booking.isUpcoming(now)) continue;
      final left = booking.match.kickoff.difference(now);
      if (left > settings.lead.duration) continue;
      final key = keyFor(booking, settings.lead);
      if (dismissed.contains(key)) continue;
      result.add(Reminder(booking: booking, timeLeft: left, key: key));
    }
    result.sort((a, b) => a.timeLeft.compareTo(b.timeLeft));
    return result;
  }
}
