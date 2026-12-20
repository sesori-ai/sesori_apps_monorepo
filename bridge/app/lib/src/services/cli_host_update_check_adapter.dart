import "package:sesori_shared/sesori_shared.dart";

import "../updater/foundation/update_policy.dart";
import "../updater/models/update_cycle_outcome.dart";
import "../updater/services/update_lifecycle_service.dart";
import "host_update_service.dart";

/// The command-line bridge's [HostUpdateCheckService]: a check runs the bridge's
/// own update cycle on demand, and an install starts on the next bridge start.
/// Nothing supervises this bridge, so it never restarts itself.
class CliHostUpdateCheckAdapter({
  required final UpdateLifecycleService _lifecycle,

  /// Why this binary can't update itself, or null for the managed install.
  required final ManagedInstallBlocker? _blocker,
}) implements HostUpdateCheckService {
  @override
  Future<HostUpdateStatus> restingStatus() async {
    switch (_blocker) {
      case ManagedInstallBlocker.npmPackagePayload:
        return const HostUpdateStatus.cannotUpdate(reason: HostUpdateBlocker.npmPackagePayload);
      case ManagedInstallBlocker.notManagedInstall:
        return const HostUpdateStatus.cannotUpdate(reason: HostUpdateBlocker.notManagedInstall);
      case null:
        break;
    }
    if (await _lifecycle.pendingInstallVersion() case final version?) {
      return HostUpdateStatus.installed(version: version);
    }
    return const HostUpdateStatus.idle();
  }

  @override
  Future<HostUpdateStatus> check() async => switch (await _lifecycle.runNow()) {
    UpdateCycleApplied(:final version) => HostUpdateStatus.installed(version: version),
    UpdateCycleNoNewerRelease() => const HostUpdateStatus.upToDate(),
    UpdateCycleLockBusy() => const HostUpdateStatus.failed(
      detail: "another update is already running on this computer",
    ),
    UpdateCycleTransientFailure(:final reason) || UpdateCycleFailed(:final reason) => HostUpdateStatus.failed(
      detail: reason,
    ),
    UpdateCycleCancelled() => const HostUpdateStatus.failed(detail: "the bridge is shutting down"),
  };

  @override
  Stream<void> get hostChanged => _lifecycle.outcomes.where((outcome) => outcome is UpdateCycleApplied).map((_) {});

  @override
  Future<void> dispose() async {}
}
