import "dart:async";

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
import "scheduled_task_occurrence_calculator.dart";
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
  required final ScheduledTaskOccurrenceCalculator _calculator,
  required final Clock _clock,
}) {
  /// How an adopted duty's summary starts.
  static const String _origin = "Was a scheduled task";

  /// How the summary of a duty adopted from a task made after setup starts.
  static const String _sinceOrigin = "$_origin, made since on an older app";

  /// Adopts the tasks of every change to them, one pass at a time, and asks
  /// the orchestrator to give what a pass adopted an owner. A pass's own
  /// change makes one more, empty pass.
  StreamSubscription<bool> adoptOnChanges() => _taskService.changes.asyncMap((_) => adoptPending()).listen((adopted) {
    if (adopted) unawaited(resumePending());
  });

  /// Adopts every task left into the first profile that is not archived, if
  /// any. Returns whether a task was adopted, so the caller can ask the
  /// orchestrator to give it an owner.
  Future<bool> adoptPending() async {
    if (!_profiles.hasProfiles) return false;
    return await _adopt(preferredProfileId: null) > 0;
  }

  /// Moves every task that has runs left into a duty of [profileId], or of
  /// the first profile that is not archived should [profileId] be archived
  /// by then, owned by its orchestrator and marked as needing an owner, and
  /// deletes the task, so a v1.16 app can no longer resume it beside its
  /// duty. The task's name and prompt are kept as written, and its command
  /// runs before each fire in the folder it ran in. All of it lands in one
  /// transaction, so no task both runs as a task and fires as a duty, and a
  /// second adoption finds nothing left; apps that list the tasks hear of it
  /// once it is stored. Should it fail, every task stays a scheduled task
  /// that keeps running, and setup goes on. Returns how many tasks were
  /// adopted.
  Future<int> adopt({required String profileId}) => _adopt(preferredProfileId: profileId);

  Future<int> _adopt({required String? preferredProfileId}) async {
    final _Adopted adopted;
    try {
      adopted = await _duties.transaction(action: () => _adoptAll(preferredProfileId: preferredProfileId));
    } on Object catch (error, stackTrace) {
      Log.e("Could not adopt the scheduled tasks as duties", error, stackTrace);
      return 0;
    }
    if (adopted.count + adopted.alreadyAdopted > 0) {
      // The adoption is stored either way; apps catch up at their next list.
      try {
        await _taskService.announceRemoved(targetSessionIds: adopted.targetSessionIds);
      } on Object catch (error, stackTrace) {
        Log.e("Could not tell apps the adopted scheduled tasks are gone", error, stackTrace);
      }
    }
    return adopted.count;
  }

  /// Adopts into the profile chosen here, inside the transaction, so a
  /// profile archived meanwhile is never given the duties.
  ///
  /// A task from before setup that asked for approval is adopted off, as a
  /// duty's work runs without asking; the summary says why, for Sesori and
  /// the user to decide. One a v1.16 app made after setup is adopted as it
  /// is, since a duty follows 2.0's approval rule. One whose command was lost
  /// with its project is adopted off. A task an earlier build already
  /// adopted, which it only turned off, is deleted without a second duty.
  /// Each task lands in its own savepoint, so one that fails is logged and
  /// stays a task while the rest are adopted.
  Future<_Adopted> _adoptAll({required String? preferredProfileId}) async {
    const nothing = (count: 0, alreadyAdopted: 0, targetSessionIds: <String>{});
    final profiles = await _profiles.listProfiles();
    final active = [
      for (final profile in profiles)
        if (profile.archivedAt == null) profile,
    ];
    final profile = active.where((profile) => profile.id == preferredProfileId).firstOrNull ?? active.firstOrNull;
    if (profile == null) return nothing;
    final tasks = await _tasks.listUncompleted();
    if (tasks.isEmpty) return nothing;
    final setUpAt = profiles.map((profile) => profile.createdAt).reduce((a, b) => a.isBefore(b) ? a : b);
    // The duties an earlier build may have adopted a task into, each of
    // which stands for at most one task.
    final adoptedBefore = [
      for (final listed in profiles)
        for (final duty in await _duties.ofProfile(profileId: listed.id))
          if (duty.template.summary?.startsWith("$_origin: ") ?? false) duty,
    ];
    final now = _clock.now();
    var count = 0;
    var alreadyAdopted = 0;
    final targetSessionIds = <String>{};
    for (final task in tasks) {
      final definition = task.definition;
      final name = _unframed(
        text: _cut(text: definition.name.trim(), max: DutyService.maxNameLength),
      );
      final duty = _dutyAdoptedBefore(task: task, duties: adoptedBefore);
      if (duty != null) {
        adoptedBefore.remove(duty);
        await _tasks.delete(taskId: task.id);
        if (task.targetSessionId case final sessionId?) targetSessionIds.add(sessionId);
        alreadyAdopted++;
        continue;
      }
      try {
        await _duties.transaction(
          action: () => _adoptOne(task: task, name: name, profileId: profile.id, setUpAt: setUpAt, now: now),
        );
      } on Object catch (error, stackTrace) {
        Log.e("Could not adopt scheduled task ${task.id} as a duty; it stays a task", error, stackTrace);
        continue;
      }
      if (task.targetSessionId case final sessionId?) targetSessionIds.add(sessionId);
      count++;
    }
    Log.i(
      "Adopted $count scheduled tasks as duties of Sesori profile ${profile.id}; "
      "deleted $alreadyAdopted adopted before",
    );
    return (count: count, alreadyAdopted: alreadyAdopted, targetSessionIds: targetSessionIds);
  }

  /// The duty an earlier build made of [task], if [duties] holds one.
  ///
  /// That build turned each task it adopted off, stamping the task and its
  /// duty with the same instant, and gave the duty the task's schedule and
  /// prompt. A duty must match on all of them, so an unrelated duty made at
  /// the same instant never passes for the task's own. A task whose duty was
  /// since rescheduled or reworded, or that the user turned back on in a
  /// v1.16 app, no longer matches and is adopted again, off if it is off: a
  /// rare duplicate, never a lost task.
  static SesoriDuty? _dutyAdoptedBefore({required ScheduledTaskRecord task, required List<SesoriDuty> duties}) {
    if (task.enabled) return null;
    final definition = task.definition;
    final cadence = DutyCadence.scheduled(schedule: definition.schedule, timeZone: definition.timeZone);
    final details = switch (_promptText(prompt: definition.prompt)) {
      final text? => _cut(text: text, max: WorkListService.maxDetailsLength),
      null => null,
    };
    return duties
        .where(
          (duty) => duty.createdAt == task.updatedAt && duty.cadence == cadence && duty.template.details == details,
        )
        .firstOrNull;
  }

  Future<void> _adoptOne({
    required ScheduledTaskRecord task,
    required String name,
    required String profileId,
    required DateTime setUpAt,
    required DateTime now,
  }) async {
    final definition = task.definition;
    final since = task.createdAt.isAfter(setUpAt);
    final folder = await _commandFolder(task: task);
    final asked = !since && definition.approvalMode != TaskApprovalMode.approveAll;
    final commandLost = task.command != null && folder == null;
    await _duties.create(
      profileId: profileId,
      ownerAgentId: null,
      name: name,
      label: null,
      cadence: DutyCadence.scheduled(schedule: definition.schedule, timeZone: definition.timeZone),
      template: WorkTemplate(
        name: name,
        summary: _cut(
          text: _originOf(task: task, folder: folder, asked: asked, since: since),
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
      nextDueAt: _nextDueAt(task: task, now: now),
      needsReassignment: true,
      now: now,
    );
    await _tasks.delete(taskId: task.id);
  }

  /// The task's next time, except that one the task would have recorded as
  /// missed, as it skips missed times, moves on to its next time from now.
  DateTime? _nextDueAt({required ScheduledTaskRecord task, required DateTime now}) {
    final definition = task.definition;
    final dueAt = task.nextDueAt;
    if (dueAt == null) return null;
    final action = _calculator.dueAction(
      schedule: definition.schedule,
      missedRunPolicy: definition.missedRunPolicy,
      dueAt: dueAt,
      now: now,
    );
    return switch (action) {
      ScheduledTaskDueAction.recordMissed => _calculator.nextDueAfterRun(
        schedule: definition.schedule,
        timeZone: definition.timeZone,
        now: now,
      ),
      ScheduledTaskDueAction.fireOnTime || ScheduledTaskDueAction.fireLate => dueAt,
    };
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

  static const String _ownersGuidance =
      "Each scheduled task below is now one of your duties, with the same name and schedule, and its work item "
      "carries the task's prompt as it was written. They are yours for now: give each to the agent that should do "
      "it with update_duty's owner, making agents with create_agent as needed (in the folder the task ran in), and "
      "keep the ones that are yours.";

  static const String _beforeGuidance =
      "From before you were set up, when this computer ran scheduled tasks. Leave the ones that are off as they are "
      "unless the user asks for them back; turn on one that asked before acting only once the user agrees that it "
      "runs without asking:";

  static SessionNotice _notice({required List<SesoriDuty> duties}) {
    String counted(int count) => count == 1 ? "1 scheduled task" : "$count scheduled tasks";
    String lines(List<SesoriDuty> listed) => _unframed(
      text: [
        for (final duty in listed)
          [
            "- “${duty.name}” (id: ${duty.id})",
            if (duty.template.summary case final origin?) "  $origin",
            if (duty.template.command case final command?)
              "  Each fire first runs this command in ${command.workingDirectory}: ${command.command}",
            if (!duty.enabled) "  It is off.",
          ].join("\n"),
      ].join("\n"),
    );
    final since = [
      for (final duty in duties)
        if (duty.template.summary?.startsWith(_sinceOrigin) ?? false) duty,
    ];
    final before = [
      for (final duty in duties)
        if (!since.contains(duty)) duty,
    ];
    final summary = switch ((before.isEmpty, since.isEmpty)) {
      (false, true) => "Sesori took over ${counted(before.length)} from before it was set up.",
      (true, false) => "Sesori took over ${counted(since.length)} created since on an older app.",
      _ => "Sesori took over ${counted(duties.length)}.",
    };
    return SessionNotice(
      summary: summary,
      guidance: [
        _ownersGuidance,
        if (before.isNotEmpty) "$_beforeGuidance\n${lines(before)}",
        if (since.isNotEmpty) "Created since on an older app, now running as duties:\n${lines(since)}",
      ].join("\n\n"),
      reference: null,
      detail: SesoriNotice.reassignDuties(dutyIds: [for (final duty in duties) duty.id]),
    );
  }

  /// Where and how the task ran, for whoever takes the duty on.
  static String _originOf({
    required ScheduledTaskRecord task,
    required String? folder,
    required bool asked,
    required bool since,
  }) {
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
      "${since ? _sinceOrigin : _origin}: ran in $where with ${definition.pluginId}$model, $session.",
      if (asked) "It asked before acting; as a duty its work runs without asking.",
      if (since && definition.approvalMode != TaskApprovalMode.approveAll)
        "It asked before acting on the older app; as a duty it now runs without asking.",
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

typedef _Adopted = ({int count, int alreadyAdopted, Set<String> targetSessionIds});
