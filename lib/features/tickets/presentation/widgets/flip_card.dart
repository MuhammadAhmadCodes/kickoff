import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// A card that turns over like a real ticket when tapped.
class FlipCard extends StatefulWidget {
  const FlipCard({
    super.key,
    required this.front,
    required this.back,
    this.frontLabel = 'Ticket front. Double tap to show the QR code.',
    this.backLabel = 'Ticket QR code. Double tap to turn back.',
  });

  final Widget front;
  final Widget back;
  final String frontLabel;
  final String backLabel;

  @override
  State<FlipCard> createState() => _FlipCardState();
}

class _FlipCardState extends State<FlipCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 560),
  );
  late final CurvedAnimation _curve = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeInOutCubic,
  );
  bool _showBack = false;

  @override
  void dispose() {
    _curve.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _flip() {
    unawaited(HapticFeedback.selectionClick());
    _showBack = !_showBack;
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = _showBack ? 1 : 0;
      setState(() {});
      return;
    }
    unawaited(_showBack ? _controller.forward() : _controller.reverse());
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: _showBack ? widget.backLabel : widget.frontLabel,
      onTap: _flip,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _flip,
        child: AnimatedBuilder(
          animation: _curve,
          builder: (context, _) {
            final angle = _curve.value * math.pi;
            final showingBack = angle > math.pi / 2;
            final transform = Matrix4.identity()
              ..setEntry(3, 2, 0.0011)
              ..rotateY(angle);
            return Transform(
              alignment: Alignment.center,
              transform: transform,
              child: showingBack
                  // The back is drawn mirrored by the rotation, so turn it once more.
                  ? Transform(
                      alignment: Alignment.center,
                      transform: Matrix4.rotationY(math.pi),
                      child: widget.back,
                    )
                  : widget.front,
            );
          },
        ),
      ),
    );
  }
}
