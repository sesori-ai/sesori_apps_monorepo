import "dart:async";

import "package:rxdart/rxdart.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart"
    show BridgeSseSessionIdle, BridgeSseSessionSignInFailed;
import "package:sesori_shared/sesori_shared.dart" show SessionStatusBusy, SessionStatusIdle, SessionStatusRetry;

import "../repositories/models/normalized_bridge_event.dart";
import "../repositories/plugin_lifecycle_repository.dart";
import "../services/refused_turn_service.dart";
import "../services/session_event_dispatcher.dart";

/// Feeds [RefusedTurnService] the turns, the refused sign-ins, the user's
/// stops, and what the checks of each harness found.
class RefusedTurnListener({
  required final Stream<NormalizedSourcedBridgeEvent> _events,
  required final Stream<String> _stoppedSessionIds,
  required final PluginLifecycleRepository _plugins,
  required final RefusedTurnService _service,
}) {
  final CompositeSubscription _subscriptions = CompositeSubscription();

  void start() {
    _events
        .listen(
          (sourced) => _observe(pluginId: sourced.pluginId, event: sourced.event),
          // Source errors are surfaced by the dispatcher's own consumers.
          onError: (Object _) {},
        )
        .addTo(_subscriptions);
    _stoppedSessionIds.listen((sessionId) => _service.noteStopped(sessionId: sessionId)).addTo(_subscriptions);
    _plugins.snapshots
        .listen((plugins) {
          for (final plugin in plugins) {
            _service.observe(plugin: plugin);
          }
        })
        .addTo(_subscriptions);
  }

  void _observe({required String pluginId, required NormalizedBridgeEvent event}) {
    switch (event) {
      case NormalizedTerminalHandoff(:final payload):
        _observe(pluginId: pluginId, event: payload);
      case NormalizedStatusEvent(:final sessionId, :final status):
        switch (status) {
          case SessionStatusBusy() || SessionStatusRetry():
            _service.noteTurnRuns(sessionId: sessionId, pluginId: pluginId);
          case SessionStatusIdle():
            _service.noteTurnEnded(sessionId: sessionId);
        }
      case NormalizedOtherEvent(event: BridgeSseSessionIdle(:final sessionID)):
        _service.noteTurnEnded(sessionId: sessionID);
      case NormalizedOtherEvent(event: BridgeSseSessionSignInFailed(:final sessionID, failsHarness: true)):
        for (final plugin in _plugins.snapshot) {
          if (plugin.pluginId == pluginId) _service.noteRefused(sessionId: sessionID, plugin: plugin);
        }
      case NormalizedMessageEvent() ||
          NormalizedQueuedPromptsEvent() ||
          NormalizedQuotaInterruptionEvent() ||
          NormalizedOtherEvent():
    }
  }

  Future<void> dispose() => _subscriptions.cancel();
}
