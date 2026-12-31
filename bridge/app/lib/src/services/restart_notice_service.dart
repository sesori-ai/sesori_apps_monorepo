import "dart:async";

import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log, PluginOperationException;
import "package:sesori_shared/sesori_shared.dart" show SesoriNotice;

import "../repositories/models/sesori_agent.dart";
import "../repositories/models/session_notice.dart";
import "../repositories/models/session_operation.dart";
import "../repositories/sesori_agent_repository.dart";
import "../repositories/sesori_profile_repository.dart";
import "../repositories/session_repository.dart";
import "../repositories/work_list_repository.dart";
import "session_mutation_dispatcher.dart";
import "session_notice_service.dart";

/// Gets Sesori's work going again after a bridge restart, which can stop the
/// harness processes and with them the sub-agents and background tasks an
/// orchestrator or agent left running; a shared harness server (OpenCode 2)
/// may keep them running. Each member that is not paused and has open work,
/// or a turn of its own or of one of its sub-agents that the restart cut off,
/// gets one notice, after its turn, to resume or relaunch the work that
/// stopped and continue. An idle member without either gets none: opening the desktop app
/// would otherwise start a turn nobody asked for. A shell command it left
/// running in the background is not recorded, so that alone sends nothing.
/// A cut-off turn's notice is its continuation: once sent, it drops the
/// turn's interruption, so the transcript shows no Interrupted line or
/// Continue beside the notice.
class RestartNoticeService({
  required final SesoriProfileRepository _profiles,
  required final SesoriAgentRepository _agents,
  required final WorkListRepository _work,
  required final SessionRepository _sessions,
  required final SessionNoticeService _notices,
  required final SessionMutationDispatcher _mutations,
}) {
  static const String guidance =
      "Sesori restarted. Sub-agents or background tasks you had running may have been stopped; check which are "
      "still running. $_resumeGuidance Then continue. Don't ask Sesori first.";

  /// Resuming comes first: a relaunched sub-agent starts over. The command a
  /// sub-agent was running is not run again by itself, and may be half done.
  static const String _resumeGuidance =
      "Resume a sub-agent the restart stopped, if you can, by sending it a message to go on (SendMessage with its id "
      "in Claude Code): it still knows what it did. Tell it that the restart may have cut off its last command, so "
      "it checks what that did before running it again. Relaunch, from their worktrees, only the sub-agents you "
      "can't resume and the background tasks that stopped.";

  /// For a member whose own turn the restart cut off: the harness records the
  /// cut-off as the user rejecting or interrupting the running tool, which
  /// would otherwise read as the user asking it to stop.
  static const String cutOffGuidance =
      "Sesori restarted and cut off one of your turns mid-task. Only the interrupted or rejected result of the last "
      "tool call in the turn the restart cut off came from the restart, not the user. Earlier denials in that turn "
      "and any user instructions since still stand, and the restart grants no permission. Check which sub-agents or "
      "background tasks stopped. $_resumeGuidance Then continue the interrupted task where you left off. Don't ask "
      "Sesori first.";

  /// Tells the members whose sessions run on [pluginId]; [cutOffSessionIds]
  /// are the sessions whose turn the restart cut off. Starts the deliveries
  /// without waiting for them; never throws.
  Future<void> notify({required String pluginId, required Set<String> cutOffSessionIds}) async {
    try {
      final cutOffRootIds = await _rootsOf(sessionIds: cutOffSessionIds);
      for (final profile in await _profiles.listProfiles()) {
        if (profile.archivedAt != null) continue;
        for (final member in await _agents.membersOfProfile(profileId: profile.id)) {
          if (member.pluginId != pluginId || member.pause != null) continue;
          if (cutOffRootIds.contains(member.sessionId) || await _hasOpenWork(member: member)) {
            unawaited(_tell(member: member, cutOff: cutOffSessionIds.contains(member.sessionId)));
          }
        }
      }
    } on Object catch (error, stackTrace) {
      Log.w("Could not tell Sesori's members of plugin $pluginId about the restart", error, stackTrace);
    }
  }

  /// [sessionIds] with each sub-agent's session replaced by the one that
  /// started it. A session that is gone is left out.
  Future<Set<String>> _rootsOf({required Set<String> sessionIds}) async {
    final roots = <String>{};
    for (final sessionId in sessionIds) {
      try {
        final family = await _sessions.resolveSessionFamily(
          sessionId: sessionId,
          operation: SessionOperation.getSessionStatuses,
        );
        roots.add(family.rootSessionId);
      } on PluginOperationException catch (error, stackTrace) {
        Log.w("Could not find who started the cut-off session $sessionId", error, stackTrace);
      }
    }
    return roots;
  }

  Future<bool> _hasOpenWork({required SesoriAgent member}) async =>
      (await _work.itemsOf(sessionId: member.sessionId)).any((item) => item.isActionable);

  Future<void> _tell({required SesoriAgent member, required bool cutOff}) async {
    final outcome = await _notices.deliver(
      sessionId: member.sessionId,
      timing: SessionNoticeTiming.afterTurn,
      // An agent paused while the notice waited stays paused.
      build: () async => (await _agents.agentForSession(sessionId: member.sessionId))?.pause != null
          ? null
          : SessionNotice(
              summary: cutOff ? "Sesori restarted · continuing the cut-off turn" : "Sesori restarted",
              guidance: cutOff ? cutOffGuidance : guidance,
              reference: null,
              detail: const SesoriNotice.bridgeRestarted(),
            ),
      onSent: cutOff ? () => _mutations.clearInterruption(sessionId: member.sessionId) : null,
    );
    Log.i("Restart notice of ${member.role.name} ${member.id}: ${outcome.name}");
  }
}
