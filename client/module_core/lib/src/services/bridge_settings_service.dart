import "dart:async";

import "package:get_it/get_it.dart";
import "package:injectable/injectable.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../capabilities/server_connection/connection_service.dart";
import "../capabilities/server_connection/models/connection_status.dart";
import "../capabilities/server_connection/request_computer.dart";
import "../logging/logging.dart";
import "../repositories/bridge_settings_repository.dart";
import "../repositories/models/bridge_settings_result.dart";

/// Reads and saves the connected bridge's settings, owns the last-known
/// YOLO setting so every session page can show it without its own request,
/// and publishes every check-in setting the bridge confirms.
///
/// The flag loads on every connect and follows each load or YOLO save that
/// goes through here. A change made on another surface shows after the next
/// connect or Settings visit; the stale value self-corrects and changes no
/// behaviour, so nothing polls for it.
@lazySingleton
class BridgeSettingsService({
  required final BridgeSettingsRepository _repository,
  required final ConnectionService _connectionService,
}) with Disposable {
  final BehaviorSubject<YoloSettingsResponse> _yoloSettings = BehaviorSubject.seeded(_noYolo);
  final StreamController<CheckInSettings> _savedCheckIns = StreamController.broadcast(sync: true);
  final StreamController<void> _droppedCheckIns = StreamController.broadcast();
  late final StreamSubscription<ConnectionStatus> _statusSubscription;

  this {
    _statusSubscription = _connectionService.status.listen(_onConnectionStatus);
  }

  /// A bridge without the setting: YOLO off, and no per-session choice.
  static const YoloSettingsResponse _noYolo = YoloSettingsResponse(enabled: false);

  /// The connected bridge's YOLO default and whether sessions can override
  /// it, as last loaded or saved. Late subscribers get the latest value.
  ValueStream<YoloSettingsResponse> get yoloSettings => _yoloSettings.stream;

  /// Every check-in setting the bridge confirms, by a load or a save through
  /// here, so each Settings page open shows the latest.
  Stream<CheckInSettings> get savedCheckIns => _savedCheckIns.stream;

  /// A check-in change the user made that was not saved while its page was
  /// closing or closed, so something that outlives the page can say so.
  Stream<void> get droppedCheckIns => _droppedCheckIns.stream;

  void reportDroppedCheckIns() {
    if (!_droppedCheckIns.isClosed) _droppedCheckIns.add(null);
  }

  Future<BridgeSettingsLoadResult> load() async {
    final result = await _repository.load();
    switch (result) {
      case BridgeSettingsLoadSupported(:final response):
        _publishYolo(settings: response.yolo);
        if (response.checkIns case final checkIns? when !_savedCheckIns.isClosed) _savedCheckIns.add(checkIns);
      // Bridges without the aggregate settings route have no YOLO setting.
      case BridgeSettingsLoadUnsupported():
        _publishYolo(settings: _noYolo);
      case BridgeSettingsLoadFailure():
        break;
    }
    return result;
  }

  Future<YoloSettingsMutationResult> updateYolo({required bool enabled}) async {
    final result = await _repository.updateYolo(enabled: enabled, computer: _connectionService.currentComputer);
    // The save acknowledges only the flag; per-session support stays as loaded.
    if (result case YoloSettingsMutationCommitted(:final response)) {
      _publishYolo(settings: _yoloSettings.value.copyWith(enabled: response.enabled));
    }
    return result;
  }

  Future<AgentToolsSettingsMutationResult> updateAgentTools({required bool enabled}) =>
      _repository.updateAgentTools(enabled: enabled, computer: _connectionService.currentComputer);

  Future<AgentToolsSettingsMutationResult> updateToolGroup({required String id, required bool enabled}) =>
      _repository.updateToolGroup(id: id, enabled: enabled, computer: _connectionService.currentComputer);

  Future<ReleaseTrackSettingsMutationResult> updateReleaseTrack({required bool internalBuilds}) =>
      _repository.updateReleaseTrack(internalBuilds: internalBuilds, computer: _connectionService.currentComputer);

  Future<PreventSleepSettingsMutationResult> updatePreventSleep({required bool enabled}) =>
      _repository.updatePreventSleep(enabled: enabled, computer: _connectionService.currentComputer);

  Future<CheckInsSettingsMutationResult> updateCheckIns({required CheckInSettings settings}) async {
    final result = await _repository.updateCheckIns(settings: settings, computer: _connectionService.currentComputer);
    if (result case CheckInsSettingsMutationCommitted(:final settings) when !_savedCheckIns.isClosed) {
      _savedCheckIns.add(settings);
    }
    return result;
  }

  void _onConnectionStatus(ConnectionStatus status) {
    if (status is ConnectionConnected) unawaited(_loadOnConnect());
  }

  Future<void> _loadOnConnect() async {
    try {
      if (await load() case BridgeSettingsLoadFailure(:final error)) {
        logw("Could not load bridge settings on connect; keeping the last-known YOLO setting", error);
      }
    } on Object catch (error, stackTrace) {
      logw("Could not load bridge settings on connect; keeping the last-known YOLO setting", error, stackTrace);
    }
  }

  void _publishYolo({required YoloSettingsResponse settings}) {
    if (_yoloSettings.isClosed || _yoloSettings.value == settings) return;
    _yoloSettings.add(settings);
  }

  @override
  FutureOr<void> onDispose() async {
    await _statusSubscription.cancel();
    await _yoloSettings.close();
    await _savedCheckIns.close();
    await _droppedCheckIns.close();
  }
}
