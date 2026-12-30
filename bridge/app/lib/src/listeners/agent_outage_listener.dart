import "dart:async";

import "package:sesori_plugin_interface/sesori_plugin_interface.dart"
    show BridgeSseSessionError, BridgeSseSessionSignInFailed;
import "package:sesori_shared/sesori_shared.dart"
    show MessageAssistant, MessageError, MessageErrorKind, MessageSender, SessionStatusBusy;

import "../repositories/models/agent_outage.dart";
import "../repositories/models/normalized_bridge_event.dart";
import "../services/agent_outage_service.dart";
import "../services/session_event_dispatcher.dart";
import "../services/session_prompt_service.dart" show SessionPromptDefaultsChange;

/// Reports how the agents' turns go to [AgentOutageService], and has it settle
/// each session [AgentOutageService.settleAfter] what is to be judged.
class AgentOutageListener({
  required final Stream<NormalizedSourcedBridgeEvent> _events,
  required final Stream<String> _stoppedSessions,
  required final Stream<SessionPromptDefaultsChange> _selections,
  required final AgentOutageService _service,
}) {
  StreamSubscription<NormalizedSourcedBridgeEvent>? _eventsSubscription;
  StreamSubscription<String>? _stopsSubscription;
  StreamSubscription<SessionPromptDefaultsChange>? _selectionsSubscription;
  final Map<String, Timer> _timers = {};

  void start() {
    _eventsSubscription ??= _events.listen(
      (sourced) => _observe(event: sourced.event),
      // Source errors are surfaced by the dispatcher's own consumers.
      onError: (Object _) {},
    );
    _stopsSubscription ??= _stoppedSessions.listen((sessionId) => _service.noteStop(sessionId: sessionId));
    _selectionsSubscription ??= _selections
        .where((change) => change.isOtherModel)
        .listen((change) => unawaited(_service.forgetModelLimit(sessionId: change.sessionId)));
  }

  void _observe({required NormalizedBridgeEvent event}) {
    if (idleSessionIdOf(event: event) case final sessionId?) {
      // The bridge stopped the harness under the turn.
      if (event is NormalizedTerminalHandoff) _service.noteStop(sessionId: sessionId);
      if (_service.noteTurnEnded(sessionId: sessionId)) _schedule(sessionId: sessionId);
      return;
    }
    switch (event) {
      case NormalizedStatusEvent(:final sessionId, status: SessionStatusBusy()):
        _service.noteTurnRuns(sessionId: sessionId);
      case NormalizedMessageEvent(
        message: MessageAssistant(sessionID: final sessionId, sender: MessageSender.agent),
      ):
        _service.noteReply(sessionId: sessionId);
      case NormalizedQuotaInterruptionEvent(:final sessionId, :final resetAt, :final limitedModel):
        _noteFailure(
          sessionId: sessionId,
          failure: AgentOutage.usedUp(resetAt: resetAt, limitedModel: limitedModel),
        );
      // Not every failed turn comes with a session error: some Pi ones only show their failed row.
      case NormalizedOtherEvent(event: BridgeSseSessionError(sessionID: final sessionId?)) ||
          NormalizedMessageEvent(
            message: MessageError(sessionID: final sessionId, kind: MessageErrorKind.failure),
          ):
        _noteFailure(sessionId: sessionId, failure: const AgentOutage.failed());
      case NormalizedOtherEvent(event: BridgeSseSessionSignInFailed(sessionID: final sessionId)):
        _service.noteSignInFailure(sessionId: sessionId);
      case NormalizedStatusEvent() ||
          NormalizedMessageEvent() ||
          NormalizedQueuedPromptsEvent() ||
          NormalizedOtherEvent() ||
          NormalizedTerminalHandoff():
    }
  }

  void _noteFailure({required String sessionId, required AgentOutage failure}) {
    if (_service.noteFailure(sessionId: sessionId, failure: failure)) _schedule(sessionId: sessionId);
  }

  void _schedule({required String sessionId}) {
    _timers[sessionId]?.cancel();
    late final Timer timer;
    timer = _timers[sessionId] = Timer(AgentOutageService.settleAfter, () {
      unawaited(_service.settle(sessionId: sessionId, isCurrent: () => identical(_timers[sessionId], timer)));
    });
  }

  Future<void> dispose() async {
    await _eventsSubscription?.cancel();
    await _stopsSubscription?.cancel();
    await _selectionsSubscription?.cancel();
    for (final timer in _timers.values) {
      timer.cancel();
    }
    _timers.clear();
  }
}
