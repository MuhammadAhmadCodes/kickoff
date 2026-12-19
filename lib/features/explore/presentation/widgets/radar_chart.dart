import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Hexagon-style radar chart. [values] are 0 to 100, one per label.
class RadarChart extends StatelessWidget {
  const RadarChart({
    super.key,
    required this.labels,
    required this.values,
    required this.color,
    required this.gridColor,
    required this.textColor,
    this.center,
  });

  final List<String> labels;
  final List<int> values;
  final Color color;
  final Color gridColor;
  final Color textColor;

  /// Optional widget shown in the middle of the chart.
  final Widget? center;

  @override
  Widget build(BuildContext context) {
    final summary = <String>[
      for (var i = 0; i < labels.length && i < values.length; i++)
        '${labels[i]} ${values[i]}',
    ].join(', ');
    final children = <Widget>[
      Positioned.fill(
        child: CustomPaint(
          painter: _RadarPainter(
            labels: labels,
            values: values,
            color: color,
            gridColor: gridColor,
            textColor: textColor,
          ),
        ),
      ),
    ];
    final middle = center;
    if (middle != null) children.add(middle);
    return Semantics(
      label: 'Attributes: $summary',
      child: ExcludeSemantics(
        child: AspectRatio(
          aspectRatio: 1.12,
          child: Stack(alignment: Alignment.center, children: children),
        ),
      ),
    );
  }
}

class _RadarPainter extends CustomPainter {
  _RadarPainter({
    required this.labels,
    required this.values,
    required this.color,
    required this.gridColor,
    required this.textColor,
  });

  final List<String> labels;
  final List<int> values;
  final Color color;
  final Color gridColor;
  final Color textColor;

  Offset _point(Offset c, double radius, int i, int n) {
    final angle = -math.pi / 2 + i * 2 * math.pi / n;
    return Offset(
      c.dx + radius * math.cos(angle),
      c.dy + radius * math.sin(angle),
    );
  }

  Path _polygon(Offset c, double radius, int n) {
    final path = Path();
    for (var i = 0; i < n; i++) {
      final p = _point(c, radius, i, n);
      if (i == 0) {
        path.moveTo(p.dx, p.dy);
      } else {
        path.lineTo(p.dx, p.dy);
      }
    }
    return path..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final n = math.min(labels.length, values.length);
    if (n < 3) return;
    final c = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2 - 34;
    if (radius <= 10) return;

    final grid = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = gridColor;
    for (var ring = 1; ring <= 3; ring++) {
      canvas.drawPath(_polygon(c, radius * ring / 3, n), grid);
    }
    for (var i = 0; i < n; i++) {
      canvas.drawLine(c, _point(c, radius, i, n), grid);
    }

    final data = Path();
    for (var i = 0; i < n; i++) {
      final v = values[i].clamp(0, 100) / 100;
      final p = _point(c, radius * v, i, n);
      if (i == 0) {
        data.moveTo(p.dx, p.dy);
      } else {
        data.lineTo(p.dx, p.dy);
      }
    }
    data.close();
    canvas.drawPath(data, Paint()..color = color.withValues(alpha: 0.22));
    canvas.drawPath(
      data,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeJoin = StrokeJoin.round
        ..color = color,
    );
    for (var i = 0; i < n; i++) {
      final v = values[i].clamp(0, 100) / 100;
      canvas.drawCircle(
        _point(c, radius * v, i, n),
        3.5,
        Paint()..color = color,
      );
    }

    for (var i = 0; i < n; i++) {
      final painter = TextPainter(
        text: TextSpan(
          text: labels[i],
          style: TextStyle(
            fontFamily: 'Poppins',
            fontSize: 11.5,
            color: textColor,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final p = _point(c, radius + 20, i, n);
      painter.paint(canvas, p - Offset(painter.width / 2, painter.height / 2));
      painter.dispose();
    }
  }

  @override
  bool shouldRepaint(_RadarPainter old) {
    return old.color != color ||
        old.gridColor != gridColor ||
        old.textColor != textColor ||
        old.values != values ||
        old.labels != labels;
  }
}
