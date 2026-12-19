import "package:clock/clock.dart";
import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show containsSessionNoticeMarker;
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;
import "package:sesori_shared/sesori_shared.dart";

import "../repositories/duty_repository.dart";
import "../repositories/models/sesori_agent.dart";
import "../repositories/models/sesori_duty.dart";
import "../repositories/models/session_wake_up.dart";
import "../repositories/project_catalog_identity_calculator.dart";
import "../repositories/sesori_agent_repository.dart";
import "../repositories/session_repository.dart";
import "../repositories/session_wake_up_repository.dart";
import "../repositories/trackers/wake_up_in_flight_tracker.dart";
import "duty_service.dart";
import "scheduled_task_occurrence_calculator.dart";
import "session_mutation_dispatcher.dart";
import "work_list_service.dart";

/// Turns the wake-ups of Sesori's own sessions, its orchestrators' and its
/// agents', into duties of their owners: Sesori's sessions use duties, and
/// wake-ups stay only for sessions outside a profile.
///
/// Every start adopts what is left, and a takeover adopts the new agent's
/// session at once. Each wake-up becomes its duty in one transaction that
/// creates the duty and deletes the wake-up, so a wake-up never both fires
/// and becomes a duty, and a second pass finds nothing left. A wake-up's
/// command becomes the duty's command, which a duty claims before it runs,
/// so it still runs at most once per time.
class WakeUpAdoptionService({
  required final SessionWakeUpRepository _wakeUps,
  required final DutyRepository _duties,
  required final SesoriAgentRepository _agents,
  required final SessionRepository _sessions,
  required final ProjectCatalogIdentityCalculator _projectIdentity,
  required final ScheduledTaskOccurrenceCalculator _calculator,
  required final SessionMutationDispatcher _mutations,
  required final WakeUpInFlightTracker _inFlight,

  /// The IANA name of the bridge computer's zone, or null when it cannot be
  /// told; a duty of a wake-up without a zone of its own shows in it.
  required final String? Function() _localTimeZone,
  required final Clock _clock,
}) {
  /// The name of a duty whose wake-up had a blank label.
  static const String blankLabelName = "Reminder";

  static const String _utc = "UTC";

  /// The most hours an hourly duty repeats after.
  static const int _maxEveryHours = 12;

  static const int _minutesPerDay = 24 * 60;

  /// Adopts the wake-ups of every orchestrator and live agent. Never throws:
  /// a wake-up that fails stays, and the next start adopts it.
  Future<void> adoptPending() async {
    try {
      final sessionIds = {for (final member in await _agents.activeMembers()) member.sessionId};
      final bySession = await _wakeUps.forSessions(sessionIds: sessionIds);
      for (final wakeUps in bySession.values) {
        await _adoptAll(wakeUps: wakeUps);
      }
    } on Object catch (error, stackTrace) {
      Log.e("Could not adopt the wake-ups of Sesori's sessions as duties", error, stackTrace);
    }
  }

  /// Adopts the wake-ups of [sessionId], which just became an agent's
  /// session. Never throws.
  Future<void> adoptSession({required String sessionId}) async {
    try {
      await _adoptAll(wakeUps: await _wakeUps.forSession(sessionId: sessionId));
    } on Object catch (error, stackTrace) {
      Log.e("Could not adopt the wake-ups of session $sessionId as duties", error, stackTrace);
    }
  }

  /// Makes the wake-up [wakeUpId] a duty of its session's owner and deletes
  /// it. Null when its session is no orchestrator's or live agent's, the
  /// wake-up is already gone, as when another pass adopted it first, or it
  /// is in flight: its time being delivered or its command waiting for the
  /// user's answer. [SessionWakeUpService] adopts that one once it finishes.
  /// The wake-up, its owner, the owner's profile and its folder are read in
  /// the transaction, so a move, a retirement or the timer moving the
  /// wake-up on commits wholly before or after the adoption.
  Future<SesoriDuty?> adopt({required String wakeUpId}) async {
    final adopted = await _duties.transaction(
      action: () async {
        if (_inFlight.isInFlight(wakeUpId: wakeUpId)) return null;
        final wakeUp = await _wakeUps.get(id: wakeUpId);
        if (wakeUp == null) return null;
        final duty = await _adoptLocked(wakeUp: wakeUp);
        return duty == null ? null : (wakeUp: wakeUp, duty: duty);
      },
    );
    if (adopted == null) return null;
    final (:wakeUp, :duty) = adopted;
    Log.i("Adopted wake-up ${wakeUp.id} of session ${wakeUp.sessionId} as duty ${duty.id}");
    return duty;
  }

  /// [adopt]'s work, inside its transaction.
  Future<SesoriDuty?> _adoptLocked({required StoredSessionWakeUp wakeUp}) async {
    final name = _unframed(
      text: _cut(text: wakeUp.label.trim(), max: DutyService.maxNameLength),
    );
    final dutyName = name.isEmpty ? blankLabelName : name;
    final prompt = _unframed(
      text: _cut(text: wakeUp.prompt.trim(), max: WorkListService.maxDetailsLength),
    );
    final owner = await _agents.agentForSession(sessionId: wakeUp.sessionId);
    if (owner == null) return null;
    final session = await _sessions.getStoredSession(sessionId: wakeUp.sessionId);
    if (session == null) return null;
    // The delete claims the wake-up, so of two passes only one adopts it.
    if (!await _wakeUps.remove(id: wakeUp.id)) return null;
    return await _duties.create(
      profileId: owner.profileId,
      ownerAgentId: switch (owner.role) {
        SesoriAgentRole.orchestrator => null,
        SesoriAgentRole.agent => owner.id,
      },
      name: dutyName,
      category: null,
      projects: switch (owner.role) {
        SesoriAgentRole.orchestrator => const <String>[],
        SesoriAgentRole.agent => [?await _projectOf(projectId: session.projectId)],
      },
      cadence: _cadence(wakeUp: wakeUp),
      template: WorkTemplate(
        name: _cut(text: dutyName, max: WorkListService.maxNameLength),
        summary: null,
        details: prompt.isEmpty ? null : prompt,
        subtasks: const [],
        command: switch (wakeUp.command) {
          WakeUpCommand(:final command) => WorkCommand(
            command: command,
            workingDirectory: session.worktreePath ?? session.directory,
          ),
          null => null,
        },
      ),
      enabled: true,
      nextDueAt: wakeUp.nextDueAt,
      needsReassignment: false,
      secretId: null,
      now: _clock.now().toUtc(),
    );
  }

  /// Adopts each of [wakeUps], all of one session, then tells the apps.
  Future<void> _adoptAll({required List<StoredSessionWakeUp> wakeUps}) async {
    final sessionId = wakeUps.firstOrNull?.sessionId;
    if (sessionId == null) return;
    var adopted = 0;
    for (final wakeUp in wakeUps) {
      try {
        if (await adopt(wakeUpId: wakeUp.id) != null) adopted++;
      } on Object catch (error, stackTrace) {
        Log.e("Could not adopt wake-up ${wakeUp.id} as a duty; it waits for the next start", error, stackTrace);
      }
    }
    if (adopted > 0) await _mutations.armingUpdated(sessionId: sessionId);
  }

  /// The duty schedule of [wakeUp]: a calendar wake-up keeps its own, and a
  /// one-off shows at its time in the bridge computer's zone. A repeat, which
  /// counted elapsed minutes, is told in UTC from its next time, so it keeps
  /// repeating by elapsed time across a clock change: under a day it becomes
  /// an hourly one, from a day up to a week a daily one, and at a week a
  /// weekly one.
  DutyCadence _cadence({required StoredSessionWakeUp wakeUp}) {
    switch (wakeUp.schedule) {
      case WakeUpCalendar(:final schedule, :final timeZone):
        return DutyCadence.scheduled(schedule: schedule, timeZone: timeZone);
      case WakeUpOnce():
        final zone = _zone();
        return DutyCadence.scheduled(
          schedule: TaskSchedule.once(
            at: _localAt(wakeUp: wakeUp, zone: zone),
          ),
          timeZone: zone,
        );
      case WakeUpEvery(:final minutes) when minutes < _minutesPerDay:
        const zone = _utc;
        return DutyCadence.scheduled(
          schedule: TaskSchedule.everyHours(
            hours: ((minutes + 59) ~/ 60).clamp(1, _maxEveryHours),
            start: _localAt(wakeUp: wakeUp, zone: zone),
          ),
          timeZone: zone,
        );
      case WakeUpEvery(:final minutes) when minutes < 7 * _minutesPerDay:
        const zone = _utc;
        return DutyCadence.scheduled(
          schedule: TaskSchedule.daily(
            time: _timeOf(
              local: _localAt(wakeUp: wakeUp, zone: zone),
            ),
          ),
          timeZone: zone,
        );
      case WakeUpEvery():
        const zone = _utc;
        final local = _localAt(wakeUp: wakeUp, zone: zone);
        final weekday = DateTime.utc(local.year, local.month, local.day).weekday;
        return DutyCadence.scheduled(
          schedule: TaskSchedule.weekly(
            days: {TaskWeekday.values.firstWhere((day) => day.isoWeekday == weekday)},
            time: _timeOf(local: local),
          ),
          timeZone: zone,
        );
    }
  }

  TaskLocalDateTime _localAt({required StoredSessionWakeUp wakeUp, required String zone}) =>
      _calculator.localDateTimeAt(instant: wakeUp.nextDueAt, timeZone: zone);

  static TaskTimeOfDay _timeOf({required TaskLocalDateTime local}) =>
      TaskTimeOfDay(hour: local.hour, minute: local.minute);

  /// This computer's zone, else UTC.
  String _zone() => switch (_localTimeZone()) {
    final local? when _calculator.isKnownTimeZone(timeZone: local) => local,
    _ => _utc,
  };

  /// The folder of [projectId], not a worktree; null for a scratch folder.
  Future<String?> _projectOf({required String projectId}) async {
    final path = await _sessions.getProjectPath(projectId: projectId);
    if (path == null || _projectIdentity.isWithinScratch(path: path)) return null;
    return path;
  }

  /// [text] with its notice markers' brackets softened, so a wake-up's own
  /// text can neither end a notice nor fake a part of one.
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
