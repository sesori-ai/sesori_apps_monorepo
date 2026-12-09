import "dart:async";

import "package:sesori_shared/sesori_shared.dart";

import "../repositories/models/sesori_agent.dart";
import "../repositories/sesori_agent_repository.dart";
import "../services/first_session_milestone_service.dart";

/// Spots Sesori's text reply to a prompt the user sent, in the events the
/// bridge delivers to the app, and has [FirstSessionMilestoneService] record
/// it. That is the activation the app's analytics counts.
///
/// Notices Sesori sends show as Sesori's rows, not user messages, so a reply to
/// one, such as the opening brief, does not count. Every answered prompt asks
/// again; the service skips an account it already recorded.
class FirstSessionTurnListener({
  required final SesoriAgentRepository _agents,
  required final FirstSessionMilestoneService _milestone,
}) {
  /// Sesori's chats the user prompted and Sesori has not answered with text
  /// yet in this turn.
  final Set<String> _promptedSessionIds = {};

  /// Sesori's messages in those chats, by message id, with their session id.
  final Map<String, String> _replySessionIdByMessageId = {};

  /// Their text parts, by part id, with their session id, so a streamed text
  /// delta can be told from a reasoning one.
  final Map<String, String> _replySessionIdByTextPartId = {};

  void handleSseEvent({required SesoriSseEvent event}) {
    switch (event) {
      case SesoriMessageUpdated(info: MessageUser(:final sessionID)):
        if (_agents.roleOfSession(sessionId: sessionID) == SesoriAgentRole.orchestrator) {
          _promptedSessionIds.add(sessionID);
        }
      case SesoriMessageUpdated(info: MessageAssistant(:final id, :final sessionID, sender: MessageSender.agent)):
        if (_promptedSessionIds.contains(sessionID)) _replySessionIdByMessageId[id] = sessionID;
      case SesoriMessagePartUpdated(part: MessagePartText(:final id, :final messageID, :final text)):
        final sessionId = _replySessionIdByMessageId[messageID];
        if (sessionId == null) return;
        _replySessionIdByTextPartId[id] = sessionId;
        if (text.trim().isNotEmpty) _answered(sessionId: sessionId);
      case SesoriMessagePartDelta(:final partID, :final delta):
        final sessionId = _replySessionIdByTextPartId[partID];
        if (sessionId != null && delta.trim().isNotEmpty) _answered(sessionId: sessionId);
      case SesoriSessionStatus(:final sessionID, status: SessionStatusIdle()):
        _forgetTurn(sessionId: sessionID);
      case _:
        break;
    }
  }

  void _answered({required String sessionId}) {
    _forgetTurn(sessionId: sessionId);
    unawaited(_milestone.recordIfNeeded());
  }

  void _forgetTurn({required String sessionId}) {
    _promptedSessionIds.remove(sessionId);
    _replySessionIdByMessageId.removeWhere((_, value) => value == sessionId);
    _replySessionIdByTextPartId.removeWhere((_, value) => value == sessionId);
  }
}
