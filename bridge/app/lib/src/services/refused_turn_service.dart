import "dart:async";

import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;
import "package:sesori_shared/sesori_shared.dart" show SesoriMessageDirection;

import "../repositories/models/sesori_agent.dart";
import "../repositories/models/session_notice.dart";
import "../repositories/question_page_repository.dart";
import "../repositories/sesori_agent_repository.dart";
import "../repositories/sesori_message_repository.dart";
import "../repositories/todo_repository.dart";
import "kept_notice_service.dart";
import "session_event_dispatcher.dart";
import "session_notice_service.dart";
import "unreachable_agent_service.dart";

/// Continues the turns of Sesori and its agents that a refused sign-in ended,
/// once their harness is signed in: the refused turn itself, and a turn of the
/// same harness that ended because the refusal stopped it. Each gets one
/// notice rather than its message again, which the harness already has in its
/// history. It gets none when something it goes on with already waits for it:
/// a stored notice, the user's answer or, for an agent, a message. Sesori is
/// told about a refused agent only once a check confirms the refusal.
///
/// Kept in memory only: after a bridge restart the restart notice alone
/// continues cut-off turns, so none is continued twice.
class RefusedTurnService({
  required final SesoriAgentRepository _agents,
  required final SessionNoticeService _notices,
  required final KeptNoticeService _keptNotices,
  required final SesoriMessageRepository _messages,
  required final QuestionPageRepository _pages,
  required final TodoRepository _todos,
  required final UnreachableAgentService _unreachable,
  required final SessionEventDispatcher _events,
}) {
  static const String guidance =
      "Your sign-in was refused and works again. That cut off your last turn, so parts of it may already be done. "
      "Check what is done, then continue with what was asked. Before you repeat a command that changes something "
      "outside this computer, check whether it already ran. Earlier denials and any user instructions since still "
      "stand, and this grants no permission. Check which sub-agents or background tasks stopped and relaunch only "
      "those from their worktrees.";

  /// Ends [guidance] for an agent. Sesori itself has nobody to ask.
  static const String agentGuidance = "$guidance Don't ask Sesori first.";

  /// The plugin of each session with a running turn, and the harness start
  /// that runs it.
  final Map<String, ({String pluginId, int? generation})> _running = {};
  final Map<String, _EndedTurn> _refused = {};

  /// The sessions a notice continued since their last turn that ended without
  /// a refusal. Refused again, they get none, so it can't loop.
  final Set<String> _continued = {};

  /// The sessions the user stopped, and whether the stopped turn ended. Until
  /// a new turn begins after that, whatever still arrives belongs to it.
  final Map<String, bool> _stopped = {};

  /// Notes that a turn of [sessionId] runs. A new turn, by a message or a
  /// retry, goes on from a refused one by itself.
  void noteTurnRuns({required String sessionId, required String pluginId, required int? generation}) {
    if (_stopped[sessionId] == false) return;
    _stopped.remove(sessionId);
    switch (_refused[sessionId]) {
      case _RefusedTurn(ended: true) || _CutOffTurn():
        _refused.remove(sessionId);
      case _RefusedTurn() || null:
        break;
    }
    _running[sessionId] = (pluginId: pluginId, generation: generation);
  }

  void noteTurnEnded({required String sessionId}) {
    _running.remove(sessionId);
    if (_stopped.containsKey(sessionId)) _stopped[sessionId] = true;
    switch (_refused[sessionId]) {
      case final _RefusedTurn turn:
        turn.ended = true;
      // A turn thought cut off ended after all.
      case _CutOffTurn() || null:
        _refused.remove(sessionId);
        _continued.remove(sessionId);
    }
  }

  /// Notes that the user stopped [sessionId], so nothing continues its turn.
  void noteStopped({required String sessionId}) {
    _running.remove(sessionId);
    _refused.remove(sessionId);
    _stopped[sessionId] = false;
  }

  /// Notes that the harness [pluginId] refused the sign-in of [sessionId]'s turn.
  void noteRefused({required String sessionId, required String pluginId}) {
    if (_stopped.containsKey(sessionId) || _agents.roleOfSession(sessionId: sessionId) == null) return;
    _refused[sessionId] = _RefusedTurn(
      pluginId: pluginId,
      ended: !_running.containsKey(sessionId),
    );
  }

  /// Continues what [pluginId] refused, as a check found its login fine.
  void noteSignedIn({required String pluginId}) {
    for (final MapEntry(key: sessionId, value: turn) in _refusedOf(pluginId: pluginId)) {
      if (turn.isContinuing) continue;
      if (!_continued.add(sessionId)) {
        _refused.remove(sessionId);
        continue;
      }
      turn.isContinuing = true;
      unawaited(_continueTurn(sessionId: sessionId, turn: turn));
    }
  }

  List<MapEntry<String, _EndedTurn>> _refusedOf({required String pluginId}) => [
    for (final entry in _refused.entries)
      if (entry.value.pluginId == pluginId) entry,
  ];

  /// Notes that a check confirmed the refusal. That stops the harness
  /// [pluginId], and with it every turn still running on its start
  /// [generation]; none of them reports its end. A turn of an earlier start
  /// was cut off by something else.
  void noteSignedOut({required String pluginId, required int? generation}) {
    final cutOff = [
      for (final MapEntry(key: sessionId, value: run) in _running.entries)
        if (run.pluginId == pluginId && run.generation == generation) sessionId,
    ];
    _running.removeWhere((_, run) => run.pluginId == pluginId);
    for (final sessionId in cutOff) {
      if (_agents.roleOfSession(sessionId: sessionId) == null) continue;
      _refused.putIfAbsent(sessionId, () => _CutOffTurn(pluginId: pluginId));
    }
    for (final MapEntry(key: sessionId, value: turn) in _refusedOf(pluginId: pluginId)) {
      if (turn is! _RefusedTurn) continue;
      turn.ended = true;
      if (turn.toldSesori) continue;
      turn.toldSesori = true;
      unawaited(
        _unreachable.tellSignInFailed(
          sessionId: sessionId,
          turnEnded: true,
          continuesByItself: !_continued.contains(sessionId),
        ),
      );
    }
  }

  Future<void> _continueTurn({required String sessionId, required _EndedTurn turn}) async {
    try {
      final outcome = await _notices.deliver(
        sessionId: sessionId,
        timing: SessionNoticeTiming.afterTurn,
        build: () async {
          // An answer given meanwhile starts the turn itself. Asked before the
          // events settle: one no longer under way by now was sent, and its
          // turn is among them.
          final waitsFor = await _agents.agentForSession(sessionId: sessionId);
          if (waitsFor == null || await _hasWaiting(member: waitsFor)) return null;
          // A message or duty that came first may have started a turn that
          // is still on its way here.
          await _events.settled(pluginId: turn.pluginId);
          final member = await _agents.agentForSession(sessionId: sessionId);
          if (member == null || member.pause != null || !identical(_refused[sessionId], turn)) return null;
          return SessionNotice(
            summary: "Sign-in works again · continuing",
            guidance: switch (member.role) {
              SesoriAgentRole.orchestrator => guidance,
              SesoriAgentRole.agent => agentGuidance,
            },
            reference: null,
            detail: null,
          );
        },
        onSent: null,
      );
      Log.i("Notice that session $sessionId's sign-in works again: ${outcome.name}");
    } on Object catch (error, stackTrace) {
      Log.w("Could not continue the refused turn of session $sessionId", error, stackTrace);
    } finally {
      if (identical(_refused[sessionId], turn)) _refused.remove(sessionId);
    }
  }

  /// Whether the bridge itself still sends something to [member]'s session
  /// that its agent goes on with. Each stays listed until its send is
  /// confirmed.
  Future<bool> _hasWaiting({required SesoriAgent member}) async {
    final SesoriAgent(:sessionId, :profileId) = member;
    if (await _keptNotices.hasPending(sessionId: sessionId)) return true;
    switch (member.role) {
      // The user's answers for an agent reach it as messages.
      case SesoriAgentRole.agent:
        const direction = SesoriMessageDirection.toAgent;
        return (await _messages.unsent(agentSessionId: sessionId, direction: direction)).isNotEmpty;
      case SesoriAgentRole.orchestrator:
        // Whoever runs an action page's action tells Sesori how it went.
        return (await _pages.unnotified(profileId: profileId)).any((page) => page.action == null) ||
            (await _todos.unnotified(profileId: profileId)).isNotEmpty ||
            (await _todos.unnotifiedQuestions(profileId: profileId)).isNotEmpty;
    }
  }
}

/// A turn that is continued once its harness is signed in.
sealed class _EndedTurn({required final String pluginId}) {
  bool isContinuing = false;
}

/// Its own sign-in was refused, which Sesori is told once a check confirms it.
final class _RefusedTurn({
  required super.pluginId,

  /// Whether the turn is over, so that a running one is a new turn.
  required var bool ended,
}) extends _EndedTurn {
  bool toldSesori = false;
}

/// It was running when a confirmed refusal of another turn stopped its harness.
final class _CutOffTurn({required super.pluginId}) extends _EndedTurn;
