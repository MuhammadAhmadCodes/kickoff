import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/pressable.dart';
import '../../domain/football_match.dart';
import '../../domain/team.dart';
import 'team_crest.dart';

/// Hero tag shared by the card crests and the details page header.
String crestHeroTag(String matchId, {required bool home}) {
  return 'crest-$matchId-${home ? 'home' : 'away'}';
}

class MatchCard extends StatelessWidget {
  const MatchCard({
    super.key,
    required this.match,
    required this.now,
    required this.onTap,
    this.heroes = true,
  });

  final FootballMatch match;
  final DateTime now;
  final VoidCallback onTap;

  /// Turn off when the same match appears twice on one screen (tags must be unique).
  final bool heroes;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
    final dark = theme.brightness == Brightness.dark;

    return Semantics(
      button: true,
      label:
          '${match.title}, ${Fmt.dateTime(match.kickoff)}, from ${Fmt.money(match.startingPrice)}',
      child: ExcludeSemantics(
        child: Pressable(
          onTap: onTap,
          radius: 26,
          child: Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              borderRadius: BorderRadius.circular(26),
              border: Border.all(color: palette.outline),
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: palette.shadow,
                  blurRadius: 24,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              children: <Widget>[
                Row(
                  children: <Widget>[
                    _Pill(
                      text: match.competition,
                      background: palette.accentSoft,
                      foreground: dark
                          ? AppColors.lime
                          : const Color(0xFF3C6410),
                    ),
                    const Spacer(),
                    Icon(
                      Icons.schedule_rounded,
                      size: 16,
                      color: palette.muted,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'in ${Fmt.countdown(match.timeUntilKickoff(now))}',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Expanded(
                      child: _TeamColumn(
                        team: match.home,
                        heroTag: heroes
                            ? crestHeroTag(match.id, home: true)
                            : null,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(top: 18),
                      child: Text(
                        'VS',
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: palette.muted,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.5,
                        ),
                      ),
                    ),
                    Expanded(
                      child: _TeamColumn(
                        team: match.away,
                        heroTag: heroes
                            ? crestHeroTag(match.id, home: false)
                            : null,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Divider(color: palette.outline),
                const SizedBox(height: 14),
                Row(
                  children: <Widget>[
                    Icon(Icons.event_rounded, size: 18, color: palette.muted),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        Fmt.dateTime(match.kickoff),
                        style: theme.textTheme.bodySmall,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: <Widget>[
                        Text('From', style: theme.textTheme.bodySmall),
                        Text(
                          Fmt.money(match.startingPrice),
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: theme.colorScheme.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TeamColumn extends StatelessWidget {
  const _TeamColumn({required this.team, required this.heroTag});

  final Team team;
  final String? heroTag;

  @override
  Widget build(BuildContext context) {
    final crest = TeamCrest(team: team);
    return Column(
      children: <Widget>[
        SizedBox.square(
          dimension: 60,
          child: heroTag == null ? crest : Hero(tag: heroTag!, child: crest),
        ),
        const SizedBox(height: 10),
        Text(
          team.name,
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.labelLarge,
        ),
      ],
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({
    required this.text,
    required this.background,
    required this.foreground,
  });

  final String text;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: foreground,
        ),
      ),
    );
  }
}
