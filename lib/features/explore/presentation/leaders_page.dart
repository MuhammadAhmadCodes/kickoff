import 'package:flutter/material.dart';

import '../../../app/app_scope.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/fade_slide_in.dart';
import '../../../core/widgets/hover_lift.dart';
import '../../../core/widgets/sub_page.dart';
import '../domain/fan_stats.dart';
import '../domain/leaderboard.dart';

/// Fans ranked by points, with the signed-in user highlighted. With the cloud
/// database the list is live: it changes while you watch as other fans book.
class LeadersPage extends StatefulWidget {
  const LeadersPage({super.key});

  @override
  State<LeadersPage> createState() => _LeadersPageState();
}

class _LeadersPageState extends State<LeadersPage> {
  Stream<List<FanRow>>? _fans;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _fans ??= AppScope.of(context).leaderboard.watchFans();
  }

  @override
  Widget build(BuildContext context) {
    final deps = AppScope.of(context);
    return SubPage(
      title: 'Fan Leaders',
      child: ListenableBuilder(
        listenable: Listenable.merge(<Listenable>[deps.tickets, deps.auth]),
        builder: (context, _) {
          final stats = FanStats.from(
            upcoming: deps.tickets.upcoming,
            past: deps.tickets.past,
          );
          return StreamBuilder<List<FanRow>>(
            stream: _fans,
            builder: (context, snapshot) {
              final rows = FanLeaderboard.rank(
                rows: snapshot.data ?? const <FanRow>[],
                youId: deps.auth.user?.id ?? 'you',
                youName: deps.auth.user?.name ?? 'You',
                youPoints: stats.points,
              );
              final you = rows.firstWhere((r) => r.isYou);
              final waiting =
                  !snapshot.hasData && !snapshot.hasError && deps.isCloud;
              return ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                children: <Widget>[
                  FadeSlideIn(
                    child: _YourRank(entry: you, stats: stats),
                  ),
                  const SizedBox(height: 10),
                  _LiveNote(
                    live: deps.leaderboard.isShared,
                    waiting: waiting,
                    failed: snapshot.hasError,
                  ),
                  const SizedBox(height: 8),
                  for (var i = 0; i < rows.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: FadeSlideIn(
                        delay: Duration(
                          milliseconds: 80 + 50 * (i < 10 ? i : 10),
                        ),
                        child: _Row(entry: rows[i]),
                      ),
                    ),
                  const SizedBox(height: 6),
                  Text(
                    'Every seat you attend earns ${FanStats.pointsPerAttendedSeat} points, '
                    'and ${FanStats.pointsPerBookedSeat} more as soon as you book it.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

/// One line under your rank saying where the list comes from.
class _LiveNote extends StatelessWidget {
  const _LiveNote({
    required this.live,
    required this.waiting,
    required this.failed,
  });

  final bool live;
  final bool waiting;
  final bool failed;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final text = failed
        ? 'Could not reach the leaderboard. Check your connection.'
        : waiting
        ? 'Loading fans...'
        : live
        ? 'Live ranking of all fans. It updates as fans book.'
        : 'Sample ranking on this device. Connect Firebase for a live one.';
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: <Widget>[
        Icon(
          failed
              ? Icons.cloud_off_rounded
              : live
              ? Icons.bolt_rounded
              : Icons.devices_rounded,
          size: 15,
          color: failed ? palette.danger : palette.muted,
        ),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            text,
            style: Theme.of(context).textTheme.bodySmall,
            textAlign: TextAlign.center,
          ),
        ),
      ],
    );
  }
}

class _YourRank extends StatelessWidget {
  const _YourRank({required this.entry, required this.stats});

  final LeaderEntry entry;
  final FanStats stats;

  @override
  Widget build(BuildContext context) {
    final next = stats.level.next;
    return HoverLift(
      radius: 26,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: AppColors.lime.withValues(alpha: 0.16)),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: AppColors.heroGradient,
          ),
        ),
        child: Row(
          children: <Widget>[
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const Text(
                    'YOUR RANK',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 12,
                      letterSpacing: 1.6,
                    ),
                  ),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      '#${entry.rank}',
                      style: const TextStyle(
                        color: AppColors.lime,
                        fontSize: 44,
                        height: 1.1,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Text(
                    '${Fmt.number(entry.points)} pts · ${stats.level.label}',
                    style: const TextStyle(color: Colors.white, fontSize: 14),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    next == null
                        ? 'You are a Legend'
                        : '${Fmt.number(stats.pointsToNext)} pts to ${next.label}',
                    style: const TextStyle(color: Colors.white60, fontSize: 12),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            SizedBox(
              width: 74,
              height: 74,
              child: Stack(
                alignment: Alignment.center,
                children: <Widget>[
                  TweenAnimationBuilder<double>(
                    tween: Tween<double>(begin: 0, end: stats.progress),
                    duration: const Duration(milliseconds: 800),
                    curve: Curves.easeOutCubic,
                    builder: (context, value, _) => SizedBox.expand(
                      child: CircularProgressIndicator(
                        value: value,
                        strokeWidth: 6,
                        strokeCap: StrokeCap.round,
                        backgroundColor: Colors.white.withValues(alpha: 0.14),
                        valueColor: const AlwaysStoppedAnimation<Color>(
                          AppColors.lime,
                        ),
                      ),
                    ),
                  ),
                  Text(
                    '${(stats.progress * 100).round()}%',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.entry});

  final LeaderEntry entry;

  static const List<Color> _medals = <Color>[
    Color(0xFFE9B949),
    Color(0xFFB8C2CC),
    Color(0xFFCD8A55),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
    final medal = entry.rank <= 3 ? _medals[entry.rank - 1] : null;
    return Semantics(
      label:
          'Rank ${entry.rank}, ${entry.isYou ? 'you' : entry.name}, ${entry.points} points',
      child: ExcludeSemantics(
        child: HoverLift(
          radius: 20,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: entry.isYou
                  ? palette.accentSoft
                  : theme.colorScheme.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: entry.isYou
                    ? theme.colorScheme.primary
                    : palette.outline,
                width: entry.isYou ? 1.6 : 1,
              ),
            ),
            child: Row(
              children: <Widget>[
                SizedBox(
                  width: 30,
                  child: medal != null
                      ? Icon(Icons.emoji_events_rounded, color: medal, size: 24)
                      : Text(
                          '${entry.rank}',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.titleSmall?.copyWith(
                            color: palette.muted,
                          ),
                        ),
                ),
                const SizedBox(width: 10),
                CircleAvatar(
                  radius: 19,
                  backgroundColor: palette.surfaceAlt,
                  child: Text(
                    Fmt.initials(entry.name),
                    style: theme.textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        entry.isYou ? '${entry.name} (you)' : entry.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall,
                      ),
                      Text(entry.level.label, style: theme.textTheme.bodySmall),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  Fmt.number(entry.points),
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
