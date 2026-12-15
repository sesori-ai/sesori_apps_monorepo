import "dart:async";

import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;

import "../repositories/bridge_settings_repository.dart";
import "../services/session_continuation_service.dart";

class SessionContinuationTimerListener({
  required final SessionContinuationService _service,
  required final Stream<BridgeSettingsChange> _settingsChanges,
}) {
  Timer? _timer;
  Future<void>? _tick;
  StreamSubscription<BridgeSettingsChange>? _switchChanges;
  bool _disposed = false;

  void start() {
    _tick = _run();
    _switchChanges = _settingsChanges
        .where(
          (change) => change.previous.checkIns.autoContinueAfterQuota != change.current.checkIns.autoContinueAfterQuota,
        )
        .listen((_) => _publishSwitchChange());
  }

  Future<void> _publishSwitchChange() async {
    try {
      await _service.publishComputerSwitchChange();
    } on Object catch (error, stackTrace) {
      Log.w("Could not republish quota continuations after the switch changed", error, stackTrace);
    }
  }

  Future<void> _run() async {
    try {
      await _service.runDue();
    } on Object catch (error, stackTrace) {
      Log.w("Quota continuation timer failed", error, stackTrace);
    } finally {
      if (!_disposed) {
        _timer = Timer(const Duration(seconds: 30), () {
          _tick = _run();
        });
      }
    }
  }

  Future<void> dispose() async {
    _disposed = true;
    _timer?.cancel();
    unawaited(_switchChanges?.cancel());
    await _tick;
  }
}
