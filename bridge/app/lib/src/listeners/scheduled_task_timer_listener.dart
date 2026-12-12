import "dart:async";

import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;

import "../services/agent_worktree_cleanup_service.dart";
import "../services/duty_script_service.dart";
import "../services/duty_service.dart";
import "../services/scheduled_task_run_service.dart";

/// Fires due tasks, then due duties, then starts due duty scripts and the
/// hourly worktree cleanup at start, which catches up on runs missed while
/// the bridge was off, and then 30 seconds after each pass. A wake from sleep is caught by the next pass
/// comparing wall-clock time. A failure of one leaves the others' turns in
/// the pass alone.
class ScheduledTaskTimerListener({
  required final ScheduledTaskRunService _service,
  required final DutyService _duties,
  required final DutyScriptService _scripts,
  required final AgentWorktreeCleanupService _worktrees,
}) {
  Timer? _timer;
  Future<void>? _tick;
  bool _disposed = false;

  void start() {
    _tick = _run();
  }

  Future<void> _run() async {
    try {
      await _service.runDue();
    } on Object catch (error, stackTrace) {
      Log.w("Scheduled task timer failed", error, stackTrace);
    }
    // A shutdown during the task pass fires no duty.
    if (_disposed) return;
    try {
      await _duties.runDue();
    } on Object catch (error, stackTrace) {
      Log.w("Duty timer failed", error, stackTrace);
    }
    try {
      // Starts the scripts without waiting for them.
      if (!_disposed) await _scripts.runDue();
    } on Object catch (error, stackTrace) {
      Log.w("Duty script timer failed", error, stackTrace);
    } finally {
      // Starts the cleanup pass without waiting for it.
      if (!_disposed) unawaited(_worktrees.runDue());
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
    await _worktrees.dispose();
  }
}
