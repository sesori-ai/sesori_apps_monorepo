import "dart:async";

import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;
import "package:sesori_shared/sesori_shared.dart";

import "../updater/foundation/update_policy.dart";
import "../updater/models/update_cycle_outcome.dart";
import "../updater/services/update_lifecycle_service.dart";
import "host_update_service.dart";

/// How long a restart waits before exiting, so its 202 reaches the client.
const Duration _restartExitDelay = Duration(seconds: 1);

/// The command-line bridge's [HostUpdateCheckService]: a check runs the bridge's
/// own update cycle on demand, and an install starts on the next bridge start.
/// It restarts itself into an install only where systemd brings it back after
/// a clean exit.
class CliHostUpdateCheckAdapter({
  required final UpdateLifecycleService _lifecycle,

  /// Why this binary can't update itself, or null for the managed install.
  required final ManagedInstallBlocker? _blocker,

  /// Whether systemd restarts this bridge after a clean exit.
  required final bool _restartsOnCleanExit,

  /// Ends the bridge with exit code 0.
  required final Future<void> Function() _requestCleanExit,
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
      return HostUpdateStatus.installed(version: version, restartable: _restartsOnCleanExit);
    }
    return const HostUpdateStatus.idle();
  }

  @override
  Future<HostUpdateStatus> check() async => switch (await _lifecycle.runNow()) {
    UpdateCycleApplied(:final version) => HostUpdateStatus.installed(
      version: version,
      restartable: _restartsOnCleanExit,
    ),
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
  Future<bool> restart() async {
    if (!_restartsOnCleanExit || await _lifecycle.pendingInstallVersion() == null) {
      return false;
    }
    Log.i("Restarting into the installed update; systemd starts the bridge again");
    // ponytail: a fixed delay for the 202 to leave; a drain hook if it ever races.
    unawaited(Future<void>.delayed(_restartExitDelay, _requestCleanExit));
    return true;
  }

  @override
  Stream<void> get hostChanged => _lifecycle.outcomes.where((outcome) => outcome is UpdateCycleApplied).map((_) {});

  @override
  Future<void> dispose() async {}
}
