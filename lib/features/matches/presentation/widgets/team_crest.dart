import 'package:flutter/material.dart';

import '../../domain/team.dart';

/// Round team badge with the team's initials. It fills whatever square space
/// it is given, so it can be shared between a small card and a large header.
class TeamCrest extends StatelessWidget {
  const TeamCrest({super.key, required this.team});

  final Team team;

  @override
  Widget build(BuildContext context) {
    final color = Color(team.colorValue);
    // Material keeps text style correct while the crest flies in a Hero.
    return Material(
      type: MaterialType.transparency,
      child: AspectRatio(
        aspectRatio: 1,
        child: DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: <Color>[color, Color.lerp(color, Colors.black, 0.28)!],
            ),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: color.withValues(alpha: 0.35),
                blurRadius: 14,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Center(
            child: FractionallySizedBox(
              widthFactor: 0.5,
              heightFactor: 0.5,
              child: FittedBox(
                child: Text(
                  team.initials,
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
