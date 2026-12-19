import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../app/app_scope.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/utils/formatters.dart';

/// "Kick-off in 2 hr" card shown at the top of the Matches and Tickets tabs
/// when a booked match is close. It checks the clock every 30 seconds.
class ReminderBanner extends StatefulWidget {
  const ReminderBanner({super.key});

  @override
  State<ReminderBanner> createState() => _ReminderBannerState();
}

class _ReminderBannerState extends State<ReminderBanner> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final deps = AppScope.of(context);
    return ListenableBuilder(
      listenable: Listenable.merge(<Listenable>[deps.reminders, deps.tickets]),
      builder: (context, _) {
        final due = deps.reminders.due(deps.tickets.upcoming, deps.tickets.now);
        return AnimatedSize(
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOut,
          alignment: Alignment.topCenter,
          child: due.isEmpty
              ? const SizedBox(width: double.infinity)
              : Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
                  child: _Card(
                    title: due.first.timeLeft.inMinutes < 1
                        ? 'Kick-off is about to start'
                        : 'Kick-off in ${Fmt.countdown(due.first.timeLeft)}',
                    subtitle: due.first.booking.match.title,
                    more: due.length - 1,
                    onView: () => unawaited(
                      Navigator.of(context).pushNamed(
                        AppRoutes.ticket,
                        arguments: due.first.booking.id,
                      ),
                    ),
                    onDismiss: () =>
                        unawaited(deps.reminders.dismiss(due.first.key)),
                  ),
                ),
        );
      },
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({
    required this.title,
    required this.subtitle,
    required this.more,
    required this.onView,
    required this.onDismiss,
  });

  final String title;
  final String subtitle;
  final int more;
  final VoidCallback onView;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
    final ink = theme.colorScheme.onSurface;
    return Semantics(
      liveRegion: true,
      label: '$title. $subtitle.',
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 12, 6, 8),
        decoration: BoxDecoration(
          color: palette.accentSoft,
          borderRadius: BorderRadius.circular(22),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Icon(
                Icons.notifications_active_rounded,
                color: ink,
                size: 24,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    title,
                    style: theme.textTheme.titleMedium?.copyWith(color: ink),
                  ),
                  Text(
                    more > 0 ? '$subtitle  ·  +$more more' : subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(color: ink),
                  ),
                  TextButton(
                    onPressed: onView,
                    style: TextButton.styleFrom(
                      padding: EdgeInsets.zero,
                      minimumSize: const Size(0, 36),
                      foregroundColor: ink,
                    ),
                    child: const Text('View ticket'),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Dismiss reminder',
              icon: Icon(Icons.close_rounded, color: ink),
              onPressed: onDismiss,
            ),
          ],
        ),
      ),
    );
  }
}
