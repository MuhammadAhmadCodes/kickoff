import 'package:flutter/material.dart';

/// Small bar chart of recent match ratings (oldest on the left). Bars for
/// ratings of 7.0 or better are solid, the others are faded.
class RatingBars extends StatelessWidget {
  const RatingBars({
    super.key,
    required this.values,
    required this.color,
    this.height = 64,
  });

  final List<double> values;
  final Color color;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Ratings of the last ${values.length} matches',
      child: ExcludeSemantics(
        child: SizedBox(
          height: height,
          width: double.infinity,
          child: CustomPaint(painter: _BarsPainter(values, color)),
        ),
      ),
    );
  }
}

class _BarsPainter extends CustomPainter {
  _BarsPainter(this.values, this.color);

  final List<double> values;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty || size.width <= 0 || size.height <= 0) return;
    const gap = 5.0;
    final barWidth = (size.width - gap * (values.length - 1)) / values.length;
    if (barWidth <= 0) return;
    for (var i = 0; i < values.length; i++) {
      final v = values[i];
      final fraction = ((v - 5) / 5).clamp(0.12, 1.0).toDouble();
      final barHeight = size.height * fraction;
      final left = i * (barWidth + gap);
      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(left, size.height - barHeight, barWidth, barHeight),
        const Radius.circular(4),
      );
      canvas.drawRRect(
        rect,
        Paint()..color = color.withValues(alpha: v >= 7.0 ? 1 : 0.38),
      );
    }
  }

  @override
  bool shouldRepaint(_BarsPainter old) =>
      old.color != color || old.values != values;
}
