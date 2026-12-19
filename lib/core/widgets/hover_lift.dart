import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Makes a card react to the pointer: when the mouse hovers over it (web,
/// desktop, tablets with a mouse) or a finger rests on it, the card rises a few
/// pixels, grows slightly and gets a soft lime glow. It never takes part in
/// gestures, so taps, scrolling and long presses on the child work as before.
///
/// Give [radius] the same corner radius as the card so the glow follows it.
class HoverLift extends StatefulWidget {
  const HoverLift({
    super.key,
    required this.child,
    this.radius = 24,
    this.lift = 4,
    this.scale = 1.015,
    this.glow = AppColors.lime,
    this.enabled = true,
  });

  final Widget child;
  final double radius;

  /// How far the card rises, in logical pixels.
  final double lift;

  /// Size while raised (1 = no growth).
  final double scale;
  final Color glow;
  final bool enabled;

  @override
  State<HoverLift> createState() => _HoverLiftState();
}

class _HoverLiftState extends State<HoverLift> {
  bool _hover = false;
  bool _touch = false;

  bool get _raised => widget.enabled && (_hover || _touch);

  void _set({bool? hover, bool? touch}) {
    final newHover = hover ?? _hover;
    final newTouch = touch ?? _touch;
    if (newHover == _hover && newTouch == _touch) return;
    if (!mounted) return;
    setState(() {
      _hover = newHover;
      _touch = newTouch;
    });
  }

  @override
  Widget build(BuildContext context) {
    final raised = _raised;
    final matrix = Matrix4.diagonal3Values(
      raised ? widget.scale : 1,
      raised ? widget.scale : 1,
      1,
    )..setTranslationRaw(0, raised ? -widget.lift : 0, 0);

    return MouseRegion(
      onEnter: (_) => _set(hover: true),
      onExit: (_) => _set(hover: false),
      child: Listener(
        behavior: HitTestBehavior.translucent,
        onPointerDown: (_) => _set(touch: true),
        onPointerUp: (_) => _set(touch: false),
        onPointerCancel: (_) => _set(touch: false),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
          transformAlignment: Alignment.center,
          transform: matrix,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(widget.radius),
            boxShadow: raised
                ? <BoxShadow>[
                    BoxShadow(
                      color: widget.glow.withValues(alpha: 0.20),
                      blurRadius: 26,
                      offset: const Offset(0, 12),
                    ),
                  ]
                : const <BoxShadow>[],
          ),
          child: widget.child,
        ),
      ),
    );
  }
}
