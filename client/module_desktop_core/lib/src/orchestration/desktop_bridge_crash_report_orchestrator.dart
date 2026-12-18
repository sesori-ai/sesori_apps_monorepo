import "dart:async";

import "package:injectable/injectable.dart";

import "../services/bridge_crash_report_service.dart";
import "../services/bridge_process_service.dart";
import "../services/bridge_process_state.dart";

/// Layer-4 owner of when the bridge's crash record is sent to the crash sweep.
///
/// A crashing bridge leaves the record behind as it exits, so the record is
/// checked whenever the supervised bridge is down: at start-up (the current
/// state), which covers a crash while the desktop was not running or before
/// it attached, and after every exit.
@lazySingleton
class DesktopBridgeCrashReportOrchestrator({
  required final BridgeProcessService _processService,
  required final BridgeCrashReportService _crashReportService,
}) {
  StreamSubscription<BridgeProcessState>? _stateSubscription;

  /// Call once failure reporting is set up.
  void start() {
    _stateSubscription ??= _processService.states
        .where((state) => _bridgeIsDown(state: state))
        .listen((_) => unawaited(_crashReportService.reportPendingCrash()));
  }

  static bool _bridgeIsDown({required BridgeProcessState state}) => switch (state) {
    BridgeProcessStarting() || BridgeProcessRunning() || BridgeProcessStopping() => false,
    BridgeProcessStopped() ||
    BridgeProcessLoginRequired() ||
    BridgeProcessStartFailed() ||
    BridgeProcessContention() ||
    BridgeProcessCrashRetryScheduled() ||
    BridgeProcessCrashGiveUp() => true,
  };

  @disposeMethod
  Future<void> dispose() async {
    await _stateSubscription?.cancel();
  }
}
