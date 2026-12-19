import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'hover_lift.dart';

/// Wraps any widget with a subtle press-in scale and optional haptic tick.
/// Gives every tappable card and button the same soft, responsive feel.
class Pressable extends StatefulWidget {
  const Pressable({
    super.key,
    required this.child,
    required this.onTap,
    this.scale = 0.97,
    this.haptic = false,
    this.radius,
  });

  final Widget child;
  final VoidCallback? onTap;
  final double scale;
  final bool haptic;

  /// Corner radius of the card. When set, the card also rises with a soft glow
  /// while the mouse is over it or a finger rests on it (see [HoverLift]).
  final double? radius;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;

  void _setDown(bool value) {
    if (_down == value || !mounted) return;
    setState(() => _down = value);
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: enabled ? (_) => _setDown(true) : null,
      onTapUp: enabled ? (_) => _setDown(false) : null,
      onTapCancel: enabled ? () => _setDown(false) : null,
      onTap: enabled
          ? () {
              if (widget.haptic) HapticFeedback.selectionClick();
              widget.onTap!();
            }
          : null,
      child: AnimatedScale(
        scale: _down ? widget.scale : 1,
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOut,
        child: widget.radius == null
            ? widget.child
            : HoverLift(radius: widget.radius!, child: widget.child),
      ),
    );
  }
}
