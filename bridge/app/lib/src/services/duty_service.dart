import "dart:async";

import "package:clock/clock.dart";
import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show ParallelLock, containsSessionNoticeMarker;
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;
import "package:sesori_shared/sesori_shared.dart";
import "package:sesori_tool_interface/sesori_tool_interface.dart" show SesoriToolCaller;

import "../repositories/duty_repository.dart";
import "../repositories/mappers/duty_mapper.dart";
import "../repositories/models/sesori_agent.dart";
import "../repositories/models/sesori_duty.dart";
import "../repositories/models/session_notice.dart";
import "../repositories/models/work_item.dart";
import "../repositories/sesori_agent_repository.dart";
import "learning_service.dart";
import "scheduled_command_service.dart";
import "scheduled_task_occurrence_calculator.dart";
import "session_notice_service.dart";
import "work_list_service.dart";

/// Why [DutyService] refused a call.
enum DutyRefusal() {
  /// The caller is neither an orchestrator nor an agent.
  notSesori,

  /// Only an orchestrator may do this.
  orchestratorOnly,

  /// The caller's profile has no agent of that id.
  unknownAgent,

  /// The caller's profile has no duty of that id, or, for an agent, none it
  /// owns.
  unknownDuty,
  blankName,
  nameTooLong,
  labelTooLong,
  blankItemName,
  itemNameTooLong,
  summaryTooLong,
  detailsTooLong,
  subtaskTooLong,

  /// A name or subtask holds a marker that frames a notice, which could hide
  /// part of the notice that names it from the user.
  noticeMarker,
  invalidSchedule,
  hoursOutOfRange,
  unsupportedSchedule,
  unknownTimeZone,

  /// A one-off duty's time has passed.
  onceTimeInPast,
}

class const DutyRefusedException({required final DutyRefusal reason}) implements Exception {
  @override
  String toString() => "DutyRefusedException: ${reason.name}";
}

/// The duties of each profile: the `duties` tool group, the calendar, and
/// their fires.
///
/// The orchestrator creates, edits and deletes its profile's duties and gives
/// each to itself or to one of its agents; an agent edits the duties it owns.
/// A fire adds the duty's work item to its owner's list, the owner's when it
/// fires, and tells the owner after its turn, which is a reminder and so
/// never steers. A paused owner is told nothing, but the item is stored as a
/// change its resume notice carries. A duty adopted from a pre-pivot task
/// may carry a command, which each fire runs first; its result joins the
/// item's details.
class DutyService({
  required final SesoriAgentRepository _agents,
  required final DutyRepository _duties,
  required final WorkListService _workList,
  required final SessionNoticeService _notices,
  required final LearningService _learning,
  required final ScheduledTaskOccurrenceCalculator _calculator,
  required final ScheduledCommandService _commands,
  required final Clock _clock,
}) {
  static const int maxNameLength = 200;
  static const int maxLabelLength = 40;
  static const Duration calendarSpan = Duration(days: 14);

  /// Serializes passes, so no two fire the same duty.
  final ParallelLock _lock = ParallelLock(maxParallelOperations: 1);

  /// The duties whose command runs now, before they fire, by duty id.
  final Map<String, Future<void>> _commandRuns = {};
  bool _disposing = false;

  /// Creates a duty of the calling orchestrator's profile, given to [owner].
  Future<SesoriDuty> createDuty({
    required SesoriToolCaller caller,
    required String name,
    required String? label,
    required DutyOwner owner,
    required TaskSchedule schedule,
    required String timeZone,
    required WorkTemplate template,
  }) async {
    final orchestrator = await _orchestrator(caller: caller);
    final checkedName = _name(text: name);
    final checkedLabel = _label(text: label);
    final checkedTemplate = _template(template: template);
    final cadence = _cadence(schedule: schedule, timeZone: timeZone);
    final ownerAgentId = await _ownerAgentId(profileId: orchestrator.profileId, owner: owner);
    final now = _now();
    return await _duties.create(
      profileId: orchestrator.profileId,
      ownerAgentId: ownerAgentId,
      name: checkedName,
      label: checkedLabel,
      cadence: cadence,
      template: checkedTemplate,
      enabled: true,
      nextDueAt: _firstDueAt(cadence: cadence, now: now),
      needsReassignment: false,
      now: now,
    );
  }

  /// Applies [edit] to the duty [dutyId]. The orchestrator edits any duty of
  /// its profile and alone gives one to another owner; an agent edits the
  /// duties it owns. A new schedule, time zone or enabling starts the duty
  /// over from now.
  Future<SesoriDuty> updateDuty({
    required SesoriToolCaller caller,
    required String dutyId,
    required DutyEdit edit,
  }) async {
    final member = await _member(caller: caller);
    if (edit.owner != null && member.role != SesoriAgentRole.orchestrator) {
      throw const DutyRefusedException(reason: DutyRefusal.orchestratorOnly);
    }
    final newName = switch (edit.name) {
      final name? => _name(text: name),
      null => null,
    };
    final newLabel = _label(text: edit.label);
    return await _duties.transaction(
      action: () async {
        final current = await _duty(member: member, dutyId: dutyId);
        final ownerAgentId = switch (edit.owner) {
          final owner? => await _ownerAgentId(profileId: current.profileId, owner: owner),
          null => current.ownerAgentId,
        };
        final rescheduled = edit.schedule != null || edit.timeZone != null;
        final cadence = switch (current.cadence) {
          DutyCadenceScheduled(:final schedule, :final timeZone) when rescheduled => _cadence(
            schedule: edit.schedule ?? schedule,
            timeZone: edit.timeZone ?? timeZone,
          ),
          final unchanged => unchanged,
        };
        final enabled = edit.enabled ?? current.enabled;
        final now = _now();
        final DateTime? nextDueAt;
        if (!enabled) {
          nextDueAt = null;
        } else if (rescheduled || !current.enabled) {
          nextDueAt = _firstDueAt(cadence: cadence, now: now);
        } else {
          nextDueAt = current.nextDueAt;
        }
        final template = current.template;
        final updated = SesoriDuty(
          id: current.id,
          profileId: current.profileId,
          ownerAgentId: ownerAgentId,
          name: newName ?? current.name,
          label: newLabel ?? current.label,
          cadence: cadence,
          template: _template(
            template: WorkTemplate(
              name: edit.itemName ?? template.name,
              summary: edit.itemSummary ?? template.summary,
              details: edit.itemDetails ?? template.details,
              subtasks: edit.itemSubtasks ?? template.subtasks,
              command: template.command,
            ),
          ),
          enabled: enabled,
          nextDueAt: nextDueAt,
          needsReassignment: current.needsReassignment,
          createdAt: current.createdAt,
          updatedAt: now,
        );
        await _duties.save(duty: updated);
        return updated;
      },
    );
  }

  /// Deletes the duty [dutyId] of the calling orchestrator's profile; returns
  /// it as it was.
  Future<SesoriDuty> deleteDuty({required SesoriToolCaller caller, required String dutyId}) async {
    final orchestrator = await _orchestrator(caller: caller);
    final duty = await _duty(member: orchestrator, dutyId: dutyId);
    await _duties.delete(dutyId: duty.id);
    return duty;
  }

  /// Every duty of the calling orchestrator's profile, or the duties the
  /// calling agent owns, oldest first.
  Future<List<SesoriDuty>> listDuties({required SesoriToolCaller caller}) async {
    final member = await _member(caller: caller);
    return [
      for (final duty in await _duties.ofProfile(profileId: member.profileId))
        if (_canEdit(member: member, duty: duty)) duty,
    ];
  }

  /// The duties of [profileId] and every time they fire within
  /// [calendarSpan] from now, for the app's Calendar.
  Future<SesoriCalendar> calendar({required String profileId}) async {
    final from = _now();
    final until = from.add(calendarSpan);
    final duties = await _duties.ofProfile(profileId: profileId);
    final fires = <DutyFire>[
      for (final duty in duties)
        for (final at in _fires(duty: duty, from: from, until: until)) (dutyId: duty.id, at: at),
    ]..sort((a, b) => a.at.compareTo(b.at));
    return duties.toCalendar(from: from, until: until, fires: fires);
  }

  /// [duty]'s fire times from its next one until [until]; none while it is
  /// off, whose next time is null. An overdue next time is listed once, and
  /// the times after it count from [from], as the pass that fires it moves
  /// it on from then.
  Iterable<DateTime> _fires({required SesoriDuty duty, required DateTime from, required DateTime until}) sync* {
    var next = duty.nextDueAt;
    while (next != null && next.isBefore(until)) {
      yield next;
      final after = next.isBefore(from) ? from : next;
      next = switch (duty.cadence) {
        DutyCadenceScheduled(:final schedule, :final timeZone) => _calculator.nextDueAfterRun(
          schedule: schedule,
          timeZone: timeZone,
          now: after,
        ),
      };
    }
  }

  /// Fires every due duty once, however many of its times were missed, and
  /// moves it on to its next time after now. Never waits for a notice, so a
  /// busy owner holds up no other duty and no later pass.
  Future<void> runDue() => _lock.use(operation: _runDueLocked);

  Future<void> _runDueLocked() async {
    final now = _now();
    for (final listed in await _duties.due(now: now)) {
      if (listed.template.command case final command?) {
        _startCommand(duty: listed, command: command);
        continue;
      }
      try {
        if (await _fire(dutyId: listed.id, now: now, commandResult: null) case (
          :final owner,
          :final duty,
          :final item,
        )) {
          unawaited(_tell(owner: owner, duty: duty, item: item));
        }
      } on Object catch (error, stackTrace) {
        Log.w("Duty ${listed.id} of profile ${listed.profileId} could not fire", error, stackTrace);
      }
    }
  }

  /// Runs [duty]'s [command] without holding up the pass, then fires the
  /// duty with its result. The duty stays due while the command runs, so a
  /// crash meanwhile fires it again after the restart; later passes leave it
  /// to this run.
  void _startCommand({required SesoriDuty duty, required WorkCommand command}) {
    if (_commandRuns.containsKey(duty.id)) return;
    _commandRuns[duty.id] = _runCommandThenFire(duty: duty, command: command).whenComplete(() {
      _commandRuns.remove(duty.id);
    });
  }

  /// Waits for the running commands, which the command service's own
  /// dispose stops; a duty whose command the shutdown stopped does not fire
  /// and stays due for the next start.
  Future<void> dispose() async {
    _disposing = true;
    await Future.wait(_commandRuns.values.toList());
  }

  Future<void> _runCommandThenFire({required SesoriDuty duty, required WorkCommand command}) async {
    try {
      // The fire would wait for an orchestrator anyway, so the command does
      // not run again on every pass until one is back.
      if (await _owner(duty: duty) == null) return;
      final result = await _commands.run(
        outputKey: "duty-${duty.id}",
        command: command.command,
        workingDirectory: command.workingDirectory,
      );
      if (_disposing) return;
      final fired = await _fire(
        dutyId: duty.id,
        now: _now(),
        commandResult: _commandResult(command: command, result: result),
      );
      // The notice waits for the owner's turn to end, which neither the
      // duty's next command nor shutdown waits for.
      if (fired case (:final owner, :final duty, :final item)) {
        unawaited(_tell(owner: owner, duty: duty, item: item));
      }
    } on Object catch (error, stackTrace) {
      Log.w("Duty ${duty.id} of profile ${duty.profileId} could not run its command and fire", error, stackTrace);
    }
  }

  /// How the item's details report a command's [result]. The command is the
  /// user's own, from a pre-pivot task, so it is shown as it was written.
  static String _commandResult({required WorkCommand command, required String result}) {
    String indented(String text) => text.split("\n").map((line) => "  $line").join("\n");
    return "Before this item was added, Sesori ran the duty's command in ${command.workingDirectory}:\n"
        "${indented(command.command)}\n\n"
        "Its result:\n"
        "${indented(result)}";
  }

  /// [text] after [details], cut to the work list's limit so the fire is
  /// never refused for a long result.
  static String _appended({required String? details, required String text}) {
    final joined = details == null ? text : "$details\n\n$text";
    if (joined.length <= WorkListService.maxDetailsLength) return joined;
    return "${joined.substring(0, WorkListService.maxDetailsLength - 1)}…";
  }

  /// Fires the duty [dutyId] when it is still due at [now]: moves it on to
  /// its next time and adds its work item to its owner's list, in one
  /// transaction, so an edit lands wholly before or after the fire and a
  /// crash loses neither. [commandResult], when given, is appended to the
  /// item's details. Returns what the owner is to be told; null when the
  /// duty is no longer due, the owner is paused (the addition is held for
  /// its resume), or the profile has no orchestrator to take the work, in
  /// which case the duty stays due for a later pass.
  Future<({SesoriAgent owner, SesoriDuty duty, WorkItem item})?> _fire({
    required String dutyId,
    required DateTime now,
    required String? commandResult,
  }) {
    return _duties.transaction(
      action: () async {
        final duty = await _duties.get(dutyId: dutyId);
        if (duty == null || !duty.enabled) return null;
        if (duty.nextDueAt case final dueAt? when !dueAt.isAfter(now)) {
          final owner = await _owner(duty: duty);
          // The profile's recovery logs a missing orchestrator.
          if (owner == null) return null;
          await _duties.advance(
            dutyId: duty.id,
            nextDueAt: switch (duty.cadence) {
              DutyCadenceScheduled(:final schedule, :final timeZone) => _calculator.nextDueAfterRun(
                schedule: schedule,
                timeZone: timeZone,
                now: now,
              ),
            },
          );
          final template = duty.template;
          final item = await _workList.add(
            owner: owner,
            draft: WorkItemDraft(
              name: template.name,
              summary: template.summary,
              details: switch (commandResult) {
                final result? => _appended(details: template.details, text: result),
                null => template.details,
              },
              subtasks: template.subtasks,
            ),
          );
          Log.i("Duty ${duty.id} added work item ${item.id} to the list of ${owner.id}");
          if (owner.pause != null) {
            await _workList.holdDutyAddition(agent: owner, item: item, dutyName: duty.name);
            return null;
          }
          return (owner: owner, duty: duty, item: item);
        }
        return null;
      },
    );
  }

  /// Who takes [duty]'s work now: its agent, or the profile's orchestrator
  /// when it has none, which a deleted owner also leaves.
  Future<SesoriAgent?> _owner({required SesoriDuty duty}) async => switch (duty.ownerAgentId) {
    final agentId? => await _agents.agentById(agentId: agentId),
    null => await _agents.orchestratorOf(profileId: duty.profileId),
  };

  /// Tells [owner] after its turn that [duty] added [item]. An owner that
  /// paused while the notice waited gets the addition held for its resume.
  Future<void> _tell({required SesoriAgent owner, required SesoriDuty duty, required WorkItem item}) async {
    final outcome = await _notices.deliver(
      sessionId: owner.sessionId,
      timing: SessionNoticeTiming.afterTurn,
      build: () async {
        final current = await _agents.agentById(agentId: owner.id);
        if (current == null) return null;
        if (current.pause != null) {
          await _workList.holdDutyAddition(agent: current, item: item, dutyName: duty.name);
          return null;
        }
        return _firedNotice(
          duty: duty,
          item: item,
          skillIndex: await _learning.skillIndex(member: current),
        );
      },
      onSent: null,
    );
    Log.i("Duty ${duty.id} notice to ${owner.id}: ${outcome.name}");
  }

  /// [skillIndex] lists the skills the owner loads, so it can read the ones
  /// the work needs.
  static SessionNotice _firedNotice({required SesoriDuty duty, required WorkItem item, required String? skillIndex}) {
    final subtasks = switch (item.subtasks.length) {
      0 => "",
      1 => " (1 subtask)",
      final count => " ($count subtasks)",
    };
    return SessionNotice(
      summary: "Duty “${duty.name}” added “${item.name}”$subtasks to the work list.",
      guidance:
          "Your duty “${duty.name}” (id: ${duty.id}) came due and added the work item “${item.name}” "
          "(id: ${item.id}) to your work list. Read it with get_work_item, do it, and complete it with "
          "complete_work_item.${skillIndex == null ? "" : "\n\n$skillIndex"}",
      reference: null,
      detail: SesoriNotice.dutyFired(dutyName: duty.name, itemName: item.name, subtaskCount: item.subtasks.length),
    );
  }

  Future<SesoriAgent> _member({required SesoriToolCaller caller}) async =>
      await _agents.agentForSession(sessionId: caller.sessionId) ??
      (throw const DutyRefusedException(reason: DutyRefusal.notSesori));

  Future<SesoriAgent> _orchestrator({required SesoriToolCaller caller}) async {
    final member = await _member(caller: caller);
    if (member.role != SesoriAgentRole.orchestrator) {
      throw const DutyRefusedException(reason: DutyRefusal.orchestratorOnly);
    }
    return member;
  }

  /// The duty [dutyId] when [member] may edit it.
  Future<SesoriDuty> _duty({required SesoriAgent member, required String dutyId}) async {
    final duty = await _duties.get(dutyId: dutyId);
    if (duty == null || !_canEdit(member: member, duty: duty)) {
      throw const DutyRefusedException(reason: DutyRefusal.unknownDuty);
    }
    return duty;
  }

  static bool _canEdit({required SesoriAgent member, required SesoriDuty duty}) {
    if (duty.profileId != member.profileId) return false;
    return switch (member.role) {
      SesoriAgentRole.orchestrator => true,
      SesoriAgentRole.agent => duty.ownerAgentId == member.id,
    };
  }

  /// The stored owner of a duty of [profileId] given to [owner]: null for
  /// Sesori.
  Future<String?> _ownerAgentId({required String profileId, required DutyOwner owner}) async {
    switch (owner) {
      case DutyOwnerSesori():
        return null;
      case DutyOwnerAgent(:final agentId):
        final agent = await _agents.agentById(agentId: agentId);
        if (agent == null || agent.profileId != profileId || agent.role != SesoriAgentRole.agent) {
          throw const DutyRefusedException(reason: DutyRefusal.unknownAgent);
        }
        return agent.id;
    }
  }

  DutyCadence _cadence({required TaskSchedule schedule, required String timeZone}) {
    switch (_calculator.scheduleProblem(schedule: schedule)) {
      case null:
        break;
      case TaskScheduleProblem.invalid:
        throw const DutyRefusedException(reason: DutyRefusal.invalidSchedule);
      case TaskScheduleProblem.hoursOutOfRange:
        throw const DutyRefusedException(reason: DutyRefusal.hoursOutOfRange);
      case TaskScheduleProblem.unsupported:
        throw const DutyRefusedException(reason: DutyRefusal.unsupportedSchedule);
    }
    if (!_calculator.isKnownTimeZone(timeZone: timeZone)) {
      throw const DutyRefusedException(reason: DutyRefusal.unknownTimeZone);
    }
    return DutyCadence.scheduled(schedule: schedule, timeZone: timeZone);
  }

  /// When a duty on [cadence], saved or enabled at [now], first fires.
  /// Refuses a one-off time that has passed.
  DateTime? _firstDueAt({required DutyCadence cadence, required DateTime now}) {
    switch (cadence) {
      case DutyCadenceScheduled(:final schedule, :final timeZone):
        final firstDueAt = _calculator.firstDueAt(schedule: schedule, timeZone: timeZone, now: now);
        if (schedule is TaskScheduleOnce && firstDueAt != null && firstDueAt.isBefore(now)) {
          throw const DutyRefusedException(reason: DutyRefusal.onceTimeInPast);
        }
        return firstDueAt;
    }
  }

  String _name({required String text}) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) throw const DutyRefusedException(reason: DutyRefusal.blankName);
    if (trimmed.length > maxNameLength) throw const DutyRefusedException(reason: DutyRefusal.nameTooLong);
    _refuseMarker(text: trimmed);
    return trimmed;
  }

  /// [text] trimmed, or null when it is absent or blank.
  String? _label({required String? text}) {
    final trimmed = text?.trim();
    if (trimmed == null || trimmed.isEmpty) return null;
    if (trimmed.length > maxLabelLength) throw const DutyRefusedException(reason: DutyRefusal.labelTooLong);
    return trimmed;
  }

  /// [template] trimmed and checked by the work list's own limits, so every
  /// fire can add it.
  WorkTemplate _template({required WorkTemplate template}) {
    final name = template.name.trim();
    if (name.isEmpty) throw const DutyRefusedException(reason: DutyRefusal.blankItemName);
    if (name.length > WorkListService.maxNameLength) {
      throw const DutyRefusedException(reason: DutyRefusal.itemNameTooLong);
    }
    _refuseMarker(text: name);
    return WorkTemplate(
      name: name,
      summary: _optional(
        text: template.summary,
        max: WorkListService.maxSummaryLength,
        refusal: DutyRefusal.summaryTooLong,
      ),
      details: _optional(
        text: template.details,
        max: WorkListService.maxDetailsLength,
        refusal: DutyRefusal.detailsTooLong,
      ),
      subtasks: [
        for (final subtask in template.subtasks) _subtask(text: subtask),
      ],
      command: template.command,
    );
  }

  String _subtask({required String text}) {
    final trimmed = text.trim();
    if (trimmed.length > WorkListService.maxSubtaskLength) {
      throw const DutyRefusedException(reason: DutyRefusal.subtaskTooLong);
    }
    _refuseMarker(text: trimmed);
    return trimmed;
  }

  static void _refuseMarker({required String text}) {
    if (containsSessionNoticeMarker(text: text)) {
      throw const DutyRefusedException(reason: DutyRefusal.noticeMarker);
    }
  }

  /// [text] trimmed, or null when it is absent or blank.
  static String? _optional({required String? text, required int max, required DutyRefusal refusal}) {
    final trimmed = text?.trim();
    if (trimmed == null || trimmed.isEmpty) return null;
    if (trimmed.length > max) throw DutyRefusedException(reason: refusal);
    return trimmed;
  }

  DateTime _now() => DateTime.fromMillisecondsSinceEpoch(_clock.now().millisecondsSinceEpoch, isUtc: true);
}
