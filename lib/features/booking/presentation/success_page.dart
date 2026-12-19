import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/routing/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/fade_slide_in.dart';
import '../../../core/widgets/gradient_background.dart';
import '../../../core/widgets/primary_button.dart';
import '../domain/booking.dart';
import '../../../core/widgets/hover_lift.dart';

/// Shown after a successful payment: animated tick, confetti and the booking.
class SuccessPage extends StatefulWidget {
  const SuccessPage({super.key, required this.booking});

  final Booking booking;

  @override
  State<SuccessPage> createState() => _SuccessPageState();
}

class _SuccessPageState extends State<SuccessPage>
    with TickerProviderStateMixin {
  late final AnimationController _check = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );
  late final AnimationController _confetti = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2800),
  );
  late final CurvedAnimation _circle = CurvedAnimation(
    parent: _check,
    curve: const Interval(0, 0.5, curve: Curves.easeOutBack),
  );
  late final CurvedAnimation _tick = CurvedAnimation(
    parent: _check,
    curve: const Interval(0.4, 0.9, curve: Curves.easeOutCubic),
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    unawaited(HapticFeedback.heavyImpact());
    if (MediaQuery.disableAnimationsOf(context)) {
      _check.value = 1;
      _confetti.value = 1;
    } else {
      unawaited(_check.forward());
      unawaited(_confetti.forward());
    }
  }

  @override
  void dispose() {
    _circle.dispose();
    _tick.dispose();
    _check.dispose();
    _confetti.dispose();
    super.dispose();
  }

  void _goHome(int tab) {
    unawaited(
      Navigator.of(context).pushNamedAndRemoveUntil(
        AppRoutes.home,
        (route) => false,
        arguments: tab,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
    final booking = widget.booking;
    final match = booking.match;
    final topInset = MediaQuery.paddingOf(context).top;

    return PopScope(
      // The checkout page is gone; going back means going home.
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _goHome(0);
      },
      child: GradientBackground(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          body: Stack(
            children: <Widget>[
              ListView(
                padding: EdgeInsets.fromLTRB(24, topInset + 32, 24, 24),
                children: <Widget>[
                  Center(
                    child: SizedBox.square(
                      dimension: 112,
                      child: AnimatedBuilder(
                        animation: _check,
                        builder: (context, _) => Transform.scale(
                          scale: _circle.value.clamp(0.0, 1.2),
                          child: DecoratedBox(
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: AppColors.heroGradient,
                              ),
                            ),
                            child: CustomPaint(
                              painter: _TickPainter(_tick.value),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  FadeSlideIn(
                    delay: const Duration(milliseconds: 700),
                    child: Text(
                      'Booking confirmed!',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.headlineMedium,
                    ),
                  ),
                  const SizedBox(height: 6),
                  FadeSlideIn(
                    delay: const Duration(milliseconds: 800),
                    child: Text(
                      'Your tickets are ready. See you at the stadium.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
                  const SizedBox(height: 28),
                  FadeSlideIn(
                    delay: const Duration(milliseconds: 950),
                    child: HoverLift(
                      radius: 26,
                      child: Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surface,
                          borderRadius: BorderRadius.circular(26),
                          border: Border.all(color: palette.outline),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              'Booking reference',
                              style: theme.textTheme.bodySmall,
                            ),
                            const SizedBox(height: 2),
                            Semantics(
                              label:
                                  'Booking reference ${booking.id.split('').join(' ')}',
                              child: ExcludeSemantics(
                                child: Text(
                                  booking.id,
                                  style: theme.textTheme.headlineMedium
                                      ?.copyWith(
                                        letterSpacing: 3,
                                        color: theme.colorScheme.primary,
                                      ),
                                ),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              child: Divider(height: 1, color: palette.outline),
                            ),
                            Text(
                              match.title,
                              style: theme.textTheme.titleMedium,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${Fmt.dateTime(match.kickoff)} · ${match.venue}',
                              style: theme.textTheme.bodySmall,
                            ),
                            const SizedBox(height: 14),
                            Text(
                              booking.seatCount == 1
                                  ? '1 seat'
                                  : '${booking.seatCount} seats',
                              style: theme.textTheme.bodySmall,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              booking.seatLabels.join(', '),
                              style: theme.textTheme.titleMedium,
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              child: Divider(height: 1, color: palette.outline),
                            ),
                            Row(
                              children: <Widget>[
                                Text('Paid', style: theme.textTheme.bodySmall),
                                const Spacer(),
                                Text(
                                  '${booking.cardBrand.label} •••• ${booking.cardLast4}',
                                  style: theme.textTheme.bodySmall,
                                ),
                                const SizedBox(width: 12),
                                Text(
                                  Fmt.money(booking.total),
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    color: theme.colorScheme.primary,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 28),
                  FadeSlideIn(
                    delay: const Duration(milliseconds: 1100),
                    child: PrimaryButton(
                      label: 'View my tickets',
                      icon: Icons.confirmation_number_rounded,
                      onPressed: () => _goHome(1),
                    ),
                  ),
                  const SizedBox(height: 8),
                  FadeSlideIn(
                    delay: const Duration(milliseconds: 1200),
                    child: TextButton(
                      onPressed: () => _goHome(0),
                      child: const Text('Back to matches'),
                    ),
                  ),
                ],
              ),
              Positioned.fill(
                child: IgnorePointer(
                  child: RepaintBoundary(
                    child: CustomPaint(
                      painter: _ConfettiPainter(
                        progress: _confetti,
                        origin: Offset(
                          MediaQuery.sizeOf(context).width / 2,
                          topInset + 32 + 56,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// White tick that draws itself as [progress] goes from 0 to 1.
class _TickPainter extends CustomPainter {
  _TickPainter(this.progress);

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0) return;
    final w = size.width;
    final path = Path()
      ..moveTo(w * 0.29, w * 0.53)
      ..lineTo(w * 0.44, w * 0.67)
      ..lineTo(w * 0.72, w * 0.36);
    final paint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.085
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    for (final metric in path.computeMetrics()) {
      canvas.drawPath(
        metric.extractPath(0, metric.length * progress.clamp(0.0, 1.0)),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _TickPainter old) => old.progress != progress;
}

/// One-shot confetti burst from [origin]. Particles are fixed (seeded), so it
/// looks the same every time and costs almost nothing per frame.
class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter({required this.progress, required this.origin})
    : super(repaint: progress) {
    final random = math.Random(11);
    const colors = <Color>[
      AppColors.gold,
      AppColors.lime,
      AppColors.mint,
      AppColors.teal,
      AppColors.coral,
      Colors.white,
    ];
    for (var i = 0; i < 44; i++) {
      final angle = -math.pi * (0.08 + 0.84 * random.nextDouble());
      final speed = 260 + 360 * random.nextDouble();
      _particles.add(
        _Particle(
          vx: math.cos(angle) * speed,
          vy: math.sin(angle) * speed,
          spin: (random.nextDouble() - 0.5) * 14,
          size: 6 + 6 * random.nextDouble(),
          color: colors[i % colors.length],
        ),
      );
    }
  }

  final Animation<double> progress;
  final Offset origin;
  final List<_Particle> _particles = <_Particle>[];

  static const double _seconds = 2.8;
  static const double _gravity = 900;

  @override
  void paint(Canvas canvas, Size size) {
    final t = progress.value * _seconds;
    if (progress.value >= 1) return;
    final fade = progress.value < 0.7 ? 1.0 : (1 - progress.value) / 0.3;
    final paint = Paint();
    for (final p in _particles) {
      final x = origin.dx + p.vx * t * 0.75;
      final y = origin.dy + p.vy * t * 0.75 + 0.5 * _gravity * t * t * 0.5;
      paint.color = p.color.withValues(alpha: fade.clamp(0.0, 1.0));
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(p.spin * t);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset.zero,
            width: p.size,
            height: p.size * 0.55,
          ),
          const Radius.circular(2),
        ),
        paint,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter old) => old.origin != origin;
}

class _Particle {
  const _Particle({
    required this.vx,
    required this.vy,
    required this.spin,
    required this.size,
    required this.color,
  });

  final double vx;
  final double vy;
  final double spin;
  final double size;
  final Color color;
}
