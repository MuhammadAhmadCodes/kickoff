import 'dart:async';

import 'package:flutter/material.dart';

import '../../../app/app_scope.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/pressable.dart';
import '../domain/fan_stats.dart';

/// Dashboard card with the fan's points, level and match numbers. Tapping it
/// opens the fan leaderboard.
class FanStatsCard extends StatelessWidget {
  const FanStatsCard({super.key});

  @override
  Widget build(BuildContext context) {
    final deps = AppScope.of(context);
    return ListenableBuilder(
      listenable: deps.tickets,
      builder: (context, _) {
        final stats = FanStats.from(
          upcoming: deps.tickets.upcoming,
          past: deps.tickets.past,
        );
        return Semantics(
          button: true,
          label:
              'Fan points ${stats.points}, level ${stats.level.label}. Open leaderboard',
          child: ExcludeSemantics(
            child: Pressable(
              radius: 26,
              onTap: () =>
                  unawaited(Navigator.of(context).pushNamed(AppRoutes.leaders)),
              child: _Card(stats: stats),
            ),
          ),
        );
      },
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.stats});

  final FanStats stats;

  @override
  Widget build(BuildContext context) {
    final next = stats.level.next;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: AppColors.lime.withValues(alpha: 0.16)),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: AppColors.heroGradient,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              const Expanded(
                child: Text(
                  'FAN POINTS',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                    letterSpacing: 1.6,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: AppColors.lime,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    const Icon(
                      Icons.workspace_premium_rounded,
                      size: 15,
                      color: Color(0xFF132207),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      stats.level.label,
                      style: const TextStyle(
                        color: Color(0xFF132207),
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              Container(
                width: 42,
                height: 42,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: <Color>[AppColors.lime, AppColors.mint],
                  ),
                ),
                child: const Icon(
                  Icons.star_rounded,
                  color: Color(0xFF132207),
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    Fmt.number(stats.points),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 34,
                      height: 1.1,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0, end: stats.progress),
            duration: const Duration(milliseconds: 700),
            curve: Curves.easeOutCubic,
            builder: (context, value, _) => ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: value,
                minHeight: 6,
                backgroundColor: Colors.white.withValues(alpha: 0.14),
                valueColor: const AlwaysStoppedAnimation<Color>(AppColors.lime),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            next == null
                ? 'Top level reached'
                : '${Fmt.number(stats.pointsToNext)} pts to ${next.label}',
            style: const TextStyle(color: Colors.white70, fontSize: 12),
          ),
          const SizedBox(height: 14),
          Row(
            children: <Widget>[
              _Stat(value: stats.matchesAttended, label: 'Games'),
              const _Divider(),
              _Stat(value: stats.matchesUpcoming, label: 'Upcoming'),
              const _Divider(),
              _Stat(value: stats.seatsBooked, label: 'Seats'),
            ],
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label});

  final int value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: <Widget>[
          Text(
            '$value',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.w700,
            ),
          ),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Colors.white60, fontSize: 11.5),
          ),
        ],
      ),
    );
  }
}

class _Divider extends StatelessWidget {
  const _Divider();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 30,
      color: Colors.white.withValues(alpha: 0.14),
    );
  }
}
