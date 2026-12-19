import 'dart:async';

import 'package:flutter/material.dart';

import '../../../app/app_scope.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/fade_slide_in.dart';
import '../../../core/widgets/pressable.dart';
import '../../../core/widgets/sub_page.dart';
import '../../matches/domain/team.dart';
import '../domain/player.dart';
import '../domain/squad.dart';

/// The number 10 of every team, best rated first.
class PlayersPage extends StatelessWidget {
  const PlayersPage({super.key});

  @override
  Widget build(BuildContext context) {
    final deps = AppScope.of(context);
    return SubPage(
      title: 'Star Players',
      child: ListenableBuilder(
        listenable: deps.matches,
        builder: (context, _) {
          final teams = deps.matches.teams;
          if (teams.isEmpty) {
            return const EmptyState(
              icon: Icons.person_search_outlined,
              title: 'No players yet',
              message: 'Players appear once the fixtures have loaded.',
            );
          }
          final stars = <({Player player, Team team})>[
            for (final t in teams)
              (player: SquadSeed.squadFor(t).star, team: t),
          ]..sort((a, b) => b.player.rating.compareTo(a.player.rating));
          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            itemCount: stars.length,
            itemBuilder: (context, i) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: FadeSlideIn(
                delay: Duration(milliseconds: 60 * (i < 8 ? i : 8)),
                child: _PlayerRow(
                  player: stars[i].player,
                  team: stars[i].team,
                  onTap: () => unawaited(
                    Navigator.of(
                      context,
                    ).pushNamed(AppRoutes.player, arguments: stars[i].player),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _PlayerRow extends StatelessWidget {
  const _PlayerRow({
    required this.player,
    required this.team,
    required this.onTap,
  });

  final Player player;
  final Team team;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
    return Semantics(
      button: true,
      label:
          '${player.name}, ${team.name}, rating ${player.rating.toStringAsFixed(1)}',
      child: ExcludeSemantics(
        child: Pressable(
          radius: 24,
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: palette.outline),
            ),
            child: Row(
              children: <Widget>[
                Container(
                  width: 54,
                  height: 54,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: <Color>[AppColors.lime, AppColors.mint],
                    ),
                  ),
                  child: Text(
                    '${player.number}',
                    style: const TextStyle(
                      color: Color(0xFF132207),
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        player.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${team.name} · ${player.position.label}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: palette.accentSoft,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Icon(
                        Icons.star_rounded,
                        size: 16,
                        color: theme.colorScheme.primary,
                      ),
                      const SizedBox(width: 3),
                      Text(
                        player.rating.toStringAsFixed(1),
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: theme.colorScheme.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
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
