import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;
import "package:sesori_shared/sesori_shared.dart" show SesoriNotificationKind;

import "../push/push_dispatcher.dart";
import "../push/push_send_outcome.dart";
import "../repositories/agent_outage_repository.dart";
import "../repositories/models/harness_start_blocker.dart";
import "../repositories/models/sesori_agent.dart";
import "../repositories/models/session_quietness.dart";
import "../repositories/sesori_agent_repository.dart";
import "../repositories/session_repository.dart";
import "plugin_lifecycle_service.dart";
import "session_notice_service.dart";

/// Tells the user's phone when nothing has reached Sesori itself for
/// `UnreachableAgentService.tellAfter` although its harness is ready: nobody
/// is above Sesori to hear it instead. Once per blocked stretch, which ends
/// with the next notice that reaches Sesori. That the user was told is stored,
/// so a restart does not tell it again. The push never says what waits.
///
/// A harness that is signed out, turned off or not installed is not told: it
/// isn't ready. Neither is a used-up allowance, which has its own push.
class UnreachableSesoriService({
  required final SesoriAgentRepository _agents,
  required final AgentOutageRepository _outages,
  required final SessionRepository _sessions,
  required final PluginLifecycleService _plugins,
  required final PushDispatcher _push,

  /// This computer's name, or null when it has none.
  required final String? Function() _computerName,
}) {
  /// Why the last notice to each blocked Sesori did not go out.
  final Map<String, SessionNoticeBlockCause> _stretches = {};

  /// Notes [blocked]. True when [tell] is due once its time passes, unless it
  /// already is. An agent blocked begins no stretch.
  bool noteBlocked({required SessionNoticeBlocked blocked}) {
    if (_agents.roleOfSession(sessionId: blocked.sessionId) != SesoriAgentRole.orchestrator) return false;
    _stretches[blocked.sessionId] = blocked.cause;
    return true;
  }

  /// Ends the stretch of [sessionId]: a notice reached Sesori. Never throws.
  Future<void> noteReached({required String sessionId}) async {
    _stretches.remove(sessionId);
    if (_agents.roleOfSession(sessionId: sessionId) != SesoriAgentRole.orchestrator) return;
    try {
      await _agents.setToldUnreachable(sessionId: sessionId, told: false);
    } on Object catch (error, stackTrace) {
      // Only the error's type: a database error quotes its values.
      Log.w("Could not record that Sesori was reached: ${error.runtimeType}", null, stackTrace);
    }
  }

  /// Sends the push about the stretch of [sessionId], unless it was sent or
  /// Sesori was reached meanwhile. True when [tell] is due again after the
  /// same time: its harness isn't ready, its turn still runs and may yet read
  /// what waits, or the push failed. Never throws.
  Future<bool> tell({required String sessionId}) async {
    if (!_stretches.containsKey(sessionId)) return false;
    try {
      if (await _agents.toldUnreachableAt(sessionId: sessionId) != null) return false;
      final sesori = await _agents.agentForSession(sessionId: sessionId);
      if (sesori == null) {
        _stretches.remove(sessionId);
        return false;
      }
      if (sesori.pause != null || await _outages.usedUp(sessionId: sessionId) != null) return true;
      final bool startFails;
      switch (_plugins.startBlocker(pluginId: sesori.pluginId)) {
        case HarnessStartBlocker.signInRequired ||
            HarnessStartBlocker.notInstalled ||
            HarnessStartBlocker.installing ||
            HarnessStartBlocker.outdated ||
            HarnessStartBlocker.turnedOff ||
            HarnessStartBlocker.unusable:
          return true;
        case HarnessStartBlocker.failed:
          startFails = true;
        case HarnessStartBlocker.stopping || HarnessStartBlocker.checking || HarnessStartBlocker.setupUnknown || null:
          startFails = false;
      }
      final quietness = await _sessions.getSessionQuietness(sessionId: sessionId);
      // Read last: Sesori may have been reached during the reads above.
      final blockedBy = _stretches[sessionId];
      if (blockedBy == null) return false;
      final cause = startFails ? SessionNoticeBlockCause.failed : blockedBy;
      if (!startFails && cause != SessionNoticeBlockCause.oldProcess) {
        switch (quietness) {
          case SessionQuietness.working || SessionQuietness.awaitingUser:
            return true;
          case SessionQuietness.quiet || SessionQuietness.unknown:
            break;
        }
      }
      final harness = _plugins.displayName(pluginId: sesori.pluginId);
      final outcome = await _push.sendAgentNotification(
        todoId: "unreachable-${sesori.id}",
        kind: SesoriNotificationKind.urgent,
        agentId: null,
        senderName: null,
        title: "Sesori isn't answering on ${_computerName() ?? "your computer"}",
        body: switch (cause) {
          SessionNoticeBlockCause.failed => "$harness doesn't start. Sesori keeps trying. Open Sesori for details.",
          SessionNoticeBlockCause.oldProcess =>
            "An old $harness process is still running. If this stays, restart the computer.",
          SessionNoticeBlockCause.unconfirmed =>
            "$harness isn't responding. Open Sesori and send a message to try again.",
        },
      );
      if (outcome case PushNotDelivered(reason: PushUndeliveredReason.pushError)) return true;
      Log.i("Told the user that Sesori can't be reached: ${cause.name}");
      // Reached while the push was sent: the next stretch is told again.
      if (_stretches.containsKey(sessionId)) await _agents.setToldUnreachable(sessionId: sessionId, told: true);
      return false;
    } on Object catch (error, stackTrace) {
      // Only the error's type, as above.
      Log.w("Could not tell the user that Sesori can't be reached: ${error.runtimeType}", null, stackTrace);
      return true;
    }
  }
}
