import 'dart:math' as math;

import 'splash_surface.dart';
import 'splash_timeline.dart';

/// The whole start-up animation, drawn through a [Surface].
///
/// Story: a striker kicks a ball straight at the camera. The ball swells to
/// fill the screen, then the camera pulls back from the centre spot until the
/// whole floodlit stadium is revealed.
abstract final class SplashScene {
  /// The scene is designed for a 720 x 1280 portrait canvas and scaled to fit.
  static const double designW = 720;
  static const double designH = 1280;

  static const LayerSpec standsLayer = LayerSpec(
    key: 'stands',
    left: -310,
    top: -390,
    right: 310,
    bottom: 390,
    pixelRatio: 2,
    draw: drawStands,
  );

  static void paint(Surface s, double w, double h, double ms) {
    final k = math.min(w / designW, h / designH);
    final ox = (w - designW * k) / 2;
    final oy = (h - designH * k) / 2;
    final visibleW = w / k;
    final visibleH = h / k;
    final halfDiagonal =
        math.sqrt(visibleW * visibleW + visibleH * visibleH) / 2;
    // Radius at which the ball covers every corner of the screen.
    final coverRadius = halfDiagonal * 1.04;

    s.save();
    s.translate(ox, oy);
    s.scale(k, k);
    if (ms < SplashTimeline.cutMs) {
      _sceneA(s, ms, coverRadius);
    } else {
      _sceneB(s, ms, coverRadius);
    }
    final fade = 1 - clamp01(ms / SplashTimeline.fadeInMs);
    if (fade > 0.002) {
      s.fillRect(-2000, -2000, 2720, 3280, Argb.withAlpha(_dark, fade));
    }
    s.restore();
  }

  // ---------------------------------------------------------------- colours
  static const int _dark = 0xFF091A10;
  static const int _skyTop = 0xFFA8DEC0;
  static const int _skyBottom = 0xFFECF6EA;
  static const int _hillFar = 0xFFB0DAB8;
  static const int _hillNear = 0xFF96CCA0;
  static const int _grassTop = 0xFF64B266;
  static const int _grassBottom = 0xFF247430;
  static const int _shadow = 0xFF1E6226;
  static const int _skin = 0xFFE8B086;
  static const int _jersey = 0xFF1B5E20;
  static const int _shorts = 0xFFF6F6F6;
  static const int _sock = 0xFFF4F8F4;
  static const int _boot = 0xFF1E2226;
  static const int _hair = 0xFF2C201C;

  // ---------------------------------------------------------------- scene A
  static const double _horizon = 900;

  /// Where the ball rests, as the camera sees it. The striker starts far
  /// behind it and runs towards the camera to kick it.
  static const double _ballRestX = 330;
  static const double _ballRestY = 1056;
  static const double _ballRestR = 34;

  /// Distance between the horizon and the ground under something that is at
  /// the ball's depth (depth scale 1).
  static const double _groundGap = 190;

  static void _sceneA(Surface s, double ms, double coverRadius) {
    _drawBackdrop(s, ms);
    _drawBallShadow(s, ms);
    _drawStriker(s, ms);

    final ball = _ballFlight(ms, coverRadius);
    // Expanding ring at the moment of contact.
    final sinceKick = ms - SplashTimeline.kickMs;
    if (sinceKick >= 0 && sinceKick < 210) {
      final f = sinceKick / 210;
      s.strokeCircle(
        _ballRestX + 4,
        _ballRestY + 4,
        30 + 70 * f,
        7 - 5 * f,
        Argb.withAlpha(0xFFFFFFFF, 1 - f),
      );
    }
    _drawBall(s, ball.x, ball.y, ball.r, SplashTimeline.ballRotation(ms));
  }

  static void _drawBallShadow(Surface s, double ms) {
    final fade = 1 - clamp01((ms - SplashTimeline.kickMs) / 160);
    if (fade <= 0) return;
    s.fillOval(
      _ballRestX - 36,
      _ballRestY + _ballRestR - 9,
      _ballRestX + 36,
      _ballRestY + _ballRestR + 9,
      Argb.withAlpha(_shadow, 0.6 * fade),
    );
  }

  static ({double x, double y, double r}) _ballFlight(double ms, double cover) {
    if (ms <= SplashTimeline.kickMs) {
      return (x: _ballRestX, y: _ballRestY, r: _ballRestR);
    }
    final v = clamp01(
      (ms - SplashTimeline.kickMs) /
          (SplashTimeline.cutMs - SplashTimeline.kickMs),
    );
    final q = 1 - (1 - v) * (1 - v);
    const p1x = 350.0;
    const p1y = 780.0;
    const p2x = designW / 2;
    const p2y = designH / 2;
    final x =
        (1 - q) * (1 - q) * _ballRestX + 2 * (1 - q) * q * p1x + q * q * p2x;
    final y =
        (1 - q) * (1 - q) * _ballRestY + 2 * (1 - q) * q * p1y + q * q * p2y;
    final grow = math.pow(v, 1.7).toDouble();
    final r = _ballRestR * math.pow(cover / _ballRestR, grow).toDouble();
    return (x: x, y: y, r: r);
  }

  static final List<({double x, double r})> _farHills = _makeHills(1, 40, 70);
  static final List<({double x, double r})> _nearHills = _makeHills(2, 26, 46);

  static List<({double x, double r})> _makeHills(int seed, int minR, int maxR) {
    final rnd = math.Random(seed * 31 + 3);
    final hills = <({double x, double r})>[];
    var x = -700.0;
    while (x < designW + 700) {
      final r = minR + rnd.nextInt(maxR - minR + 1).toDouble();
      hills.add((x: x, r: r));
      x += r * 1.3;
    }
    return hills;
  }

  static const List<({double x, double y, double s})> _clouds = [
    (x: 150, y: 210, s: 1.0),
    (x: 540, y: 430, s: 0.8),
    (x: 640, y: 150, s: 0.7),
    (x: 60, y: 560, s: 0.6),
  ];

  static void _drawBackdrop(Surface s, double ms) {
    s.fillRectGradient(
      -1500,
      -1500,
      2220,
      _horizon,
      0,
      _horizon,
      const [_skyTop, _skyBottom],
      const [0.0, 1.0],
    );
    s.fillCircleRadial(
      560,
      300,
      280,
      0,
      0,
      const [0x66FFF6C8, 0x00FFF6C8],
      const [0.0, 1.0],
    );

    // Clouds drift slowly to the right.
    final drift = ms * 0.012;
    for (final c in _clouds) {
      for (final p in const [
        (ox: 0.0, oy: 0.0, rx: 90.0, ry: 30.0),
        (ox: -55.0, oy: 12.0, rx: 60.0, ry: 24.0),
        (ox: 60.0, oy: 14.0, rx: 66.0, ry: 24.0),
        (ox: 10.0, oy: -18.0, rx: 60.0, ry: 26.0),
      ]) {
        final cx = c.x + drift * c.s + p.ox * c.s;
        final cy = c.y + p.oy * c.s;
        final rx = p.rx * c.s;
        final ry = p.ry * c.s;
        s.save();
        s.translate(cx, cy);
        s.scale(1, ry / rx);
        s.fillCircleRadial(
          0,
          0,
          rx * 1.25,
          0,
          0,
          const [0xB3FFFFFF, 0x80FFFFFF, 0x00FFFFFF],
          const [0.0, 0.55, 1.0],
        );
        s.restore();
      }
    }

    for (final h in _farHills) {
      s.fillCircle(h.x, _horizon, h.r, _hillFar);
    }
    for (final h in _nearHills) {
      s.fillCircle(h.x, _horizon, h.r, _hillNear);
    }

    s.fillRectGradient(
      -1500,
      _horizon,
      2220,
      2600,
      _horizon,
      designH,
      const [_grassTop, _grassBottom],
      const [0.0, 1.0],
    );
    // Mowing stripes that widen towards the camera.
    var y = _horizon;
    var thickness = 14.0;
    var band = 0;
    while (y < 2600) {
      if (band.isEven) {
        s.fillRect(-1500, y, 2220, y + thickness, 0x14FFFFFF);
      }
      y += thickness;
      thickness *= 1.32;
      band++;
    }
  }

  // ---------------------------------------------------------------- striker
  /// Size of the striker when he starts, 3-4 steps behind the ball.
  static const double _startScale = 0.44;

  /// Size at the moment of the kick: almost the size he would be at the ball.
  static const double _kickScale = 0.96;
  static const double _startX = 392;
  static const double _kickX = 366;

  /// He stands still facing the camera, then sets off.
  static const double _runStartMs = 240;

  /// One full stride (two steps).
  static const double _strideMs = 420;

  /// Standing height of the figure in its own units (feet at 0, head at -566).
  static const double _hipY = -276;
  static const double _shoulderY = -452;

  static List<double> _interp(List<_Key> keys, double ms) {
    if (ms <= keys.first.ms) return keys.first.v;
    for (var i = 1; i < keys.length; i++) {
      final a = keys[i - 1];
      final b = keys[i];
      if (ms <= b.ms) {
        var t = (ms - a.ms) / (b.ms - a.ms);
        switch (b.ease) {
          case _Ease.accelerate:
            t = t * t;
          case _Ease.decelerate:
            t = 1 - (1 - t) * (1 - t);
          case _Ease.smooth:
            t = 0.5 - 0.5 * math.cos(math.pi * t);
        }
        return <double>[
          for (var j = 0; j < a.v.length; j++) lerpDouble(a.v[j], b.v[j], t),
        ];
      }
    }
    return keys.last.v;
  }

  /// Where the striker is at [ms]: apparent size, horizontal position and the
  /// phase of the running stride.
  ///
  /// He runs at a steady speed straight at the camera, so his distance shrinks
  /// linearly and his apparent size grows as 1 / distance: slow at first, then
  /// faster, exactly like a real object coming closer.
  static ({double scale, double x, double phase}) _striker(double ms) {
    final kick = SplashTimeline.kickMs;
    final u = clamp01((ms - _runStartMs) / (kick - _runStartMs));
    const z0 = 1 / _startScale;
    const z1 = 1 / _kickScale;
    var scale = 1 / (z0 + (z1 - z0) * u);
    if (ms > kick) {
      scale += 0.05 * easeOutCubic((ms - kick) / 450);
    }
    final x = lerpDouble(_startX, _kickX, easeInOutSine(u));
    final phase = ms <= _runStartMs
        ? 0.0
        : 2 * math.pi * (ms - _runStartMs) / _strideMs;
    return (scale: scale, x: x, phase: phase);
  }

  /// Apparent size of the striker at [ms] (1 = his size at the ball's depth).
  static double strikerScale(double ms) => _striker(ms).scale;

  /// Joint positions of one leg in figure units: knee, ankle and how much
  /// bigger it is drawn (a leg swung towards the camera looks larger).
  static List<double> _runLeg(double theta, double side) {
    final lift = math.max(0.0, math.sin(theta));
    return <double>[
      side * (34 + 10 * lift),
      -152 - 80 * lift,
      side * (32 + 6 * lift),
      -26 - 112 * lift,
      1 + 0.12 * lift,
    ];
  }

  /// Kick-leg keyframes: [kneeX, kneeY, ankleX, ankleY, size].
  static List<_Key> _kickLegKeys(double footX, double footY) {
    final k = SplashTimeline.kickMs;
    return <_Key>[
      _Key(k - 160, const [-42, -200, -40, -118, 1.0], _Ease.smooth),
      _Key(k, [-50, -158, footX, footY, 1.35], _Ease.accelerate),
      _Key(k + 240, const [-30, -246, -22, -196, 1.7], _Ease.decelerate),
      _Key(k + 520, const [-30, -246, -22, -196, 1.7], _Ease.smooth),
    ];
  }

  /// Arm keyframes while kicking: spread wide for balance.
  /// [elbowX, elbowY, handX, handY] for the viewer's left arm.
  static const List<_Key> _armLeftKick = [
    _Key(0, [-100, -372, -138, -318], _Ease.smooth),
  ];
  static const List<_Key> _armRightKick = [
    _Key(0, [100, -372, 138, -318], _Ease.smooth),
  ];

  static void _drawStriker(Surface s, double ms) {
    final st = _striker(ms);
    final kick = SplashTimeline.kickMs;
    final feetY = _horizon + _groundGap * st.scale;
    final atKick = _striker(kick);
    final kickFeetY = _horizon + _groundGap * atKick.scale;

    // 0 while running, 1 once he is committed to the kick.
    final w = smootherStep((ms - (kick - 420)) / 160);
    // Both feet leave the ground for the last stride before the kick.
    final jumpU = clamp01((ms - (kick - 300)) / 280);
    final jump = math.sin(math.pi * jumpU);

    final run = math.sin(st.phase);
    var bob = -10 * (1 - run.abs());
    if (ms <= _runStartMs) bob = -1.5 * math.sin(ms / 160);
    bob = lerpDouble(bob, 0, w) - 40 * jump;

    // Ground shadow stays on the ground while he jumps.
    s.save();
    s.translate(st.x, feetY);
    s.scale(st.scale, st.scale);
    s.fillOval(-82, -10, 82, 16, Argb.withAlpha(_shadow, 0.55));

    // Legs. The viewer's left leg (side -1) is the kicking leg.
    final legA = _runLeg(st.phase, -1);
    final legB = _runLeg(st.phase + math.pi, 1);
    final plantLift = 0.45 * jump;
    final footTargetX = (_ballRestX + 4 - atKick.x) / atKick.scale;
    final footTargetY = (_ballRestY + 6 - kickFeetY) / atKick.scale;
    final kickPose = _interp(_kickLegKeys(footTargetX, footTargetY), ms);
    final a = <double>[
      for (var i = 0; i < 5; i++) lerpDouble(legA[i], kickPose[i], w),
    ];
    final b = <double>[
      legB[0],
      lerpDouble(legB[1], -152 - 80 * plantLift, w),
      legB[2],
      lerpDouble(legB[3], -26 - 112 * plantLift, w),
      lerpDouble(legB[4], 1 + 0.12 * plantLift, w),
    ];

    // Torso and shorts first, legs on top so a raised knee stays visible.
    _drawTorso(s, bob);
    _drawLeg(s, 30, _hipY + bob, b[0], b[1] + bob * 0.5, b[2], b[3], b[4]);
    _drawLeg(s, -30, _hipY + bob, a[0], a[1] + bob * 0.5, a[2], a[3], a[4]);

    // Arms swing against the legs; they spread out for the kick.
    final qLeft = -run;
    final qRight = run;
    final left = _runArm(-1, qLeft, bob);
    final right = _runArm(1, qRight, bob);
    final kl = _interp(_armLeftKick, 0);
    final kr = _interp(_armRightKick, 0);
    final armL = <double>[
      for (var i = 0; i < 4; i++)
        lerpDouble(left[i], kl[i] + (i.isOdd ? bob : 0), w),
      lerpDouble(left[4], 1.1, w),
    ];
    final armR = <double>[
      for (var i = 0; i < 4; i++)
        lerpDouble(right[i], kr[i] + (i.isOdd ? bob : 0), w),
      lerpDouble(right[4], 1.1, w),
    ];
    _drawArm(s, -70, _shoulderY + 14 + bob, armL);
    _drawArm(s, 70, _shoulderY + 14 + bob, armR);
    _drawHead(s, bob);
    s.restore();
  }

  static void _drawTorso(Surface s, double bob) {
    final sy = _shoulderY + bob;
    final hy = _hipY + bob;
    // Pelvis (shorts) and torso (jersey).
    s.fillPolygon(<double>[
      -58,
      hy - 18,
      58,
      hy - 18,
      62,
      hy + 40,
      -62,
      hy + 40,
    ], _shorts);
    s.fillPolygon(<double>[
      -74,
      sy + 14,
      74,
      sy + 14,
      56,
      hy - 6,
      -56,
      hy - 6,
    ], _jersey);
    s.fillCircle(-68, sy + 24, 30, _jersey);
    s.fillCircle(68, sy + 24, 30, _jersey);
    s.fillRect(-56, sy + 14, 56, sy + 40, _jersey);
    // Hem line, collar and club badge.
    s.line(-52, hy - 12, 52, hy - 12, 6, _sock);
    s.fillPolygon(<double>[-18, sy - 2, 18, sy - 2, 0, sy + 36], _sock);
    s.fillCircle(32, sy + 66, 9, 0xFFE9B949);
  }

  static void _drawHead(Surface s, double bob) {
    final sy = _shoulderY + bob;
    final hy = sy - 70;
    s.line(0, sy + 6, 0, sy - 40, 30, _skin);
    s.fillCircle(-39, hy + 4, 8, _skin);
    s.fillCircle(39, hy + 4, 8, _skin);
    s.fillCircle(0, hy - 6, 44, _hair);
    s.fillCircle(0, hy + 2, 39, _skin);
    s.fillCircle(-14, hy + 4, 4.2, _hair);
    s.fillCircle(14, hy + 4, 4.2, _hair);
    s.line(-12, hy + 24, 12, hy + 24, 3.4, 0xFF9A5A44);
  }

  /// Run-cycle arm: [elbowX, elbowY, handX, handY, size]. [q] is -1 for the
  /// arm swung back and +1 for the arm swung forward (hand rises to the chest).
  static List<double> _runArm(double side, double q, double bob) {
    final fwd = math.max(0.0, q);
    final ex = side * (80 - 4 * fwd);
    final ey = _shoulderY + 14 + 80 - 18 * fwd + bob;
    return <double>[
      ex,
      ey,
      ex - side * 36 * fwd + side * 4,
      ey + 70 - 125 * fwd,
      1 + 0.15 * fwd,
    ];
  }

  static void _drawArm(Surface s, double sx, double sy, List<double> j) {
    final ex = j[0];
    final ey = j[1];
    final hx = j[2];
    final hy = j[3];
    final size = j[4];
    s.line(sx, sy, ex, ey, 34, _skin);
    s.line(sx, sy, sx + (ex - sx) * 0.5, sy + (ey - sy) * 0.5, 44, _jersey);
    s.line(ex, ey, hx, hy, 28 * size, _skin);
    s.fillCircle(hx, hy, 16 * size, _skin);
  }

  static void _drawLeg(
    Surface s,
    double hx,
    double hy,
    double kx,
    double ky,
    double fx,
    double fy,
    double size,
  ) {
    s.line(hx, hy, kx, ky, 58 * size, _skin);
    s.line(
      hx,
      hy,
      hx + (kx - hx) * 0.62,
      hy + (ky - hy) * 0.62,
      72 * size,
      _shorts,
    );
    s.line(kx, ky, fx, fy, 44 * size, _skin);
    final sx = kx + (fx - kx) * 0.38;
    final sy = ky + (fy - ky) * 0.38;
    s.line(sx, sy, fx, fy, 47 * size, _sock);
    _band(s, kx, ky, fx, fy, 0.36, 0.46, 49 * size, _jersey);
    // Boot, seen from the front.
    s.fillOval(
      fx - 30 * size,
      fy - 2 * size,
      fx + 30 * size,
      fy + 32 * size,
      _boot,
    );
    s.fillOval(
      fx - 18 * size,
      fy + 2 * size,
      fx + 18 * size,
      fy + 14 * size,
      0xFF3C4650,
    );
  }

  /// A flat-ended band across the limb between fractions [t0] and [t1].
  static void _band(
    Surface s,
    double x0,
    double y0,
    double x1,
    double y1,
    double t0,
    double t1,
    double width,
    int color,
  ) {
    final dx = x1 - x0;
    final dy = y1 - y0;
    final len = math.sqrt(dx * dx + dy * dy);
    if (len < 1e-6) return;
    final nx = -dy / len * width / 2;
    final ny = dx / len * width / 2;
    final ax = x0 + dx * t0;
    final ay = y0 + dy * t0;
    final bx = x0 + dx * t1;
    final by = y0 + dy * t1;
    s.fillPolygon(<double>[
      ax + nx,
      ay + ny,
      bx + nx,
      by + ny,
      bx - nx,
      by - ny,
      ax - nx,
      ay - ny,
    ], color);
  }

  // ------------------------------------------------------------------- ball
  static const int _patch = 0xFF1A2620;
  static const int _seam = 0xFF6E7A74;

  static List<double> _pentagon(double cx, double cy, double rad, double ang) {
    return <double>[
      for (var k = 0; k < 5; k++) ...[
        cx + rad * math.cos(ang + k * 2 * math.pi / 5),
        cy + rad * math.sin(ang + k * 2 * math.pi / 5),
      ],
    ];
  }

  static void _drawBall(Surface s, double cx, double cy, double r, double rot) {
    s.save();
    s.clipCircle(cx, cy, r);
    s.fillCircleRadial(
      cx,
      cy,
      r,
      -0.35,
      -0.40,
      const [0xFFFFFFFF, 0xFFF1F5F2, 0xFFCDD6D0],
      const [0.0, 0.6, 1.0],
    );
    final seam = math.max(1.0, r * 0.02);
    s.fillPolygon(_pentagon(cx, cy, 0.30 * r, rot), _patch);
    for (var k = 0; k < 5; k++) {
      final a = rot + k * 2 * math.pi / 5;
      s.line(
        cx + 0.30 * r * math.cos(a),
        cy + 0.30 * r * math.sin(a),
        cx + 0.60 * r * math.cos(a),
        cy + 0.60 * r * math.sin(a),
        seam,
        _seam,
      );
      s.fillPolygon(
        _pentagon(
          cx + 0.88 * r * math.cos(a),
          cy + 0.88 * r * math.sin(a),
          0.28 * r,
          a + math.pi,
        ),
        _patch,
      );
      final b = a + math.pi / 5;
      s.line(
        cx + 0.62 * r * math.cos(b),
        cy + 0.62 * r * math.sin(b),
        cx + 0.80 * r * math.cos(b),
        cy + 0.80 * r * math.sin(b),
        seam,
        _seam,
      );
    }
    // Sphere shading: darker towards the edge, plus a soft highlight.
    s.fillCircleRadial(
      cx,
      cy,
      r,
      0,
      0,
      const [0x00000000, 0x00000000, 0x4D000000],
      const [0.0, 0.55, 1.0],
    );
    s.fillCircleRadial(
      cx - r * 0.35,
      cy - r * 0.40,
      r * 0.5,
      0,
      0,
      const [0x66FFFFFF, 0x00FFFFFF],
      const [0.0, 1.0],
    );
    s.restore();
  }

  // ---------------------------------------------------------------- scene B
  static const double _cx = designW / 2;
  static const double _cy = designH / 2;

  static void _sceneB(Surface s, double ms, double coverRadius) {
    final startScale = coverRadius / SplashTimeline.ballWorldRadius;
    final scale = SplashTimeline.cameraScale(ms, startScale);

    s.fillRect(-2000, -2000, 2720, 3280, _dark);

    s.save();
    s.translate(_cx, _cy);
    s.scale(scale, scale);
    // The stands are off-screen while we are zoomed in, so skip them.
    if (scale < 3.5) s.cached(standsLayer);
    _drawPitch(s);
    s.restore();

    final ballR = SplashTimeline.ballWorldRadius * scale;
    if (ballR < 140) {
      s.fillCircleRadial(
        _cx + ballR * 0.12,
        _cy + ballR * 0.2,
        ballR * 1.9,
        0,
        0,
        const [0x66081E10, 0x33081E10, 0x00081E10],
        const [0.0, 0.5, 1.0],
      );
    }
    _drawBall(s, _cx, _cy, ballR, SplashTimeline.ballRotation(ms));

    // Vignette closes in while the camera pulls back.
    final u =
        (ms - SplashTimeline.cutMs) /
        (SplashTimeline.zoomEndMs - SplashTimeline.cutMs);
    final vf = ms >= SplashTimeline.zoomEndMs
        ? 1.0
        : smootherStep((u - 0.1) / 0.9);
    if (vf > 0.01) {
      s.fillCircleRadial(
        _cx,
        _cy,
        coverRadius * 1.1,
        0,
        0,
        [0x00000000, 0x00000000, Argb.withAlpha(0xFF000000, 0.72 * vf)],
        const [0.0, 0.45, 1.0],
      );
    }

    _drawFloodlights(s, ms, scale);
  }

  static void _drawFloodlights(Surface s, double ms, double scale) {
    const corners = [(-1.0, -1.0), (1.0, -1.0), (-1.0, 1.0), (1.0, 1.0)];
    for (var j = 0; j < corners.length; j++) {
      final t = ms - (2500 + 120.0 * j);
      if (t < 0) continue;
      var f = clamp01(t / 200);
      // Quick flicker as each light warms up.
      if (t < 240 && (t % 120) < 60) f *= 0.45;
      final x = _cx + corners[j].$1 * 300 * scale;
      final y = _cy + corners[j].$2 * 380 * scale;
      s.fillCircleRadial(
        x,
        y,
        230,
        0,
        0,
        [
          Argb.withAlpha(0xFFFFF6DC, 0.95 * f),
          Argb.withAlpha(0xFFFFF6DC, 0.32 * f),
          Argb.withAlpha(0xFFFFF6DC, 0),
        ],
        const [0.0, 0.3, 1.0],
      );
    }
  }

  // ------------------------------------------------------------------ pitch
  static const int _pitchBase = 0xFF326C3F;
  static const int _stripeA = 0xFF4EAC56;
  static const int _stripeB = 0xFF5AB861;
  static const int _pitchLine = 0xFFF0F8F0;
  static const int _pitchLineSoft = 0xFFE1EEE4;

  static void _drawPitch(Surface s) {
    s.fillRRect(-170, -250, 170, 250, 30, _pitchBase);
    for (var b = 0; b < 20; b++) {
      final y0 = -230.0 + 23 * b;
      s.fillRect(-150, y0, 150, y0 + 23, b.isEven ? _stripeA : _stripeB);
    }
    const w = 1.6;
    s.strokeRect(-135, -215, 135, 215, w, _pitchLine);
    s.line(-135, 0, 135, 0, w, _pitchLine);
    s.strokeCircle(0, 0, 30, w, _pitchLine);
    s.fillCircle(0, 0, 2.4, _pitchLine);
    for (final sgn in const [-1.0, 1.0]) {
      s.strokeRect(
        -50,
        _lo(sgn * 215, sgn * 175),
        50,
        _hi(sgn * 215, sgn * 175),
        w,
        _pitchLine,
      );
      s.strokeRect(
        -22,
        _lo(sgn * 215, sgn * 201),
        22,
        _hi(sgn * 215, sgn * 201),
        w,
        _pitchLine,
      );
      s.strokeRect(
        -18,
        _lo(sgn * 229, sgn * 215),
        18,
        _hi(sgn * 229, sgn * 215),
        1.0,
        _pitchLineSoft,
      );
    }
  }

  static double _lo(double a, double b) => math.min(a, b);
  static double _hi(double a, double b) => math.max(a, b);

  // ----------------------------------------------------------------- stands
  static const List<({int color, double weight})> _crowd = [
    (color: 0xFFF0F4F0, weight: 0.22),
    (color: 0xFFA5D6A7, weight: 0.25),
    (color: 0xFF66BB6A, weight: 0.22),
    (color: 0xFFFFECA0, weight: 0.08),
    (color: 0xFF80CBC4, weight: 0.08),
    (color: 0xFF3C824B, weight: 0.15),
  ];

  /// The stadium bowl: stand rings, thousands of spectators and aisles.
  /// Rendered once into an image by the surface and reused every frame.
  static void drawStands(Surface s) {
    s.fillRRect(-306, -386, 306, 386, 164, 0xFF0E2819);
    for (var j = 10; j >= 1; j--) {
      final hx = 172.0 + 12 * j;
      final hy = 252.0 + 12 * j;
      s.fillRRect(
        -hx,
        -hy,
        hx,
        hy,
        30.0 + 12 * j,
        j.isEven ? 0xFF215A34 : 0xFF1C4E2D,
      );
    }

    final rnd = math.Random(7);
    final buckets = <int, List<double>>{
      for (final c in _crowd) c.color: <double>[],
    };
    for (var j = 1; j <= 10; j++) {
      final pts = _roundedRectPoints(
        172.0 + 12 * (j - 0.5),
        252.0 + 12 * (j - 0.5),
        30.0 + 12 * (j - 0.5),
        5,
      );
      for (var i = 0; i < pts.length; i += 2) {
        var roll = rnd.nextDouble();
        var chosen = _crowd.last.color;
        for (final c in _crowd) {
          if (roll < c.weight) {
            chosen = c.color;
            break;
          }
          roll -= c.weight;
        }
        buckets[chosen]!
          ..add(pts[i] + rnd.nextDouble() - 0.5)
          ..add(pts[i + 1] + rnd.nextDouble() - 0.5);
      }
    }
    for (final entry in buckets.entries) {
      s.points(entry.value, 3.6, entry.key);
    }

    const aisle = 0xFF0E2819;
    for (final x in const [-120.0, -60.0, 0.0, 60.0, 120.0]) {
      for (final sgn in const [-1.0, 1.0]) {
        s.line(x, sgn * 252, x, sgn * 372, 4, aisle);
      }
    }
    for (final y in const [-180.0, -120.0, -60.0, 0.0, 60.0, 120.0, 180.0]) {
      for (final sgn in const [-1.0, 1.0]) {
        s.line(sgn * 172, y, sgn * 292, y, 4, aisle);
      }
    }
    s.strokeRRect(-294, -374, 294, 374, 152, 4, 0xFFD6ECDC);
    s.strokeRRect(-173, -253, 173, 253, 31, 3, 0xFFC4E4CE);
  }

  static List<double> _roundedRectPoints(
    double hx,
    double hy,
    double rad,
    double step,
  ) {
    final pts = <double>[];
    void seg(double x0, double y0, double x1, double y1) {
      final len = math.sqrt((x1 - x0) * (x1 - x0) + (y1 - y0) * (y1 - y0));
      final n = math.max(1, (len / step).floor());
      for (var k = 0; k < n; k++) {
        final t = k / n;
        pts
          ..add(x0 + (x1 - x0) * t)
          ..add(y0 + (y1 - y0) * t);
      }
    }

    void arc(double cx, double cy, double a0, double a1) {
      final len = (a1 - a0).abs() * math.pi / 180 * rad;
      final n = math.max(1, (len / step).floor());
      for (var k = 0; k < n; k++) {
        final a = (a0 + (a1 - a0) * k / n) * math.pi / 180;
        pts
          ..add(cx + rad * math.cos(a))
          ..add(cy + rad * math.sin(a));
      }
    }

    seg(-(hx - rad), -hy, hx - rad, -hy);
    arc(hx - rad, -hy + rad, -90, 0);
    seg(hx, -(hy - rad), hx, hy - rad);
    arc(hx - rad, hy - rad, 0, 90);
    seg(hx - rad, hy, -(hx - rad), hy);
    arc(-(hx - rad), hy - rad, 90, 180);
    seg(-hx, hy - rad, -hx, -(hy - rad));
    arc(-(hx - rad), -(hy - rad), 180, 270);
    return pts;
  }
}

enum _Ease { smooth, accelerate, decelerate }

class _Key {
  const _Key(this.ms, this.v, this.ease);
  final double ms;
  final List<double> v;
  final _Ease ease;
}
