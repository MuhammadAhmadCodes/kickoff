import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/routing/app_routes.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/widgets/pressable.dart';

/// Three shortcut tiles on the dashboard: Top Teams, Star Players, Fan Leaders.
class ExploreRow extends StatelessWidget {
  const ExploreRow({super.key});

  @override
  Widget build(BuildContext context) {
    return const Row(
      children: <Widget>[
        Expanded(
          child: _Tile(
            icon: Icons.emoji_events_rounded,
            label: 'Top Teams',
            route: AppRoutes.topTeams,
          ),
        ),
        SizedBox(width: 12),
        Expanded(
          child: _Tile(
            icon: Icons.person_search_rounded,
            label: 'Players',
            route: AppRoutes.players,
          ),
        ),
        SizedBox(width: 12),
        Expanded(
          child: _Tile(
            icon: Icons.leaderboard_rounded,
            label: 'Leaders',
            route: AppRoutes.leaders,
          ),
        ),
      ],
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({required this.icon, required this.label, required this.route});

  final IconData icon;
  final String label;
  final String route;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
    return Semantics(
      button: true,
      label: label,
      child: ExcludeSemantics(
        child: Pressable(
          radius: 20,
          onTap: () => unawaited(Navigator.of(context).pushNamed(route)),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: palette.outline),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: palette.accentSoft,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, size: 22, color: theme.colorScheme.primary),
                ),
                const SizedBox(height: 8),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(label, style: theme.textTheme.titleSmall),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
