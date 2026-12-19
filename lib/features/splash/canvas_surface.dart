// Kept explicit so older Flutter versions that do not re-export it still compile.
// ignore: unnecessary_import
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';

import 'splash_surface.dart';

/// Holds static artwork rendered once into GPU images (see [LayerSpec]).
/// Notifies listeners when a layer becomes ready so painters can redraw.
class LayerCache extends ChangeNotifier {
  final Map<String, _CachedLayer> _layers = <String, _CachedLayer>{};
  bool _disposed = false;

  Future<void> prepare(LayerSpec spec) async {
    if (_disposed || _layers.containsKey(spec.key)) return;
    final width = ((spec.right - spec.left) * spec.pixelRatio).ceil();
    final height = ((spec.bottom - spec.top) * spec.pixelRatio).ceil();

    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder)
      ..scale(spec.pixelRatio)
      ..translate(-spec.left, -spec.top);
    spec.draw(CanvasSurface(canvas, this));
    final picture = recorder.endRecording();
    final image = await picture.toImage(width, height);
    picture.dispose();

    if (_disposed) {
      image.dispose();
      return;
    }
    _layers[spec.key] = _CachedLayer(image);
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    for (final layer in _layers.values) {
      layer.image.dispose();
    }
    _layers.clear();
    super.dispose();
  }
}

class _CachedLayer {
  const _CachedLayer(this.image);
  final ui.Image image;
}

/// [Surface] implementation that draws onto a Flutter [ui.Canvas].
class CanvasSurface implements Surface {
  CanvasSurface(this._canvas, this._cache);

  final ui.Canvas _canvas;
  final LayerCache _cache;

  static final ui.Paint _paint = ui.Paint()..isAntiAlias = true;
  static final ui.Paint _imagePaint = ui.Paint()
    ..isAntiAlias = true
    ..filterQuality = ui.FilterQuality.medium;

  ui.Paint _solid(int color) {
    return _paint
      ..shader = null
      ..style = ui.PaintingStyle.fill
      ..strokeCap = ui.StrokeCap.butt
      ..strokeWidth = 0
      ..color = ui.Color(color);
  }

  ui.Paint _stroke(int color, double width, {bool round = false}) {
    return _paint
      ..shader = null
      ..style = ui.PaintingStyle.stroke
      ..strokeCap = round ? ui.StrokeCap.round : ui.StrokeCap.butt
      ..strokeWidth = width
      ..color = ui.Color(color);
  }

  ui.Paint _shaded(ui.Shader shader) {
    return _paint
      ..style = ui.PaintingStyle.fill
      ..strokeCap = ui.StrokeCap.butt
      ..strokeWidth = 0
      ..color = const ui.Color(0xFFFFFFFF)
      ..shader = shader;
  }

  static List<ui.Color> _colors(List<int> values) {
    return <ui.Color>[for (final v in values) ui.Color(v)];
  }

  @override
  void save() => _canvas.save();

  @override
  void restore() => _canvas.restore();

  @override
  void translate(double dx, double dy) => _canvas.translate(dx, dy);

  @override
  void scale(double sx, double sy) => _canvas.scale(sx, sy);

  @override
  void rotate(double radians) => _canvas.rotate(radians);

  @override
  void clipCircle(double cx, double cy, double r) {
    final path = ui.Path()
      ..addOval(ui.Rect.fromCircle(center: ui.Offset(cx, cy), radius: r));
    _canvas.clipPath(path);
  }

  @override
  void fillRect(double l, double t, double r, double b, int color) {
    _canvas.drawRect(ui.Rect.fromLTRB(l, t, r, b), _solid(color));
  }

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
    final shader = ui.Gradient.linear(
      ui.Offset(0, y0),
      ui.Offset(0, y1),
      _colors(colors),
      stops,
    );
    _canvas.drawRect(ui.Rect.fromLTRB(l, t, r, b), _shaded(shader));
  }

  @override
  void fillCircle(double cx, double cy, double r, int color) {
    _canvas.drawCircle(ui.Offset(cx, cy), r, _solid(color));
  }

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
    final hasFocus = fx != 0 || fy != 0;
    final shader = ui.Gradient.radial(
      ui.Offset(cx, cy),
      r,
      _colors(colors),
      stops,
      ui.TileMode.clamp,
      null,
      hasFocus ? ui.Offset(cx + fx * r, cy + fy * r) : null,
    );
    _canvas.drawCircle(ui.Offset(cx, cy), r, _shaded(shader));
  }

  @override
  void strokeCircle(double cx, double cy, double r, double width, int color) {
    _canvas.drawCircle(ui.Offset(cx, cy), r, _stroke(color, width));
  }

  @override
  void fillOval(double l, double t, double r, double b, int color) {
    _canvas.drawOval(ui.Rect.fromLTRB(l, t, r, b), _solid(color));
  }

  @override
  void fillRRect(
    double l,
    double t,
    double r,
    double b,
    double radius,
    int color,
  ) {
    _canvas.drawRRect(
      ui.RRect.fromLTRBR(l, t, r, b, ui.Radius.circular(radius)),
      _solid(color),
    );
  }

  @override
  void strokeRRect(
    double l,
    double t,
    double r,
    double b,
    double radius,
    double width,
    int color,
  ) {
    _canvas.drawRRect(
      ui.RRect.fromLTRBR(l, t, r, b, ui.Radius.circular(radius)),
      _stroke(color, width),
    );
  }

  @override
  void strokeRect(
    double l,
    double t,
    double r,
    double b,
    double width,
    int color,
  ) {
    _canvas.drawRect(ui.Rect.fromLTRB(l, t, r, b), _stroke(color, width));
  }

  @override
  void line(
    double x0,
    double y0,
    double x1,
    double y1,
    double width,
    int color,
  ) {
    _canvas.drawLine(
      ui.Offset(x0, y0),
      ui.Offset(x1, y1),
      _stroke(color, width, round: true),
    );
  }

  @override
  void fillPolygon(List<double> xy, int color) {
    if (xy.length < 6) return;
    final path = ui.Path()..moveTo(xy[0], xy[1]);
    for (var i = 2; i + 1 < xy.length; i += 2) {
      path.lineTo(xy[i], xy[i + 1]);
    }
    path.close();
    _canvas.drawPath(path, _solid(color));
  }

  @override
  void points(List<double> xy, double diameter, int color) {
    if (xy.isEmpty) return;
    _canvas.drawRawPoints(
      ui.PointMode.points,
      Float32List.fromList(xy),
      _stroke(color, diameter, round: true),
    );
  }

  @override
  void cached(LayerSpec layer) {
    final cached = _cache._layers[layer.key];
    if (cached == null) return;
    final image = cached.image;
    _canvas.drawImageRect(
      image,
      ui.Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
      ui.Rect.fromLTRB(layer.left, layer.top, layer.right, layer.bottom),
      _imagePaint,
    );
  }
}
