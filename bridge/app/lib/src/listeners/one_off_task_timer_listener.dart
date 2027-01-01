import "dart:async";

import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;

import "../services/one_off_task_service.dart";

/// Hands over the answers of finished one-off tasks once at start, for those
/// that ended with the last bridge run, and then every 30 seconds.
class OneOffTaskTimerListener({required final OneOffTaskService _service}) {
  Timer? _timer;
  Future<void>? _tick;
  bool _disposed = false;

  void start() {
    _tick = _run();
  }

  Future<void> _run() async {
    try {
      await _service.reportFinished();
    } on Object catch (error, stackTrace) {
      Log.w("One-off task timer failed", error, stackTrace);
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
    await _tick;
  }
}
