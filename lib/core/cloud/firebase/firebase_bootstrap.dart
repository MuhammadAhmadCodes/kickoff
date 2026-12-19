import 'package:firebase_core/firebase_core.dart';

import '../../../firebase_options.dart';
import '../cloud_backend.dart';
import 'firebase_remote_auth.dart';
import 'firestore_remote_store.dart';

/// Starts Firebase. Returns `null` (and the app falls back to storing
/// everything on the device) if Firebase is not set up yet, there is no
/// network at start-up, or anything else goes wrong.
abstract final class FirebaseBootstrap {
  static Future<CloudBackend?> tryInit() async {
    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      ).timeout(const Duration(seconds: 12));
      return CloudBackend(
        store: FirestoreRemoteStore(),
        auth: FirebaseRemoteAuth(),
      );
    } on Object {
      return null;
    }
  }
}
