import "dart:async";

import "package:sesori_tool_interface/sesori_tool_interface.dart";

import "../services/pull_request_watch_service.dart";

/// Polls the due PRs once at start and then every 30 seconds. A PR is polled
/// only while a session watching it is still granted the group, so watches
/// stay stored while the user has it off and resume with it.
///
/// The app shows a session's watches only while it is granted the group, so
/// turning the group off
/// republishes their sessions at once, and turning it on polls first, so
/// they come back with fresh statuses.
class PullRequestPollListener({
  required final PullRequestWatchService _service,
  required final SesoriToolHost _host,
}) {
  static const Duration tick = Duration(seconds: 30);

  Timer? _timer;
  Future<void>? _tick;
  StreamSubscription<bool>? _enabledChanges;
  StreamSubscription<({String from, String to})>? _sessionMoves;
  bool _disposed = false;

  void start() {
    _enabledChanges = _host.enabledChanges.listen(_onEnabledChanged);
    _sessionMoves = _host.sessionMoves.listen((move) => _service.moveSession(from: move.from, to: move.to));
    _tick = _run();
  }

  Future<void> _run() async {
    try {
      await _service.pollDue();
    } on Object catch (error, stackTrace) {
      Log.w("PR monitor: poll tick failed", error, stackTrace);
    } finally {
      if (!_disposed) {
        _timer = Timer(tick, () {
          _tick = _run();
        });
      }
    }
  }

  /// Runs after any tick in flight, so polls never overlap. Turning the group
  /// on polls and restarts the ticks; turning it off keeps them, for the
  /// sessions still granted it.
  void _onEnabledChanged(bool enabled) {
    final previous = _tick;
    _tick = () async {
      await previous;
      if (_disposed) return;
      if (enabled) {
        _timer?.cancel();
        await _run();
      }
      try {
        await _service.announceAll();
      } on Object catch (error, stackTrace) {
        Log.w("PR monitor: could not republish watched sessions", error, stackTrace);
      }
    }();
  }

  Future<void> dispose() async {
    _disposed = true;
    await _enabledChanges?.cancel();
    await _sessionMoves?.cancel();
    _timer?.cancel();
    await _tick;
  }
}
