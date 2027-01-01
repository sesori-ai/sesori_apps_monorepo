import "package:clock/clock.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;
import "package:sesori_shared/sesori_shared.dart"
    show SesoriMessageDirection, SesoriNotice, SesoriNoticeAgentMessage, SesoriNoticeWorkChanged;

import "../repositories/models/harness_start_blocker.dart";
import "../repositories/models/sesori_agent.dart";
import "../repositories/models/session_notice.dart";
import "../repositories/models/session_quietness.dart";
import "../repositories/sesori_agent_repository.dart";
import "../repositories/sesori_message_repository.dart";
import "../repositories/session_repository.dart";
import "../repositories/work_list_repository.dart";
import "plugin_lifecycle_service.dart";
import "session_notice_service.dart";

/// Tells Sesori when nothing has reached one of its agents for [tellAfter]:
/// once per blocked stretch, which begins with the first notice the agent's
/// harness refused or has not confirmed and ends with the next one that
/// reaches the agent. That Sesori was told is stored, so a restart or a short
/// return of the harness does not tell it again while anything it was told
/// about still waits; the rest lives in memory, so a restart begins the wait
/// anew.
///
/// An agent whose turn failed for a missing sign-in is told about once, right
/// away or when a check confirmed it (`RefusedTurnService`), and again only
/// once a turn went without that failure or the bridge restarted. A stored
/// notice that nobody knows to have arrived is told at once ([tellUnclear]).
class UnreachableAgentService({
  required final SesoriAgentRepository _agents,
  required final SesoriMessageRepository _messages,
  required final WorkListRepository _work,
  required final SessionRepository _sessions,
  required final PluginLifecycleService _plugins,
  required final SessionNoticeService _notices,
}) {
  static const Duration tellAfter = Duration(minutes: 10);

  /// The blocked stretch of each agent's session.
  final Map<String, _BlockedStretch> _stretches = {};

  /// The agents' sessions whose sign-in failure Sesori was told about:
  /// whether the latest turn failed that way too, and whether it ended.
  final Map<String, ({bool failed, bool ended})> _signInFailures = {};

  /// Notes that the turn of [sessionId] ended. Its sign-in failure may still
  /// follow.
  void noteTurnEnded({required String sessionId}) {
    if (_signInFailures[sessionId] case final last?) _signInFailures[sessionId] = (failed: last.failed, ended: true);
  }

  /// Notes that [sessionId] works. In a new turn, when the one before had no
  /// sign-in failure, the next failure is told again.
  void noteTurnRuns({required String sessionId}) {
    switch (_signInFailures[sessionId]) {
      case (failed: false, ended: true):
        _signInFailures.remove(sessionId);
      case (failed: true, ended: true):
        _signInFailures[sessionId] = (failed: false, ended: false);
      case (failed: _, ended: false) || null:
        break;
    }
  }

  /// Tells Sesori that the turn of [sessionId] failed because its harness is
  /// not signed in, unless it was told already or the agent is paused or
  /// retired. [turnEnded] says whether that turn is known to be over, as when
  /// a check confirmed the failure later. [continuesByItself] says whether it
  /// gets a notice to go on once the harness is signed in. Never throws.
  Future<void> tellSignInFailed({
    required String sessionId,
    required bool turnEnded,
    required bool continuesByItself,
  }) async {
    if (_agents.roleOfSession(sessionId: sessionId) != SesoriAgentRole.agent) return;
    final last = _signInFailures[sessionId];
    _signInFailures[sessionId] = (failed: true, ended: turnEnded || (last?.ended ?? false));
    if (last != null) return;
    try {
      final agent = await _agents.agentForSession(sessionId: sessionId);
      final orchestrator = agent == null ? null : await _agents.orchestratorOf(profileId: agent.profileId);
      if (agent == null || orchestrator == null) return;
      final outcome = await _notices.deliver(
        sessionId: orchestrator.sessionId,
        timing: SessionNoticeTiming.derived,
        // As things are right before the send: Sesori's own turn may have run
        // for long. A paused agent takes no message, so nothing is told.
        build: () async => switch (await _agents.agentForSession(sessionId: sessionId)) {
          SesoriAgent(:final id, :final name, :final pluginId, pause: null) => SessionNotice(
            summary:
                "$name's sign-in or API key was refused.\n\n"
                "$name can't work until the sign-in for ${_plugins.displayName(pluginId: pluginId)} is fixed. After that"
                "${continuesByItself ? " it goes on by itself." : ", Sesori has to message $name."}",
            guidance:
                "$name's (agent_id: $id) last turn failed because its sign-in or API key for "
                "${_plugins.displayName(pluginId: pluginId)} was refused. Tell the user. "
                "${continuesByItself ? "Once that is fixed, $name is told to continue by itself; message it only if it "
                          "doesn't." : "Once that is fixed, message $name to continue."}",
            reference: null,
            detail: const SesoriNotice.failure(),
          ),
          _ => null,
        },
        onSent: null,
      );
      Log.i("Notice that agent ${agent.id} needs a sign-in: ${outcome.name}");
      // The next failed turn tells it then.
      if (outcome != SessionNoticeOutcome.sent) _signInFailures.remove(sessionId);
    } on Object catch (error, stackTrace) {
      _signInFailures.remove(sessionId);
      // Only the error's type, as below.
      Log.w(
        "Could not tell Sesori that the agent of session $sessionId needs a sign-in: ${error.runtimeType}",
        null,
        stackTrace,
      );
    }
  }

  /// Tells Sesori that nobody knows whether the agent of [sessionId], or
  /// Sesori itself, got [notice]. It quotes only the line the user saw: the
  /// rest can hold what a command with a secret printed. False when Sesori,
  /// which still exists, may not have heard it. Never throws.
  Future<bool> tellUnclear({required String sessionId, required NamedSessionNotice notice}) async {
    try {
      final member = await _agents.agentForSession(sessionId: sessionId);
      final orchestrator = member == null ? null : await _agents.orchestratorOf(profileId: member.profileId);
      if (member == null || orchestrator == null) return true;
      final SesoriAgent(:id, :name) = member;
      final (who, received, check, next) = switch (member.role) {
        SesoriAgentRole.orchestrator => (
          "Sesori",
          "you",
          "Sesori checks whether it has it.",
          "If you don't have it, act on it now.",
        ),
        SesoriAgentRole.agent => (
          name,
          "$name (agent_id: $id)",
          "Sesori asks $name whether it has it.",
          "Ask $name whether it has it, and pass it on if not.",
        ),
      };
      // Itself in no store: one that ends unclear is neither sent nor told of
      // again before the next start.
      final outcome = await _notices
          .deliverStored(
            sessionId: orchestrator.sessionId,
            timing: SessionNoticeTiming.derived,
            build: () async => SessionNotice(
              summary:
                  "$who may not have received a message.\n\n"
                  "It isn't sent again by itself. $check",
              guidance:
                  "Nobody knows whether $received received this, and it isn't sent again: "
                  '"${notice.summary}". $next',
              reference: null,
              detail: const SesoriNotice.failure(),
            ),
            onSent: () async {},
            onNotTaken: () async {},
          )
          .last;
      Log.i("Notice that ${member.id} may have missed ${notice.waitingAs}: ${outcome.name}");
      switch (outcome) {
        case SessionNoticeOutcome.sent:
          _stretches[sessionId]?.waiting.remove(notice.waitingAs);
          return true;
        case SessionNoticeOutcome.skippedInactive ||
            SessionNoticeOutcome.nothingToSend ||
            SessionNoticeOutcome.dropped ||
            SessionNoticeOutcome.unclear:
          return false;
      }
    } on Object catch (error, stackTrace) {
      // Only the error's type, as below.
      Log.w(
        "Could not tell Sesori about an unclear notice for session $sessionId: ${error.runtimeType}",
        null,
        stackTrace,
      );
      return false;
    }
  }

  /// Notes [blocked]. True when [tell] is due once [tellAfter] passes, unless
  /// it already is. Sesori itself blocked begins no
  /// stretch: `UnreachableSesoriService` tells the user.
  bool noteBlocked({required SessionNoticeBlocked blocked}) {
    final SessionNoticeBlocked(:sessionId, :notice, :cause) = blocked;
    if (_agents.roleOfSession(sessionId: sessionId) != SesoriAgentRole.agent) return false;
    final stretch = _stretches[sessionId] ??= _BlockedStretch(since: clock.now());
    stretch.byOldProcess = cause == SessionNoticeBlockCause.oldProcess;
    if (notice is DutySessionNotice) {
      stretch.dutyItemIds.add(notice.itemId);
    } else if (notice.detail is! SesoriNoticeAgentMessage && notice.detail is! SesoriNoticeWorkChanged) {
      // What messages and changes wait is read from their stores instead.
      final name = notice is NamedSessionNotice ? notice.waitingAs : null;
      stretch.waiting.putIfAbsent(name ?? "a notice from Sesori", clock.now);
    }
    return !stretch.isTelling;
  }

  /// What waits for the agent of [sessionId], blocked in [stretch], by name.
  /// Nothing reached the agent since that began, so it has not heard of any
  /// duty item added since either, such as one whose notice waits behind.
  Future<List<_Waiting>> _waiting({required String sessionId, required _BlockedStretch stretch}) async {
    final changes = await _work.changesOf(sessionId: sessionId);
    final changedItemIds = {for (final change in changes) change.itemId};
    return [
      for (final message in await _messages.unsent(
        agentSessionId: sessionId,
        direction: SesoriMessageDirection.toAgent,
      ))
        (name: "${message.id} (message from Sesori)", since: message.createdAt),
      for (final change in changes) (name: "${change.itemId} (${change.text})", since: change.createdAt),
      for (final item in await _work.itemsOf(sessionId: sessionId))
        if (item.outputAddedAt ?? item.createdAt case final since
            when item.dutyId != null &&
                !item.isCompleted &&
                !changedItemIds.contains(item.id) &&
                (stretch.dutyItemIds.contains(item.id) || since.isAfter(stretch.since)))
          (name: "${item.id} (duty item “${item.name}”)", since: since),
      for (final MapEntry(key: name, value: since) in stretch.waiting.entries) (name: name, since: since),
    ];
  }

  /// Whether Sesori was told about [stretch]: anything that waited then still
  /// does. Otherwise all of that is done or deleted, and this is a new outage.
  Future<bool> _isTold({required String sessionId, required _BlockedStretch stretch}) async {
    final toldAt = await _agents.toldUnreachableAt(sessionId: sessionId);
    if (toldAt == null) return false;
    return (await _waiting(sessionId: sessionId, stretch: stretch)).any((waiting) => !waiting.since.isAfter(toldAt));
  }

  /// Ends the stretch of [sessionId]: a notice reached its agent. Never throws.
  Future<void> noteReached({required String sessionId}) async {
    _stretches.remove(sessionId);
    if (_agents.roleOfSession(sessionId: sessionId) != SesoriAgentRole.agent) return;
    try {
      await _agents.setToldUnreachable(sessionId: sessionId, told: false);
    } on Object catch (error, stackTrace) {
      // Only the error's type: a database error quotes its values.
      Log.w(
        "Could not record that the agent of session $sessionId was reached: ${error.runtimeType}",
        null,
        stackTrace,
      );
    }
  }

  /// Tells Sesori about the stretch of [sessionId], unless it was told, the
  /// agent was reached meanwhile, or it is paused, retired or moved. True when
  /// [tell] is due again after another [tellAfter]: the agent is paused, its
  /// turn still runs and may yet read what waits, or the notice did not reach
  /// Sesori.
  /// Never throws.
  Future<bool> tell({required String sessionId}) async {
    final stretch = _stretches[sessionId];
    if (stretch == null || stretch.isTelling) return false;
    stretch.isTelling = true;
    try {
      if (await _isTold(sessionId: sessionId, stretch: stretch)) return false;
      final agent = await _agents.agentForSession(sessionId: sessionId);
      final orchestrator = agent == null ? null : await _agents.orchestratorOf(profileId: agent.profileId);
      if (agent == null || orchestrator == null) {
        _stretches.remove(sessionId);
        return false;
      }
      // What the harness took before the pause may still be unread after it.
      if (agent.pause != null) return true;
      if (_startProblem(agent: agent, stretch: stretch) == null) {
        switch (await _sessions.getSessionQuietness(sessionId: sessionId)) {
          case SessionQuietness.working || SessionQuietness.awaitingUser:
            return true;
          case SessionQuietness.quiet || SessionQuietness.unknown:
            break;
        }
      }
      final outcome = await _notices.deliver(
        sessionId: orchestrator.sessionId,
        timing: SessionNoticeTiming.derived,
        build: () => _build(sessionId: sessionId, stretch: stretch),
        onSent: () async {
          if (!identical(_stretches[sessionId], stretch)) return;
          await _agents.setToldUnreachable(sessionId: sessionId, told: true);
        },
      );
      Log.i("Notice that agent ${agent.id} can't be reached: ${outcome.name}");
      switch (outcome) {
        case SessionNoticeOutcome.sent:
          return false;
        case SessionNoticeOutcome.dropped:
          return true;
        // The next blocked notice begins a new stretch.
        case SessionNoticeOutcome.nothingToSend || SessionNoticeOutcome.skippedInactive || SessionNoticeOutcome.unclear:
          if (identical(_stretches[sessionId], stretch)) _stretches.remove(sessionId);
          return false;
      }
    } on Object catch (error, stackTrace) {
      // Only the error's type, as above.
      Log.w(
        "Could not tell Sesori that the agent of session $sessionId can't be reached: ${error.runtimeType}",
        null,
        stackTrace,
      );
      return true;
    } finally {
      stretch.isTelling = false;
    }
  }

  /// The notice about [stretch] as things are now, right before the send:
  /// Sesori's own turn may have run for long. Null once nothing is to be told.
  Future<SessionNotice?> _build({required String sessionId, required _BlockedStretch stretch}) async {
    final agent = await _agents.agentForSession(sessionId: sessionId);
    if (agent == null || agent.pause != null || !identical(_stretches[sessionId], stretch)) return null;
    final items = [
      for (final waiting in await _waiting(sessionId: sessionId, stretch: stretch)) waiting.name,
    ].join(", ");
    if (items.isEmpty) return null;
    final SesoriAgent(:id, :name) = agent;
    final harness = _plugins.displayName(pluginId: agent.pluginId);
    final problem = _startProblem(agent: agent, stretch: stretch);
    return SessionNotice(
      summary: switch (problem) {
        null =>
          "$name hasn't answered yet.\n\n"
              "$harness hasn't confirmed a message for ${tellAfter.inMinutes} minutes. It may still arrive.",
        (:final reason, next: _WhatNext.goesOutByItself || _WhatNext.goesOutOnceFixed) =>
          "Sesori can't reach $name.\n\n"
              "$harness $reason. Messages to $name wait and go out once it works again.",
        (:final reason, next: _WhatNext.needsMessage) =>
          "Sesori can't reach $name.\n\n"
              "$harness $reason. Messages to $name wait until Sesori messages it again.",
      },
      guidance: switch (problem) {
        null =>
          "$harness did not confirm a notice to $name (agent_id: $id) for ${tellAfter.inMinutes} minutes. "
              "Unsent: $items. Check on $name before you send it again; the first copy may still arrive.",
        (:final reason, next: _WhatNext.goesOutByItself || _WhatNext.goesOutOnceFixed) =>
          "${_unreachable(agent: agent, harness: harness, reason: reason, items: items)} They go out once it works "
              "again; don't resend them. Tell the user what to fix, or move the work.",
        (:final reason, next: _WhatNext.needsMessage) =>
          "${_unreachable(agent: agent, harness: harness, reason: reason, items: items)} Tell the user what to fix, "
              "or move the work. Once the cause is fixed, send $name one short message; the waiting ones go out with "
              "it. Don't resend them.",
      },
      reference: null,
      // Red only when Sesori or the user has to act.
      detail: switch (problem?.next) {
        _WhatNext.goesOutOnceFixed || _WhatNext.needsMessage => const SesoriNotice.failure(),
        _WhatNext.goesOutByItself || null => null,
      },
    );
  }

  static String _unreachable({
    required SesoriAgent agent,
    required String harness,
    required String reason,
    required String items,
  }) =>
      "${agent.name} (agent_id: ${agent.id}) has been unreachable for ${tellAfter.inMinutes} minutes: $harness "
      "$reason. Waiting: $items.";

  /// Why [agent]'s harness can't start, or null when it can and only did not
  /// confirm what it was sent.
  ///
  /// What waits goes out by itself once the harness is ready again, or once
  /// its old process is gone. A failed start leaves the harness ready, so
  /// nothing tells when it would work: only the next message tries it again.
  _StartProblem? _startProblem({required SesoriAgent agent, required _BlockedStretch stretch}) =>
      switch (_plugins.startBlocker(pluginId: agent.pluginId)) {
        HarnessStartBlocker.signInRequired => (reason: "is signed out", next: _WhatNext.goesOutOnceFixed),
        HarnessStartBlocker.notInstalled ||
        HarnessStartBlocker.installing => (reason: "is not installed", next: _WhatNext.goesOutOnceFixed),
        HarnessStartBlocker.outdated => (reason: "is outdated", next: _WhatNext.goesOutOnceFixed),
        HarnessStartBlocker.turnedOff => (reason: "is turned off", next: _WhatNext.goesOutOnceFixed),
        // Its setup check failed, and it is ready again once that passes.
        HarnessStartBlocker.unusable => (reason: "failed to start", next: _WhatNext.goesOutOnceFixed),
        HarnessStartBlocker.failed => (reason: "failed to start", next: _WhatNext.needsMessage),
        HarnessStartBlocker.stopping || HarnessStartBlocker.checking || HarnessStartBlocker.setupUnknown || null =>
          stretch.byOldProcess ? (reason: "has an old process still running", next: _WhatNext.goesOutByItself) : null,
      };
}

/// Why a harness can't start, and what becomes of what waits once it can.
typedef _StartProblem = ({String reason, _WhatNext next});

/// One thing that waits for an agent, and since when.
typedef _Waiting = ({String name, DateTime since});

enum _WhatNext() {
  /// Nobody has to do anything.
  goesOutByItself,

  /// By itself, once the user has fixed the harness.
  goesOutOnceFixed,
  needsMessage,
}

/// The time since a notice to an agent was first blocked, with none reaching
/// it.
final class _BlockedStretch({required final DateTime since}) {
  /// The work items of blocked duty notices.
  final Set<String> dutyItemIds = {};

  /// What was blocked and is stored nowhere, by name, and since when.
  final Map<String, DateTime> waiting = {};

  /// Whether an earlier bridge's harness process refused the last notice.
  bool byOldProcess = false;

  /// Whether a [UnreachableAgentService.tell] about it runs.
  bool isTelling = false;
}
