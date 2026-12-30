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
import "../repositories/project_catalog_identity_calculator.dart";
import "../repositories/sesori_agent_repository.dart";
import "../repositories/session_repository.dart";
import "check_in_service.dart";
import "learning_service.dart";
import "permission_auto_approval_service.dart";
import "scheduled_command_service.dart";
import "scheduled_task_occurrence_calculator.dart";
import "secret_label.dart";
import "secret_run_service.dart";
import "secret_service.dart";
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
  categoryTooLong,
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
  blankScript,
  scriptTooLong,

  /// A script is to run more often than once a minute, or less than once a
  /// week.
  everyMinutesOutOfRange,

  /// An edit turns a duty from a schedule to a script, or back, without all
  /// the new kind's fields.
  incompleteCadence,

  /// A script written by a session that does not approve everything.
  scriptNeedsApproveEverything,

  /// A secret given to a duty that has no script to run with it.
  secretNeedsScript,

  /// The duty owner's session received no secret of that id.
  unknownSecret,

  /// A relative one-off is to fire less than a minute or more than a week
  /// from now.
  minutesOutOfRange,

  /// A command given to a script duty, which runs its script instead.
  commandNeedsSchedule,
  blankCommand,
  commandTooLong,

  /// The secret is kept only for this bridge's run, so a duty can't keep
  /// using it.
  secretNotPersistent,

  /// The secret is kept, but this computer's secret store did not open on
  /// this start.
  secretStoreLocked,

  /// The script, run with a secret, holds characters that could hide part
  /// of it from the user approving it.
  hiddenCharacters,
}

/// A script duty whose script, run every [everyMinutes] minutes, is to run
/// now for [owner], in its folder.
typedef DueScript = ({SesoriDuty duty, SesoriAgent owner, String script, int everyMinutes});

/// What a fire did to its owner's list.
enum DutyItemChange() {
  /// Added a new item.
  added,

  /// Added a script's new output to the item it added before, which is not
  /// completed yet.
  appended,
}

/// A checked cadence; [dueAt] is set for a relative one-off, whose exact
/// time its local wall clock may not tell.
typedef _Planned = ({DutyCadence cadence, DateTime? dueAt});

/// A fire whose [owner] is to be told what it did to [item].
typedef _DutyFired = ({SesoriAgent owner, SesoriDuty duty, WorkItem item, DutyItemChange change});

class const DutyRefusedException({required final DutyRefusal reason}) implements Exception {
  @override
  String toString() => "DutyRefusedException: ${reason.name}";
}

/// A duty was given [project], which is not one of its profile's
/// [knownProjects].
class const UnknownDutyProjectException({required final String project, required final List<String> knownProjects})
    implements Exception {
  @override
  String toString() => "UnknownDutyProjectException: $project";
}

/// The duties of each profile: the `duties` tool group, the calendar, and
/// their fires.
///
/// The orchestrator creates, edits and deletes its profile's duties and gives
/// each to itself or to one of its agents; an agent creates, edits and
/// deletes the duties it owns. A duty is recurring or one-off; a one-off
/// deletes itself when it fires, and one an agent owns waits out quiet hours.
/// A one-off can be set some minutes from now, up to a week.
/// A fire adds the duty's work item to its owner's list, the owner's when it
/// fires, and tells the owner right away: into its running turn when the
/// harness steers, otherwise once the turn ends. A paused owner is told
/// nothing, but the item is stored as a change its resume notice carries. A
/// scheduled duty may carry a command, which each fire runs first in its
/// owner's folder; its result joins the item's details. The fire is claimed
/// before the command runs, so a restart loses that fire rather than running
/// the command twice. A script duty fires when its script reports something,
/// which `DutyScriptService` runs: this service only hands it the due ones
/// and adds the item. While the item a script duty added is not completed,
/// blocked or not, its next fires add their output to that item rather than
/// stacking new ones.
class DutyService({
  required final SesoriAgentRepository _agents,
  required final SessionRepository _sessions,
  required final ProjectCatalogIdentityCalculator _projectIdentity,
  required final DutyRepository _duties,
  required final WorkListService _workList,
  required final SessionNoticeService _notices,
  required final LearningService _learning,
  required final PermissionAutoApprovalService _autoApproval,
  required final ScheduledTaskOccurrenceCalculator _calculator,
  required final ScheduledCommandService _commands,
  required final CheckInService _checkIns,
  required final SecretService _secrets,
  required final SecretRunService _secretRuns,

  /// This computer's time zone, which a relative one-off is shown in when
  /// none is given; null when unknown, which shows it in UTC.
  required final String? Function() _localTimeZone,
  required final Clock _clock,
}) {
  static const int maxNameLength = 200;
  static const int maxCategoryLength = 40;
  static const int maxScriptLength = 16000;

  /// A week; longer waits suit a schedule better.
  static const int maxEveryMinutes = 7 * 24 * 60;
  static const Duration calendarSpan = Duration(days: 14);

  /// A week; a later one-off takes a date and time.
  static const int maxRelativeMinutes = 7 * 24 * 60;

  static const String _utc = "UTC";

  /// Serializes passes, so no two fire the same duty.
  final ParallelLock _lock = ParallelLock(maxParallelOperations: 1);

  /// The duties whose command runs now, before they fire, by duty id.
  final Map<String, Future<void>> _commandRuns = {};
  bool _disposing = false;

  /// Creates a duty of the caller's profile, given to [owner], or to the
  /// caller when null. The orchestrator gives one to anyone; an agent only
  /// to itself. Without [projects], it targets an agent owner's project, or
  /// none. A
  /// script duty's script may run with the persistent secret [secretId],
  /// which the owner's session received. A scheduled duty may run [command]
  /// in its owner's folder before each fire.
  Future<SesoriDuty> createDuty({
    required SesoriToolCaller caller,
    required String name,
    required String? category,
    required List<String>? projects,
    required DutyOwner? owner,
    required DutyCadenceRequest cadence,
    required WorkTemplate template,
    required String? secretId,
    required String? command,
  }) async {
    final member = await _member(caller: caller);
    final checkedName = _name(text: name);
    final checkedCategory = _category(text: category);
    final checkedTemplate = _template(template: template);
    final now = _now();
    final (cadence: checkedCadence, :dueAt) = switch (cadence) {
      DutyCadenceRequestFixed(:final cadence) => (cadence: _checkedCadence(cadence: cadence), dueAt: null),
      DutyCadenceRequestRelative(:final minutes, :final timeZone) => _relative(
        minutes: minutes,
        timeZone: timeZone,
        now: now,
      ),
    };
    final checkedCommand = switch (command) {
      final text? => _command(text: text),
      null => null,
    };
    if (checkedCommand != null && checkedCadence is! DutyCadenceScheduled) {
      throw const DutyRefusedException(reason: DutyRefusal.commandNeedsSchedule);
    }
    if (checkedCadence is DutyCadenceScript || checkedCommand != null) await _checkMayScript(caller: caller);
    final ownerAgentId = await _createdOwnerAgentId(member: member, owner: owner);
    if (secretId != null) {
      if (checkedCadence is! DutyCadenceScript) throw const DutyRefusedException(reason: DutyRefusal.secretNeedsScript);
      await _checkSecret(profileId: member.profileId, ownerAgentId: ownerAgentId, secretId: secretId);
      _checkVisible(script: checkedCadence.script);
    }
    final checkedProjects = switch ((projects, ownerAgentId)) {
      (final given?, _) => await _checkedProjects(profileId: member.profileId, projects: given),
      (null, final agentId?) => switch (await _agents.agentById(agentId: agentId)) {
        final agent? => [?await _projectOf(sessionId: agent.sessionId)],
        null => const <String>[],
      },
      (null, null) => const <String>[],
    };
    return await _duties.create(
      profileId: member.profileId,
      ownerAgentId: ownerAgentId,
      name: checkedName,
      category: checkedCategory,
      projects: checkedProjects,
      cadence: checkedCadence,
      template: checkedTemplate.copyWith(
        command: switch (checkedCommand) {
          final text? => await _commandFor(profileId: member.profileId, ownerAgentId: ownerAgentId, command: text),
          null => null,
        },
      ),
      enabled: true,
      nextDueAt: dueAt ?? _firstDueAt(cadence: checkedCadence, now: now),
      needsReassignment: false,
      secretId: secretId,
      now: now,
    );
  }

  /// Applies [edit] to the duty [dutyId]. The orchestrator edits any duty of
  /// its profile and alone gives one to another owner; an agent edits the
  /// duties it owns. A new schedule, time zone, script, interval or enabling
  /// starts the duty over from now. A new script or secret asks the user
  /// again for a run with the secret, even after a denial, and a new owner
  /// asks again too; either withdraws a waiting approval. Turning a duty
  /// into a scheduled one drops its secret, and into a script duty drops its
  /// command. A command runs in its owner's folder, so a new owner moves it.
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
    final newCategory = _category(text: edit.category);
    final newProjects = switch (edit.projects) {
      final projects? => await _checkedProjects(profileId: member.profileId, projects: projects),
      null => null,
    };
    final newCommand = switch (edit.command) {
      DutyCommandSet(:final command) => _command(text: command),
      DutyCommandCleared() || null => null,
    };
    if (edit.cadence is DutyCadenceEditScript || newCommand != null) await _checkMayScript(caller: caller);
    final (:updated, :staleTodoId) = await _duties.transaction(
      action: () async {
        final now = _now();
        final current = await _duty(member: member, dutyId: dutyId);
        final ownerAgentId = switch (edit.owner) {
          final owner? => await _ownerAgentId(profileId: current.profileId, owner: owner),
          null => current.ownerAgentId,
        };
        final edited = _editedCadence(current: current.cadence, edit: edit.cadence, now: now);
        final rescheduled = edited != null;
        final cadence = edited?.cadence ?? current.cadence;
        final kept = current.template.command;
        // A command runs in its owner's folder, so a new owner moves it.
        final commandText = newCommand ?? (ownerAgentId != current.ownerAgentId ? kept?.command : null);
        final WorkCommand? command = switch ((cadence, edit.command)) {
          (DutyCadenceScript(), DutyCommandSet()) => throw const DutyRefusedException(
            reason: DutyRefusal.commandNeedsSchedule,
          ),
          // A script duty runs its script instead.
          (DutyCadenceScript(), _) => null,
          (DutyCadenceScheduled(), DutyCommandCleared()) => null,
          (DutyCadenceScheduled(), _) when commandText != null => await _commandFor(
            profileId: current.profileId,
            ownerAgentId: ownerAgentId,
            command: commandText,
          ),
          (DutyCadenceScheduled(), _) => kept,
        };
        final enabled = edit.enabled ?? current.enabled;
        final secretId = switch (edit.secret) {
          null => cadence is DutyCadenceScript ? current.secretId : null,
          DutySecretCleared() => null,
          DutySecretSet(:final secretId) when cadence is DutyCadenceScript => secretId,
          DutySecretSet() => throw const DutyRefusedException(reason: DutyRefusal.secretNeedsScript),
        };
        if (secretId != null && (edit.secret is DutySecretSet || ownerAgentId != current.ownerAgentId)) {
          await _checkSecret(profileId: current.profileId, ownerAgentId: ownerAgentId, secretId: secretId);
        }
        final scriptChanged = switch ((current.cadence, cadence)) {
          (DutyCadenceScript(script: final before), DutyCadenceScript(script: final after)) => before != after,
          _ => true,
        };
        // The user answered for this script with this secret only.
        final rearmed = scriptChanged || secretId != current.secretId;
        if (cadence case DutyCadenceScript(:final script) when secretId != null && rearmed) {
          _checkVisible(script: script);
        }
        // A waiting approval was asked for this script and secret, run in
        // this owner's folder; a new owner keeps a denial but asks again.
        final askAgain = rearmed || ownerAgentId != current.ownerAgentId;
        final DateTime? nextDueAt;
        if (!enabled) {
          nextDueAt = null;
        } else if (edited?.dueAt case final dueAt?) {
          nextDueAt = dueAt;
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
          category: newCategory ?? current.category,
          projects: newProjects ?? current.projects,
          cadence: cadence,
          template: _template(
            template: WorkTemplate(
              name: edit.itemName ?? template.name,
              summary: edit.itemSummary ?? template.summary,
              details: edit.itemDetails ?? template.details,
              subtasks: edit.itemSubtasks ?? template.subtasks,
              command: command,
            ),
          ),
          enabled: enabled,
          nextDueAt: nextDueAt,
          needsReassignment: current.needsReassignment,
          secretId: secretId,
          secretApproval: switch (current.secretApproval) {
            _ when rearmed => const DutySecretApprovalNone(),
            DutySecretApprovalWaiting() when askAgain => const DutySecretApprovalNone(),
            (DutySecretApprovalNone() || DutySecretApprovalWaiting() || DutySecretApprovalDenied()) && final kept =>
              kept,
          },
          createdAt: current.createdAt,
          updatedAt: now,
        );
        await _duties.save(duty: updated);
        final staleTodoId = switch (current.secretApproval) {
          DutySecretApprovalWaiting(:final todoId) when askAgain => todoId,
          DutySecretApprovalNone() || DutySecretApprovalWaiting() || DutySecretApprovalDenied() => null,
        };
        return (updated: updated, staleTodoId: staleTodoId);
      },
    );
    // Its answer would be for a script or secret the duty no longer has.
    if (staleTodoId != null) {
      await _secretRuns.withdrawDutyApproval(
        todoId: staleTodoId,
        reason: "The duty's script, secret or owner changed.",
      );
    }
    return updated;
  }

  /// Deletes the duty [dutyId] the caller may edit: any of the orchestrator's
  /// profile, or one the calling agent owns; returns it as it was.
  Future<SesoriDuty> deleteDuty({required SesoriToolCaller caller, required String dutyId}) async {
    final member = await _member(caller: caller);
    final duty = await _duty(member: member, dutyId: dutyId);
    // Checked again in the delete, so an edit between the check and the
    // delete, such as Sesori taking the duty over, wins.
    final deleted = await _duties.deleteEditable(
      dutyId: duty.id,
      profileId: member.profileId,
      onlyOwnedBy: switch (member.role) {
        SesoriAgentRole.orchestrator => null,
        SesoriAgentRole.agent => member.id,
      },
    );
    if (!deleted) throw const DutyRefusedException(reason: DutyRefusal.unknownDuty);
    if (duty.secretApproval case DutySecretApprovalWaiting(:final todoId)) {
      await _secretRuns.withdrawDutyApproval(todoId: todoId, reason: "The duty was deleted.");
    }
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

  /// The project folders a duty of the caller's profile can target: those of
  /// its agents' sessions, sorted.
  Future<List<String>> knownProjects({required SesoriToolCaller caller}) async {
    final member = await _member(caller: caller);
    return await _knownProjects(profileId: member.profileId);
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
  /// off, even if a next time is stored. An overdue next time is listed once, and
  /// the times after it count from [from], as the pass that fires it moves
  /// it on from then.
  Iterable<DateTime> _fires({required SesoriDuty duty, required DateTime from, required DateTime until}) sync* {
    // A script duty's fires depend on what its script reports, so none is
    // known ahead.
    if (!duty.enabled || duty.cadence is DutyCadenceScript) return;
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
        DutyCadenceScript() => null,
      };
    }
  }

  /// Deletes the one-offs that fired before a fire deleted them, which only
  /// kept their row with no next time. Their items stay on their lists.
  Future<void> deleteFiredOneOffs() async {
    for (final duty in await _duties.enabledWithoutNextDue()) {
      if (!_isOneOff(cadence: duty.cadence)) continue;
      // Checked again in the delete, so a duty rescheduled meanwhile stays.
      if (!await _duties.deleteFiredOneOff(duty: duty)) continue;
      Log.i("Deleted duty ${duty.id} of profile ${duty.profileId}: a one-off that already fired");
    }
  }

  /// Fires every due scheduled duty once, however many of its times were
  /// missed, and moves it on to its next time after now. Never waits for a
  /// notice, so a busy owner holds up no other duty and no later pass.
  Future<void> runDue() => _lock.use(operation: _runDueLocked);

  Future<void> _runDueLocked() async {
    final now = _now();
    for (final listed in await _duties.due(now: now)) {
      // Its command still runs; it is claimed once that run ends.
      if (listed.cadence is DutyCadenceScript || _commandRuns.containsKey(listed.id)) continue;
      try {
        final claimed = await _duties.transaction(
          action: () async {
            final claimed = await _claim(dutyId: listed.id, now: now);
            if (claimed == null) return null;
            final command = claimed.duty.template.command;
            // Without a command, the item is added in the claim's transaction,
            // so a crash loses neither.
            final fired = command == null
                ? await _addItem(duty: claimed.duty, owner: claimed.owner, appended: null)
                : null;
            return (duty: claimed.duty, command: command, fired: fired);
          },
        );
        if (claimed?.fired case final fired?) unawaited(_tell(fired: fired));
        if (claimed case (:final duty, command: final command?, fired: _)) _startCommand(duty: duty, command: command);
      } on Object catch (error, stackTrace) {
        Log.w("Duty ${listed.id} of profile ${listed.profileId} could not fire", error, stackTrace);
      }
    }
  }

  /// Runs the claimed [duty]'s [command] without holding up the pass, then
  /// adds its item with the result. A restart while the command runs loses
  /// that fire rather than running the command twice.
  void _startCommand({required SesoriDuty duty, required WorkCommand command}) {
    _commandRuns[duty.id] = _runAndAdd(duty: duty, command: command).whenComplete(() {
      _commandRuns.remove(duty.id);
    });
  }

  /// Moves every due script duty on to its next run, [DutyCadenceScript.everyMinutes]
  /// from now, and returns each with the owner its script runs for. A duty
  /// whose profile has no orchestrator stays due until one is back. A run
  /// lost to a crash is not run again: the next one comes soon enough.
  Future<List<DueScript>> takeDueScripts() {
    return _duties.transaction(
      action: () async {
        final now = _now();
        final taken = <DueScript>[];
        for (final duty in await _duties.due(now: now)) {
          if (duty.cadence case DutyCadenceScript(:final script, :final everyMinutes)) {
            final owner = await _owner(duty: duty);
            // The profile's recovery logs a missing orchestrator.
            if (owner == null) continue;
            await _duties.advance(
              dutyId: duty.id,
              nextDueAt: now.add(Duration(minutes: everyMinutes)),
            );
            taken.add((duty: duty, owner: owner, script: script, everyMinutes: everyMinutes));
          }
        }
        return taken;
      },
    );
  }

  /// The script duty [dutyId] to run now, out of turn, with its owner; null
  /// when it was deleted, turned off or given a schedule meanwhile, or its
  /// profile has no orchestrator.
  Future<DueScript?> scriptToRunNow({required String dutyId}) async {
    final duty = await _duties.get(dutyId: dutyId);
    if (duty == null || !duty.enabled) return null;
    if (duty.cadence case DutyCadenceScript(:final script, :final everyMinutes)) {
      final owner = await _owner(duty: duty);
      if (owner == null) return null;
      return (duty: duty, owner: owner, script: script, everyMinutes: everyMinutes);
    }
    return null;
  }

  /// Records that the script duty [asked], as it was when its run asked,
  /// waits on the approval To-do [todoId] for a run with its secret. False,
  /// recording nothing, when its script, secret or owner changed while the
  /// To-do was filed, or it was deleted: the To-do describes a run the duty
  /// no longer has.
  Future<bool> secretAsked({required SesoriDuty asked, required String todoId}) {
    return _duties.transaction(
      action: () async {
        final current = await _duties.get(dutyId: asked.id);
        if (current == null || current.secretApproval is DutySecretApprovalWaiting) return false;
        final sameScript = switch ((asked.cadence, current.cadence)) {
          (DutyCadenceScript(script: final before), DutyCadenceScript(script: final now)) => before == now,
          _ => false,
        };
        if (!sameScript || current.secretId != asked.secretId || current.ownerAgentId != asked.ownerAgentId) {
          return false;
        }
        await _duties.setSecretTodo(dutyId: asked.id, todoId: todoId);
        return true;
      },
    );
  }

  /// Records that the approval To-do [todoId] of the duty [dutyId] was
  /// answered or withdrawn, [denied] or not, and returns the duty's script
  /// to run with its owner, read in the same transaction: still what the
  /// To-do showed, as any change of its script, secret or owner drops the
  /// To-do. Null, recording nothing, when the duty no longer waits on it,
  /// and null too when it was turned off or its profile has no orchestrator.
  Future<DueScript?> secretAnswered({required String dutyId, required String todoId, required bool denied}) {
    return _duties.transaction(
      action: () async {
        if (!await _duties.settleSecretTodo(dutyId: dutyId, todoId: todoId, denied: denied)) return null;
        return await scriptToRunNow(dutyId: dutyId);
      },
    );
  }

  /// The duties that waited on an approval To-do when the bridge stopped.
  Future<List<SesoriDuty>> waitingOnSecret() => _duties.waitingOnSecretTodo();

  /// Makes the script duties [dutyIds] due now, so the next pass runs their
  /// scripts, as after runs that failed offline. Skips a duty deleted, turned
  /// off or given a schedule meanwhile.
  Future<void> makeScriptsDue({required Set<String> dutyIds}) {
    return _duties.transaction(
      action: () async {
        for (final dutyId in dutyIds) {
          final duty = await _duties.get(dutyId: dutyId);
          if (duty == null || !duty.enabled || duty.cadence is! DutyCadenceScript) continue;
          await _duties.advance(dutyId: dutyId, nextDueAt: _now());
        }
      },
    );
  }

  /// Fires the script duty [dutyId] because its script printed [output]:
  /// adds [output], in a section stamped with the time, to the item the duty
  /// added to its owner's list when that is not completed yet, otherwise
  /// adds a new item with [output] after its details. Then tells the owner
  /// after its turn without waiting for it. Taking its run already moved it
  /// on. Does nothing when the duty was deleted, turned off or given a
  /// schedule meanwhile, or its profile lost its orchestrator.
  Future<void> fire({required String dutyId, required String output}) async {
    final fired = await _duties.transaction(
      action: () async {
        final duty = await _duties.get(dutyId: dutyId);
        if (duty == null || !duty.enabled || duty.cadence is! DutyCadenceScript) return null;
        final owner = await _owner(duty: duty);
        if (owner == null) return null;
        final section = "$_scriptSectionLead (${_stamp(at: _now())}):\n$output";
        final open = await _workList.openDutyItem(owner: owner, dutyId: duty.id);
        if (open == null) return await _addItem(duty: duty, owner: owner, appended: section);
        final item = await _workList.replaceDutyDetails(
          owner: owner,
          item: open,
          details: _withOutput(details: open.details, section: section),
        );
        Log.i("Duty ${duty.id} added its script's output to work item ${item.id} of ${owner.id}");
        return await _toTell(owner: owner, duty: duty, item: item, change: DutyItemChange.appended);
      },
    );
    if (fired != null) unawaited(_tell(fired: fired));
  }

  /// Waits for the running commands, which the command service's own
  /// dispose stops; a duty whose command the shutdown stopped already moved
  /// on, so that fire is lost.
  Future<void> dispose() async {
    _disposing = true;
    await Future.wait(_commandRuns.values.toList());
  }

  Future<void> _runAndAdd({required SesoriDuty duty, required WorkCommand command}) async {
    try {
      final result = await _commands.run(
        outputKey: "duty-${duty.id}",
        command: command.command,
        workingDirectory: command.workingDirectory,
      );
      if (_disposing) return;
      final fired = await _duties.transaction(
        action: () async {
          // Whoever owns the duty now takes the item: a retired owner's
          // duties moved on, and a deleted duty's work goes to Sesori.
          final owner =
              await _owner(duty: await _duties.get(dutyId: duty.id) ?? duty) ??
              await _agents.orchestratorOf(profileId: duty.profileId);
          if (owner == null) {
            Log.w("Duty ${duty.id} of profile ${duty.profileId} lost a fire: its profile has no orchestrator");
            return null;
          }
          return await _addItem(
            duty: duty,
            owner: owner,
            appended: _commandResult(command: command, result: result),
          );
        },
      );
      // The notice waits for the owner's turn to end, which neither the
      // duty's next command nor shutdown waits for.
      if (fired != null) unawaited(_tell(fired: fired));
    } on Object catch (error, stackTrace) {
      Log.w("Duty ${duty.id} could not run its command and fire", error, stackTrace);
    }
  }

  /// How the item's details report a command's [result], shown as it was
  /// written.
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

  /// How each section of a script's output starts.
  static const String _scriptSectionLead = "Its script printed";

  /// A section's first line as [fire] writes it, so text that only quotes
  /// [_scriptSectionLead] is never taken for output.
  static final RegExp _sectionHeader = RegExp(
    r"^Its script printed \(\d{4}-\d{2}-\d{2} \d{2}:\d{2} UTC\):$",
    multiLine: true,
  );

  /// Stands where older output was trimmed.
  static const String _trimmedLine = "(Older output was trimmed.)";

  /// [section] after an item's [details]. When that passes the work list's
  /// limit, the oldest output goes: the item's own text, what comes before
  /// its first output as the duty added it or its owner edited it since,
  /// stays first, then a line saying output was trimmed, then the newest
  /// whole sections that fit.
  static String _withOutput({required String? details, required String section}) {
    final joined = details == null ? section : "$details\n\n$section";
    if (joined.length <= WorkListService.maxDetailsLength) return joined;
    final ownText = joined.substring(0, _sectionHeader.firstMatch(joined)?.start).replaceFirst(_trimmedLine, "").trim();
    final kept = "${ownText.isEmpty ? "" : "$ownText\n\n"}$_trimmedLine\n\n";
    final room = WorkListService.maxDetailsLength - kept.length;
    // Text so long that the newest output alone does not fit is cut as a new
    // item's would be.
    if (room < section.length) return _appended(details: ownText.isEmpty ? null : ownText, text: section);
    return "$kept${joined.substring(_sectionHeader.allMatches(joined, joined.length - room).first.start)}";
  }

  /// [at] in UTC to the minute, such as `2026-12-08 06:00 UTC`.
  static String _stamp({required DateTime at}) {
    final utc = at.toUtc();
    String two(int value) => value.toString().padLeft(2, "0");
    return "${utc.year}-${two(utc.month)}-${two(utc.day)} ${two(utc.hour)}:${two(utc.minute)} UTC";
  }

  /// Claims the fire of the scheduled duty [dutyId] when, as it reads now,
  /// it is still due at [now], has an owner, and is not an agent's one-off
  /// in quiet hours: moves it on to its next time, or deletes a one-off.
  /// Returns the duty as it was claimed, with that owner, for the fire to
  /// use alone; null when there is nothing to claim, in which case the duty
  /// stays as it is. Runs in the caller's transaction.
  Future<({SesoriDuty duty, SesoriAgent owner})?> _claim({required String dutyId, required DateTime now}) async {
    final duty = await _duties.get(dutyId: dutyId);
    if (duty == null || !duty.enabled) return null;
    // A duty given a script meanwhile fires from its script only.
    if (duty.cadence case DutyCadenceScheduled(:final schedule, :final timeZone)) {
      final dueAt = duty.nextDueAt;
      if (dueAt == null || dueAt.isAfter(now)) return null;
      final oneOff = _isOneOff(cadence: duty.cadence);
      // An agent's one-off is its own reminder, so it stays due until quiet
      // hours end, as its check-ins would.
      if (oneOff && duty.ownerAgentId != null && _checkIns.isQuietHours()) return null;
      final owner = await _owner(duty: duty);
      // The profile's recovery logs a missing orchestrator.
      if (owner == null) return null;
      // A one-off is done once it fires; its item stays on the list.
      if (oneOff) {
        await _duties.delete(dutyId: duty.id);
      } else {
        await _duties.advance(
          dutyId: duty.id,
          nextDueAt: _calculator.nextDueAfterRun(schedule: schedule, timeZone: timeZone, now: now),
        );
      }
      return (duty: duty, owner: owner);
    }
    return null;
  }

  /// Adds [duty]'s work item, with [appended] after its details, to
  /// [owner]'s list. Returns what the owner is to be told; null when the
  /// owner is paused, which holds the addition for its resume.
  Future<_DutyFired?> _addItem({
    required SesoriDuty duty,
    required SesoriAgent owner,
    required String? appended,
  }) async {
    final template = duty.template;
    final item = await _workList.add(
      owner: owner,
      draft: WorkItemDraft(
        name: template.name,
        summary: template.summary,
        details: switch (appended) {
          final text? => _appended(details: template.details, text: text),
          null => template.details,
        },
        subtasks: template.subtasks,
        dutyId: duty.id,
        inboxItemId: null,
      ),
    );
    Log.i("Duty ${duty.id} added work item ${item.id} to the list of ${owner.id}");
    return await _toTell(owner: owner, duty: duty, item: item, change: DutyItemChange.added);
  }

  /// What [owner] is to be told about the [change] [duty] made to [item];
  /// null when the owner is paused, which holds the change for its resume.
  Future<_DutyFired?> _toTell({
    required SesoriAgent owner,
    required SesoriDuty duty,
    required WorkItem item,
    required DutyItemChange change,
  }) async {
    if (owner.pause != null) {
      await _workList.holdDutyChange(
        agent: owner,
        item: item,
        text: _heldChange(duty: duty, item: item, change: change),
      );
      return null;
    }
    return (owner: owner, duty: duty, item: item, change: change);
  }

  /// How the notice of a held [change] tells it.
  static String _heldChange({required SesoriDuty duty, required WorkItem item, required DutyItemChange change}) =>
      switch (change) {
        DutyItemChange.added => "duty “${duty.name}” added “${item.name}”",
        DutyItemChange.appended => "duty “${duty.name}” added new output to “${item.name}”",
      };

  /// Who takes [duty]'s work now: its agent, or the profile's orchestrator
  /// when it has none, which a deleted owner also leaves.
  Future<SesoriAgent?> _owner({required SesoriDuty duty}) async => switch (duty.ownerAgentId) {
    final agentId? => await _agents.agentById(agentId: agentId),
    null => await _agents.orchestratorOf(profileId: duty.profileId),
  };

  /// Tells the fire's owner what its duty did to its item: into its running
  /// turn when the harness steers, otherwise once the turn ends.
  /// An owner that paused while the notice waited gets the change held for
  /// its resume, and one whose harness refused the notice until the harness is
  /// ready or another notice reaches it. An item completed or deleted while
  /// the notice waited needs no notice: the change came before that, as a
  /// duty's later output goes to a new item.
  Future<void> _tell({required _DutyFired fired}) async {
    final (:owner, :duty, :item, :change) = fired;
    final outcome = await _notices.deliver(
      sessionId: owner.sessionId,
      timing: SessionNoticeTiming.derived,
      build: () async {
        if (!await _workList.isUnfinished(owner: owner, itemId: item.id)) {
          Log.i("Duty ${duty.id} notice to ${owner.id} dropped: work item ${item.id} was done before it went out");
          return null;
        }
        final current = await _agents.agentById(agentId: owner.id);
        if (current == null) return null;
        if (current.pause != null) {
          await _workList.holdDutyChange(
            agent: current,
            item: item,
            text: _heldChange(duty: duty, item: item, change: change),
          );
          return null;
        }
        return _firedNotice(
          duty: duty,
          item: item,
          change: change,
          skillIndex: await _learning.skillIndex(member: current),
        );
      },
      onSent: null,
    );
    Log.i("Duty ${duty.id} notice to ${owner.id}: ${outcome.name}");
    switch (outcome) {
      case SessionNoticeOutcome.sent:
        // The harness works, so what earlier refusals held goes out too.
        await _workList.resumePending(agentId: owner.id);
      case SessionNoticeOutcome.dropped:
        await _holdRefused(fired: fired);
      case SessionNoticeOutcome.skippedInactive || SessionNoticeOutcome.nothingToSend || SessionNoticeOutcome.unclear:
        break;
    }
  }

  /// Holds the change of [fired], whose notice the owner's harness refused.
  /// Never throws, as nothing awaits it.
  Future<void> _holdRefused({required _DutyFired fired}) async {
    final (:owner, :duty, :item, :change) = fired;
    try {
      final current = await _agents.agentById(agentId: owner.id);
      if (current == null) return;
      await _workList.holdDutyChange(
        agent: current,
        item: item,
        text: _heldChange(duty: duty, item: item, change: change),
      );
    } on Object catch (error, stackTrace) {
      // Only the error's type: a database error quotes its values.
      Log.w("Duty ${duty.id} could not hold its refused notice: ${error.runtimeType}", null, stackTrace);
    }
  }

  /// [skillIndex] lists the skills the owner loads, so it can read the ones
  /// the work needs.
  static SessionNotice _firedNotice({
    required SesoriDuty duty,
    required WorkItem item,
    required DutyItemChange change,
    required String? skillIndex,
  }) {
    final subtasks = switch (item.subtasks.length) {
      0 => "",
      1 => " (1 subtask)",
      final count => " ($count subtasks)",
    };
    final (summary, what) = switch (change) {
      DutyItemChange.added => (
        "Duty “${duty.name}” added “${item.name}”$subtasks to the work list.",
        "added the work item “${item.name}” (id: ${item.id}) to your work list. Read it with get_work_item",
      ),
      DutyItemChange.appended => (
        "Duty “${duty.name}” ran · Added new output to “${item.name}”.",
        "added its script's new output to the end of the details of the work item “${item.name}” "
            "(id: ${item.id}), which you have not completed yet. Read it with get_work_item",
      ),
    };
    // A one-off is gone once it fires, so it has no next run to teach.
    final nextRun = _isOneOff(cadence: duty.cadence)
        ? ""
        : " When this run teaches you something the next run needs, put it in the duty (update_duty) or a skill. "
              "Ask Sesori before widening its scope, access or frequency.";
    return DutySessionNotice(
      itemId: item.id,
      summary: summary,
      guidance:
          "Your duty “${duty.name}” (id: ${duty.id}) came due and $what, do it, and complete it with "
          "complete_work_item.$nextRun"
          "${skillIndex == null ? "" : "\n\n$skillIndex"}",
      reference: null,
      detail: switch (change) {
        DutyItemChange.added => SesoriNotice.dutyFired(
          dutyName: duty.name,
          itemName: item.name,
          subtaskCount: item.subtasks.length,
        ),
        DutyItemChange.appended => SesoriNotice.dutyOutputAdded(dutyName: duty.name, itemName: item.name),
      },
    );
  }

  /// Whether [cadence] fires once only.
  static bool _isOneOff({required DutyCadence cadence}) => switch (cadence) {
    DutyCadenceScheduled(:final schedule) => switch (schedule) {
      TaskScheduleOnce() => true,
      TaskScheduleDaily() ||
      TaskScheduleWeekdays() ||
      TaskScheduleWeekly() ||
      TaskScheduleEveryHours() ||
      TaskScheduleUnknown() => false,
    },
    DutyCadenceScript() => false,
  };

  Future<SesoriAgent> _member({required SesoriToolCaller caller}) async =>
      await _agents.agentForSession(sessionId: caller.sessionId) ??
      (throw const DutyRefusedException(reason: DutyRefusal.notSesori));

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

  /// The stored owner of a duty [member] creates for [owner]: null for
  /// Sesori. A null [owner] is [member] itself; an agent may name only
  /// itself.
  Future<String?> _createdOwnerAgentId({required SesoriAgent member, required DutyOwner? owner}) async {
    switch ((member.role, owner)) {
      case (SesoriAgentRole.orchestrator, null):
        return null;
      case (SesoriAgentRole.orchestrator, final DutyOwner given):
        return await _ownerAgentId(profileId: member.profileId, owner: given);
      case (SesoriAgentRole.agent, null):
        return member.id;
      case (SesoriAgentRole.agent, DutyOwnerAgent(:final agentId)) when agentId == member.id:
        return member.id;
      case (SesoriAgentRole.agent, DutyOwnerAgent() || DutyOwnerSesori()):
        throw const DutyRefusedException(reason: DutyRefusal.orchestratorOnly);
    }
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

  /// The bridge runs a script as its owner's shell would, unasked, so only a
  /// caller whose session approves everything may write one.
  Future<void> _checkMayScript({required SesoriToolCaller caller}) async {
    if (!await _autoApproval.isYolo(sessionId: caller.sessionId)) {
      throw const DutyRefusedException(reason: DutyRefusal.scriptNeedsApproveEverything);
    }
  }

  /// Refuses [secretId] unless the session of the duty's owner, the agent
  /// [ownerAgentId] or else [profileId]'s orchestrator, received it and it
  /// is persistent: the run_with_secret rule, plus outliving this bridge's
  /// run as a duty does.
  /// Refuses a [script] run with a secret that could hide part of itself
  /// from the user approving it.
  void _checkVisible({required String script}) {
    if (hasHiddenCharacters(text: script)) {
      throw const DutyRefusedException(reason: DutyRefusal.hiddenCharacters);
    }
  }

  Future<void> _checkSecret({
    required String profileId,
    required String? ownerAgentId,
    required String secretId,
  }) async {
    final owner = switch (ownerAgentId) {
      final agentId? => await _agents.agentById(agentId: agentId),
      null => await _agents.orchestratorOf(profileId: profileId),
    };
    final sessionId = owner?.sessionId;
    if (_secrets.find(id: secretId) case final secret? when secret.receiverSessionIds.contains(sessionId)) {
      if (secret.retention != PageSecretRetention.persistent) {
        throw const DutyRefusedException(reason: DutyRefusal.secretNotPersistent);
      }
      return;
    }
    if (_secrets.findLocked(id: secretId) case final locked? when locked.receiverSessionIds.contains(sessionId)) {
      throw const DutyRefusedException(reason: DutyRefusal.secretStoreLocked);
    }
    throw const DutyRefusedException(reason: DutyRefusal.unknownSecret);
  }

  /// [cadence] checked, with its script trimmed.
  DutyCadence _checkedCadence({required DutyCadence cadence}) => switch (cadence) {
    DutyCadenceScheduled(:final schedule, :final timeZone) => _cadence(schedule: schedule, timeZone: timeZone),
    DutyCadenceScript(:final script, :final everyMinutes) => _scriptCadence(script: script, everyMinutes: everyMinutes),
  };

  /// The cadence [edit] gives a duty on [current] at [now], checked; null
  /// when it changes none of it. Turning a duty from one kind to the other
  /// takes every field of the new kind; a relative one-off needs none.
  _Planned? _editedCadence({required DutyCadence current, required DutyCadenceEdit? edit, required DateTime now}) {
    const incomplete = DutyRefusedException(reason: DutyRefusal.incompleteCadence);
    switch (edit) {
      case null:
        return null;
      case DutyCadenceEditScheduled():
        final (TaskSchedule? schedule, String? timeZone) = switch (current) {
          DutyCadenceScheduled(:final schedule, :final timeZone) => (schedule, timeZone),
          DutyCadenceScript() => (null, null),
        };
        return (
          cadence: _cadence(
            schedule: edit.schedule ?? schedule ?? (throw incomplete),
            timeZone: edit.timeZone ?? timeZone ?? (throw incomplete),
          ),
          dueAt: null,
        );
      case DutyCadenceEditScript():
        final (String? script, int? everyMinutes) = switch (current) {
          DutyCadenceScript(:final script, :final everyMinutes) => (script, everyMinutes),
          DutyCadenceScheduled() => (null, null),
        };
        return (
          cadence: _scriptCadence(
            script: edit.script ?? script ?? (throw incomplete),
            everyMinutes: edit.everyMinutes ?? everyMinutes ?? (throw incomplete),
          ),
          dueAt: null,
        );
      case DutyCadenceEditRelative(:final minutes, :final timeZone):
        return _relative(minutes: minutes, timeZone: timeZone, now: now);
    }
  }

  /// A one-off [minutes] from [now], rounded up to a whole minute and kept
  /// as that instant, shown in [timeZone], else this computer's zone, else
  /// UTC.
  _Planned _relative({required int minutes, required String? timeZone, required DateTime now}) {
    if (minutes < 1 || minutes > maxRelativeMinutes) {
      throw const DutyRefusedException(reason: DutyRefusal.minutesOutOfRange);
    }
    final zone =
        timeZone ??
        switch (_localTimeZone()) {
          final local? when _calculator.isKnownTimeZone(timeZone: local) => local,
          _ => _utc,
        };
    if (!_calculator.isKnownTimeZone(timeZone: zone)) {
      throw const DutyRefusedException(reason: DutyRefusal.unknownTimeZone);
    }
    final exact = now.add(Duration(minutes: minutes));
    final minute = DateTime.utc(exact.year, exact.month, exact.day, exact.hour, exact.minute);
    final dueAt = minute == exact ? minute : minute.add(const Duration(minutes: 1));
    return (
      cadence: DutyCadence.scheduled(
        schedule: TaskSchedule.once(
          at: _calculator.localDateTimeAt(instant: dueAt, timeZone: zone),
        ),
        timeZone: zone,
      ),
      dueAt: dueAt,
    );
  }

  /// [text] trimmed, as a duty's pre-run command.
  static String _command({required String text}) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) throw const DutyRefusedException(reason: DutyRefusal.blankCommand);
    if (trimmed.length > maxScriptLength) throw const DutyRefusedException(reason: DutyRefusal.commandTooLong);
    return trimmed;
  }

  /// [command] to run in the folder of the duty owner's session: the agent
  /// [ownerAgentId]'s, or else [profileId]'s orchestrator's.
  Future<WorkCommand> _commandFor({
    required String profileId,
    required String? ownerAgentId,
    required String command,
  }) async {
    final owner = switch (ownerAgentId) {
      final agentId? => await _agents.agentById(agentId: agentId),
      null => await _agents.orchestratorOf(profileId: profileId),
    };
    final session = switch (owner) {
      final owner? => await _sessions.getStoredSession(sessionId: owner.sessionId),
      null => null,
    };
    if (session == null) throw const DutyRefusedException(reason: DutyRefusal.unknownAgent);
    return WorkCommand(command: command, workingDirectory: session.worktreePath ?? session.directory);
  }

  DutyCadence _scriptCadence({required String script, required int everyMinutes}) {
    final trimmed = script.trim();
    if (trimmed.isEmpty) throw const DutyRefusedException(reason: DutyRefusal.blankScript);
    if (trimmed.length > maxScriptLength) throw const DutyRefusedException(reason: DutyRefusal.scriptTooLong);
    if (everyMinutes < 1 || everyMinutes > maxEveryMinutes) {
      throw const DutyRefusedException(reason: DutyRefusal.everyMinutesOutOfRange);
    }
    return DutyCadence.script(script: trimmed, everyMinutes: everyMinutes);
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

  /// When a duty on [cadence], saved or enabled at [now], first fires; a
  /// script first runs on the next pass. Refuses a one-off time that has
  /// passed.
  DateTime? _firstDueAt({required DutyCadence cadence, required DateTime now}) {
    switch (cadence) {
      case DutyCadenceScript():
        return now;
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
  String? _category({required String? text}) {
    final trimmed = text?.trim();
    if (trimmed == null || trimmed.isEmpty) return null;
    if (trimmed.length > maxCategoryLength) throw const DutyRefusedException(reason: DutyRefusal.categoryTooLong);
    return trimmed;
  }

  /// [projects] without repeats, each one of [profileId]'s known projects.
  Future<List<String>> _checkedProjects({required String profileId, required List<String> projects}) async {
    final known = await _knownProjects(profileId: profileId);
    for (final project in projects) {
      if (!known.contains(project)) throw UnknownDutyProjectException(project: project, knownProjects: known);
    }
    return projects.toSet().toList();
  }

  /// The project folders of [profileId]'s agents' sessions, sorted.
  Future<List<String>> _knownProjects({required String profileId}) async {
    final projects = <String>{
      for (final member in await _agents.membersOfProfile(profileId: profileId))
        if (member.role == SesoriAgentRole.agent) ?await _projectOf(sessionId: member.sessionId),
    };
    return projects.toList()..sort();
  }

  /// The project folder of the session [sessionId], not its worktree; null
  /// for a session in a scratch folder of its own.
  Future<String?> _projectOf({required String sessionId}) async {
    final session = await _sessions.getStoredSession(sessionId: sessionId);
    if (session == null) return null;
    final path = await _sessions.getProjectPath(projectId: session.projectId);
    if (path == null || _projectIdentity.isWithinScratch(path: path)) return null;
    return path;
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
