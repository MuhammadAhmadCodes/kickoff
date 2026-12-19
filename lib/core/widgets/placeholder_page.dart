import 'package:flutter/material.dart';

import 'empty_state.dart';
import 'gradient_background.dart';

/// Temporary page for modules that are not built yet. Removed as each module lands.
class PlaceholderPage extends StatelessWidget {
  const PlaceholderPage({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return GradientBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: EmptyState(
          icon: Icons.construction_rounded,
          title: title,
          message: 'This screen is built in an upcoming module.',
        ),
      ),
    );
  }
}
