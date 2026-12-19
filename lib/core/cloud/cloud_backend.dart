import 'remote_auth.dart';
import 'remote_store.dart';

/// The pair of cloud services the app needs. `null` instead of a backend
/// means the app runs on this device only.
class CloudBackend {
  const CloudBackend({
    required this.store,
    required this.auth,
    this.label = 'Firebase',
  });

  final RemoteStore store;
  final RemoteAuth auth;

  /// Shown in Settings, for example "Firebase".
  final String label;
}
