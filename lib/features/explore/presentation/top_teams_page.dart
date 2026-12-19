import 'dart:async';

import 'package:flutter/material.dart';

import '../../../app/app_scope.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/fade_slide_in.dart';
import '../../../core/widgets/pressable.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/sub_page.dart';
import '../../matches/presentation/widgets/team_crest.dart';
import '../domain/squad.dart';
import '../domain/standings.dart';
import 'widgets/form_dots.dart';

enum _TeamAction { seeMatches, starPlayer }

/// League table as a grid of team cards, best team first.
class TopTeamsPage extends StatelessWidget {
  const TopTeamsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final deps = AppScope.of(context);
    return SubPage(
      title: 'Top Teams',
      child: ListenableBuilder(
        listenable: deps.matches,
        builder: (context, _) {
          final teams = deps.matches.teams;
          if (teams.isEmpty) {
            return const EmptyState(
              icon: Icons.emoji_events_outlined,
              title: 'No teams yet',
              message: 'Teams appear once the fixtures have loaded.',
            );
          }
          final table = Standings.forTeams(teams);
          final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
          return CustomScrollView(
            slivers: <Widget>[
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
                sliver: SliverToBoxAdapter(
                  child: Text(
                    'Season so far, ${Standings.matchesPlayed} games each. Tap a team for its numbers.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
                sliver: SliverGrid(
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 14,
                    crossAxisSpacing: 14,
                    mainAxisExtent: 212 * scale.clamp(1.0, 1.3),
                  ),
                  delegate: SliverChildBuilderDelegate(
                    (context, i) => FadeSlideIn(
                      delay: Duration(milliseconds: 60 * (i < 8 ? i : 8)),
                      child: _TeamCard(
                        rank: i + 1,
                        row: table[i],
                        onTap: () => unawaited(_open(context, i + 1, table[i])),
                      ),
                    ),
                    childCount: table.length,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _open(BuildContext context, int rank, TeamStanding row) async {
    final action = await showModalBottomSheet<_TeamAction>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      builder: (_) => _TeamSheet(rank: rank, row: row),
    );
    if (action == null || !context.mounted) return;
    switch (action) {
      case _TeamAction.seeMatches:
        AppScope.of(context).matches.setTeam(row.team.id);
        Navigator.of(context).pop();
      case _TeamAction.starPlayer:
        final star = SquadSeed.squadFor(row.team).star;
        unawaited(
          Navigator.of(context).pushNamed(AppRoutes.player, arguments: star),
        );
    }
  }
}

class _TeamCard extends StatelessWidget {
  const _TeamCard({required this.rank, required this.row, required this.onTap});

  final int rank;
  final TeamStanding row;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
    return Semantics(
      button: true,
      label: '${row.team.name}, rank $rank, ${row.points} points',
      child: ExcludeSemantics(
        child: Pressable(
          radius: 24,
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: rank == 1
                    ? theme.colorScheme.primary.withValues(alpha: 0.6)
                    : palette.outline,
              ),
            ),
            child: Column(
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: palette.accentSoft,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        '#$rank',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: theme.colorScheme.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const Spacer(),
                    if (rank == 1)
                      Icon(
                        Icons.emoji_events_rounded,
                        size: 20,
                        color: theme.colorScheme.primary,
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                SizedBox.square(
                  dimension: 56,
                  child: TeamCrest(team: row.team),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: Text(
                    row.team.name,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall,
                  ),
                ),
                Text(
                  '${row.points} pts',
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: theme.colorScheme.primary,
                  ),
                ),
                const SizedBox(height: 6),
                FormDots(form: row.form),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TeamSheet extends StatelessWidget {
  const _TeamSheet({required this.rank, required this.row});

  final int rank;
  final TeamStanding row;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
    final formation = SquadSeed.formationOf(row.team);
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Row(
              children: <Widget>[
                SizedBox.square(
                  dimension: 64,
                  child: TeamCrest(team: row.team),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        row.team.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleLarge,
                      ),
                      Text(
                        'Rank #$rank · plays ${formation.name}',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
              decoration: BoxDecoration(
                color: palette.surfaceAlt,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                children: <Widget>[
                  _Cell('P', '${row.played}'),
                  _Cell('W', '${row.won}'),
                  _Cell('D', '${row.drawn}'),
                  _Cell('L', '${row.lost}'),
                  _Cell('GF', '${row.goalsFor}'),
                  _Cell('GA', '${row.goalsAgainst}'),
                  _Cell('Pts', '${row.points}', strong: true),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: <Widget>[
                Text('Last 5', style: theme.textTheme.bodySmall),
                const Spacer(),
                FormDots(form: row.form, letters: true),
              ],
            ),
            const SizedBox(height: 22),
            PrimaryButton(
              label: 'See matches',
              onPressed: () =>
                  Navigator.of(context).pop(_TeamAction.seeMatches),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: OutlinedButton.icon(
                onPressed: () =>
                    Navigator.of(context).pop(_TeamAction.starPlayer),
                icon: const Icon(Icons.star_rounded),
                label: const Text('Star player'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Cell extends StatelessWidget {
  const _Cell(this.label, this.value, {this.strong = false});

  final String label;
  final String value;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: Column(
        children: <Widget>[
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: theme.textTheme.titleMedium?.copyWith(
                color: strong ? theme.colorScheme.primary : null,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(label, style: theme.textTheme.bodySmall),
          ),
        ],
      ),
    );
  }
}
