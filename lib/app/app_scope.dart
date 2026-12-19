import 'package:flutter/widgets.dart';

import 'app_dependencies.dart';

/// Makes [AppDependencies] available anywhere below it:
/// `final deps = AppScope.of(context);`
class AppScope extends InheritedWidget {
  const AppScope({super.key, required this.deps, required super.child});

  final AppDependencies deps;

  static AppDependencies of(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope not found. Wrap the app in AppScope.');
    return scope!.deps;
  }

  // The dependency graph never changes after start-up, so nothing rebuilds.
  @override
  bool updateShouldNotify(AppScope oldWidget) => deps != oldWidget.deps;
}
