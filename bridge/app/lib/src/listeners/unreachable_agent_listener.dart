import "dart:async";

import "package:sesori_plugin_interface/sesori_plugin_interface.dart"
    show BridgeSseSessionIdle, BridgeSseSessionSignInFailed;
import "package:sesori_shared/sesori_shared.dart" show SessionStatusBusy, SessionStatusIdle;

import "../repositories/models/normalized_bridge_event.dart";
import "../services/session_event_dispatcher.dart";
import "../services/session_notice_service.dart";
import "../services/unreachable_agent_service.dart";
import "../services/unreachable_sesori_service.dart";

/// Runs one timer per agent whose notices are blocked, and has
/// [UnreachableAgentService] tell Sesori once it passes, or for Sesori itself
/// [UnreachableSesoriService] the user. A notice that reaches
/// the agent ends the timer. A turn that failed for a missing sign-in is told
/// right away, unless its harness is checked first (RefusedTurnService).
class UnreachableAgentListener({
  required final Stream<SessionNoticeReach> _source,
  required final Stream<NormalizedSourcedBridgeEvent> _events,
  required final UnreachableAgentService _service,
  required final UnreachableSesoriService _sesori,
}) {
  StreamSubscription<SessionNoticeReach>? _subscription;
  StreamSubscription<NormalizedSourcedBridgeEvent>? _eventsSubscription;
  final Map<String, Timer> _timers = {};
  bool _disposed = false;

  void start() {
    _subscription ??= _source.listen((reach) {
      final sessionId = reach.sessionId;
      switch (reach) {
        case SessionNoticeReached():
          _timers.remove(sessionId)?.cancel();
          unawaited(_service.noteReached(sessionId: sessionId));
          unawaited(_sesori.noteReached(sessionId: sessionId));
        case SessionNoticeBlocked():
          if (_service.noteBlocked(blocked: reach) || _sesori.noteBlocked(blocked: reach)) {
            _schedule(sessionId: sessionId);
          }
      }
    });
    _eventsSubscription ??= _events.listen(
      (sourced) => _observe(event: sourced.event),
      // Source errors are surfaced by the dispatcher's own consumers.
      onError: (Object _) {},
    );
  }

  void _observe({required NormalizedBridgeEvent event}) {
    switch (event) {
      case NormalizedTerminalHandoff(:final payload):
        _observe(event: payload);
      case NormalizedStatusEvent(:final sessionId, status: SessionStatusBusy()):
        _service.noteTurnRuns(sessionId: sessionId);
      case NormalizedStatusEvent(:final sessionId, status: SessionStatusIdle()) ||
          NormalizedOtherEvent(event: BridgeSseSessionIdle(sessionID: final sessionId)):
        _service.noteTurnEnded(sessionId: sessionId);
      case NormalizedOtherEvent(event: BridgeSseSessionSignInFailed(:final sessionID, failsHarness: false)):
        unawaited(_service.tellSignInFailed(sessionId: sessionID, turnEnded: false, continuesByItself: false));
      case NormalizedStatusEvent() ||
          NormalizedMessageEvent() ||
          NormalizedQueuedPromptsEvent() ||
          NormalizedQuotaInterruptionEvent() ||
          NormalizedOtherEvent():
    }
  }

  void _schedule({required String sessionId}) =>
      _timers[sessionId] ??= Timer(UnreachableAgentService.tellAfter, () => unawaited(_tell(sessionId: sessionId)));

  Future<void> _tell({required String sessionId}) async {
    _timers.remove(sessionId);
    // Each only knows its own sessions.
    final again = await _service.tell(sessionId: sessionId) || await _sesori.tell(sessionId: sessionId);
    if (again && !_disposed) _schedule(sessionId: sessionId);
  }

  Future<void> dispose() async {
    _disposed = true;
    for (final timer in _timers.values) {
      timer.cancel();
    }
    _timers.clear();
    await _subscription?.cancel();
    await _eventsSubscription?.cancel();
  }
}
