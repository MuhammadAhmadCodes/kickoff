import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_palette.dart';

/// Soft vertical gradient with two faint glowing orbs. Put a transparent
/// `Scaffold` on top of it. The orbs sit in a [RepaintBoundary] so they are
/// painted once and never repainted while the content above animates.
class GradientBackground extends StatelessWidget {
  const GradientBackground({
    super.key,
    required this.child,
    this.showOrbs = true,
  });

  final Widget child;
  final bool showOrbs;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final overlay =
        (dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark)
            .copyWith(
              statusBarColor: Colors.transparent,
              systemNavigationBarColor: Colors.transparent,
            );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlay,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: <Color>[palette.backgroundTop, palette.backgroundBottom],
          ),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: <Widget>[
            if (showOrbs) ...<Widget>[
              Positioned(
                top: -130,
                right: -100,
                child: _Orb(size: 340, color: palette.accent, strength: 0.20),
              ),
              Positioned(
                bottom: -150,
                left: -120,
                child: _Orb(
                  size: 380,
                  color: Theme.of(context).colorScheme.primary,
                  strength: 0.16,
                ),
              ),
            ],
            child,
          ],
        ),
      ),
    );
  }
}

class _Orb extends StatelessWidget {
  const _Orb({required this.size, required this.color, required this.strength});

  final double size;
  final Color color;
  final double strength;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: RepaintBoundary(
        child: SizedBox(
          width: size,
          height: size,
          child: DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: <Color>[
                  color.withValues(alpha: strength),
                  color.withValues(alpha: 0),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
