import 'package:flutter/material.dart';

/// Page route with a gentle fade and small upward slide. Works with `Hero`
/// widgets, so shared-element transitions still fly between pages.
class SmoothRoute<T> extends PageRouteBuilder<T> {
  SmoothRoute({
    required WidgetBuilder builder,
    super.settings,
    bool fadeOnly = false,
    Duration duration = const Duration(milliseconds: 420),
  }) : super(
         transitionDuration: duration,
         reverseTransitionDuration: const Duration(milliseconds: 320),
         pageBuilder: (context, animation, secondaryAnimation) =>
             builder(context),
         transitionsBuilder: (context, animation, secondaryAnimation, child) {
           final curved = animation.drive(
             CurveTween(curve: Curves.easeOutCubic),
           );
           if (fadeOnly) {
             return FadeTransition(opacity: curved, child: child);
           }
           return FadeTransition(
             opacity: curved,
             child: SlideTransition(
               position: curved.drive(
                 Tween<Offset>(begin: const Offset(0, 0.04), end: Offset.zero),
               ),
               child: child,
             ),
           );
         },
       );
}
