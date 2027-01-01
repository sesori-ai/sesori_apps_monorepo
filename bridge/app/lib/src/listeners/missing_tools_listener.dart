import "dart:async";

import "package:sesori_plugin_interface/sesori_plugin_interface.dart"
    show BridgeSseSessionError, BridgeSseSessionSignInFailed;
import "package:sesori_shared/sesori_shared.dart" show MessageAssistant, MessageError, MessageSender;

import "../repositories/models/normalized_bridge_event.dart";
import "../services/missing_tools_service.dart";
import "../services/session_event_dispatcher.dart";

/// Has [MissingToolsService] check a session once a turn of it ended well and
/// its harness had time to connect. A failed or stopped turn says so itself.
class MissingToolsListener({
  required final Stream<NormalizedSourcedBridgeEvent> _events,
  required final Stream<String> _stoppedSessions,
  required final MissingToolsService _service,
}) {
  final List<StreamSubscription<void>> _subscriptions = [];

  /// The sessions whose agent replied in the running turn, which has not
  /// failed since.
  final Set<String> _replied = {};
  final Map<String, Timer> _timers = {};

  void start() {
    _subscriptions
      // Source errors are surfaced by the dispatcher's own consumers.
      ..add(_events.listen((sourced) => _observe(event: sourced.event), onError: (Object _) {}))
      ..add(_stoppedSessions.listen(_replied.remove));
  }

  void _observe({required NormalizedBridgeEvent event}) {
    if (idleSessionIdOf(event: event) case final sessionId?) {
      if (_replied.remove(sessionId) && event is! NormalizedTerminalHandoff) _schedule(sessionId: sessionId);
      return;
    }
    switch (event) {
      case NormalizedMessageEvent(
        message: MessageAssistant(sessionID: final sessionId, sender: MessageSender.agent),
      ):
        _replied.add(sessionId);
      case NormalizedQuotaInterruptionEvent(:final sessionId) ||
          NormalizedMessageEvent(message: MessageError(sessionID: final sessionId)) ||
          NormalizedOtherEvent(
            event: BridgeSseSessionError(sessionID: final sessionId?) ||
                BridgeSseSessionSignInFailed(sessionID: final sessionId),
          ):
        _replied.remove(sessionId);
      case NormalizedStatusEvent() ||
          NormalizedMessageEvent() ||
          NormalizedQueuedPromptsEvent() ||
          NormalizedOtherEvent() ||
          NormalizedTerminalHandoff():
    }
  }

  void _schedule({required String sessionId}) {
    _timers[sessionId]?.cancel();
    _timers[sessionId] = Timer(MissingToolsService.connectBudget, () {
      _timers.remove(sessionId);
      unawaited(_service.check(sessionId: sessionId));
    });
  }

  Future<void> dispose() async {
    final ended = Future.wait([for (final subscription in _subscriptions) subscription.cancel()]);
    for (final timer in _timers.values) {
      timer.cancel();
    }
    _timers.clear();
    await ended;
  }
}
