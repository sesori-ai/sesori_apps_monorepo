import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;
import "package:sesori_shared/sesori_shared.dart" show SesoriMessageDirection, SesoriNoticeAgentMessage;

import "../repositories/models/harness_start_blocker.dart";
import "../repositories/models/sesori_agent.dart";
import "../repositories/models/session_notice.dart";
import "../repositories/models/session_quietness.dart";
import "../repositories/sesori_agent_repository.dart";
import "../repositories/sesori_message_repository.dart";
import "../repositories/session_repository.dart";
import "plugin_lifecycle_service.dart";
import "session_notice_service.dart";

/// Tells Sesori when nothing has reached one of its agents for [tellAfter]:
/// once per blocked stretch, which begins with the first notice the agent's
/// harness refused or has not confirmed and ends with the next one that
/// reaches the agent. That Sesori was told is stored, so a restart or a short
/// return of the harness does not tell it again; the rest lives in memory, so
/// a restart begins the wait anew.
class UnreachableAgentService({
  required final SesoriAgentRepository _agents,
  required final SesoriMessageRepository _messages,
  required final SessionRepository _sessions,
  required final PluginLifecycleService _plugins,
  required final SessionNoticeService _notices,
}) {
  static const Duration tellAfter = Duration(minutes: 10);

  /// The blocked stretch of each agent's session.
  final Map<String, _BlockedStretch> _stretches = {};

  /// Notes [blocked]. True when it begins a stretch, so [tell] is due once
  /// [tellAfter] passes. Sesori itself blocked begins none.
  bool noteBlocked({required SessionNoticeBlocked blocked}) {
    final SessionNoticeBlocked(:sessionId, :notice, :byOldProcess) = blocked;
    if (_agents.roleOfSession(sessionId: sessionId) != SesoriAgentRole.agent) return false;
    final known = _stretches[sessionId];
    final stretch = known ?? (_stretches[sessionId] = _BlockedStretch());
    stretch.byOldProcess = byOldProcess;
    // Messages are read from their outbox instead.
    if (notice.detail is! SesoriNoticeAgentMessage) {
      final name = notice is NamedSessionNotice ? notice.waitingAs : null;
      stretch.waiting.add(name ?? "a notice from Sesori");
    }
    return known == null;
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
    if (stretch == null) return false;
    try {
      if (await _agents.isToldUnreachable(sessionId: sessionId)) return false;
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
        case SessionNoticeOutcome.nothingToSend || SessionNoticeOutcome.skippedInactive:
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
    }
  }

  /// The notice about [stretch] as things are now, right before the send:
  /// Sesori's own turn may have run for long. Null once nothing is to be told.
  Future<SessionNotice?> _build({required String sessionId, required _BlockedStretch stretch}) async {
    final agent = await _agents.agentForSession(sessionId: sessionId);
    if (agent == null || agent.pause != null || !identical(_stretches[sessionId], stretch)) return null;
    final items = [
      for (final message in await _messages.unsent(
        agentSessionId: sessionId,
        direction: SesoriMessageDirection.toAgent,
      ))
        "${message.id} (message from Sesori)",
      ...stretch.waiting,
    ].join(", ");
    if (items.isEmpty) return null;
    final SesoriAgent(:id, :name) = agent;
    final harness = _plugins.displayName(pluginId: agent.pluginId);
    final problem = _startProblem(agent: agent, stretch: stretch);
    return SessionNotice(
      summary: "Sesori can't reach $name",
      guidance: switch (problem) {
        null =>
          "$harness did not confirm a notice to $name (agent_id: $id) for ${tellAfter.inMinutes} minutes. "
              "Unsent: $items. Check on $name before you send it again; the first copy may still arrive.",
        (:final reason, next: _WhatNext.goesOutByItself) =>
          "${_unreachable(agent: agent, harness: harness, reason: reason, items: items)} They go out once it works "
              "again; don't resend them. Tell the user what to fix, or move the work.",
        (:final reason, next: _WhatNext.needsMessage) =>
          "${_unreachable(agent: agent, harness: harness, reason: reason, items: items)} Tell the user what to fix, "
              "or move the work. Once the cause is fixed, send $name one short message; the waiting ones go out with "
              "it. Don't resend them.",
      },
      reference: null,
      detail: null,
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
        HarnessStartBlocker.signInRequired => (reason: "is signed out", next: _WhatNext.goesOutByItself),
        HarnessStartBlocker.notInstalled ||
        HarnessStartBlocker.installing => (reason: "is not installed", next: _WhatNext.goesOutByItself),
        HarnessStartBlocker.outdated => (reason: "is outdated", next: _WhatNext.goesOutByItself),
        HarnessStartBlocker.turnedOff => (reason: "is turned off", next: _WhatNext.goesOutByItself),
        // Its setup check failed, and it is ready again once that passes.
        HarnessStartBlocker.unusable => (reason: "failed to start", next: _WhatNext.goesOutByItself),
        HarnessStartBlocker.failed => (reason: "failed to start", next: _WhatNext.needsMessage),
        HarnessStartBlocker.stopping || HarnessStartBlocker.setupUnknown || null =>
          stretch.byOldProcess ? (reason: "has an old process still running", next: _WhatNext.goesOutByItself) : null,
      };
}

/// Why a harness can't start, and what becomes of what waits once it can.
typedef _StartProblem = ({String reason, _WhatNext next});

enum _WhatNext() {
  goesOutByItself,
  needsMessage,
}

/// The time since a notice to an agent was first blocked, with none reaching
/// it.
final class _BlockedStretch() {
  /// What was blocked besides messages, by name.
  final Set<String> waiting = {};

  /// Whether an earlier bridge's harness process refused the last notice.
  bool byOldProcess = false;
}
