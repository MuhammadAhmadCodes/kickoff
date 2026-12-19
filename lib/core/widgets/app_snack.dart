import 'package:flutter/material.dart';

import '../theme/app_palette.dart';

/// Shows a floating, themed snack bar, replacing any one already showing.
void showAppSnack(
  BuildContext context,
  String message, {
  bool error = false,
  IconData? icon,
}) {
  final messenger = ScaffoldMessenger.of(context);
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(
    SnackBar(
      backgroundColor: error ? context.palette.danger : null,
      duration: const Duration(seconds: 3),
      content: Row(
        children: <Widget>[
          Icon(
            icon ??
                (error
                    ? Icons.error_outline_rounded
                    : Icons.check_circle_rounded),
            color: Colors.white,
            size: 20,
          ),
          const SizedBox(width: 12),
          Expanded(child: Text(message)),
        ],
      ),
    ),
  );
}
