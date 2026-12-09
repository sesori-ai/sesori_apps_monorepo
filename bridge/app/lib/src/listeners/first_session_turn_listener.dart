import "dart:async";

import "package:sesori_shared/sesori_shared.dart";

import "../repositories/models/sesori_agent.dart";
import "../repositories/sesori_agent_repository.dart";
import "../services/first_session_milestone_service.dart";

/// Spots Sesori's first text reply to a prompt the user sent, in the events
/// the bridge delivers to the app, and has [FirstSessionMilestoneService]
/// record it. That is the activation the app's analytics counts.
///
/// A turn of Sesori's chat counts when the user prompted it and Sesori
/// answered with text before the chat went idle. Notices Sesori sends show as
/// Sesori's rows, not user messages, so a reply to one, such as the opening
/// brief, does not count. Each answered turn asks again until the milestone is
/// recorded, so a failed call is retried after a later reply.
class FirstSessionTurnListener({
  required final SesoriAgentRepository _agents,
  required final FirstSessionMilestoneService _milestone,
}) {
  /// Sesori's chats the user prompted since their last turn ended.
  final Set<String> _promptedSessionIds = {};

  /// Sesori's own messages in [_promptedSessionIds], by message id, with their
  /// session id.
  final Map<String, String> _replySessionIdByMessageId = {};

  /// The text parts of those messages, by part id, with their session id, so a
  /// streamed text delta can be told from a reasoning one.
  final Map<String, String> _replySessionIdByTextPartId = {};

  /// Prompted chats Sesori answered with text in the current turn.
  final Set<String> _answeredSessionIds = {};

  void handleSseEvent({required SesoriSseEvent event}) {
    if (_milestone.isRecorded) return _forgetAll();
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
        if (text.trim().isNotEmpty) _answeredSessionIds.add(sessionId);
      case SesoriMessagePartDelta(:final partID, :final delta):
        final sessionId = _replySessionIdByTextPartId[partID];
        if (sessionId != null && delta.trim().isNotEmpty) _answeredSessionIds.add(sessionId);
      case SesoriSessionStatus(:final sessionID, status: SessionStatusIdle()):
        final answered = _answeredSessionIds.contains(sessionID);
        _forgetTurn(sessionId: sessionID);
        if (answered) unawaited(_milestone.recordIfNeeded());
      case _:
        break;
    }
  }

  void _forgetTurn({required String sessionId}) {
    _promptedSessionIds.remove(sessionId);
    _answeredSessionIds.remove(sessionId);
    _replySessionIdByMessageId.removeWhere((_, value) => value == sessionId);
    _replySessionIdByTextPartId.removeWhere((_, value) => value == sessionId);
  }

  void _forgetAll() {
    if (_promptedSessionIds.isEmpty) return;
    _promptedSessionIds.clear();
    _answeredSessionIds.clear();
    _replySessionIdByMessageId.clear();
    _replySessionIdByTextPartId.clear();
  }
}
