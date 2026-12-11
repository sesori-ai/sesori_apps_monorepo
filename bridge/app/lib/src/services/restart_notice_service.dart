import "dart:async";

import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;
import "package:sesori_shared/sesori_shared.dart" show SesoriNotice;

import "../repositories/models/sesori_agent.dart";
import "../repositories/models/session_notice.dart";
import "../repositories/sesori_agent_repository.dart";
import "../repositories/sesori_profile_repository.dart";
import "../repositories/work_list_repository.dart";
import "session_notice_service.dart";

/// Gets Sesori's work going again after a bridge restart. A restart stops
/// every harness process, and with it the sub-agents and background tasks
/// an orchestrator or agent left running, often after its own turn ended,
/// so no running turn records them. Each orchestrator, and each agent that
/// is not paused and has open work or a turn the restart cut off, gets one
/// notice, after its turn, to relaunch that work and continue. A cut-off
/// turn's notice is its continuation and clears its interruption, as the
/// user's Continue does.
class RestartNoticeService({
  required final SesoriProfileRepository _profiles,
  required final SesoriAgentRepository _agents,
  required final WorkListRepository _work,
  required final SessionNoticeService _notices,
}) {
  static const String guidance =
      "Sesori restarted. Any sub-agents or background tasks you had running were stopped; relaunch them from their "
      "worktrees and continue. Don't ask Sesori first.";

  /// The plugins whose members were told in this bridge run.
  final Set<String> _toldPluginIds = {};

  /// Tells the members whose sessions run on [pluginId], once per bridge
  /// run, as the plugin first becomes ready; [cutOffSessionIds] are the
  /// sessions whose turn the restart cut off. Starts the deliveries without
  /// waiting for them; never throws.
  Future<void> notify({required String pluginId, required Set<String> cutOffSessionIds}) async {
    if (!_toldPluginIds.add(pluginId)) return;
    try {
      for (final profile in await _profiles.listProfiles()) {
        if (profile.archivedAt != null) continue;
        for (final member in await _agents.membersOfProfile(profileId: profile.id)) {
          if (member.pluginId != pluginId || member.pause != null) continue;
          if (member.role == SesoriAgentRole.orchestrator ||
              cutOffSessionIds.contains(member.sessionId) ||
              await _hasOpenWork(member: member)) {
            unawaited(_tell(member: member));
          }
        }
      }
    } on Object catch (error, stackTrace) {
      Log.w("Could not tell Sesori's members of plugin $pluginId about the restart", error, stackTrace);
    }
  }

  Future<bool> _hasOpenWork({required SesoriAgent member}) async =>
      (await _work.itemsOf(sessionId: member.sessionId)).any((item) => item.completion == null);

  Future<void> _tell({required SesoriAgent member}) async {
    final outcome = await _notices.deliver(
      sessionId: member.sessionId,
      timing: SessionNoticeTiming.afterTurn,
      // An agent paused while the notice waited stays paused.
      build: () async => (await _agents.agentForSession(sessionId: member.sessionId))?.pause != null
          ? null
          : const SessionNotice(
              summary: "Sesori restarted",
              guidance: guidance,
              reference: null,
              detail: SesoriNotice.bridgeRestarted(),
            ),
      onSent: null,
    );
    Log.i("Restart notice of ${member.role.name} ${member.id}: ${outcome.name}");
  }
}
