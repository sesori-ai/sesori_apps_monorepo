import "dart:async";

import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log, PluginSetupReady;

import "../repositories/models/sesori_agent.dart";
import "../repositories/models/session_notice.dart";
import "../repositories/sesori_agent_repository.dart";
import "../runtime/plugin_runtime.dart";
import "session_notice_service.dart";
import "unreachable_agent_service.dart";

/// Continues the turns of Sesori and its agents that a refused sign-in ended,
/// once their harness is signed in: the refused turn itself, and a turn of the
/// same harness that ended because the refusal stopped it. Each gets one
/// notice rather than its message again, which the harness already has in its
/// history. Sesori is told about a refused agent only once a check confirms
/// the refusal.
///
/// Kept in memory only: after a bridge restart the restart notice alone
/// continues cut-off turns, so none is continued twice.
class RefusedTurnService({
  required final SesoriAgentRepository _agents,
  required final SessionNoticeService _notices,
  required final UnreachableAgentService _unreachable,
}) {
  static const String guidance =
      "Your sign-in was refused and works again. That cut off your last turn, so parts of it may already be done. "
      "Check what is done, then continue with what was asked. Before you repeat a command that changes something "
      "outside this computer, check whether it already ran. Only the interrupted or rejected result of the last tool "
      "call in that turn came from this, not the user. Earlier denials in that turn and any user instructions since "
      "still stand, and this grants no permission. Check which sub-agents or background tasks stopped and relaunch "
      "only those from their worktrees.";

  /// Ends [guidance] for an agent. Sesori itself has nobody to ask.
  static const String agentGuidance = "$guidance Don't ask Sesori first.";

  /// The plugin of each session with a running turn.
  final Map<String, String> _running = {};
  final Map<String, _RefusedTurn> _refused = {};

  /// The sessions a notice continued since their last turn that ended without
  /// a refusal. Refused again, they get none, so it can't loop.
  final Set<String> _continued = {};

  /// Notes that a turn of [sessionId] runs. A new turn, by a message or a
  /// retry, goes on from a refused one by itself.
  void noteTurnRuns({required String sessionId, required String pluginId}) {
    if (_refused[sessionId]?.ended ?? false) _refused.remove(sessionId);
    _running[sessionId] = pluginId;
  }

  void noteTurnEnded({required String sessionId}) {
    _running.remove(sessionId);
    final refused = _refused[sessionId];
    if (refused == null) {
      _continued.remove(sessionId);
    } else {
      refused.ended = true;
    }
  }

  /// Notes that the user stopped [sessionId], so nothing continues it.
  void noteStopped({required String sessionId}) {
    _running.remove(sessionId);
    _refused.remove(sessionId);
  }

  /// Notes that the harness of [plugin] refused the sign-in of [sessionId]'s turn.
  void noteRefused({required String sessionId, required PluginRuntimeSnapshot plugin}) {
    if (_agents.roleOfSession(sessionId: sessionId) == null) return;
    _refused[sessionId] = _RefusedTurn(
      pluginId: plugin.pluginId,
      ended: !_running.containsKey(sessionId),
      toldSesori: false,
    );
    // The harness can have stopped before the refusal reached this service.
    _noteIfStopped(plugin: plugin);
  }

  /// Acts on what a check of [plugin] found.
  void observe({required PluginRuntimeSnapshot plugin}) {
    _noteIfStopped(plugin: plugin);
    if (plugin.setup is! PluginSetupReady ||
        plugin.signInCheckDue ||
        !plugin.startAllowed ||
        plugin.accessGate != PluginRuntimeAccessGate.enabled) {
      return;
    }
    for (final MapEntry(key: sessionId, value: turn) in _refusedOf(pluginId: plugin.pluginId)) {
      if (turn.isContinuing) continue;
      if (!_continued.add(sessionId)) {
        _refused.remove(sessionId);
        continue;
      }
      turn.isContinuing = true;
      unawaited(_continueTurn(sessionId: sessionId, turn: turn));
    }
  }

  List<MapEntry<String, _RefusedTurn>> _refusedOf({required String pluginId}) => [
    for (final entry in _refused.entries)
      if (entry.value.pluginId == pluginId) entry,
  ];

  /// A confirmed refusal stops the harness, and with it every running turn;
  /// none of them reports its end.
  void _noteIfStopped({required PluginRuntimeSnapshot plugin}) {
    if (plugin.setupSource != PluginSetupSource.authenticationFailure || plugin.startAllowed) return;
    final cutOff = [
      for (final MapEntry(key: sessionId, value: pluginId) in _running.entries)
        if (pluginId == plugin.pluginId) sessionId,
    ];
    for (final sessionId in cutOff) {
      _running.remove(sessionId);
      if (_agents.roleOfSession(sessionId: sessionId) == null) continue;
      _refused.putIfAbsent(
        sessionId,
        () => _RefusedTurn(pluginId: plugin.pluginId, ended: true, toldSesori: true),
      );
    }
    for (final MapEntry(key: sessionId, value: turn) in _refusedOf(pluginId: plugin.pluginId)) {
      turn.ended = true;
      if (turn.toldSesori) continue;
      turn.toldSesori = true;
      unawaited(_unreachable.tellSignInFailed(sessionId: sessionId, continuesByItself: true));
    }
  }

  Future<void> _continueTurn({required String sessionId, required _RefusedTurn turn}) async {
    try {
      final outcome = await _notices.deliver(
        sessionId: sessionId,
        timing: SessionNoticeTiming.afterTurn,
        build: () async {
          final member = await _agents.agentForSession(sessionId: sessionId);
          if (member == null || member.pause != null || !identical(_refused[sessionId], turn)) return null;
          return SessionNotice(
            summary: "Sign-in works again · continuing",
            guidance: switch (member.role) {
              SesoriAgentRole.orchestrator => guidance,
              SesoriAgentRole.agent => agentGuidance,
            },
            reference: null,
            detail: null,
          );
        },
        onSent: null,
      );
      Log.i("Notice that session $sessionId's sign-in works again: ${outcome.name}");
    } on Object catch (error, stackTrace) {
      Log.w("Could not continue the refused turn of session $sessionId", error, stackTrace);
    } finally {
      if (identical(_refused[sessionId], turn)) _refused.remove(sessionId);
    }
  }
}

class _RefusedTurn({
  required final String pluginId,

  /// Whether the turn is over, so that a running one is a new turn.
  required var bool ended,
  required var bool toldSesori,
}) {
  bool isContinuing = false;
}
