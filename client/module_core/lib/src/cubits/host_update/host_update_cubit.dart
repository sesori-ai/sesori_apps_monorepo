import "dart:async";

import "package:bloc/bloc.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../../capabilities/server_connection/connection_service.dart";
import "../../capabilities/server_connection/models/connection_status.dart";
import "../../capabilities/server_connection/models/sse_event.dart";
import "../../capabilities/server_connection/request_computer.dart";
import "../../capabilities/server_connection/target_bridge_change_tracker.dart";
import "../../foundation/platform/active_bridge_locality.dart";
import "../../logging/logging.dart";
import "../../repositories/host_update_repository.dart";
import "../../repositories/models/bridge_restart.dart";
import "../../repositories/models/host_update_result.dart";
import "../../repositories/restart_impact_repository.dart";
import "../../services/bridge_restart_tracker.dart";
import "../../services/host_restart_service.dart";
import "../../services/models/host_restart.dart";
import "host_update_state.dart";

/// What a check request from the UI came to.
enum HostUpdateCheckOutcome() {
  started,
  failed,
}

/// Follows the connected computer's update status and asks it to check for
/// and install an update.
///
/// Only a remote bridge is followed: a desktop client's own bridge keeps
/// Desktop's own rows. The status comes only from the bridge's `GET` and its
/// `hostUpdate.changed` events, so a check request never moves it. The last
/// status stays while the connection drops and comes back for the same
/// computer, and goes on a switch to another computer or a disconnect.
///
/// A restart from here belongs to [HostRestartService]; the row shows its
/// stages, and [BridgeRestartTracker] says when it takes longer than usual.
class HostUpdateCubit({
  required final ConnectionService _connectionService,
  required final HostUpdateRepository _repository,
  required final RestartImpactRepository _restartImpactRepository,
  required final ActiveBridgeLocality _activeBridgeLocality,
  required final BridgeRestartTracker _bridgeRestartTracker,
  required final HostRestartService _hostRestartService,
}) extends Cubit<HostUpdateState> {
  late final StreamSubscription<ConnectionStatus> _statuses;
  late final StreamSubscription<SseEvent> _events;
  late final StreamSubscription<BridgeRestart?> _restartRecord;
  late final StreamSubscription<HostRestart?> _hostRestart;

  late final TargetBridgeChangeTracker _targetChange = TargetBridgeChangeTracker(
    initialStatus: _connectionService.currentStatus,
  );

  /// The connected bridge's last status; null until it loads.
  HostUpdateStatus? _status;
  bool _bridgeTooOld = false;
  bool _loadFailed = false;
  bool _follows = false;
  bool _wasConnected = false;
  bool _requesting = false;

  /// An unknown status or blocker is reported once per kind per app session.
  bool _reportedUnknownStatus = false;
  bool _reportedUnknownBlocker = false;

  /// Bumped when the computer changes, so an answer that arrives afterwards
  /// leaves the state alone.
  int _targets = 0;

  /// Each load's number; only the latest load applies. A status event bumps
  /// it too, so a read that started before the event never overwrites it.
  int _loads = 0;

  this : super(const HostUpdateState.hidden()) {
    _statuses = _connectionService.status.listen(_onStatus);
    _events = _connectionService.events.listen(_onEvent);
    _restartRecord = _bridgeRestartTracker.restart.listen((_) => _emitState());
    _hostRestart = _hostRestartService.restart.listen((_) => _emitState());
  }

  /// Reads the bridge's status again, after a failed read.
  Future<void> reload() => _load();

  /// The computer an action started now is for, taken before asking to confirm.
  OnlyComputer get computer => _connectionService.currentComputer;

  /// Asks the bridge to check for an update and install it.
  Future<HostUpdateCheckOutcome> check() async {
    final target = _targets;
    _requesting = true;
    _emitState();
    final result = await _repository.startCheck(computer: _connectionService.currentComputer);
    if (!isClosed && target == _targets) {
      _requesting = false;
      _emitState();
    }
    switch (result) {
      case HostUpdateCheckStarted():
        return HostUpdateCheckOutcome.started;
      case HostUpdateCheckUnsupported():
        logw("The bridge has no update check route any more");
        return HostUpdateCheckOutcome.failed;
      case HostUpdateCheckFailure(:final error):
        logw("Failed to ask the bridge to check for updates", error);
        return HostUpdateCheckOutcome.failed;
    }
  }

  /// What a restart of [computer]'s bridge would stop right now, null when it
  /// can't say.
  Future<RestartImpact?> restartImpact({required OnlyComputer computer}) =>
      _restartImpactRepository.read(computer: computer);

  /// Asks a systemd-run bridge to restart into its installed update. The
  /// connection drops as it exits and comes back on the new version.
  Future<HostRestartResult> restart({required OnlyComputer computer}) => switch (_status) {
    HostUpdateInstalled(:final version) => _hostRestartService.request(version: version, computer: computer),
    // The restart is offered only for an installed update.
    HostUpdateIdle() ||
    HostUpdateChecking() ||
    HostUpdateUpToDate() ||
    HostUpdateSystemManaged() ||
    HostUpdateCannotUpdate() ||
    HostUpdateNeedsActionOnComputer() ||
    HostUpdateFailed() ||
    HostUpdateUnknown() ||
    null => Future.value(HostRestartResult.unavailable),
  };

  void _onStatus(ConnectionStatus status) {
    if (isClosed) return;
    final targetChanged = _targetChange.changed(status: status);
    final wasConnected = _wasConnected;
    _wasConnected = status is ConnectionConnected;
    switch (status) {
      case ConnectionDisconnected():
        _reset();
      case ConnectionConnected():
        final local = switch (status.targetBridgeId) {
          final bridgeId? => _activeBridgeLocality.isLocalBridge(bridgeId: bridgeId),
          null => false,
        };
        if (local) {
          if (_follows || targetChanged) _reset();
          return;
        }
        if (targetChanged) _reset();
        // A reconnect loads again: the bridge may have restarted meanwhile.
        if (!_follows || !wasConnected) {
          _follows = true;
          unawaited(_load());
        }
      case ConnectionReconnecting() || ConnectionLost() || ConnectionBridgeOffline():
        if (targetChanged) _reset();
    }
  }

  void _onEvent(SseEvent event) {
    if (isClosed || !_follows) return;
    if (event.data case SesoriHostUpdateChanged(:final status)) {
      _loads++;
      _bridgeTooOld = false;
      _loadFailed = false;
      _apply(status: status);
    }
  }

  Future<void> _load() async {
    final load = ++_loads;
    final result = await _repository.load();
    if (isClosed || load != _loads) return;
    switch (result) {
      case HostUpdateLoaded(:final status):
        _bridgeTooOld = false;
        _loadFailed = false;
        _apply(status: status);
      case HostUpdateLoadUnsupported():
        _bridgeTooOld = true;
        _loadFailed = false;
        _status = null;
        _emitState();
      case HostUpdateLoadFailure(:final error):
        // A status from before the failure may be stale, such as a check that
        // ended while the connection was down, so the row offers a retry.
        logw("Failed to load the bridge's update status", error);
        _bridgeTooOld = false;
        _loadFailed = true;
        _status = null;
        _emitState();
    }
  }

  void _apply({required HostUpdateStatus status}) {
    _reportIfUnknown(status: status);
    _status = status;
    _emitState();
  }

  void _reportIfUnknown({required HostUpdateStatus status}) {
    switch (status) {
      case HostUpdateUnknown():
        if (_reportedUnknownStatus) return;
        _reportedUnknownStatus = true;
        loge("The bridge reported an update status this app doesn't know");
      case HostUpdateCannotUpdate(reason: HostUpdateBlocker.unknown):
        if (_reportedUnknownBlocker) return;
        _reportedUnknownBlocker = true;
        loge("The bridge reported an update blocker this app doesn't know");
      case HostUpdateIdle() ||
          HostUpdateChecking() ||
          HostUpdateUpToDate() ||
          HostUpdateInstalled() ||
          HostUpdateSystemManaged() ||
          HostUpdateCannotUpdate() ||
          HostUpdateNeedsActionOnComputer() ||
          HostUpdateFailed():
        return;
    }
  }

  void _reset() {
    _targets++;
    _loads++;
    _status = null;
    _bridgeTooOld = false;
    _loadFailed = false;
    _follows = false;
    _requesting = false;
    _emitState();
  }

  /// A slow restart of the connected bridge.
  bool get _slow => switch (_bridgeRestartTracker.restart.value) {
    BridgeRestart(:final bridgeId, app: RestartingApp.bridge, :final step) =>
      step != BridgeRestartStep.restarting && bridgeId == _connectionService.currentStatus.targetBridgeId,
    BridgeRestart() || null => false,
  };

  void _emitState() {
    if (isClosed) return;
    final target = _connectionService.currentStatus.targetBridgeId;
    final restart = _hostRestartService.restart.value;
    emit(switch (restart) {
      HostRestartRunning(:final bridgeId, :final version, :final stage) when bridgeId == target =>
        HostUpdateState.restarting(version: version, stage: stage, slow: _slow),
      HostRestartUpdated(:final bridgeId, :final version) when bridgeId == target => HostUpdateState.updated(
        version: version,
      ),
      HostRestartRunning() || HostRestartUpdated() || HostRestartNotRestarted() || null => switch (_status) {
        _ when _bridgeTooOld => const HostUpdateState.bridgeTooOld(),
        _ when _loadFailed => const HostUpdateState.loadFailed(),
        null => const HostUpdateState.hidden(),
        final status => HostUpdateState.shown(
          status: status,
          requesting: _requesting,
          notRestarted:
              restart is HostRestartNotRestarted &&
              restart.bridgeId == target &&
              status is HostUpdateInstalled &&
              status.version == restart.version,
        ),
      },
    });
  }

  @override
  Future<void> close() async {
    await _statuses.cancel();
    await _events.cancel();
    await _restartRecord.cancel();
    await _hostRestart.cancel();
    await super.close();
  }
}
