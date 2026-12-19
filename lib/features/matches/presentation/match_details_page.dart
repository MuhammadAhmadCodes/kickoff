import 'dart:async';

import 'package:flutter/material.dart';

import '../../../app/app_scope.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/fade_slide_in.dart';
import '../../../core/widgets/gradient_background.dart';
import '../../../core/widgets/primary_button.dart';
import '../domain/football_match.dart';
import '../domain/ticket_tier.dart';
import 'widgets/match_card.dart' show crestHeroTag;
import 'widgets/team_crest.dart';
import 'widgets/tier_card.dart';
import '../../../core/widgets/hover_lift.dart';
import '../../explore/presentation/lineup_section.dart';

/// Everything about one fixture, with a button into seat selection.
class MatchDetailsPage extends StatelessWidget {
  const MatchDetailsPage({super.key, required this.match});

  final FootballMatch match;

  @override
  Widget build(BuildContext context) {
    final now = AppScope.of(context).matches.now;
    final started = match.hasStarted(now);
    final theme = Theme.of(context);

    return GradientBackground(
      showOrbs: false,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        extendBodyBehindAppBar: true,
        body: ListView(
          padding: EdgeInsets.zero,
          children: <Widget>[
            _Header(match: match, now: now),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  FadeSlideIn(
                    delay: const Duration(milliseconds: 150),
                    child: _InfoCard(match: match),
                  ),
                  const SizedBox(height: 28),
                  Text('Ticket categories', style: theme.textTheme.titleLarge),
                  const SizedBox(height: 4),
                  Text(
                    'Pick a category now, then choose your exact seats.',
                    style: theme.textTheme.bodySmall,
                  ),
                  const SizedBox(height: 14),
                  for (var i = 0; i < TicketTier.values.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: FadeSlideIn(
                        delay: Duration(milliseconds: 260 + 70 * i),
                        child: TierCard(
                          tier: TicketTier.values[i],
                          price: match.priceFor(TicketTier.values[i]),
                        ),
                      ),
                    ),
                  const SizedBox(height: 16),
                  FadeSlideIn(
                    delay: const Duration(milliseconds: 700),
                    child: LineupSection(match: match),
                  ),
                ],
              ),
            ),
          ],
        ),
        bottomNavigationBar: _BottomBar(match: match, started: started),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.match, required this.now});

  final FootballMatch match;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    final started = match.hasStarted(now);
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
      child: Column(
        children: <Widget>[
          Row(
            children: <Widget>[
              Semantics(
                button: true,
                label: 'Back',
                child: Material(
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
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  match.competition,
                  textAlign: TextAlign.end,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white70, fontSize: 13),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(child: _HeaderTeam(match: match, home: true)),
              const Padding(
                padding: EdgeInsets.only(top: 30),
                child: Text(
                  'VS',
                  style: TextStyle(
                    color: Colors.white70,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 2,
                    fontSize: 16,
                  ),
                ),
              ),
              Expanded(child: _HeaderTeam(match: match, home: false)),
            ],
          ),
          const SizedBox(height: 22),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(24),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(
                  started ? Icons.sports_score_rounded : Icons.timer_outlined,
                  size: 18,
                  color: Colors.white,
                ),
                const SizedBox(width: 8),
                Text(
                  started
                      ? 'Match under way'
                      : 'Kick-off in ${Fmt.countdown(match.timeUntilKickoff(now))}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w500,
                    fontSize: 13.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HeaderTeam extends StatelessWidget {
  const _HeaderTeam({required this.match, required this.home});

  final FootballMatch match;
  final bool home;

  @override
  Widget build(BuildContext context) {
    final team = home ? match.home : match.away;
    return Column(
      children: <Widget>[
        SizedBox.square(
          dimension: 84,
          child: Hero(
            tag: crestHeroTag(match.id, home: home),
            child: TeamCrest(team: team),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          team.name,
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w700,
            fontSize: 15,
          ),
        ),
      ],
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.match});

  final FootballMatch match;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final theme = Theme.of(context);
    return HoverLift(
      radius: 24,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: palette.outline),
        ),
        child: Column(
          children: <Widget>[
            _InfoRow(
              icon: Icons.event_rounded,
              label: 'Date',
              value: Fmt.dateLong(match.kickoff),
            ),
            Divider(height: 1, color: palette.outline),
            _InfoRow(
              icon: Icons.sports_soccer_rounded,
              label: 'Kick-off',
              value: Fmt.time(match.kickoff),
            ),
            Divider(height: 1, color: palette.outline),
            _InfoRow(
              icon: Icons.meeting_room_rounded,
              label: 'Gates open',
              value: Fmt.time(match.gatesOpen),
            ),
            Divider(height: 1, color: palette.outline),
            _InfoRow(
              icon: Icons.stadium_rounded,
              label: 'Venue',
              value: match.venue,
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Row(
        children: <Widget>[
          Icon(icon, size: 22, color: theme.colorScheme.primary),
          const SizedBox(width: 14),
          Text(label, style: theme.textTheme.bodySmall),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: theme.textTheme.titleMedium,
            ),
          ),
        ],
      ),
    );
  }
}

class _BottomBar extends StatelessWidget {
  const _BottomBar({required this.match, required this.started});

  final FootballMatch match;
  final bool started;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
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
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text('From', style: theme.textTheme.bodySmall),
                Text(
                  Fmt.money(match.startingPrice),
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: theme.colorScheme.primary,
                  ),
                ),
              ],
            ),
            const SizedBox(width: 20),
            Expanded(
              child: PrimaryButton(
                label: started ? 'Sales closed' : 'Select seats',
                icon: started ? null : Icons.event_seat_rounded,
                onPressed: started
                    ? null
                    : () => unawaited(
                        Navigator.of(
                          context,
                        ).pushNamed(AppRoutes.seatSelection, arguments: match),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
