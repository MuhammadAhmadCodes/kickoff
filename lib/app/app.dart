import 'package:flutter/material.dart';

import '../core/routing/app_router.dart';
import '../core/routing/app_routes.dart';
import '../core/theme/app_theme.dart';
import '../core/theme/theme_controller.dart';
import 'app_dependencies.dart';
import 'app_scope.dart';

class KickoffApp extends StatelessWidget {
  const KickoffApp({super.key, required this.deps});

  final AppDependencies deps;

  static ThemeMode _toThemeMode(AppThemeMode mode) {
    return switch (mode) {
      AppThemeMode.system => ThemeMode.system,
      AppThemeMode.light => ThemeMode.light,
      AppThemeMode.dark => ThemeMode.dark,
    };
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
      deps: deps,
      child: ListenableBuilder(
        listenable: deps.theme,
        builder: (context, _) {
          return MaterialApp(
            title: 'KickOff',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: _toThemeMode(deps.theme.mode),
            initialRoute: AppRoutes.splash,
            onGenerateRoute: AppRouter.onGenerateRoute,
            // Respect large-text settings, but cap them so fixed-size cards stay intact.
            builder: (context, child) => MediaQuery.withClampedTextScaling(
              minScaleFactor: 0.9,
              maxScaleFactor: 1.3,
              child: child ?? const SizedBox.shrink(),
            ),
          );
        },
      ),
    );
  }
}
