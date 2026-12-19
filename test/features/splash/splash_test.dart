import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:kickoff/features/splash/splash_scene.dart';
import 'package:kickoff/features/splash/splash_surface.dart';
import 'package:kickoff/features/splash/splash_timeline.dart';

/// Records what the scene draws so tests can check it without a GPU.
class RecordingSurface implements Surface {
  int depth = 0;
  int minDepth = 0;
  int draws = 0;
  int dots = 0;
  final List<double> clipRadii = <double>[];
  final List<String> cachedKeys = <String>[];
  final List<double> allNumbers = <double>[];

  void _n(Iterable<double> values) {
    draws++;
    allNumbers.addAll(values);
  }

  @override
  void save() => depth++;
  @override
  void restore() {
    depth--;
    minDepth = math.min(minDepth, depth);
  }

  @override
  void translate(double dx, double dy) => _n([dx, dy]);
  @override
  void scale(double sx, double sy) => _n([sx, sy]);
  @override
  void rotate(double radians) => _n([radians]);
  @override
  void clipCircle(double cx, double cy, double r) {
    clipRadii.add(r);
    _n([cx, cy, r]);
  }

  @override
  void fillRect(double l, double t, double r, double b, int color) =>
      _n([l, t, r, b]);
  @override
  void fillRectGradient(
    double l,
    double t,
    double r,
    double b,
    double y0,
    double y1,
    List<int> colors,
    List<double> stops,
  ) {
    expect(colors.length, equals(stops.length));
    _n([l, t, r, b, y0, y1]);
  }

  @override
  void fillCircle(double cx, double cy, double r, int color) => _n([cx, cy, r]);
  @override
  void fillCircleRadial(
    double cx,
    double cy,
    double r,
    double fx,
    double fy,
    List<int> colors,
    List<double> stops,
  ) {
    expect(colors.length, equals(stops.length));
    _n([cx, cy, r, fx, fy]);
  }

  @override
  void strokeCircle(double cx, double cy, double r, double width, int color) =>
      _n([cx, cy, r, width]);
  @override
  void fillOval(double l, double t, double r, double b, int color) =>
      _n([l, t, r, b]);
  @override
  void fillRRect(
    double l,
    double t,
    double r,
    double b,
    double radius,
    int color,
  ) => _n([l, t, r, b, radius]);
  @override
  void strokeRRect(
    double l,
    double t,
    double r,
    double b,
    double radius,
    double width,
    int color,
  ) => _n([l, t, r, b, radius, width]);
  @override
  void strokeRect(
    double l,
    double t,
    double r,
    double b,
    double width,
    int color,
  ) => _n([l, t, r, b, width]);
  @override
  void line(
    double x0,
    double y0,
    double x1,
    double y1,
    double width,
    int color,
  ) => _n([x0, y0, x1, y1, width]);
  @override
  void fillPolygon(List<double> xy, int color) {
    expect(xy.length.isEven, isTrue);
    _n(xy);
  }

  @override
  void points(List<double> xy, double diameter, int color) {
    expect(xy.length.isEven, isTrue);
    dots += xy.length ~/ 2;
    draws++;
  }

  @override
  void cached(LayerSpec layer) {
    cachedKeys.add(layer.key);
    draws++;
  }
}

RecordingSurface paintAt(double w, double h, double ms) {
  final s = RecordingSurface();
  SplashScene.paint(s, w, h, ms);
  return s;
}

void main() {
  group('SplashTimeline', () {
    const s0 = 61.0;

    test('camera starts at the cover scale and ends at the stadium scale', () {
      expect(
        SplashTimeline.cameraScale(SplashTimeline.cutMs, s0),
        closeTo(s0, 1e-6),
      );
      expect(
        SplashTimeline.cameraScale(SplashTimeline.zoomEndMs, s0),
        closeTo(SplashTimeline.endScale, 1e-6),
      );
    });

    test(
      'camera only ever zooms out until the reveal, then drifts in slightly',
      () {
        var previous = double.infinity;
        for (
          var ms = SplashTimeline.cutMs;
          ms <= SplashTimeline.zoomEndMs;
          ms += 10
        ) {
          final s = SplashTimeline.cameraScale(ms, s0);
          expect(s, lessThanOrEqualTo(previous + 1e-9));
          previous = s;
        }
        var drift = SplashTimeline.endScale;
        for (
          var ms = SplashTimeline.zoomEndMs;
          ms <= SplashTimeline.totalMs;
          ms += 10
        ) {
          final s = SplashTimeline.cameraScale(ms, s0);
          expect(s, greaterThanOrEqualTo(drift - 1e-9));
          drift = s;
        }
        expect(drift, closeTo(SplashTimeline.driftScale, 1e-6));
      },
    );

    test('ball rotation is continuous at the kick and at the cut', () {
      const e = 0.01;
      for (final t in <double>[
        SplashTimeline.kickMs,
        SplashTimeline.cutMs,
        SplashTimeline.zoomEndMs,
      ]) {
        expect(
          (SplashTimeline.ballRotation(t + e) -
                  SplashTimeline.ballRotation(t - e))
              .abs(),
          lessThan(0.001),
        );
      }
    });

    test('ball rotation comes to rest and stays there', () {
      final a = SplashTimeline.ballRotation(SplashTimeline.zoomEndMs);
      expect(
        SplashTimeline.ballRotation(SplashTimeline.totalMs),
        closeTo(a, 1e-9),
      );
    });

    test('title and tagline progress run from 0 to 1 and tagline is later', () {
      expect(SplashTimeline.titleProgress(0), equals(0));
      expect(SplashTimeline.titleProgress(SplashTimeline.totalMs), equals(1));
      expect(SplashTimeline.taglineProgress(0), equals(0));
      expect(SplashTimeline.taglineProgress(SplashTimeline.totalMs), equals(1));
      expect(
        SplashTimeline.taglineProgress(SplashTimeline.titleStartMs + 100),
        lessThan(
          SplashTimeline.titleProgress(SplashTimeline.titleStartMs + 100),
        ),
      );
    });

    test('the run-up and kick are about half a second longer than before', () {
      expect(SplashTimeline.kickMs, closeTo(513 + 500, 1));
      expect(SplashTimeline.totalMs, closeTo(4200 + 500, 1));
      expect(SplashTimeline.kickMs, lessThan(SplashTimeline.cutMs));
      expect(SplashTimeline.cutMs, lessThan(SplashTimeline.zoomEndMs));
      expect(SplashTimeline.taglineStartMs, lessThan(SplashTimeline.totalMs));
    });

    test('easing helpers stay in range and hit their endpoints', () {
      for (final f in <double Function(double)>[
        smootherStep,
        easeInOutSine,
        easeOutCubic,
      ]) {
        expect(f(-1), closeTo(0, 1e-9));
        expect(f(0), closeTo(0, 1e-9));
        expect(f(1), closeTo(1, 1e-9));
        expect(f(2), closeTo(1, 1e-9));
        expect(f(0.5), greaterThan(0));
        expect(f(0.5), lessThan(1));
      }
    });
  });

  group('SplashScene', () {
    // portrait phones from small to very tall, plus a tablet
    const sizes = <List<double>>[
      [360, 640],
      [411, 915],
      [390, 844],
      [360, 800],
      [768, 1024],
    ];

    test(
      'draws every frame without unbalanced save/restore or bad numbers',
      () {
        for (final size in sizes) {
          for (var ms = 0.0; ms <= SplashTimeline.totalMs; ms += 20) {
            final s = paintAt(size[0], size[1], ms);
            expect(
              s.depth,
              equals(0),
              reason: '${size[0]}x${size[1]} at $ms ms',
            );
            expect(
              s.minDepth,
              equals(0),
              reason: 'restore without save at $ms ms',
            );
            expect(s.draws, greaterThan(0));
            expect(
              s.allNumbers.every((n) => n.isFinite),
              isTrue,
              reason: 'non finite at $ms ms',
            );
          }
        }
      },
    );

    test('the ball covers the whole screen at the moment of the cut', () {
      for (final size in sizes) {
        final k = math.min(
          size[0] / SplashScene.designW,
          size[1] / SplashScene.designH,
        );
        final half =
            math.sqrt(math.pow(size[0] / k, 2) + math.pow(size[1] / k, 2)) / 2;
        final before = paintAt(size[0], size[1], SplashTimeline.cutMs - 0.5);
        final after = paintAt(size[0], size[1], SplashTimeline.cutMs + 0.5);
        expect(
          before.clipRadii.reduce(math.max),
          greaterThanOrEqualTo(half),
          reason: 'scene A ball too small on ${size[0]}x${size[1]}',
        );
        expect(
          after.clipRadii.reduce(math.max),
          greaterThanOrEqualTo(half),
          reason: 'scene B ball too small on ${size[0]}x${size[1]}',
        );
      }
    });

    test('ball size matches on both sides of the cut (no visible jump)', () {
      for (final size in sizes) {
        final before = paintAt(
          size[0],
          size[1],
          SplashTimeline.cutMs - 0.01,
        ).clipRadii.reduce(math.max);
        final after = paintAt(
          size[0],
          size[1],
          SplashTimeline.cutMs + 0.01,
        ).clipRadii.reduce(math.max);
        expect((before - after).abs() / after, lessThan(0.002));
      }
    });

    test('ball grows monotonically while flying at the camera', () {
      var previous = 0.0;
      for (
        var ms = SplashTimeline.kickMs;
        ms < SplashTimeline.cutMs;
        ms += 10
      ) {
        final r = paintAt(360, 640, ms).clipRadii.reduce(math.max);
        expect(r, greaterThanOrEqualTo(previous - 1e-9));
        previous = r;
      }
    });

    test('stands image is only requested once the camera has pulled back', () {
      expect(paintAt(360, 640, SplashTimeline.cutMs + 50).cachedKeys, isEmpty);
      final end = paintAt(360, 640, SplashTimeline.totalMs);
      expect(end.cachedKeys, equals(<String>['stands']));
    });

    test('stands layer draws a full crowd', () {
      final s = RecordingSurface();
      SplashScene.standsLayer.draw(s);
      expect(s.dots, greaterThan(3500));
      expect(s.depth, equals(0));
    });

    test('stands layer bounds enclose the stadium', () {
      const l = SplashScene.standsLayer;
      expect(l.left, lessThan(-306));
      expect(l.right, greaterThan(306));
      expect(l.top, lessThan(-386));
      expect(l.bottom, greaterThan(386));
    });

    test('the striker starts small and far, then grows as he runs in', () {
      final start = SplashScene.strikerScale(0);
      expect(start, lessThan(0.5));
      expect(start, greaterThan(0.3));
      var previous = 0.0;
      for (var ms = 0.0; ms <= SplashTimeline.kickMs; ms += 10) {
        final k = SplashScene.strikerScale(ms);
        expect(k, greaterThanOrEqualTo(previous - 1e-9), reason: 'at $ms ms');
        previous = k;
      }
      expect(SplashScene.strikerScale(SplashTimeline.kickMs), greaterThan(0.9));
      // He keeps still for a moment before setting off.
      expect(SplashScene.strikerScale(100), closeTo(start, 1e-9));
    });

    test('frames are deterministic', () {
      final a = paintAt(360, 640, 2500);
      final b = paintAt(360, 640, 2500);
      expect(a.allNumbers, equals(b.allNumbers));
      expect(a.dots, equals(b.dots));
    });
  });

  group('Argb', () {
    test('rgb sets full alpha', () {
      expect(Argb.rgb(1, 2, 3), equals(0xFF010203));
    });
    test('withAlpha replaces alpha and clamps', () {
      expect(Argb.withAlpha(0xFF336699, 0.5), equals(0x80336699));
      expect(Argb.withAlpha(0xFF336699, 2), equals(0xFF336699));
      expect(Argb.withAlpha(0xFF336699, -1), equals(0x00336699));
    });
    test('scaleAlpha multiplies the existing alpha', () {
      expect(Argb.scaleAlpha(0x80336699, 0.5), equals(0x40336699));
    });
  });
}
