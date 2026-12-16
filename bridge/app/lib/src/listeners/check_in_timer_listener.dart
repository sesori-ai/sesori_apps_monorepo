import "dart:async";

import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;

import "../services/agent_work_loop_service.dart";
import "../services/check_in_service.dart";
import "../services/inbox_service.dart";
import "../services/work_list_service.dart";

/// Gives Sesori's orchestrators their check-ins, ends the work-item waits
/// and inbox snoozes whose time came, and wakes the agents idle with open
/// work: a pass at start, then 30 seconds after each pass. A wake from sleep is caught by the
/// next pass comparing wall-clock time. A failure of one leaves the others'
/// turns in the pass alone.
class CheckInTimerListener({
  required final CheckInService _service,
  required final WorkListService _work,
  required final InboxService _inbox,
  required final AgentWorkLoopService _loop,
}) {
  Timer? _timer;
  Future<void>? _tick;
  bool _disposed = false;

  void start() {
    _tick = _run();
  }

  Future<void> _run() async {
    try {
      await _work.resolveDueTimes();
    } on Object catch (error, stackTrace) {
      Log.w("Work-item time links timer failed", error, stackTrace);
    }
    try {
      if (!_disposed) await _inbox.resolveDueSnoozes();
    } on Object catch (error, stackTrace) {
      Log.w("Inbox snooze timer failed", error, stackTrace);
    }
    try {
      if (!_disposed) await _loop.runDue();
    } on Object catch (error, stackTrace) {
      Log.w("Work-loop timer failed", error, stackTrace);
    }
    try {
      if (!_disposed) await _service.runDue();
    } on Object catch (error, stackTrace) {
      Log.w("Check-in timer failed", error, stackTrace);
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
