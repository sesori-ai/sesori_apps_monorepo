import "dart:async";

import "package:rxdart/rxdart.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;
import "package:sesori_shared/sesori_shared.dart";

/// How one kind of host (the command-line bridge, or Sesori Desktop for a
/// supervised bridge) checks for and installs its updates.
abstract interface class HostUpdateCheckService() {
  /// The status without any client-started check: a reason the host can't
  /// update, an install waiting for a restart, or what it reports at rest.
  Future<HostUpdateStatus> restingStatus();

  /// Runs one check, installing what it finds where the host does that, and
  /// reports where it ended.
  Future<HostUpdateStatus> check();

  /// Restarts the host into its installed update when it can; false when it
  /// can't, or nothing is installed.
  Future<bool> restart();

  /// Fires when the host changed its update state on its own, such as a
  /// background install.
  Stream<void> get hostChanged;

  Future<void> dispose();
}

/// Owns what this bridge reports to clients about checking for and installing
/// the computer's update (`GET /host-update`, `POST /host-update/check` and the
/// `hostUpdate.changed` event). A Desktop update ready to restart into is
/// `DesktopUpdateRestartService`'s.
///
/// The last check's outcome lives only in memory: a bridge restart returns to
/// the resting status, which re-derives a pending install.
class HostUpdateService({required final HostUpdateCheckService _checkService}) {
  final PublishSubject<HostUpdateStatus> _changes = PublishSubject<HostUpdateStatus>();
  late final StreamSubscription<void> _hostChangedSubscription;
  Future<void>? _running;
  HostUpdateStatus? _lastOutcome;
  bool _disposed = false;

  this {
    _hostChangedSubscription = _checkService.hostChanged.listen(
      (_) => unawaited(_publishHostChange()),
      onError: (Object error, StackTrace stackTrace) => Log.e("Host update change stream failed", error, stackTrace),
    );
  }

  /// Every status change. The current status is not replayed: clients read it
  /// from `GET /host-update` when they connect.
  Stream<HostUpdateStatus> get changes => _changes.stream;

  Future<HostUpdateStatus> currentStatus() async {
    if (_running != null) {
      return const HostUpdateStatus.checking();
    }
    return _withOutcome(resting: await _checkService.restingStatus());
  }

  /// Restarts this bridge into its installed update where systemd brings it
  /// back; false where it can't.
  Future<bool> restart() => _disposed ? Future<bool>.value(false) : _checkService.restart();

  /// Starts a check, or does nothing while one runs. Its progress and outcome
  /// arrive on [changes].
  void startCheck() {
    if (_running != null || _disposed) {
      return;
    }
    _running = _runCheck().whenComplete(() => _running = null);
  }

  Future<void> _runCheck() async {
    _emit(const HostUpdateStatus.checking());
    HostUpdateStatus outcome;
    try {
      final HostUpdateStatus resting = await _checkService.restingStatus();
      outcome = switch (resting) {
        // A blocked host has nothing to check, and a pending install must not
        // be applied again before the restart.
        HostUpdateCannotUpdate() || HostUpdateInstalled() => resting,
        HostUpdateIdle() ||
        HostUpdateChecking() ||
        HostUpdateUpToDate() ||
        HostUpdateSystemManaged() ||
        HostUpdateNeedsActionOnComputer() ||
        HostUpdateFailed() ||
        HostUpdateUnknown() => await _checkService.check(),
      };
    } on Object catch (error, stackTrace) {
      Log.e("Host update check failed", error, stackTrace);
      outcome = HostUpdateStatus.failed(detail: error.toString());
    }
    _lastOutcome = outcome;
    _emit(outcome);
  }

  Future<void> _publishHostChange() async {
    if (_running != null) {
      return;
    }
    final HostUpdateStatus resting;
    try {
      resting = await _checkService.restingStatus();
    } on Object catch (error, stackTrace) {
      Log.e("Failed to read the host update status", error, stackTrace);
      return;
    }
    _emit(_withOutcome(resting: resting));
  }

  /// A reason the host can't update and a pending install outrank the last
  /// check's outcome; otherwise that outcome shows until the next check.
  HostUpdateStatus _withOutcome({required HostUpdateStatus resting}) => switch (resting) {
    HostUpdateCannotUpdate() || HostUpdateInstalled() => resting,
    HostUpdateIdle() ||
    HostUpdateChecking() ||
    HostUpdateUpToDate() ||
    HostUpdateSystemManaged() ||
    HostUpdateNeedsActionOnComputer() ||
    HostUpdateFailed() ||
    HostUpdateUnknown() => _lastOutcome ?? resting,
  };

  void _emit(HostUpdateStatus status) {
    if (!_changes.isClosed) {
      _changes.add(status);
    }
  }

  Future<void> dispose() async {
    _disposed = true;
    await _hostChangedSubscription.cancel();
    await _checkService.dispose();
    await _changes.close();
  }
}
