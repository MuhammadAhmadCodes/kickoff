/// Rendering abstraction used by the splash scene.
///
/// The scene is written once against this interface using plain numbers and
/// 0xAARRGGBB integer colours. `CanvasSurface` draws it with Flutter's
/// `Canvas`; because the scene has no Flutter imports it can also be unit
/// tested and previewed off-device.
abstract interface class Surface {
  void save();
  void restore();
  void translate(double dx, double dy);
  void scale(double sx, double sy);
  void rotate(double radians);
  void clipCircle(double cx, double cy, double r);

  void fillRect(double l, double t, double r, double b, int color);

  /// Rectangle filled with a vertical gradient running from [y0] to [y1].
  void fillRectGradient(
    double l,
    double t,
    double r,
    double b,
    double y0,
    double y1,
    List<int> colors,
    List<double> stops,
  );

  void fillCircle(double cx, double cy, double r, int color);

  /// Circle filled with a radial gradient. [fx]/[fy] move the bright focus
  /// inside the circle as a fraction of the radius (-1..1).
  void fillCircleRadial(
    double cx,
    double cy,
    double r,
    double fx,
    double fy,
    List<int> colors,
    List<double> stops,
  );

  void strokeCircle(double cx, double cy, double r, double width, int color);
  void fillOval(double l, double t, double r, double b, int color);
  void fillRRect(
    double l,
    double t,
    double r,
    double b,
    double radius,
    int color,
  );
  void strokeRRect(
    double l,
    double t,
    double r,
    double b,
    double radius,
    double width,
    int color,
  );
  void strokeRect(
    double l,
    double t,
    double r,
    double b,
    double width,
    int color,
  );

  /// Straight line with round caps (a capsule).
  void line(
    double x0,
    double y0,
    double x1,
    double y1,
    double width,
    int color,
  );

  /// Filled polygon from a flat list `[x0, y0, x1, y1, ...]`.
  void fillPolygon(List<double> xy, int color);

  /// Round dots of [diameter] at the flat list of positions [xy].
  void points(List<double> xy, double diameter, int color);

  /// Draws a pre-rendered static layer (see [LayerSpec]).
  void cached(LayerSpec layer);
}

/// A static piece of artwork that is rendered once into an image and then
/// drawn cheaply every frame.
class LayerSpec {
  const LayerSpec({
    required this.key,
    required this.left,
    required this.top,
    required this.right,
    required this.bottom,
    required this.pixelRatio,
    required this.draw,
  });

  final String key;
  final double left;
  final double top;
  final double right;
  final double bottom;
  final double pixelRatio;
  final void Function(Surface surface) draw;
}

/// Integer colour helpers (0xAARRGGBB).
abstract final class Argb {
  static int rgb(int r, int g, int b) => 0xFF000000 | (r << 16) | (g << 8) | b;

  /// Replaces the alpha channel of [color] with [alpha] (0..1).
  static int withAlpha(int color, double alpha) {
    final a = (alpha.clamp(0.0, 1.0) * 255).round();
    return (a << 24) | (color & 0x00FFFFFF);
  }

  /// Multiplies the existing alpha of [color] by [factor] (0..1).
  static int scaleAlpha(int color, double factor) {
    final a = (((color >> 24) & 0xFF) * factor.clamp(0.0, 1.0)).round();
    return (a << 24) | (color & 0x00FFFFFF);
  }
}
