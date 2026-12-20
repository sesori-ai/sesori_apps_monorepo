import 'package:sesori_bridge_foundation/sesori_bridge_foundation.dart' show SemanticVersion;

import '../api/update_attempt_api.dart';
import '../models/update_attempt.dart';

/// Layer 2 wrapper over [UpdateAttemptApi]. Delegates persistence of the single
/// [UpdateAttempt] record used to reconcile in-place updates across launches.
class UpdateAttemptRepository({required final UpdateAttemptApi _api}) {
  Future<UpdateAttempt?> readAttempt() => _api.read();

  /// The version an applied swap installed and that waits for a restart, or
  /// null when none waits or the record's version doesn't parse.
  Future<SemanticVersion?> readPendingActivationVersion() async {
    final UpdateAttempt? attempt = await _api.read();
    if (attempt == null) {
      return null;
    }
    switch (attempt.status) {
      case UpdateAttemptStatus.appliedPendingActivation:
        return SemanticVersion.tryParse(value: attempt.toVersion);
      case UpdateAttemptStatus.inFlight || UpdateAttemptStatus.failed:
        return null;
    }
  }

  Future<void> saveAttempt({required UpdateAttempt attempt}) => _api.write(attempt: attempt);

  Future<void> clearAttempt() => _api.clear();
}
