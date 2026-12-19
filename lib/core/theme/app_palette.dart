import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Extra semantic colours that Material's [ColorScheme] does not cover.
/// Read it with `context.palette`.
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.backgroundTop,
    required this.backgroundBottom,
    required this.surfaceAlt,
    required this.muted,
    required this.outline,
    required this.accent,
    required this.accentSoft,
    required this.buttonStart,
    required this.buttonEnd,
    required this.onButton,
    required this.seatAvailable,
    required this.seatSelected,
    required this.seatBooked,
    required this.success,
    required this.danger,
    required this.shadow,
  });

  final Color backgroundTop;
  final Color backgroundBottom;
  final Color surfaceAlt;
  final Color muted;
  final Color outline;
  final Color accent;
  final Color accentSoft;
  final Color buttonStart;
  final Color buttonEnd;
  final Color onButton;
  final Color seatAvailable;
  final Color seatSelected;
  final Color seatBooked;
  final Color success;
  final Color danger;
  final Color shadow;

  static const AppPalette light = AppPalette(
    backgroundTop: AppColors.lightTop,
    backgroundBottom: AppColors.lightBottom,
    surfaceAlt: AppColors.lightSurfaceAlt,
    muted: AppColors.lightMuted,
    outline: AppColors.lightOutline,
    accent: AppColors.lime,
    accentSoft: AppColors.limeSoft,
    buttonStart: AppColors.pitch,
    buttonEnd: Color(0xFF4FA043),
    onButton: Colors.white,
    seatAvailable: Color(0xFFBDDCC3),
    seatSelected: AppColors.lime,
    seatBooked: Color(0xFFD0D8CE),
    success: AppColors.pitch,
    danger: AppColors.coral,
    shadow: Color(0x2210261A),
  );

  static const AppPalette dark = AppPalette(
    backgroundTop: AppColors.darkTop,
    backgroundBottom: AppColors.darkBottom,
    surfaceAlt: AppColors.darkSurfaceAlt,
    muted: AppColors.darkMuted,
    outline: AppColors.darkOutline,
    accent: AppColors.lime,
    accentSoft: Color(0xFF263319),
    buttonStart: AppColors.lime,
    buttonEnd: AppColors.mint,
    onButton: Color(0xFF0C1707),
    seatAvailable: Color(0xFF4B7A56),
    seatSelected: AppColors.lime,
    seatBooked: Color(0xFF2A332C),
    success: AppColors.lime,
    danger: Color(0xFFEF8A74),
    shadow: Color(0x66000000),
  );

  @override
  AppPalette copyWith({
    Color? backgroundTop,
    Color? backgroundBottom,
    Color? surfaceAlt,
    Color? muted,
    Color? outline,
    Color? accent,
    Color? accentSoft,
    Color? buttonStart,
    Color? buttonEnd,
    Color? onButton,
    Color? seatAvailable,
    Color? seatSelected,
    Color? seatBooked,
    Color? success,
    Color? danger,
    Color? shadow,
  }) {
    return AppPalette(
      backgroundTop: backgroundTop ?? this.backgroundTop,
      backgroundBottom: backgroundBottom ?? this.backgroundBottom,
      surfaceAlt: surfaceAlt ?? this.surfaceAlt,
      muted: muted ?? this.muted,
      outline: outline ?? this.outline,
      accent: accent ?? this.accent,
      accentSoft: accentSoft ?? this.accentSoft,
      buttonStart: buttonStart ?? this.buttonStart,
      buttonEnd: buttonEnd ?? this.buttonEnd,
      onButton: onButton ?? this.onButton,
      seatAvailable: seatAvailable ?? this.seatAvailable,
      seatSelected: seatSelected ?? this.seatSelected,
      seatBooked: seatBooked ?? this.seatBooked,
      success: success ?? this.success,
      danger: danger ?? this.danger,
      shadow: shadow ?? this.shadow,
    );
  }

  @override
  AppPalette lerp(ThemeExtension<AppPalette>? other, double t) {
    if (other is! AppPalette) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppPalette(
      backgroundTop: mix(backgroundTop, other.backgroundTop),
      backgroundBottom: mix(backgroundBottom, other.backgroundBottom),
      surfaceAlt: mix(surfaceAlt, other.surfaceAlt),
      muted: mix(muted, other.muted),
      outline: mix(outline, other.outline),
      accent: mix(accent, other.accent),
      accentSoft: mix(accentSoft, other.accentSoft),
      buttonStart: mix(buttonStart, other.buttonStart),
      buttonEnd: mix(buttonEnd, other.buttonEnd),
      onButton: mix(onButton, other.onButton),
      seatAvailable: mix(seatAvailable, other.seatAvailable),
      seatSelected: mix(seatSelected, other.seatSelected),
      seatBooked: mix(seatBooked, other.seatBooked),
      success: mix(success, other.success),
      danger: mix(danger, other.danger),
      shadow: mix(shadow, other.shadow),
    );
  }
}

extension PaletteContext on BuildContext {
  /// The app's extra colours for the current theme.
  AppPalette get palette => Theme.of(this).extension<AppPalette>()!;
}
