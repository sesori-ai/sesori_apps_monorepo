import "dart:async";

import "package:sesori_plugin_interface/sesori_plugin_interface.dart";

import "../services/secret_run_service.dart";

/// Withdraws the runs still waiting for the user with each secret that
/// expires.
class SecretExpiryListener({required final Stream<String> _expired, required final SecretRunService _runs}) {
  StreamSubscription<String>? _subscription;

  void start() {
    if (_subscription != null) return;
    _subscription = _expired.listen((secretId) => unawaited(_withdraw(secretId: secretId)));
  }

  Future<void> _withdraw({required String secretId}) async {
    try {
      await _runs.secretExpired(secretId: secretId);
    } on Object catch (error, stackTrace) {
      Log.w("Withdrawing the waiting runs of expired secret $secretId failed", error, stackTrace);
    }
  }

  Future<void> dispose() async {
    await _subscription?.cancel();
  }
}
