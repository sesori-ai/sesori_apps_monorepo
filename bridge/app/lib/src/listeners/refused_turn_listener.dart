import "dart:async";

import "package:rxdart/rxdart.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart"
    show BridgeSseSessionIdle, BridgeSseSessionSignInFailed, PluginSetupReady;
import "package:sesori_shared/sesori_shared.dart" show SessionStatusBusy, SessionStatusIdle, SessionStatusRetry;

import "../repositories/models/normalized_bridge_event.dart";
import "../repositories/plugin_lifecycle_repository.dart";
import "../runtime/plugin_runtime.dart";
import "../services/refused_turn_service.dart";
import "../services/session_event_dispatcher.dart";

/// Feeds [RefusedTurnService] the turns, the refused sign-ins, the user's
/// stops, and what the checks of each harness found.
class RefusedTurnListener({
  required final SessionEventDispatcher _events,
  required final Stream<String> _stoppedSessionIds,
  required final PluginLifecycleRepository _plugins,
  required final RefusedTurnService _service,
}) {
  final CompositeSubscription _subscriptions = CompositeSubscription();

  /// What was last found of each harness's sign-in.
  final Map<String, _SignIn> _found = {};

  void start() {
    _events.events
        .listen(
          (sourced) => _observe(pluginId: sourced.pluginId, generation: sourced.generation, event: sourced.event),
          // Source errors are surfaced by the dispatcher's own consumers.
          onError: (Object _) {},
        )
        .addTo(_subscriptions);
    _stoppedSessionIds.listen((sessionId) => _service.noteStopped(sessionId: sessionId)).addTo(_subscriptions);
    _plugins.snapshots
        .listen((plugins) {
          for (final plugin in plugins) {
            unawaited(_check(plugin: plugin));
          }
        })
        .addTo(_subscriptions);
  }

  /// Acts on what was found of [plugin]'s sign-in, once the turns that ended
  /// before that were noted: their ends take longer to get here.
  Future<void> _check({required PluginRuntimeSnapshot plugin}) async {
    final pluginId = plugin.pluginId;
    final signIn = switch (plugin) {
      PluginRuntimeSnapshot(setupSource: PluginSetupSource.authenticationFailure, startAllowed: false) =>
        _SignIn.refused,
      PluginRuntimeSnapshot(
        setup: PluginSetupReady(),
        signInCheckDue: false,
        startAllowed: true,
        accessGate: PluginRuntimeAccessGate.enabled,
      ) =>
        _SignIn.works,
      _ => _SignIn.unsettled,
    };
    if (_found[pluginId] == signIn) return;
    _found[pluginId] = signIn;
    if (signIn == _SignIn.unsettled) return;
    await _events.settled(pluginId: pluginId);
    switch (signIn) {
      case _SignIn.refused:
        _service.noteSignedOut(pluginId: pluginId, generation: plugin.generation);
      case _SignIn.works:
        _service.noteSignedIn(pluginId: pluginId);
      case _SignIn.unsettled:
        break;
    }
  }

  void _observe({required String pluginId, required int? generation, required NormalizedBridgeEvent event}) {
    switch (event) {
      case NormalizedTerminalHandoff(:final payload):
        _observe(pluginId: pluginId, generation: generation, event: payload);
      case NormalizedStatusEvent(:final sessionId, :final status):
        switch (status) {
          case SessionStatusBusy() || SessionStatusRetry():
            _service.noteTurnRuns(sessionId: sessionId, pluginId: pluginId, generation: generation);
          case SessionStatusIdle():
            _service.noteTurnEnded(sessionId: sessionId);
        }
      case NormalizedOtherEvent(event: BridgeSseSessionIdle(:final sessionID)):
        _service.noteTurnEnded(sessionId: sessionID);
      case NormalizedOtherEvent(event: BridgeSseSessionSignInFailed(:final sessionID, failsHarness: true)):
        _service.noteRefused(sessionId: sessionID, pluginId: pluginId);
      case NormalizedMessageEvent() ||
          NormalizedQueuedPromptsEvent() ||
          NormalizedQuotaInterruptionEvent() ||
          NormalizedOtherEvent():
    }
  }

  Future<void> dispose() => _subscriptions.cancel();
}

enum _SignIn() {
  /// A check confirmed the refusal, which stopped the harness.
  refused,
  works,

  /// Being checked, turned off, or in need of something else.
  unsettled,
}
