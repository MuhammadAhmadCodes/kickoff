import 'package:flutter/widgets.dart';

import 'canvas_surface.dart';
import 'splash_scene.dart';
import 'splash_timeline.dart';

/// Paints the splash scene for the current animation time. It repaints only
/// when the controller ticks or a cached layer finishes rendering.
class SplashPainter extends CustomPainter {
  SplashPainter({required this.animation, required this.cache})
    : super(repaint: Listenable.merge(<Listenable>[animation, cache]));

  final Animation<double> animation;
  final LayerCache cache;

  @override
  void paint(Canvas canvas, Size size) {
    SplashScene.paint(
      CanvasSurface(canvas, cache),
      size.width,
      size.height,
      animation.value * SplashTimeline.totalMs,
    );
  }

  @override
  bool shouldRepaint(SplashPainter oldDelegate) {
    return oldDelegate.animation != animation || oldDelegate.cache != cache;
  }
}
