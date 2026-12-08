import "package:clock/clock.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;
import "package:sesori_shared/sesori_shared.dart";

import "../repositories/duty_repository.dart";
import "../repositories/models/scheduled_task_record.dart";
import "../repositories/models/sesori_duty.dart";
import "../repositories/models/session_notice.dart";
import "../repositories/project_repository.dart";
import "../repositories/scheduled_task_repository.dart";
import "../repositories/sesori_agent_repository.dart";
import "scheduled_task_service.dart";
import "session_notice_service.dart";
import "work_list_service.dart";

/// Turns the scheduled tasks a computer ran before Sesori was set up into
/// duties of its first profile, then asks that profile's orchestrator to give
/// each the right owner.
///
/// Tasks a v1.16 app makes after setup stay scheduled tasks: only setup
/// adopts.
class LegacyTaskAdoptionService({
  required final DutyRepository _duties,
  required final ScheduledTaskRepository _tasks,
  required final ScheduledTaskService _taskService,
  required final ProjectRepository _projects,
  required final SesoriAgentRepository _agents,
  required final SessionNoticeService _notices,
  required final Clock _clock,
}) {
  /// Makes every task that has runs left a duty of [profileId], owned by its
  /// orchestrator and marked as needing an owner, then turns the task off.
  /// The task's name and prompt are kept as written, and its command runs
  /// before each fire in the folder it ran in. All of it lands in one
  /// transaction, so no task both runs as a task and fires as a duty; apps
  /// that list the tasks hear of it once it is stored.
  Future<void> adopt({required String profileId}) async {
    final targetSessionIds = await _duties.transaction(action: () => _adoptAll(profileId: profileId));
    await _taskService.announceTurnedOff(targetSessionIds: targetSessionIds);
  }

  /// Returns the sessions the adopted same-session tasks continued.
  Future<Set<String>> _adoptAll({required String profileId}) async {
    final now = _clock.now();
    final tasks = await _tasks.listUncompleted();
    for (final task in tasks) {
      final definition = task.definition;
      final folder = await _projects.projectPath(projectId: definition.projectId);
      await _duties.create(
        profileId: profileId,
        ownerAgentId: null,
        name: definition.name,
        label: null,
        cadence: DutyCadence.scheduled(schedule: definition.schedule, timeZone: definition.timeZone),
        template: WorkTemplate(
          name: _cut(text: definition.name.trim(), max: WorkListService.maxNameLength),
          summary: _cut(
            text: _origin(definition: definition, folder: folder),
            max: WorkListService.maxSummaryLength,
          ),
          details: switch (_promptText(prompt: definition.prompt)) {
            final text? => _cut(text: text, max: WorkListService.maxDetailsLength),
            null => null,
          },
          subtasks: const [],
          command: _command(task: task, folder: folder),
        ),
        enabled: task.enabled,
        nextDueAt: task.nextDueAt,
        needsReassignment: true,
        now: now,
      );
      await _tasks.setEnabled(taskId: task.id, enabled: false, nextDueAt: null, now: now);
    }
    Log.i("Adopted ${tasks.length} scheduled tasks as duties of Sesori profile $profileId");
    return {for (final task in tasks) ?task.targetSessionId};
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
          if (!duty.enabled) "  It is off: the task was paused.",
        ].join("\n"),
    ];
    return SessionNotice(
      summary: "Sesori took over $count from before it was set up.",
      guidance:
          "Before you were set up, this computer ran scheduled tasks. Each is now one of your duties, with the "
          "same name and schedule, and its work item carries the task's prompt as it was written. They are yours "
          "for now: give each to the agent that should do it with update_duty's owner, making agents with "
          "create_agent as needed (in the folder the task ran in), and keep the ones that are yours. Leave the ones "
          "that are off as they are unless the user asks for them back. The duties:\n${lines.join("\n")}",
      reference: null,
      detail: SesoriNotice.reassignDuties(dutyIds: [for (final duty in duties) duty.id]),
    );
  }

  /// Where and how the task ran, for whoever takes the duty on.
  static String _origin({required ScheduledTaskDefinition definition, required String? folder}) {
    final where = folder ?? "a project that is gone";
    final model = switch (definition.model) {
      final model? => ", model ${model.providerID}/${model.modelID}",
      null => "",
    };
    final session = switch (definition.runMode) {
      TaskRunModeSameSession() => "continuing one session",
      TaskRunModeNewSession() || TaskRunModeUnknown() => "a new session each run",
    };
    return "Was a scheduled task: ran in $where with ${definition.pluginId}$model, $session.";
  }

  /// The prompt as the user wrote it: its text, or the slash command.
  static String? _promptText({required ScheduledTaskPrompt prompt}) => switch (prompt) {
    ScheduledTaskPromptText(:final text) => text,
    ScheduledTaskPromptCommand(:final name, :final arguments) => arguments == null ? "/$name" : "/$name $arguments",
    // The bridge stores only the kinds it knows.
    ScheduledTaskPromptUnknown() => null,
  };

  static WorkCommand? _command({required ScheduledTaskRecord task, required String? folder}) {
    final command = task.command;
    if (command == null) return null;
    if (folder == null) {
      Log.w("Scheduled task ${task.id} keeps no command as a duty: its project ${task.definition.projectId} is gone");
      return null;
    }
    return WorkCommand(command: command, workingDirectory: folder);
  }

  /// [text] cut to [max] characters, so the work list takes every fire.
  static String _cut({required String text, required int max}) {
    if (text.length <= max) return text;
    return "${text.substring(0, max - 1)}…";
  }
}
