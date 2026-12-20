import "dart:async";

import "package:bloc/bloc.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../../services/bridge_process_service.dart";
import "../../services/bridge_process_state.dart";
import "../../services/desktop_update_service.dart";
import "desktop_updated_notice_state.dart";

/// Layer-4 owner of what a window launched after an update says about it,
/// whether a restart to update relaunched it or a quit installed the update:
/// that it is updated, while this computer's bridge starts and for
/// [updatedHold] after. [DesktopUpdateService.takeUpdatedVersion] tells such a
/// launch on every update engine.
///
/// The window opens before the bridge is started, so it says updated at
/// once, and waits once the start begins. The wait ends when the app connects
/// or the start ends any other way; a later restart of the bridge doesn't
/// bring it back.
class DesktopUpdatedNoticeCubit({
  required final DesktopUpdateService _updateService,
  required final BridgeProcessService _processService,
  required final ConnectionService _connectionService,
}) extends Cubit<DesktopUpdatedNoticeState> {
  /// How long "Updated to Sesori …" stays.
  static const Duration updatedHold = Duration(seconds: 5);

  final CompositeSubscription _subscriptions = CompositeSubscription();
  Timer? _holdTimer;

  /// Whether the bridge's start has ended since the window opened.
  bool _startEnded = false;

  this : super(const DesktopUpdatedNoticeState.hidden()) {
    unawaited(_start());
  }

  Future<void> _start() async {
    final version = await _updateService.takeUpdatedVersion();
    if (version == null || isClosed) return;
    // The bridge may have started and connected while the record was read.
    _startEnded = _connectionService.currentStatus is ConnectionConnected;
    if (!_startEnded && _launching(state: _processService.state)) {
      emit(DesktopUpdatedNoticeState.startingBridge(version: version));
    } else {
      _showUpdated(version: version);
    }
    // skip(1): the values known now were applied above.
    _subscriptions
      ..add(_processService.states.skip(1).listen((state) => _onProcessState(processState: state)))
      ..add(_connectionService.status.skip(1).listen((status) => _onConnectionStatus(status: status)));
  }

  void _onProcessState({required BridgeProcessState processState}) {
    switch (state) {
      case DesktopUpdatedNoticeStartingBridge(:final version) when !_launching(state: processState):
        _startEnded = true;
        _showUpdated(version: version);
      // A connection that came first never waits for the local start.
      case DesktopUpdatedNoticeUpdated(:final version)
          when !_startEnded &&
              _connectionService.currentStatus is! ConnectionConnected &&
              _launching(state: processState):
        _holdTimer?.cancel();
        emit(DesktopUpdatedNoticeState.startingBridge(version: version));
      case DesktopUpdatedNoticeStartingBridge() || DesktopUpdatedNoticeUpdated() || DesktopUpdatedNoticeHidden():
        return;
    }
  }

  void _onConnectionStatus({required ConnectionStatus status}) {
    if (status is! ConnectionConnected) return;
    if (state case DesktopUpdatedNoticeStartingBridge(:final version)) {
      _startEnded = true;
      _showUpdated(version: version);
    }
  }

  void _showUpdated({required DesktopUpdateVersion version}) {
    if (isClosed) return;
    emit(DesktopUpdatedNoticeState.updated(version: version));
    _holdTimer?.cancel();
    _holdTimer = Timer(updatedHold, () {
      if (!isClosed) emit(const DesktopUpdatedNoticeState.hidden());
    });
  }

  /// Whether [state] is a start under way, the app not yet reaching it.
  static bool _launching({required BridgeProcessState state}) => switch (state) {
    BridgeProcessStarting() || BridgeProcessRunning() || BridgeProcessCrashRetryScheduled() => true,
    BridgeProcessStopped() ||
    BridgeProcessLoginRequired() ||
    BridgeProcessStartFailed() ||
    BridgeProcessStopping() ||
    BridgeProcessContention() ||
    BridgeProcessCrashGiveUp() => false,
  };

  @override
  Future<void> close() async {
    _holdTimer?.cancel();
    await _subscriptions.dispose();
    await super.close();
  }
}
