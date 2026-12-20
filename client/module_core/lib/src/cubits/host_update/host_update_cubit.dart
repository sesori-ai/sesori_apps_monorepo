import "dart:async";

import "package:bloc/bloc.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../../capabilities/server_connection/connection_service.dart";
import "../../capabilities/server_connection/models/connection_status.dart";
import "../../capabilities/server_connection/models/sse_event.dart";
import "../../capabilities/server_connection/target_bridge_change_tracker.dart";
import "../../foundation/platform/active_bridge_locality.dart";
import "../../logging/logging.dart";
import "../../repositories/host_update_repository.dart";
import "../../repositories/models/host_update_result.dart";
import "../../services/bridge_restart_tracker.dart";
import "../../services/models/bridge_restart.dart";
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
/// A restart from here is marked started in [BridgeRestartTracker], so the
/// connection banner reads the drop as a restart, and the row walks its
/// stages until the bridge is back.
class HostUpdateCubit({
  required final ConnectionService _connectionService,
  required final HostUpdateRepository _repository,
  required final ActiveBridgeLocality _activeBridgeLocality,
  required final BridgeRestartTracker _bridgeRestartTracker,
}) extends Cubit<HostUpdateState> {
  late final StreamSubscription<ConnectionStatus> _statuses;
  late final StreamSubscription<SseEvent> _events;
  late final StreamSubscription<BridgeRestart?> _restartRecord;

  /// How long "Updated to …" stays before the row shows the status again.
  static const Duration updatedHold = Duration(seconds: 10);

  /// How long a restart waits for the bridge to go before the update is
  /// offered again.
  static const Duration stoppingTimeout = Duration(seconds: 60);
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

  /// A restart from here, until the bridge is back and "Updated to …" goes.
  _Restart? _restart;
  Timer? _restartTimer;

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
  }

  /// Reads the bridge's status again, after a failed read.
  Future<void> reload() => _load();

  /// Asks the bridge to check for an update and install it.
  Future<HostUpdateCheckOutcome> check() async {
    final target = _targets;
    _requesting = true;
    _emitState();
    final result = await _repository.startCheck();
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

  /// Asks a systemd-run bridge to restart into its installed update. The
  /// connection drops as it exits and comes back on the new version.
  Future<HostRestartResult> restart() async {
    final bridgeId = _connectionService.currentStatus.targetBridgeId;
    final target = _targets;
    final result = await _repository.requestRestart();
    switch (result) {
      case HostRestartResult.accepted:
        if (bridgeId == null || isClosed || target != _targets) break;
        _bridgeRestartTracker.markStarted(bridgeId: bridgeId, app: RestartingApp.bridge);
        if (_status case HostUpdateInstalled(:final version)) _startRestart(version: version);
      case HostRestartResult.unavailable || HostRestartResult.failed:
        break;
    }
    return result;
  }

  void _startRestart({required String version}) {
    // A read sent before the restart can't decide it.
    _loads++;
    // The drop can arrive before the bridge's answer to the request.
    final stage = switch (_connectionService.currentStatus) {
      ConnectionConnected() || ConnectionDisconnected() => HostRestartStage.stopping,
      ConnectionBridgeOffline() => HostRestartStage.starting,
      ConnectionReconnecting() || ConnectionLost() => HostRestartStage.reconnecting,
    };
    _restart = _Restarting(version: version, stage: stage);
    _restartTimer?.cancel();
    _restartTimer = switch (stage) {
      HostRestartStage.stopping => Timer(stoppingTimeout, _abandonRestart),
      HostRestartStage.starting || HostRestartStage.reconnecting => null,
    };
    _emitState();
  }

  /// Moves a restart from here to [stage]; nothing when none runs.
  void _advance({required HostRestartStage stage}) {
    if (_restart case _Restarting(:final version)) {
      // The bridge went: the restart is under way.
      _restartTimer?.cancel();
      _restart = _Restarting(version: version, stage: stage);
      _emitState();
    }
  }

  /// The bridge never went after it accepted the restart: the update is
  /// offered again, so it can be retried.
  void _abandonRestart() {
    if (isClosed || _restart is! _Restarting) return;
    _restart = null;
    if (_connectionService.currentStatus.targetBridgeId case final bridgeId?) {
      _bridgeRestartTracker.markAbandoned(bridgeId: bridgeId);
    }
    _emitState();
  }

  /// Ends a restart once the bridge is back and its status known: still
  /// offering the same update means it came back without it.
  void _settleRestart() {
    if (_restart case _Restarting(:final version, stage: HostRestartStage.reconnecting) when _wasConnected) {
      final cameBackWithout = switch (_status) {
        HostUpdateInstalled(version: final offered) => offered == version,
        _ => false,
      };
      _restart = cameBackWithout ? null : _Updated(version: version);
      _restartTimer?.cancel();
      _restartTimer = cameBackWithout
          ? null
          : Timer(updatedHold, () {
              _restart = null;
              _emitState();
            });
    }
  }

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
          if (!wasConnected) _advance(stage: HostRestartStage.reconnecting);
          unawaited(_load());
        }
      // A reset on a switch leaves no restart to advance.
      case ConnectionBridgeOffline():
        if (targetChanged) _reset();
        _advance(stage: HostRestartStage.starting);
      case ConnectionReconnecting():
        if (targetChanged) _reset();
        _advance(stage: HostRestartStage.reconnecting);
      case ConnectionLost():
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
        _restart = null;
        _emitState();
      case HostUpdateLoadFailure(:final error):
        // A status from before the failure may be stale, such as a check that
        // ended while the connection was down, so the row offers a retry.
        logw("Failed to load the bridge's update status", error);
        _bridgeTooOld = false;
        _loadFailed = true;
        _status = null;
        // A restart can't say whether it updated, so it stops.
        _restart = null;
        _emitState();
    }
  }

  void _apply({required HostUpdateStatus status}) {
    _reportIfUnknown(status: status);
    _status = status;
    _settleRestart();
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
    _restart = null;
    _restartTimer?.cancel();
    _emitState();
  }

  /// A slow restart of the connected bridge.
  bool get _slow => switch (_bridgeRestartTracker.restart.value) {
    BridgeRestart(:final bridgeId, app: RestartingApp.bridge, slow: true) =>
      bridgeId == _connectionService.currentStatus.targetBridgeId,
    BridgeRestart() || null => false,
  };

  void _emitState() {
    if (isClosed) return;
    emit(switch (_restart) {
      _Restarting(:final version, :final stage) => HostUpdateState.restarting(
        version: version,
        stage: stage,
        slow: _slow,
      ),
      _Updated(:final version) => HostUpdateState.updated(version: version),
      null => switch (_status) {
        _ when _bridgeTooOld => const HostUpdateState.bridgeTooOld(),
        _ when _loadFailed => const HostUpdateState.loadFailed(),
        null => const HostUpdateState.hidden(),
        final status => HostUpdateState.shown(status: status, requesting: _requesting),
      },
    });
  }

  @override
  Future<void> close() async {
    _restartTimer?.cancel();
    await _statuses.cancel();
    await _events.cancel();
    await _restartRecord.cancel();
    await super.close();
  }
}

sealed class const _Restart();

final class const _Restarting({required final String version, required final HostRestartStage stage}) extends _Restart;

final class const _Updated({required final String version}) extends _Restart;
