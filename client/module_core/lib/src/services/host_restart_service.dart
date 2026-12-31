import "dart:async";

import "package:injectable/injectable.dart";
import "package:rxdart/rxdart.dart";

import "../capabilities/server_connection/connection_service.dart";
import "../capabilities/server_connection/models/connection_status.dart";
import "../capabilities/server_connection/request_computer.dart";
import "../capabilities/server_connection/target_bridge_change_tracker.dart";
import "../logging/logging.dart";
import "../repositories/host_update_repository.dart";
import "../repositories/models/bridge_restart.dart";
import "../repositories/models/host_update_result.dart";
import "bridge_restart_tracker.dart";
import "models/host_restart.dart";

/// Owns a restart of the connected command-line bridge into its installed
/// update, from the request until a moment after it came back.
///
/// It walks [HostRestartStage]s as the connection shows them. Once the bridge
/// is connected again it reads the bridge's health fresh, since a resumed
/// connection can keep health from before the restart. Only that version
/// equal to the target counts as [HostRestartUpdated]; any other version, or
/// a failed read, ends the restart without claiming it. It marks the restart
/// in [BridgeRestartTracker] for the connection banner, and abandons it there
/// when the bridge never went.
@lazySingleton
class HostRestartService({
  required final ConnectionService _connectionService,
  required final HostUpdateRepository _repository,
  required final BridgeRestartTracker _bridgeRestartTracker,
}) {
  /// How long "Updated to …" stays.
  static const Duration updatedHold = Duration(seconds: 10);

  /// How long a restart waits for the bridge to go before it counts as never
  /// happened and the update is offered again.
  static const Duration stoppingTimeout = Duration(seconds: 60);

  final BehaviorSubject<HostRestart?> _restart = BehaviorSubject<HostRestart?>.seeded(null);
  late final StreamSubscription<ConnectionStatus> _statuses;
  late final TargetBridgeChangeTracker _targetChange = TargetBridgeChangeTracker(
    initialStatus: _connectionService.currentStatus,
  );
  late bool _wasConnected = _connectionService.currentStatus is ConnectionConnected;
  Timer? _timer;

  /// Bumped whenever a restart attempt is cleared (a switch, a disconnect, an
  /// end), so a request answered afterwards starts nothing.
  int _attempts = 0;

  /// Bumped whenever the connection a version read started on ends, and on
  /// every new read, so only a read on the current connection decides.
  int _connections = 0;

  this {
    _statuses = _connectionService.status.listen(_onStatus);
  }

  /// The restart under way, just finished or never happened; null otherwise.
  ValueStream<HostRestart?> get restart => _restart.stream;

  /// Asks the connected bridge to restart into its installed [version].
  Future<HostRestartResult> request({required OnlyComputer computer, required String version}) async {
    if (_restart.value is HostRestartNotRestarted) _end();
    final bridgeId = _connectionService.currentStatus.targetBridgeId;
    final attempt = _attempts;
    final result = await _repository.requestRestart(computer: computer);
    switch (result) {
      case HostRestartResult.accepted:
        if (bridgeId == null || attempt != _attempts || _restart.isClosed) break;
        _start(bridgeId: bridgeId, version: version);
      case HostRestartResult.unavailable || HostRestartResult.failed:
        break;
    }
    return result;
  }

  void _start({required String bridgeId, required String version}) {
    _bridgeRestartTracker.markStarted(bridgeId: bridgeId, app: RestartingApp.bridge);
    // The drop can arrive before the bridge's answer to the request.
    final stage = switch (_connectionService.currentStatus) {
      ConnectionConnected() || ConnectionDisconnected() => HostRestartStage.stopping,
      ConnectionBridgeOffline() => HostRestartStage.starting,
      ConnectionReconnecting() || ConnectionLost() => HostRestartStage.reconnecting,
    };
    _timer?.cancel();
    _timer = switch (stage) {
      HostRestartStage.stopping => Timer(stoppingTimeout, _abandon),
      HostRestartStage.starting || HostRestartStage.reconnecting => null,
    };
    _restart.add(HostRestart.running(bridgeId: bridgeId, version: version, stage: stage));
  }

  void _onStatus(ConnectionStatus status) {
    final targetChanged = _targetChange.changed(status: status);
    final wasConnected = _wasConnected;
    _wasConnected = status is ConnectionConnected;
    // A read in flight belongs to the connection that just ended.
    if (status is! ConnectionConnected) _connections++;
    if (targetChanged || status is ConnectionDisconnected) {
      _end();
      return;
    }
    switch (status) {
      case ConnectionBridgeOffline():
        if (!_advance(stage: HostRestartStage.starting) && _restart.value is HostRestartNotRestarted) _end();
      case ConnectionReconnecting():
        _advance(stage: HostRestartStage.reconnecting);
      case ConnectionConnected():
        if (!wasConnected && _advance(stage: HostRestartStage.reconnecting)) unawaited(_confirm());
      case ConnectionLost() || ConnectionDisconnected():
        break;
    }
  }

  /// Moves a running restart to [stage]; false when none runs.
  bool _advance({required HostRestartStage stage}) {
    if (_restart.value case HostRestartRunning(:final bridgeId, :final version)) {
      // The bridge went: the restart is under way.
      _timer?.cancel();
      _restart.add(HostRestart.running(bridgeId: bridgeId, version: version, stage: stage));
      return true;
    }
    return false;
  }

  /// Reads the version the bridge came back on and settles the restart.
  Future<void> _confirm() async {
    final connection = ++_connections;
    final result = await _repository.loadRunningVersion();
    if (connection != _connections || _restart.isClosed) return;
    final restart = _restart.value;
    if (restart is! HostRestartRunning) return;
    switch (result) {
      case HostRunningVersionLoaded(:final version) when version == restart.version:
        _timer?.cancel();
        _timer = Timer(updatedHold, _end);
        _restart.add(HostRestart.updated(bridgeId: restart.bridgeId, version: version));
      case HostRunningVersionLoaded(:final version):
        logw("The bridge came back on $version, not ${restart.version}");
        _end();
      case HostRunningVersionFailure(:final error):
        logw("Failed to read the version the bridge came back on", error);
        _end();
    }
  }

  /// The bridge never went after it accepted the restart.
  void _abandon() {
    if (_restart.value case HostRestartRunning(:final bridgeId, :final version)) {
      _bridgeRestartTracker.markAbandoned(bridgeId: bridgeId);
      _restart.add(HostRestart.notRestarted(bridgeId: bridgeId, version: version));
    }
  }

  void _end() {
    _timer?.cancel();
    _timer = null;
    _attempts++;
    _connections++;
    if (_restart.value != null) _restart.add(null);
  }

  @disposeMethod
  Future<void> dispose() async {
    _timer?.cancel();
    await _statuses.cancel();
    await _restart.close();
  }
}
