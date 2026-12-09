import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show containsSessionNoticeMarker;
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;

import "../repositories/legacy_task_removal_repository.dart";
import "../repositories/models/removed_legacy_task.dart";
import "../repositories/models/session_notice.dart";
import "../repositories/sesori_agent_repository.dart";
import "scheduled_task_change_description_builder.dart";
import "session_notice_service.dart";

/// Tells each profile's orchestrator, once, which 1.x scheduled tasks the
/// update deleted, so the user can ask for any of them back as a duty.
class LegacyTaskRemovalService({
  required final LegacyTaskRemovalRepository _removals,
  required final SesoriAgentRepository _agents,
  required final SessionNoticeService _notices,
}) {
  static const ScheduledTaskChangeDescriptionBuilder _schedules = ScheduledTaskChangeDescriptionBuilder();

  /// Sends one after-turn notice per profile still to be told. A profile's
  /// removals go once its notice is sent, so a notice lost before then is
  /// sent again at the next start; a profile without an orchestrator is
  /// never told.
  Future<void> resumePending() async {
    try {
      final byProfile = <String, List<RemovedLegacyTask>>{};
      for (final task in await _removals.pending()) {
        (byProfile[task.profileId] ??= []).add(task);
      }
      await Future.wait([
        for (final MapEntry(key: profileId, value: tasks) in byProfile.entries)
          _tell(profileId: profileId, tasks: tasks),
      ]);
    } on Object catch (error, stackTrace) {
      Log.w("Could not tell Sesori which 1.x scheduled tasks were removed", error, stackTrace);
    }
  }

  Future<void> _tell({required String profileId, required List<RemovedLegacyTask> tasks}) async {
    final orchestrator = await _agents.orchestratorOf(profileId: profileId);
    if (orchestrator == null) {
      Log.i("Sesori profile $profileId has no orchestrator to tell of ${tasks.length} removed 1.x scheduled tasks");
      await _removals.clear(profileId: profileId);
      return;
    }
    final outcome = await _notices.deliver(
      sessionId: orchestrator.sessionId,
      timing: SessionNoticeTiming.afterTurn,
      build: () => _notice(tasks: tasks),
      onSent: () => _removals.clear(profileId: profileId),
    );
    Log.i("Told Sesori of profile $profileId of ${tasks.length} removed 1.x scheduled tasks: ${outcome.name}");
  }

  static SessionNotice _notice({required List<RemovedLegacyTask> tasks}) {
    final count = tasks.length == 1 ? "1 scheduled task" : "${tasks.length} scheduled tasks";
    final listed = [
      for (final task in tasks)
        "“${task.name.trim()}”, ${_schedules.scheduleIn(schedule: task.schedule, timeZone: task.timeZone)}",
    ];
    return SessionNotice(
      summary: _unframed(
        text:
            "This update removed $count from the older Sesori app: ${listed.join("; ")}. "
            "Ask me to set any of them up again as a duty.",
      ),
      guidance: _unframed(
        text:
            "Sesori 2.0 runs recurring work as duties, so this update deleted the older app's scheduled tasks. Tell "
            "the user which went, and offer to recreate any of them as a duty with create_duty; recreate none until "
            "the user asks. The removed tasks:\n${[for (final line in listed) "- $line"].join("\n")}",
      ),
      reference: null,
      detail: null,
    );
  }

  /// [text] with its notice markers' brackets softened, so a task's name can
  /// neither end a notice nor fake a part of one.
  static String _unframed({required String text}) {
    if (!containsSessionNoticeMarker(text: text)) return text;
    return text.replaceAll("[", "(").replaceAll("]", ")");
  }
}
