import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app/app.dart';
import 'app/app_dependencies.dart';
import 'core/cloud/firebase/firebase_bootstrap.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations(<DeviceOrientation>[
    DeviceOrientation.portraitUp,
  ]);
  unawaited(SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge));

  // Shared cloud database (Firebase). Falls back to this-device-only storage
  // when Firebase is not configured or cannot start.
  final cloud = await FirebaseBootstrap.tryInit();
  final deps = await AppDependencies.create(cloud: cloud);
  runApp(KickoffApp(deps: deps));
}
