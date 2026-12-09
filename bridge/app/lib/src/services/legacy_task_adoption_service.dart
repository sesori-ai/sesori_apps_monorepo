import "package:clock/clock.dart";
import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show containsSessionNoticeMarker;
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;
import "package:sesori_shared/sesori_shared.dart";

import "../repositories/duty_repository.dart";
import "../repositories/models/scheduled_task_record.dart";
import "../repositories/models/sesori_duty.dart";
import "../repositories/models/session_notice.dart";
import "../repositories/project_repository.dart";
import "../repositories/scheduled_task_repository.dart";
import "../repositories/sesori_agent_repository.dart";
import "../repositories/sesori_profile_repository.dart";
import "../repositories/session_repository.dart";
import "duty_service.dart";
import "scheduled_task_service.dart";
import "session_notice_service.dart";
import "work_list_service.dart";

/// Moves the 1.x scheduled tasks into duties of the computer's first profile,
/// then asks that profile's orchestrator to give each the right owner.
///
/// Setup adopts the tasks from before; every start, and every change to the
/// tasks, adopts any left over or made since by a v1.16 app. Until a profile
/// exists the tasks keep running as tasks.
class LegacyTaskAdoptionService({
  required final DutyRepository _duties,
  required final ScheduledTaskRepository _tasks,
  required final ScheduledTaskService _taskService,
  required final ProjectRepository _projects,
  required final SesoriAgentRepository _agents,
  required final SessionRepository _sessions,
  required final SessionNoticeService _notices,
  required final SesoriProfileRepository _profiles,
  required final Clock _clock,
}) {
  /// Adopts every task left into the first profile that is not archived, if
  /// any. Returns whether a task was adopted, so the caller can ask the
  /// orchestrator to give it an owner.
  Future<bool> adoptPending() async {
    if (!_profiles.hasProfiles) return false;
    try {
      final profiles = await _profiles.listProfiles();
      final first = profiles.where((profile) => profile.archivedAt == null).firstOrNull;
      if (first == null) return false;
      return await adopt(profileId: first.id) > 0;
    } on Object catch (error, stackTrace) {
      Log.w("Could not adopt the scheduled tasks left over", error, stackTrace);
      return false;
    }
  }

  /// Moves every task that has runs left into a duty of [profileId], owned by
  /// its orchestrator and marked as needing an owner, and deletes the task,
  /// so a v1.16 app can no longer resume it beside its duty. The task's name
  /// and prompt are kept as written, and its command runs before each fire
  /// in the folder it ran in. All of it lands in one transaction, so no task
  /// both runs as a task and fires as a duty, and a second adoption finds
  /// nothing left; apps that list the tasks hear of it once it is stored.
  /// Should it fail, every task stays a scheduled task that keeps running,
  /// and setup goes on. Returns how many tasks were adopted.
  Future<int> adopt({required String profileId}) async {
    try {
      final adopted = await _duties.transaction(action: () => _adoptAll(profileId: profileId));
      if (adopted.count > 0) await _taskService.announceRemoved(targetSessionIds: adopted.targetSessionIds);
      return adopted.count;
    } on Object catch (error, stackTrace) {
      Log.w("Could not adopt the scheduled tasks as duties of Sesori profile $profileId", error, stackTrace);
      return 0;
    }
  }

  /// Returns how many tasks were adopted and the sessions the adopted
  /// same-session tasks continued.
  ///
  /// A duty's work runs without asking for approval, so a task that asked is
  /// adopted off, as is one whose command was lost with its project; the
  /// summary says why, for Sesori and the user to decide.
  Future<({int count, Set<String> targetSessionIds})> _adoptAll({required String profileId}) async {
    final now = _clock.now();
    final tasks = await _tasks.listUncompleted();
    if (tasks.isEmpty) return (count: 0, targetSessionIds: <String>{});
    for (final task in tasks) {
      final definition = task.definition;
      final folder = await _commandFolder(task: task);
      final asked = definition.approvalMode != TaskApprovalMode.approveAll;
      final commandLost = task.command != null && folder == null;
      final name = _unframed(
        text: _cut(text: definition.name.trim(), max: DutyService.maxNameLength),
      );
      await _duties.create(
        profileId: profileId,
        ownerAgentId: null,
        name: name,
        label: null,
        cadence: DutyCadence.scheduled(schedule: definition.schedule, timeZone: definition.timeZone),
        template: WorkTemplate(
          name: name,
          summary: _cut(
            text: _origin(task: task, folder: folder, asked: asked),
            max: WorkListService.maxSummaryLength,
          ),
          details: switch (_promptText(prompt: definition.prompt)) {
            final text? => _cut(text: text, max: WorkListService.maxDetailsLength),
            null => null,
          },
          subtasks: const [],
          command: switch ((task.command, folder)) {
            (final command?, final folder?) => WorkCommand(command: command, workingDirectory: folder),
            _ => null,
          },
        ),
        enabled: task.enabled && !asked && !commandLost,
        nextDueAt: task.nextDueAt,
        needsReassignment: true,
        now: now,
      );
      await _tasks.delete(taskId: task.id);
    }
    Log.i("Adopted ${tasks.length} scheduled tasks as duties of Sesori profile $profileId");
    return (count: tasks.length, targetSessionIds: {for (final task in tasks) ?task.targetSessionId});
  }

  /// Tells each orchestrator, after its turn, which adopted duties still
  /// need an owner, in one notice per profile. The duties are marked told
  /// once it is sent, so a notice lost before then is sent again at the next
  /// call; setup calls this, and so does every start.
  Future<void> resumePending() async {
    try {
      final profileIds = {for (final duty in await _duties.needingReassignment()) duty.profileId};
      await Future.wait([for (final profileId in profileIds) _tell(profileId: profileId)]);
    } on Object catch (error, stackTrace) {
      Log.w("Could not ask Sesori to give the adopted duties an owner", error, stackTrace);
    }
  }

  Future<void> _tell({required String profileId}) async {
    final orchestrator = await _agents.orchestratorOf(profileId: profileId);
    // The profile's recovery logs a missing orchestrator; the next start
    // tells the new one.
    if (orchestrator == null) return;
    var told = <String>{};
    final outcome = await _notices.deliver(
      sessionId: orchestrator.sessionId,
      timing: SessionNoticeTiming.afterTurn,
      build: () async {
        final duties = [
          for (final duty in await _duties.needingReassignment())
            if (duty.profileId == profileId) duty,
        ];
        if (duties.isEmpty) return null;
        told = {for (final duty in duties) duty.id};
        return _notice(duties: duties);
      },
      onSent: () => _duties.clearReassignment(dutyIds: told),
    );
    Log.i("Asked Sesori of profile $profileId to give the adopted duties an owner: ${outcome.name}");
  }

  static SessionNotice _notice({required List<SesoriDuty> duties}) {
    final count = duties.length == 1 ? "1 scheduled task" : "${duties.length} scheduled tasks";
    final lines = [
      for (final duty in duties)
        [
          "- “${duty.name}” (id: ${duty.id})",
          if (duty.template.summary case final origin?) "  $origin",
          if (duty.template.command case final command?)
            "  Each fire first runs this command in ${command.workingDirectory}: ${command.command}",
          if (!duty.enabled) "  It is off.",
        ].join("\n"),
    ];
    return SessionNotice(
      summary: "Sesori took over $count from before it was set up.",
      guidance:
          "Before you were set up, this computer ran scheduled tasks. Each is now one of your duties, with the "
          "same name and schedule, and its work item carries the task's prompt as it was written. They are yours "
          "for now: give each to the agent that should do it with update_duty's owner, making agents with "
          "create_agent as needed (in the folder the task ran in), and keep the ones that are yours. Leave the ones "
          "that are off as they are unless the user asks for them back; turn on one that asked before acting only "
          "once the user agrees that it runs without asking. The duties:\n${_unframed(text: lines.join("\n"))}",
      reference: null,
      detail: SesoriNotice.reassignDuties(dutyIds: [for (final duty in duties) duty.id]),
    );
  }

  /// Where and how the task ran, for whoever takes the duty on.
  static String _origin({required ScheduledTaskRecord task, required String? folder, required bool asked}) {
    final definition = task.definition;
    final where = folder ?? "a project that is gone";
    final model = switch (definition.model) {
      final model? => ", model ${model.providerID}/${model.modelID}",
      null => "",
    };
    final session = switch (definition.runMode) {
      TaskRunModeSameSession() => "continuing one session",
      TaskRunModeNewSession() || TaskRunModeUnknown() => "a new session each run",
    };
    return [
      "Was a scheduled task: ran in $where with ${definition.pluginId}$model, $session.",
      if (asked) "It asked before acting; as a duty its work runs without asking.",
      if (task.command case final command? when folder == null) "Its command was lost with its project: $command",
    ].join(" ");
  }

  /// The prompt as the user wrote it: its text, or the slash command.
  static String? _promptText({required ScheduledTaskPrompt prompt}) => switch (prompt) {
    ScheduledTaskPromptText(:final text) => text,
    ScheduledTaskPromptCommand(:final name, :final arguments) => arguments == null ? "/$name" : "/$name $arguments",
    // The bridge stores only the kinds it knows.
    ScheduledTaskPromptUnknown() => null,
  };

  /// Where the task's command ran: the session a same-session task continues,
  /// while it is still there, otherwise the project's folder; null when the
  /// project is gone.
  Future<String?> _commandFolder({required ScheduledTaskRecord task}) async {
    if (task.definition.runMode is TaskRunModeSameSession) {
      if (task.targetSessionId case final targetId?) {
        if (await _sessions.getStoredSession(sessionId: targetId) case final target? when target.archivedAt == null) {
          return target.worktreePath ?? target.directory;
        }
      }
    }
    return await _projects.projectPath(projectId: task.definition.projectId);
  }

  /// [text] with its notice markers' brackets softened, so a task's own text
  /// can neither end a notice nor fake a part of one.
  static String _unframed({required String text}) {
    if (!containsSessionNoticeMarker(text: text)) return text;
    return text.replaceAll("[", "(").replaceAll("]", ")");
  }

  /// [text] cut to [max] characters, so the work list takes every fire.
  static String _cut({required String text, required int max}) {
    if (text.length <= max) return text;
    return "${text.substring(0, max - 1)}…";
  }
}
