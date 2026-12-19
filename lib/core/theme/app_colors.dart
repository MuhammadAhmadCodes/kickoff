import 'package:flutter/painting.dart';

/// Raw colour tokens. Widgets should prefer `Theme.of(context).colorScheme`
/// or `context.palette` so that light and dark mode both work.
///
/// The look: near-black green surfaces with one signature lime accent, plus
/// a calmer mint. Gold stays for stars and VIP, coral for warnings.
abstract final class AppColors {
  // Brand
  static const Color pitch = Color(0xFF2F7D3A);
  static const Color pitchDeep = Color(0xFF173B22);
  static const Color lime = Color(0xFFB4EB52);
  static const Color limeSoft = Color(0xFFE5F5C8);
  static const Color mint = Color(0xFF7FDDA6);
  static const Color mintSoft = Color(0xFFDDF3E4);
  static const Color teal = Color(0xFF2E9C95);
  static const Color gold = Color(0xFFE9B949);
  static const Color goldSoft = Color(0xFFFBEFC9);
  static const Color coral = Color(0xFFD9644C);

  /// Dark forest gradient for hero headers, featured cards and tickets. It is
  /// the same in light and dark mode, so white text on it is always readable.
  static const List<Color> heroGradient = <Color>[
    Color(0xFF0E1A12),
    Color(0xFF17301F),
    Color(0xFF2A4D2E),
  ];

  // Light mode
  static const Color lightTop = Color(0xFFF7FAF2);
  static const Color lightBottom = Color(0xFFE8F0DF);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceAlt = Color(0xFFEEF4E7);
  static const Color lightText = Color(0xFF111C14);
  static const Color lightMuted = Color(0xFF5C6E5F);
  static const Color lightOutline = Color(0xFFD9E4D0);

  // Dark mode
  static const Color darkTop = Color(0xFF101710);
  static const Color darkBottom = Color(0xFF090D0A);
  static const Color darkSurface = Color(0xFF151C16);
  static const Color darkSurfaceAlt = Color(0xFF1E2820);
  static const Color darkText = Color(0xFFEFF4EA);
  static const Color darkMuted = Color(0xFF93A095);
  static const Color darkOutline = Color(0xFF27322A);
}
