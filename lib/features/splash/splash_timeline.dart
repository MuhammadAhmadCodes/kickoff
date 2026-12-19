import 'dart:math' as math;

double clamp01(double v) => v < 0 ? 0 : (v > 1 ? 1 : v);

double lerpDouble(double a, double b, double t) => a + (b - a) * t;

/// Very gentle ease with zero velocity and acceleration at both ends.
double smootherStep(double x) {
  final t = clamp01(x);
  return t * t * t * (t * (t * 6 - 15) + 10);
}

double easeInOutSine(double x) => 0.5 - 0.5 * math.cos(math.pi * clamp01(x));

double easeOutCubic(double x) {
  final t = 1 - clamp01(x);
  return 1 - t * t * t;
}

/// All timing for the start-up animation, in milliseconds.
///
/// 0.00 s  fade in from dark; the striker stands far back, facing the camera
/// 0.24 s  he sets off and runs at the camera, growing as he gets closer
/// 1.01 s  the kick (foot meets ball)
/// 1.01-1.80 s  the ball flies at the camera and fills the screen
/// 1.80 s  hard cut to the pitch (invisible: the ball covers everything)
/// 1.80-3.70 s  camera pulls back from the centre spot to the full stadium
/// 2.90 s  title, tagline and floodlights come on
/// 4.70 s  finished, app moves on
abstract final class SplashTimeline {
  static const double totalMs = 4700;
  static const double fadeInMs = 320;
  static const double kickMs = 1013;
  static const double cutMs = 1800;
  static const double zoomEndMs = 3700;

  static const double titleStartMs = 2900;
  static const double taglineStartMs = 3150;
  static const double textDurationMs = 650;

  /// World units: the ball has this radius, the pitch is 300 x 430.
  static const double ballWorldRadius = 12;

  /// Camera scale (screen px per world unit) once the stadium is revealed.
  static const double endScale = 1.10;
  static const double driftScale = 1.14;

  static double titleProgress(double ms) =>
      easeOutCubic((ms - titleStartMs) / textDurationMs);

  static double taglineProgress(double ms) =>
      easeOutCubic((ms - taglineStartMs) / textDurationMs);

  /// Camera scale for the stadium scene. [startScale] is the scale at which
  /// the ball exactly covers the screen.
  static double cameraScale(double ms, double startScale) {
    if (ms <= zoomEndMs) {
      final e = smootherStep((ms - cutMs) / (zoomEndMs - cutMs));
      return startScale * math.pow(endScale / startScale, e).toDouble();
    }
    final t = (ms - zoomEndMs) / (totalMs - zoomEndMs);
    return lerpDouble(endScale, driftScale, easeInOutSine(t));
  }

  static const double _spin = -0.00386; // radians per millisecond at the kick

  /// Ball rotation. Continuous across the cut and eases to a stop.
  static double ballRotation(double ms) {
    if (ms <= kickMs) return 0;
    if (ms <= cutMs) return _spin * (ms - kickMs);
    final atCut = _spin * (cutMs - kickMs);
    final span = zoomEndMs - cutMs;
    final u = clamp01((ms - cutMs) / span);
    return atCut + _spin * span * (u - u * u + u * u * u / 3);
  }
}
