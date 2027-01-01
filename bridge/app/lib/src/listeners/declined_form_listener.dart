import "dart:async";

import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show BridgeSseFormDeclined, BridgeSseSessionIdle;
import "package:sesori_shared/sesori_shared.dart" show SessionStatusBusy, SessionStatusIdle, SessionStatusRetry;

import "../repositories/models/normalized_bridge_event.dart";
import "../services/declined_form_service.dart";
import "../services/session_event_dispatcher.dart";

/// Feeds [DeclinedFormService] the declined forms and the ends of turns.
class DeclinedFormListener({
  required final SessionEventDispatcher _events,
  required final DeclinedFormService _service,
}) {
  StreamSubscription<void>? _subscription;

  /// The sessions with a running turn. One turn can end with two events, and
  /// the second would end the turn a notice starts.
  final Set<String> _running = {};

  void start() {
    _subscription = _events.events.listen(
      (sourced) => _observe(event: sourced.event),
      // Source errors are surfaced by the dispatcher's own consumers.
      onError: (Object _) {},
    );
  }

  void _observe({required NormalizedBridgeEvent event}) {
    switch (event) {
      case NormalizedTerminalHandoff(:final payload):
        _observe(event: payload);
      case NormalizedStatusEvent(:final sessionId, status: SessionStatusBusy() || SessionStatusRetry()):
        _running.add(sessionId);
      case NormalizedStatusEvent(:final sessionId, status: SessionStatusIdle()):
        _noteEnded(sessionId: sessionId);
      case NormalizedOtherEvent(event: BridgeSseSessionIdle(:final sessionID)):
        _noteEnded(sessionId: sessionID);
      case NormalizedOtherEvent(event: BridgeSseFormDeclined(:final sessionID, :final serverName, :final reason)):
        _service.noteDeclined(sessionId: sessionID, serverName: serverName, reason: reason);
      case NormalizedMessageEvent() ||
          NormalizedQueuedPromptsEvent() ||
          NormalizedQuotaInterruptionEvent() ||
          NormalizedOtherEvent():
    }
  }

  void _noteEnded({required String sessionId}) {
    if (_running.remove(sessionId)) _service.noteTurnEnded(sessionId: sessionId);
  }

  Future<void> dispose() async => await _subscription?.cancel();
}
