import 'package:sesori_bridge_foundation/sesori_bridge_foundation.dart' show SemanticVersion;
import 'package:sesori_plugin_interface/sesori_plugin_interface.dart' show Log;

import '../models/update_attempt.dart';
import '../models/update_cycle_outcome.dart';
import '../repositories/update_attempt_repository.dart';
import 'update_reconciliation_service.dart';
import 'update_service.dart';

/// Owns the bridge self-update lifecycle as a single unit: the one-shot startup
/// [reconcile], the background check/stage/apply [start] cadence, a user's
/// [runNow] and its [outcomes], the [pendingInstallVersion] waiting for a
/// restart, and [dispose] of the resources the underlying services hold.
///
/// Consumers drive the whole update subsystem through this one object instead of
/// reaching into the individual services, so disposal stays encapsulated here —
/// the single owner that knows what needs tearing down.
class UpdateLifecycleService({
  required final UpdateService _updateService,
  required final UpdateReconciliationService _reconciliationService,
  required final UpdateAttemptRepository _attemptRepository,

  /// The version this process runs.
  required final String _currentVersion,
}) {
  /// Reconciles a prior in-place update (fast, local, network-free). Run once,
  /// early on startup, before the session begins.
  Future<void> reconcile() => _reconciliationService.reconcile();

  /// Starts the background check/download/stage/apply cadence. Idempotent.
  void start() => _updateService.start();

  /// Runs one check/stage/apply cycle on a user's request (see
  /// [UpdateService.runNow]).
  Future<UpdateCycleOutcome> runNow() => _updateService.runNow();

  /// Every cycle's outcome, background cycles included.
  Stream<UpdateCycleOutcome> get outcomes => _updateService.outcomes;

  /// The newer release already swapped in that starts on the next launch, or
  /// null when none waits. This process's own swap counts even when its
  /// attempt record could not be written; otherwise the durable attempt record
  /// tells, which also covers a swap another process (`sesori-bridge update`)
  /// made.
  Future<String?> pendingInstallVersion() async {
    if (_updateService.installedVersion case final version?) {
      return version;
    }
    final UpdateAttempt? attempt;
    try {
      attempt = await _attemptRepository.readAttempt();
    } on Object catch (error, stackTrace) {
      Log.w('Failed to read the update attempt record', error, stackTrace);
      return null;
    }
    if (attempt == null) {
      return null;
    }
    switch (attempt.status) {
      case UpdateAttemptStatus.appliedPendingActivation:
        final SemanticVersion? pending = SemanticVersion.tryParse(value: attempt.toVersion);
        final SemanticVersion? current = SemanticVersion.tryParse(value: _currentVersion);
        if (pending == null || current == null || pending.compareTo(current) <= 0) {
          return null;
        }
        return attempt.toVersion;
      case UpdateAttemptStatus.inFlight || UpdateAttemptStatus.failed:
        return null;
    }
  }

  /// Tears down the update subsystem, releasing resources held by the owned
  /// services (currently the background update cadence subscription).
  Future<void> dispose() => _updateService.dispose();
}
