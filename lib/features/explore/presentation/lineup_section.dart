import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/routing/app_routes.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/widgets/hover_lift.dart';
import '../../../core/widgets/pressable.dart';
import '../../matches/domain/football_match.dart';
import '../../matches/domain/team.dart';
import '../../matches/presentation/widgets/team_crest.dart';
import '../domain/squad.dart';
import 'widgets/lineup_pitch.dart';

/// "Predicted line-ups" card for the match details page: pick a side and see
/// its eleven on a pitch. Tapping a player opens his profile.
class LineupSection extends StatefulWidget {
  const LineupSection({super.key, required this.match});

  final FootballMatch match;

  @override
  State<LineupSection> createState() => _LineupSectionState();
}

class _LineupSectionState extends State<LineupSection> {
  bool _home = true;

  late final Squad _homeSquad = SquadSeed.squadFor(widget.match.home);
  late final Squad _awaySquad = SquadSeed.squadFor(widget.match.away);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
    final squad = _home ? _homeSquad : _awaySquad;
    return HoverLift(
      radius: 24,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: palette.outline),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    'Predicted line-ups',
                    style: theme.textTheme.titleMedium,
                  ),
                ),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  child: Container(
                    key: ValueKey<String>(squad.formation.name),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: palette.accentSoft,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      squad.formation.name,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: theme.colorScheme.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: <Widget>[
                Expanded(
                  child: _TeamToggle(
                    team: widget.match.home,
                    selected: _home,
                    onTap: () => setState(() => _home = true),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _TeamToggle(
                    team: widget.match.away,
                    selected: !_home,
                    onTap: () => setState(() => _home = false),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 260),
              child: KeyedSubtree(
                key: ValueKey<String>(squad.team.id),
                child: LineupPitch(
                  squad: squad,
                  onPlayerTap: (player) => unawaited(
                    Navigator.of(
                      context,
                    ).pushNamed(AppRoutes.player, arguments: player),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Tap a player to see his profile. Number 10 is the team’s star.',
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

class _TeamToggle extends StatelessWidget {
  const _TeamToggle({
    required this.team,
    required this.selected,
    required this.onTap,
  });

  final Team team;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
    return Semantics(
      button: true,
      selected: selected,
      label: '${team.name} line-up',
      child: ExcludeSemantics(
        child: Pressable(
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOut,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            decoration: BoxDecoration(
              color: selected ? palette.accentSoft : palette.surfaceAlt,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: selected
                    ? theme.colorScheme.primary
                    : Colors.transparent,
              ),
            ),
            child: Row(
              children: <Widget>[
                SizedBox.square(dimension: 22, child: TeamCrest(team: team)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    team.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelLarge?.copyWith(
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    ),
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
