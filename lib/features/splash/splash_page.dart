import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'canvas_surface.dart';
import 'splash_painter.dart';
import 'splash_scene.dart';
import 'splash_timeline.dart';

/// Cinematic start-up screen. Tap anywhere to skip.
///
/// One [AnimationController] drives everything, so the whole sequence stays
/// in lock-step and only a single repaint per frame is needed.
class SplashPage extends StatefulWidget {
  const SplashPage({super.key, required this.onFinished});

  /// Called once when the animation ends or the user taps to skip.
  final VoidCallback onFinished;

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: SplashTimeline.totalMs.round()),
  );
  final LayerCache _cache = LayerCache();
  Timer? _holdTimer;
  bool _finished = false;

  @override
  void initState() {
    super.initState();
    unawaited(_cache.prepare(SplashScene.standsLayer));

    final reduceMotion = WidgetsBinding
        .instance
        .platformDispatcher
        .accessibilityFeatures
        .disableAnimations;
    if (reduceMotion) {
      // Respect the system "reduce motion" setting: show the end frame briefly.
      _controller.value = 1;
      _holdTimer = Timer(const Duration(milliseconds: 900), _finish);
    } else {
      _controller.addStatusListener((status) {
        if (status == AnimationStatus.completed) _finish();
      });
      unawaited(_controller.forward());
    }
  }

  void _finish() {
    if (_finished || !mounted) return;
    _finished = true;
    widget.onFinished();
  }

  @override
  void dispose() {
    _holdTimer?.cancel();
    _controller.dispose();
    _cache.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: Colors.transparent,
      ),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _finish,
        child: ColoredBox(
          color: const Color(0xFF091A10),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final k = math.min(
                constraints.maxWidth / SplashScene.designW,
                constraints.maxHeight / SplashScene.designH,
              );
              return Stack(
                fit: StackFit.expand,
                children: <Widget>[
                  RepaintBoundary(
                    child: SizedBox.expand(
                      child: CustomPaint(
                        painter: SplashPainter(
                          animation: _controller,
                          cache: _cache,
                        ),
                      ),
                    ),
                  ),
                  Center(
                    child: SizedBox(
                      width: SplashScene.designW * k,
                      height: SplashScene.designH * k,
                      child: _Titles(animation: _controller, k: k),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Title and tagline, laid out on the same 720 x 1280 design grid as the scene.
class _Titles extends StatelessWidget {
  const _Titles({required this.animation, required this.k});

  final Animation<double> animation;
  final double k;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'KickOff. Stadium ticket booking.',
      child: ExcludeSemantics(
        child: AnimatedBuilder(
          animation: animation,
          builder: (context, _) {
            final ms = animation.value * SplashTimeline.totalMs;
            final title = SplashTimeline.titleProgress(ms);
            final tagline = SplashTimeline.taglineProgress(ms);
            return Stack(
              children: <Widget>[
                if (title > 0)
                  Align(
                    alignment: const Alignment(0, (120 - 640) / 640),
                    child: _rise(
                      title,
                      Text(
                        'KICKOFF',
                        textScaler: TextScaler.noScaling,
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 108 * k,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 12 * k,
                          color: Colors.white,
                          shadows: <Shadow>[
                            Shadow(
                              color: const Color(0x6E000000),
                              offset: Offset(0, 5 * k),
                              blurRadius: 12 * k,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                if (tagline > 0)
                  Align(
                    alignment: const Alignment(0, (1138 - 640) / 640),
                    child: _rise(
                      tagline,
                      Text(
                        'STADIUM TICKET BOOKING',
                        textScaler: TextScaler.noScaling,
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 28 * k,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 7 * k,
                          color: const Color(0xFFBEE8C8),
                        ),
                      ),
                    ),
                  ),
                if (tagline > 0)
                  Align(
                    alignment: const Alignment(0, (1200 - 640) / 640),
                    child: _rise(
                      tagline,
                      Text(
                        'Pick your seat. Feel the game.',
                        textScaler: TextScaler.noScaling,
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 36 * k,
                          fontWeight: FontWeight.w500,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _rise(double progress, Widget child) {
    return Opacity(
      opacity: progress,
      child: Transform.translate(
        offset: Offset(0, (1 - progress) * 18 * k),
        child: child,
      ),
    );
  }
}
