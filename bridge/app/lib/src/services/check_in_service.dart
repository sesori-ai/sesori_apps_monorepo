import "dart:async";

import "package:clock/clock.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;
import "package:sesori_shared/sesori_shared.dart" show CheckInSettings, SesoriNotice;

import "../repositories/bridge_settings_repository.dart";
import "../repositories/models/sesori_agent.dart";
import "../repositories/models/session_notice.dart";
import "../repositories/models/work_item.dart";
import "../repositories/sesori_agent_repository.dart";
import "../repositories/sesori_profile_repository.dart";
import "../repositories/work_list_repository.dart";
import "session_notice_service.dart";
import "work_link_text_builder.dart";

/// Sesori's proactive turns: the check-ins each orchestrator gets by itself,
/// the wake-ups its agents set, and the work loop's wakes of idle agents.
/// All stay outside the quiet hours and share one daily cap for the whole
/// computer, across every profile; an orchestrator checks in, and an agent
/// wakes for its own wake-up, at most once per cadence. A
/// profile has at most one check-in waiting for its orchestrator's turn to
/// end. Duties, scripts, messages and answers are not proactive and never
/// count; only an agent's one-off duty waits out the quiet hours.
///
/// A check-in carries a digest of what the work loop can't move on its own,
/// derived from the stored work lists, so Sesori opens only the lists it
/// names.
///
/// All of it is kept in memory: a restart resets the day's count, and each
/// profile's first check-in comes one cadence after the bridge first sees
/// it.
class CheckInService({
  required final SesoriProfileRepository _profiles,
  required final SesoriAgentRepository _agents,
  required final WorkListRepository _work,
  required final BridgeSettingsRepository _settings,
  required final SessionNoticeService _notices,
  required final Clock _clock,
}) {
  /// How long an agent's open, unblocked work may stand still before the
  /// digest names it: the work loop keeps waking an idle agent well within
  /// it, unless it stopped for no progress or was held back.
  static const Duration staleOpenWork = Duration(hours: 6);

  /// How long a block's waits may stand still before the digest names it.
  static const Duration staleBlock = Duration(hours: 24);

  /// The most digest lines a check-in lists; the rest are counted.
  static const int maxDigestLines = 15;

  /// Whether quiet hours hold back the "Continue." sent after a model's usage
  /// limit resets. They don't: the user started that work, and the reset
  /// only resumes it. Turn this on to make it wait until quiet hours end; a
  /// held continuation shows [capStartsOverAt] as its time, so that time
  /// would need to cover the quiet hours' end too.
  static const bool quotaContinuationWaitsOutQuietHours = false;

  static const WorkLinkTextBuilder _linkText = WorkLinkTextBuilder();

  /// When each profile's orchestrator last checked in, or when the bridge
  /// first saw the profile.
  final Map<String, DateTime> _lastCheckInAt = {};

  /// The profiles whose check-in waits for their orchestrator's turn to end.
  final Set<String> _waiting = {};

  /// When each agent session last woke, by its session id.
  final Map<String, DateTime> _lastWakeUpAt = {};

  /// The local day [_countToday] counts proactive turns of.
  DateTime? _countedDay;
  int _countToday = 0;

  /// Starts a check-in, after the turn, for the orchestrator of each profile
  /// that is not archived and whose cadence has passed. Never awaits a
  /// delivery, so a busy orchestrator does not hold the pass.
  Future<void> runDue() async {
    final now = _clock.now();
    final settings = _settings.currentSettings.checkIns;
    if (_isQuiet(now: now, settings: settings) || _capLeft(now: now, settings: settings) <= 0) return;
    final cadence = Duration(minutes: settings.cadenceMinutes);
    for (final profile in await _profiles.listProfiles()) {
      if (profile.archivedAt != null || _waiting.contains(profile.id)) continue;
      final last = _lastCheckInAt[profile.id];
      if (last == null) {
        _lastCheckInAt[profile.id] = now;
        continue;
      }
      if (now.difference(last) < cadence) continue;
      final orchestrator = (await _agents.membersOfProfile(
        profileId: profile.id,
      )).where((member) => member.role == SesoriAgentRole.orchestrator).firstOrNull;
      if (orchestrator == null) continue;
      _waiting.add(profile.id);
      unawaited(_checkIn(profileId: profile.id, orchestrator: orchestrator));
    }
  }

  /// Whether the agent whose session is [sessionId] may wake now, for a
  /// wake-up it set. A wake-up that may counts toward the daily cap at once,
  /// before its command runs or its turn waits; one that may not stays due:
  /// the agent is paused, it is quiet hours, the agent woke less than a
  /// cadence ago, or the cap is used up. Wake-ups of any other session,
  /// Sesori's orchestrators included, are not limited here.
  Future<bool> allowProactive({required String sessionId}) async {
    if (_agents.roleOfSession(sessionId: sessionId) != SesoriAgentRole.agent) return true;
    if ((await _agents.agentForSession(sessionId: sessionId))?.pause != null) return false;
    final now = _clock.now();
    final settings = _settings.currentSettings.checkIns;
    final last = _lastWakeUpAt[sessionId];
    if (last != null && now.difference(last) < Duration(minutes: settings.cadenceMinutes)) return false;
    if (!_take(now: now, settings: settings, quietHoursHold: true)) return false;
    _lastWakeUpAt[sessionId] = now;
    return true;
  }

  /// Whether the work loop may wake an idle agent now. An allowed wake
  /// counts toward the daily cap at once; quiet hours and a used-up cap hold
  /// it. There is no per-agent cadence: the loop's idle grace and its
  /// no-progress stop pace each agent.
  bool allowAutoWake() => _take(now: _clock.now(), settings: _settings.currentSettings.checkIns, quietHoursHold: true);

  /// Whether it is quiet hours now, which hold an agent's one-off duties.
  /// Reads the settings only: nothing counts toward the cap.
  bool isQuietHours() => _isQuiet(now: _clock.now(), settings: _settings.currentSettings.checkIns);

  /// Whether the session [sessionId] may get its "Continue." now that its
  /// model's usage limit reset. For Sesori's and its agents' sessions an
  /// allowed one counts toward the daily cap at once, and a used-up cap holds
  /// it; quiet hours follow [quotaContinuationWaitsOutQuietHours]. Any other
  /// session is not limited here.
  bool allowQuotaContinuation({required String sessionId}) =>
      !_agents.isPivotSession(sessionId: sessionId) ||
      _take(
        now: _clock.now(),
        settings: _settings.currentSettings.checkIns,
        quietHoursHold: quotaContinuationWaitsOutQuietHours,
      );

  /// Whether [allowQuotaContinuation] would allow [sessionId] now, without
  /// counting it.
  bool quotaContinuationHasRoom({required String sessionId}) =>
      !_agents.isPivotSession(sessionId: sessionId) ||
      _hasRoom(
        now: _clock.now(),
        settings: _settings.currentSettings.checkIns,
        quietHoursHold: quotaContinuationWaitsOutQuietHours,
      );

  /// When the daily cap starts over: the next local midnight.
  DateTime capStartsOverAt() {
    final now = _clock.now();
    return DateTime(now.year, now.month, now.day + 1);
  }

  /// Gives back the turn an allowed work-loop wake counted, when its notice
  /// was not sent after all.
  void returnAutoWake() {
    if (_countToday > 0) _countToday--;
  }

  /// Gives back the turn [allowQuotaContinuation] counted at [takenAt], when
  /// nothing was sent after all. A turn taken on an earlier day stays used,
  /// so it never frees a slot of the new day.
  void returnQuotaContinuation({required String sessionId, required DateTime takenAt}) {
    if (!_agents.isPivotSession(sessionId: sessionId)) return;
    if (DateTime(takenAt.year, takenAt.month, takenAt.day) != _countedDay) return;
    returnAutoWake();
  }

  /// Replaces the check-in settings of the whole computer; they apply from
  /// the next pass. Returns the committed settings, or null when [settings]
  /// fall outside the bounds and nothing changed.
  Future<CheckInSettings?> updateSettings({required CheckInSettings settings}) async {
    if (!settings.isValid) return null;
    return (await _settings.updateCheckIns(checkIns: settings)).checkIns;
  }

  Future<void> _checkIn({required String profileId, required SesoriAgent orchestrator}) async {
    try {
      final outcome = await _notices.deliver(
        sessionId: orchestrator.sessionId,
        timing: SessionNoticeTiming.afterTurn,
        // Decided again right before the send: a check-in that waited out a
        // long turn into quiet hours, or past the cap, is not sent.
        build: () async {
          final now = _clock.now();
          final settings = _settings.currentSettings.checkIns;
          if (!_take(now: now, settings: settings, quietHoursHold: true)) return null;
          _lastCheckInAt[profileId] = now;
          final capUsedUp = _capLeft(now: now, settings: settings) <= 0;
          return _notice(
            now: now,
            settings: settings,
            capUsedUp: capUsedUp,
            digest: await _digest(profileId: profileId, now: now),
          );
        },
        onSent: null,
      );
      Log.i("Check-in of profile $profileId: ${outcome.name}");
    } finally {
      _waiting.remove(profileId);
    }
  }

  /// What the work loop can't move in the profile [profileId], one line
  /// each, at most [maxDigestLines] and a count of the rest: agents whose
  /// open work stood still for [staleOpenWork], every block that waits on
  /// Sesori, and blocks whose waits stood still for [staleBlock], Sesori's
  /// own last. Empty when every list is moving.
  Future<List<String>> _digest({required String profileId, required DateTime now}) async {
    final stalled = <String>[];
    final onSesori = <String>[];
    final staleBlocks = <String>[];
    final ownOnSesori = <String>[];
    final ownStaleBlocks = <String>[];
    for (final member in await _agents.membersOfProfile(profileId: profileId)) {
      final items = await _work.itemsOf(sessionId: member.sessionId);
      final isOrchestrator = member.role == SesoriAgentRole.orchestrator;
      final owner = isOrchestrator ? "your" : "${member.name}'s (agent_id: ${member.id})";
      // A paused agent is held on purpose; its pause names why.
      final open = items.where((item) => item.isActionable).length;
      if (!isOrchestrator && member.pause == null && open > 0) {
        final lastChange = items.map((item) => item.updatedAt).reduce((a, b) => a.isAfter(b) ? a : b);
        if (now.difference(lastChange) >= staleOpenWork) {
          stalled.add(
            "- ${member.name} (agent_id: ${member.id}) has $open open, unblocked "
            "${open == 1 ? "item" : "items"}, and its list has not changed since ${_stamp(time: lastChange)}.",
          );
        }
      }
      for (final item in items) {
        if (item.state case WorkItemBlocked(:final block)) {
          final line =
              "- $owner “${item.name}” (id: ${item.id}), blocked since ${_stamp(time: block.blockedAt)}: "
              "${_linkText.blockPreview(block: block)}";
          if (block.waitsOnSesori) {
            (isOrchestrator ? ownOnSesori : onSesori).add(line);
          } else if (now.difference(block.lastMovedAt) >= staleBlock) {
            (isOrchestrator ? ownStaleBlocks : staleBlocks).add(line);
          }
        }
      }
    }
    final lines = [...stalled, ...onSesori, ...staleBlocks, ...ownOnSesori, ...ownStaleBlocks];
    if (lines.length <= maxDigestLines) return lines;
    return [...lines.take(maxDigestLines), "- and ${lines.length - maxDigestLines} more"];
  }

  /// Counts one proactive turn at [now], unless the cap is used up or, when
  /// [quietHoursHold], it is quiet hours.
  bool _take({required DateTime now, required CheckInSettings settings, required bool quietHoursHold}) {
    if (!_hasRoom(now: now, settings: settings, quietHoursHold: quietHoursHold)) return false;
    _countToday++;
    return true;
  }

  bool _hasRoom({required DateTime now, required CheckInSettings settings, required bool quietHoursHold}) =>
      !(quietHoursHold && _isQuiet(now: now, settings: settings)) && _capLeft(now: now, settings: settings) > 0;

  /// The proactive turns left today; the count starts over at local midnight.
  int _capLeft({required DateTime now, required CheckInSettings settings}) {
    final day = DateTime(now.year, now.month, now.day);
    if (day != _countedDay) {
      _countedDay = day;
      _countToday = 0;
    }
    return settings.dailyCheckInCap - _countToday;
  }

  static bool _isQuiet({required DateTime now, required CheckInSettings settings}) =>
      settings.quietHours?.contains(minuteOfDay: now.hour * 60 + now.minute) ?? false;

  /// [capUsedUp] is whether this check-in used the last proactive turn of
  /// the day, so the next one waits for tomorrow.
  static SessionNotice _notice({
    required DateTime now,
    required CheckInSettings settings,
    required bool capUsedUp,
    required List<String> digest,
  }) {
    final next = capUsedUp
        ? "that today's check-ins are used up, so the next one comes tomorrow"
        : "that the next check-in is around ${_clockTime(
            time: _nextCheckIn(now: now, settings: settings),
          )}";
    return SessionNotice(
      summary: "Sesori checks in on its own",
      guidance:
          "This is your regular check-in; the user did not write. ${_digestText(digest: digest)} Look over the "
          "question pages and To-dos waiting on the user. Compare where each project stands with its "
          "success-<project> skill and name the biggest gap. Give the work to an existing agent when one fits; propose "
          "a new agent or duty on a question page only when none does. For a project with no success skill yet, "
          "propose one on that page. Act on what needs it, and message the agents that should do something. Then "
          "tell the user in a few short lines what you found and did, or say all is quiet; don't propose again what "
          "the user declined or a waiting page asks. Tell them $next.",
      reference: null,
      detail: const SesoriNotice.checkIn(),
    );
  }

  static String _digestText({required List<String> digest}) {
    if (digest.isEmpty) {
      return "All work lists are moving: no agent's open work has stood still for ${staleOpenWork.inHours} hours, "
          "no block's waits for ${staleBlock.inHours} hours, and no block waits on you. Leave the lists alone.";
    }
    return [
      "Sesori wakes idle agents with open work and ends waits as they resolve. This is what that can't move:",
      ...digest,
      "Open a work list (list_work, get_work_item) only for what this names.",
      "Unblock or relink a block that waits on you, and find out what holds up a stalled agent.",
    ].join("\n");
  }

  /// One cadence after [now], moved to the end of the quiet hours when it
  /// falls inside them.
  static DateTime _nextCheckIn({required DateTime now, required CheckInSettings settings}) {
    final next = now.add(Duration(minutes: settings.cadenceMinutes));
    final quiet = settings.quietHours;
    final minuteOfDay = next.hour * 60 + next.minute;
    if (quiet == null || !quiet.contains(minuteOfDay: minuteOfDay)) return next;
    return DateTime(
      next.year,
      next.month,
      next.day + (quiet.endMinute <= minuteOfDay ? 1 : 0),
      quiet.endMinute ~/ 60,
      quiet.endMinute % 60,
    );
  }

  /// [time] in local time to the minute, such as `2026-12-08 09:05`.
  static String _stamp({required DateTime time}) {
    final local = time.toLocal();
    return "${local.year}-${local.month.toString().padLeft(2, "0")}-${local.day.toString().padLeft(2, "0")} "
        "${_clockTime(time: local)}";
  }

  static String _clockTime({required DateTime time}) =>
      "${time.hour.toString().padLeft(2, "0")}:${time.minute.toString().padLeft(2, "0")}";
}
