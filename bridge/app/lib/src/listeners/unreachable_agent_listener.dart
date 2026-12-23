import "dart:async";

import "../services/session_notice_service.dart";
import "../services/unreachable_agent_service.dart";

/// Runs one timer per agent whose notices are blocked, and has
/// [UnreachableAgentService] tell Sesori once it passes. A notice that reaches
/// the agent ends the timer.
class UnreachableAgentListener({
  required final Stream<SessionNoticeReach> _source,
  required final UnreachableAgentService _service,
}) {
  StreamSubscription<SessionNoticeReach>? _subscription;
  final Map<String, Timer> _timers = {};
  bool _disposed = false;

  void start() {
    _subscription ??= _source.listen((reach) {
      final sessionId = reach.sessionId;
      switch (reach) {
        case SessionNoticeReached():
          _timers.remove(sessionId)?.cancel();
          unawaited(_service.noteReached(sessionId: sessionId));
        case SessionNoticeBlocked():
          if (_service.noteBlocked(blocked: reach)) _schedule(sessionId: sessionId);
      }
    });
  }

  void _schedule({required String sessionId}) =>
      _timers[sessionId] ??= Timer(UnreachableAgentService.tellAfter, () => unawaited(_tell(sessionId: sessionId)));

  Future<void> _tell({required String sessionId}) async {
    _timers.remove(sessionId);
    final again = await _service.tell(sessionId: sessionId);
    if (again && !_disposed) _schedule(sessionId: sessionId);
  }

  Future<void> dispose() async {
    _disposed = true;
    for (final timer in _timers.values) {
      timer.cancel();
    }
    _timers.clear();
    await _subscription?.cancel();
  }
}
