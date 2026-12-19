import 'package:flutter/material.dart';

import '../../../app/app_scope.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/widgets/fade_slide_in.dart';
import '../../../core/widgets/gradient_background.dart';
import '../../../core/widgets/hover_lift.dart';
import '../../matches/domain/team.dart';
import '../../matches/presentation/widgets/team_crest.dart';
import '../domain/player.dart';
import 'widgets/radar_chart.dart';
import 'widgets/rating_bars.dart';

/// One player: shirt number, season numbers, recent form and attributes.
class PlayerPage extends StatelessWidget {
  const PlayerPage({super.key, required this.player});

  final Player player;

  @override
  Widget build(BuildContext context) {
    final deps = AppScope.of(context);
    Team? team;
    for (final t in deps.matches.teams) {
      if (t.id == player.teamId) team = t;
    }
    final theme = Theme.of(context);
    final palette = context.palette;
    return GradientBackground(
      showOrbs: false,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: ListView(
          padding: EdgeInsets.zero,
          children: <Widget>[
            _Hero(player: player, team: team),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
              child: Column(
                children: <Widget>[
                  FadeSlideIn(
                    delay: const Duration(milliseconds: 120),
                    child: Row(
                      children: <Widget>[
                        Expanded(
                          child: _StatTile(
                            label: 'Games',
                            value: '${player.games}',
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _StatTile(
                            label: 'Goals',
                            value: '${player.goals}',
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  FadeSlideIn(
                    delay: const Duration(milliseconds: 180),
                    child: Row(
                      children: <Widget>[
                        Expanded(
                          child: _StatTile(
                            label: 'Assists',
                            value: '${player.assists}',
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _StatTile(
                            label: 'Rating',
                            value: player.rating.toStringAsFixed(1),
                            icon: Icons.star_rounded,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  FadeSlideIn(
                    delay: const Duration(milliseconds: 240),
                    child: HoverLift(
                      radius: 24,
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(24),
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: <Color>[AppColors.lime, Color(0xFF9BDD6A)],
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            const Text(
                              'IMPACT',
                              style: TextStyle(
                                color: Color(0xFF28420F),
                                fontSize: 12,
                                letterSpacing: 1.6,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              '${player.impactPercent}%',
                              style: const TextStyle(
                                color: Color(0xFF132207),
                                fontSize: 38,
                                height: 1.15,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              'of the last ${player.recentRatings.length} matches rated 7.0 or better',
                              style: const TextStyle(
                                color: Color(0xFF28420F),
                                fontSize: 12.5,
                              ),
                            ),
                            const SizedBox(height: 16),
                            RatingBars(
                              values: player.recentRatings,
                              color: const Color(0xFF132207),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  FadeSlideIn(
                    delay: const Duration(milliseconds: 300),
                    child: HoverLift(
                      radius: 24,
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.fromLTRB(18, 16, 18, 8),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surface,
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(color: palette.outline),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              'How good is he?',
                              style: theme.textTheme.titleMedium,
                            ),
                            const SizedBox(height: 4),
                            RadarChart(
                              labels: PlayerAttributes.labels,
                              values: player.attributes.values,
                              color: theme.colorScheme.primary,
                              gridColor: palette.outline,
                              textColor: palette.muted,
                              center: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: <Widget>[
                                  Text(
                                    player.rating.toStringAsFixed(1),
                                    style: theme.textTheme.headlineSmall
                                        ?.copyWith(fontWeight: FontWeight.w700),
                                  ),
                                  Text('AVG', style: theme.textTheme.bodySmall),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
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

class _Hero extends StatelessWidget {
  const _Hero({required this.player, required this.team});

  final Player player;
  final Team? team;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    final t = team;
    return Container(
      padding: EdgeInsets.fromLTRB(20, top + 8, 20, 28),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: AppColors.heroGradient,
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(36)),
      ),
      child: Stack(
        children: <Widget>[
          Positioned(
            right: -6,
            top: 36,
            child: Text(
              '${player.number}',
              textScaler: TextScaler.noScaling,
              style: TextStyle(
                fontSize: 190,
                height: 1,
                fontWeight: FontWeight.w700,
                color: Colors.white.withValues(alpha: 0.06),
              ),
            ),
          ),
          Column(
            children: <Widget>[
              Row(
                children: <Widget>[
                  Material(
                    color: Colors.white.withValues(alpha: 0.18),
                    shape: const CircleBorder(),
                    child: IconButton(
                      tooltip: 'Back',
                      icon: const Icon(
                        Icons.arrow_back_rounded,
                        color: Colors.white,
                      ),
                      onPressed: () => Navigator.of(context).maybePop(),
                    ),
                  ),
                  const Spacer(),
                  if (t != null)
                    SizedBox.square(dimension: 40, child: TeamCrest(team: t)),
                ],
              ),
              const SizedBox(height: 14),
              Container(
                width: 92,
                height: 92,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(
                    color: AppColors.lime.withValues(alpha: 0.5),
                    width: 1.5,
                  ),
                ),
                child: Text(
                  '${player.number}',
                  textScaler: TextScaler.noScaling,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 46,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                player.name.toUpperCase(),
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  letterSpacing: 1.4,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '${t?.name ?? 'Free agent'} · ${player.position.label} · ${player.age} yrs',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white70, fontSize: 13.5),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({required this.label, required this.value, this.icon});

  final String label;
  final String value;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
    return HoverLift(
      radius: 22,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 14),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: palette.outline),
        ),
        child: Row(
          children: <Widget>[
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(label, style: theme.textTheme.bodySmall),
                  const SizedBox(height: 2),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      value,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (icon != null)
              Icon(icon, color: theme.colorScheme.primary, size: 26),
          ],
        ),
      ),
    );
  }
}
